import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/database/database_helper.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/database/room_repository.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/room.dart';
import 'package:sqlite3/sqlite3.dart';

/// Tests on a real (in-memory) database with the app's own schema.
void main() {
  late Database database;
  late ReservationRepository repository;
  late Room room1;

  setUp(() {
    database = sqlite3.openInMemory();
    DatabaseHelper.useDatabaseForTesting(database);
    DatabaseHelper.setDatabase();
    repository = ReservationRepository();
    room1 = RoomRepository().getAllRooms().firstWhere(
      (room) => room.roomNumber == '1',
    );
  });

  tearDown(DatabaseHelper.closeDatabase);

  int book(Room room, DateTime checkIn, DateTime checkOut) {
    return repository.addReservation(
      totalGrosze: 60000,
      reservedRooms: {room: BedConfigurations.twin},
      guestName: 'Alex',
      guestSurname: 'Guest',
      guestCount: 2,
      checkInDate: checkIn,
      checkOutDate: checkOut,
    );
  }

  int count(String table) =>
      database.select('SELECT COUNT(*) AS n FROM $table').first['n'] as int;

  test('saves the total price given', () {
    final id = book(room1, DateTime(2030, 4, 10), DateTime(2030, 4, 12));

    final row = database.select(
      'SELECT total_grosze FROM reservations WHERE id = ?',
      [id],
    ).single;
    expect(row['total_grosze'], 60000);
  });

  test('refuses an overlapping stay and saves nothing', () {
    book(room1, DateTime(2030, 4, 10), DateTime(2030, 4, 12));

    expect(
      () => book(room1, DateTime(2030, 4, 11), DateTime(2030, 4, 13)),
      throwsA(
        isA<RoomsTakenException>().having((e) => e.roomNumbers, 'roomNumbers', [
          '1',
        ]),
      ),
    );
    // Rolled back: no second reservation and no second guest.
    expect(count('reservations'), 1);
    expect(count('guests'), 1);
  });

  test('allows a stay starting on the checkout day', () {
    book(room1, DateTime(2030, 4, 10), DateTime(2030, 4, 12));

    expect(
      () => book(room1, DateTime(2030, 4, 12), DateTime(2030, 4, 14)),
      returnsNormally,
    );
    expect(count('reservations'), 2);
  });

  test('the plain list does not depend on the search index', () {
    book(room1, DateTime(2030, 4, 10), DateTime(2030, 4, 12));
    // Simulate an out-of-date search index.
    database.execute('DELETE FROM reservation_search');

    expect(repository.getReservationsPage(0, 20), hasLength(1));
  });

  test('every typed word must match, and the count follows the search', () {
    final room2 = RoomRepository().getAllRooms().firstWhere(
      (room) => room.roomNumber == '2',
    );
    void bookFor(Room room, String name, String surname) {
      repository.addReservation(
        totalGrosze: 60000,
        reservedRooms: {room: BedConfigurations.twin},
        guestName: name,
        guestSurname: surname,
        guestCount: 2,
        checkInDate: DateTime(2030, 4, 10),
        checkOutDate: DateTime(2030, 4, 12),
      );
    }

    bookFor(room1, 'Anna', 'Kowalska');
    bookFor(room2, 'Anna', 'Nowak');

    final both = repository.getReservationsPage(0, 20, 'Anna');
    expect(both, hasLength(2));
    expect(repository.countReservations('Anna'), 2);

    final one = repository.getReservationsPage(0, 20, 'Anna Kowal');
    expect(one.map((r) => r.guestSurname), ['Kowalska']);
    expect(repository.countReservations('Anna Kowal'), 1);
    expect(repository.countReservations(), 2);
  });
}
