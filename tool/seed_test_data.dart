// Fills a HotelFlow database with made-up guests and reservations for
// manual testing, or removes them again. Developer tool only: it is not part
// of the app.
//
// Close HotelFlow first, then run from the project folder:
//
//   flutter test tool/seed_test_data.dart                      (add 100)
//   flutter test tool/seed_test_data.dart --dart-define=COUNT=50
//   flutter test tool/seed_test_data.dart --dart-define=MODE=remove
//   flutter test tool/seed_test_data.dart --dart-define=DB=C:/path/hotel.db
//
// Without DB it uses the app's own database:
//   %APPDATA%\com.example\HotelFlow\hotel.db
// A copy of the database is saved next to it before anything changes.
//
// Made-up data is recognised by the guest e-mail domain @example.com
// (reserved for examples, so it never belongs to a real person).
// `flutter test` is used only because it can load the app's code; the
// "test" below is the tool itself.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/database/database_helper.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

const _mode = String.fromEnvironment('MODE', defaultValue: 'add');
const _count = int.fromEnvironment('COUNT', defaultValue: 100);
const _dbOverride = String.fromEnvironment('DB');
const _testDomain = '@example.com';

void main() {
  test('seed test data', () {
    final path = _dbOverride.isNotEmpty
        ? _dbOverride
        : p.join(
            Platform.environment['APPDATA']!,
            'com.example',
            'HotelFlow',
            'hotel.db',
          );
    if (!File(path).existsSync()) {
      fail('Nie znaleziono bazy: $path. Uruchom najpierw aplikację.');
    }

    final db = sqlite3.open(path);
    try {
      db.execute('PRAGMA foreign_keys = ON');
      final backup = _backup(db, path);
      stdout.writeln('Kopia bazy przed zmianą: $backup');

      if (_mode == 'remove') {
        final removed = removeTestData(db);
        stdout.writeln('Usunięto testowe rezerwacje: $removed');
      } else {
        final added = addTestData(db, _count);
        stdout.writeln('Dodano testowe rezerwacje: $added');
      }
      _printSummary(db);
    } finally {
      db.close();
    }
  });
}

String _backup(Database db, String path) {
  final stamp = DateTime.now()
      .toIso8601String()
      .replaceAll(RegExp(r'[^0-9]'), '')
      .substring(0, 14);
  final target = p.join(
    p.dirname(path),
    'hotel-przed-danymi-testowymi-$stamp.db',
  );
  db.execute('VACUUM INTO ?', [target]);
  return target;
}

void _printSummary(Database db) {
  int count(String sql) => db.select(sql).first.values.first as int;
  final today = _iso(_today());
  stdout.writeln(
    'W bazie: ${count('SELECT COUNT(*) FROM reservations')} rezerwacji, '
    '${count('SELECT COUNT(*) FROM guests')} gości, '
    'dziś zajętych pokoi: ${count('''
      SELECT COUNT(DISTINCT rr.room_id) FROM reservation_rooms rr
      JOIN reservations r ON r.id = rr.reservation_id
      WHERE r.check_in_date <= '$today' AND r.check_out_date > '$today'
    ''')}',
  );
}

/// Removes every reservation and guest with an @example.com e-mail.
int removeTestData(Database db) {
  db.execute('BEGIN');
  try {
    db.execute(
      '''
      DELETE FROM reservations WHERE guest_id IN (
        SELECT id FROM guests WHERE email LIKE ?
      )
      ''',
      ['%$_testDomain'],
    );
    final removed = db.updatedRows;
    db.execute('DELETE FROM guests WHERE email LIKE ?', ['%$_testDomain']);
    db.execute('COMMIT');
    DatabaseHelper.rebuildSearchIndexes(db);
    return removed;
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}

/// Adds [count] reservations that follow the app's rules: stays never
/// overlap in a room, guests fit the beds, totals use the current prices.
int addTestData(Database db, int count, {int seed = 2026}) {
  final random = Random(seed);
  final rooms = db
      .select('SELECT id, capacity, extra_bed FROM rooms ORDER BY id')
      .map(
        (r) => (
          id: r['id'] as int,
          capacity: r['capacity'] as int,
          extraBed: r['extra_bed'] == 1,
        ),
      )
      .toList();
  final prices = db.select('SELECT * FROM pricing_settings WHERE id = 1').first;
  final roomRate = {
    2: prices['capacity_two_grosze'] as int,
    4: prices['capacity_four_grosze'] as int,
  };
  final extraBedRate = prices['extra_bed_grosze'] as int;

  final guestIds = <int>[];
  final today = _today();
  var created = 0;
  var attempts = 0;

  db.execute('BEGIN');
  try {
    while (created < count && attempts < count * 50) {
      attempts++;
      // Mostly near today, some further out; a few in the past.
      final offset = random.nextInt(120) - 30;
      final nights = const [1, 1, 2, 2, 2, 3, 3, 4, 5, 7][random.nextInt(10)];
      final checkIn = DateTime(today.year, today.month, today.day + offset);
      final checkOut = DateTime(
        checkIn.year,
        checkIn.month,
        checkIn.day + nights,
      );
      final guests = const [1, 2, 2, 2, 2, 3, 3, 4, 4, 5][random.nextInt(10)];

      final free =
          rooms
              .where((room) => _isFree(db, room.id, checkIn, checkOut))
              .toList()
            ..shuffle(random);
      final plan = _planRooms(free, guests, random);
      if (plan == null) {
        continue;
      }

      // Every third reservation is a returning guest.
      final int guestId;
      if (guestIds.length > 5 && random.nextInt(3) == 0) {
        guestId = guestIds[random.nextInt(guestIds.length)];
      } else {
        guestId = _addGuest(db, random, guestIds.length + 1);
        guestIds.add(guestId);
      }

      final total = plan.fold<int>(
        0,
        (sum, r) =>
            sum +
            nights * (roomRate[r.capacity]! + (r.extraBed ? extraBedRate : 0)),
      );
      db.execute(
        '''
        INSERT INTO reservations (
          guest_id, guest_count, check_in_date, check_out_date, total_grosze
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        [guestId, guests, _iso(checkIn), _iso(checkOut), total],
      );
      final reservationId = db.lastInsertRowId;
      for (final r in plan) {
        db.execute(
          '''
          INSERT INTO reservation_rooms (
            reservation_id, room_id, bed_configuration, extraBed
          ) VALUES (?, ?, ?, ?)
          ''',
          [reservationId, r.id, r.configuration, r.extraBed ? 1 : 0],
        );
      }
      created++;
    }
    db.execute('COMMIT');
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
  DatabaseHelper.rebuildSearchIndexes(db);
  return created;
}

typedef _RoomPlan = ({
  int id,
  int capacity,
  String configuration,
  bool extraBed,
});

/// Picks rooms and beds for [guests] people, or null if they do not fit.
List<_RoomPlan>? _planRooms(
  List<({int id, int capacity, bool extraBed})> free,
  int guests,
  Random random,
) {
  final plan = <_RoomPlan>[];
  var left = guests;
  for (final room in free) {
    if (left <= 0) {
      break;
    }
    if (room.capacity == 4) {
      // Family rooms only for groups of 3 or more.
      if (left < 3) {
        continue;
      }
      final config = random.nextBool() ? 'fourSingle' : 'doubleAndTwoSingle';
      plan.add((
        id: room.id,
        capacity: 4,
        configuration: config,
        extraBed: false,
      ));
      left -= 4;
    } else if (left == 1) {
      final config = random.nextBool() ? 'single' : 'doubleBed';
      plan.add((
        id: room.id,
        capacity: 2,
        configuration: config,
        extraBed: false,
      ));
      left = 0;
    } else if (left == 3 && room.extraBed) {
      final config = random.nextBool() ? 'twin' : 'doubleBed';
      plan.add((
        id: room.id,
        capacity: 2,
        configuration: config,
        extraBed: true,
      ));
      left = 0;
    } else {
      final config = random.nextBool() ? 'twin' : 'doubleBed';
      plan.add((
        id: room.id,
        capacity: 2,
        configuration: config,
        extraBed: false,
      ));
      left -= 2;
    }
  }
  return left <= 0 ? plan : null;
}

bool _isFree(Database db, int roomId, DateTime checkIn, DateTime checkOut) {
  return db
      .select(
        '''
    SELECT 1 FROM reservation_rooms rr
    JOIN reservations r ON r.id = rr.reservation_id
    WHERE rr.room_id = ? AND r.check_in_date < ? AND r.check_out_date > ?
    LIMIT 1
    ''',
        [roomId, _iso(checkOut), _iso(checkIn)],
      )
      .isEmpty;
}

const _firstNames = [
  ('Anna', 'a'),
  ('Maria', 'a'),
  ('Katarzyna', 'a'),
  ('Małgorzata', 'a'),
  ('Agnieszka', 'a'),
  ('Barbara', 'a'),
  ('Ewa', 'a'),
  ('Joanna', 'a'),
  ('Zofia', 'a'),
  ('Magdalena', 'a'),
  ('Elżbieta', 'a'),
  ('Julia', 'a'),
  ('Piotr', 'm'),
  ('Krzysztof', 'm'),
  ('Andrzej', 'm'),
  ('Tomasz', 'm'),
  ('Paweł', 'm'),
  ('Michał', 'm'),
  ('Marcin', 'm'),
  ('Jakub', 'm'),
  ('Grzegorz', 'm'),
  ('Łukasz', 'm'),
  ('Stanisław', 'm'),
  ('Wojciech', 'm'),
];

/// Surnames as (masculine, feminine).
const _surnames = [
  ('Nowak', 'Nowak'),
  ('Kowalski', 'Kowalska'),
  ('Wiśniewski', 'Wiśniewska'),
  ('Wójcik', 'Wójcik'),
  ('Kowalczyk', 'Kowalczyk'),
  ('Kamiński', 'Kamińska'),
  ('Lewandowski', 'Lewandowska'),
  ('Zieliński', 'Zielińska'),
  ('Szymański', 'Szymańska'),
  ('Woźniak', 'Woźniak'),
  ('Dąbrowski', 'Dąbrowska'),
  ('Kozłowski', 'Kozłowska'),
  ('Jankowski', 'Jankowska'),
  ('Mazur', 'Mazur'),
  ('Krawczyk', 'Krawczyk'),
  ('Piotrowski', 'Piotrowska'),
  ('Grabowski', 'Grabowska'),
  ('Pawłowski', 'Pawłowska'),
  ('Michalski', 'Michalska'),
  ('Król', 'Król'),
];

int _addGuest(Database db, Random random, int number) {
  final (first, gender) = _firstNames[random.nextInt(_firstNames.length)];
  final (male, female) = _surnames[random.nextInt(_surnames.length)];
  final surname = gender == 'a' ? female : male;
  final email = '${_ascii(first)}.${_ascii(surname)}$number$_testDomain'
      .toLowerCase();
  final phone =
      '+48 5${random.nextInt(10)}${random.nextInt(10)} '
      '${100 + random.nextInt(900)} ${100 + random.nextInt(900)}';
  db.execute(
    '''
    INSERT INTO guests (guest_name, guest_surname, email, phone_number)
    VALUES (?, ?, ?, ?)
    ''',
    // Every test guest has an @example.com e-mail (that is how test data
    // is found again); a few leave no phone number, as in real life.
    [first, surname, email, number % 7 == 0 ? null : phone],
  );
  return db.lastInsertRowId;
}

String _ascii(String text) {
  const map = {
    'ą': 'a',
    'ć': 'c',
    'ę': 'e',
    'ł': 'l',
    'ń': 'n',
    'ó': 'o',
    'ś': 's',
    'ź': 'z',
    'ż': 'z',
    'Ą': 'A',
    'Ć': 'C',
    'Ę': 'E',
    'Ł': 'L',
    'Ń': 'N',
    'Ó': 'O',
    'Ś': 'S',
    'Ź': 'Z',
    'Ż': 'Z',
  };
  return text.split('').map((c) => map[c] ?? c).join();
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
