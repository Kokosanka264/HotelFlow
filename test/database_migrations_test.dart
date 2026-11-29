import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/database/database_migrations.dart';
import 'package:hotel_app/database/database_validator.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Database database;

  setUp(() {
    database = sqlite3.openInMemory();
  });

  tearDown(() {
    database.close();
  });

  test('valid V1 schema passes validation', () {
    createV1Schema(database);

    expect(
      () => DatabaseValidator.validate(database, version: 1),
      returnsNormally,
    );
  });

  test('valid V2 schema passes validation', () {
    createV2Schema(database);

    expect(
      () => DatabaseValidator.validate(database, version: 2),
      returnsNormally,
    );
  });

  test('migration V1 to V2 adds notes and preserves data', () {
    createV1Schema(database);
    database.execute('PRAGMA user_version = 1');
    database.execute('''
      INSERT INTO guests (guest_name, guest_surname)
      VALUES ('Alex', 'Guest')
    ''');
    database.execute('''
      INSERT INTO reservations (
        guest_id, guest_count, check_in_date, check_out_date, total_grosze
      ) VALUES (1, 2, '2026-11-23', '2026-11-25', 60000)
    ''');

    DatabaseMigrations.runMigrations(database);

    expect(database.select('PRAGMA user_version').first['user_version'], 2);
    final columns = database.select('PRAGMA table_info(reservations)');
    expect(columns.any((column) => column['name'] == 'notes'), isTrue);
    expect(
      database
          .select('SELECT total_grosze FROM reservations WHERE id = 1')
          .first['total_grosze'],
      60000,
    );
  });

  test('database already at V2 is validated and migrations are not rerun', () {
    createV2Schema(database);
    database.execute('PRAGMA user_version = 2');
    DatabaseMigrations.setMigrations();
    DatabaseMigrations.migrations[1] = (_) {
      throw StateError('V1 migration must not run');
    };

    expect(() => DatabaseMigrations.runMigrations(database), returnsNormally);
  });

  test('missing required table is reported precisely', () {
    createV2Schema(database);
    database.execute('DROP TABLE reservation_rooms');

    expect(
      () => DatabaseValidator.validate(database, version: 2),
      throwsA(
        isA<DatabaseValidationException>().having(
          (error) => error.toString(),
          'message',
          contains("Required table 'reservation_rooms' is missing"),
        ),
      ),
    );
  });

  test('missing total_grosze in V1 is reported precisely', () {
    createV1Schema(database);
    database.execute('ALTER TABLE reservations RENAME TO reservations_old');
    database.execute('''
      CREATE TABLE reservations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        guest_id INTEGER NOT NULL,
        guest_count INTEGER NOT NULL,
        check_in_date TEXT NOT NULL,
        check_out_date TEXT NOT NULL,
        FOREIGN KEY (guest_id) REFERENCES guests(id) ON DELETE RESTRICT
      )
    ''');

    expect(
      () => DatabaseValidator.validate(database, version: 1),
      throwsA(
        isA<DatabaseValidationException>().having(
          (error) => error.toString(),
          'message',
          contains("Required column 'reservations.total_grosze' is missing"),
        ),
      ),
    );
  });

  test('missing notes in V2 is reported precisely', () {
    createV1Schema(database);

    expect(
      () => DatabaseValidator.validate(database, version: 2),
      throwsA(
        isA<DatabaseValidationException>().having(
          (error) => error.toString(),
          'message',
          contains("Required column 'reservations.notes' is missing"),
        ),
      ),
    );
  });

  test('incorrect total_grosze type is reported', () {
    createV2Schema(database);
    database.execute('ALTER TABLE reservations RENAME TO reservations_old');
    createReservationsTable(database, notes: true, totalGroszeType: 'TEXT');

    expect(
      () => DatabaseValidator.validate(database, version: 2),
      throwsA(
        isA<DatabaseValidationException>().having(
          (error) => error.toString(),
          'message',
          contains("Column 'reservations.total_grosze' has type 'TEXT'"),
        ),
      ),
    );
  });

  test('missing reservation foreign key is reported', () {
    createV2Schema(database);
    database.execute('ALTER TABLE reservations RENAME TO reservations_old');
    database.execute('''
      CREATE TABLE reservations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        guest_id INTEGER NOT NULL,
        guest_count INTEGER NOT NULL,
        check_in_date TEXT NOT NULL,
        check_out_date TEXT NOT NULL,
        total_grosze INTEGER NOT NULL DEFAULT 0 CHECK(total_grosze >= 0),
        notes TEXT,
        CHECK(guest_count > 0),
        CHECK(check_in_date < check_out_date)
      )
    ''');

    expect(
      () => DatabaseValidator.validate(database, version: 2),
      throwsA(
        isA<DatabaseValidationException>().having(
          (error) => error.toString(),
          'message',
          contains("Foreign key 'reservations.guest_id'"),
        ),
      ),
    );
  });

  test('missing critical constraint is reported', () {
    createV2Schema(database);
    database.execute('ALTER TABLE reservations RENAME TO reservations_old');
    database.execute('''
      CREATE TABLE reservations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        guest_id INTEGER NOT NULL,
        guest_count INTEGER NOT NULL,
        check_in_date TEXT NOT NULL,
        check_out_date TEXT NOT NULL,
        total_grosze INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        FOREIGN KEY (guest_id) REFERENCES guests(id) ON DELETE RESTRICT
      )
    ''');

    expect(
      () => DatabaseValidator.validate(database, version: 2),
      throwsA(
        isA<DatabaseValidationException>().having(
          (error) => error.toString(),
          'message',
          contains("missing constraint 'guest_count>0'"),
        ),
      ),
    );
  });

  test('unsupported version 0 is reported', () {
    database.execute('PRAGMA user_version = 0');

    expect(
      () => DatabaseMigrations.runMigrations(database),
      throwsA(
        isA<StateError>().having(
          (error) => error.toString(),
          'message',
          contains('Supported baseline versions start at 1'),
        ),
      ),
    );
  });

  test('newer database version is reported', () {
    database.execute('PRAGMA user_version = 999');

    expect(() => DatabaseMigrations.runMigrations(database), throwsStateError);
  });

  test('failed migration rolls back schema and user_version', () {
    createV1Schema(database);
    database.execute('PRAGMA user_version = 1');
    DatabaseMigrations.setMigrations();
    DatabaseMigrations.migrations[1] = (db) {
      db.execute('ALTER TABLE reservations ADD COLUMN notes TEXT');
      throw StateError('intentional migration failure');
    };

    expect(
      () => DatabaseMigrations.runMigration(database, 1),
      throwsA(isA<StateError>()),
    );

    expect(database.select('PRAGMA user_version').first['user_version'], 1);
    final columns = database.select('PRAGMA table_info(reservations)');
    expect(columns.any((column) => column['name'] == 'notes'), isFalse);
  });
}

void createV1Schema(Database database) {
  createBaseSchema(database);
  database.execute('PRAGMA user_version = 1');
}

void createV2Schema(Database database) {
  createBaseSchema(database);
  database.execute('''
    ALTER TABLE reservations ADD COLUMN notes TEXT
  ''');
  database.execute('PRAGMA user_version = 2');
}

void createBaseSchema(Database database) {
  database.execute('PRAGMA foreign_keys = ON');
  database.execute('''
    CREATE TABLE rooms (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      room_number TEXT NOT NULL UNIQUE,
      capacity INTEGER NOT NULL,
      extra_bed INTEGER NOT NULL DEFAULT 0 CHECK(extra_bed IN (0, 1))
    )
  ''');
  database.execute('''
    CREATE TABLE guests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      guest_name TEXT NOT NULL,
      guest_surname TEXT NOT NULL,
      email TEXT,
      phone_number TEXT
    )
  ''');
  createReservationsTable(database, notes: false);
  database.execute('''
    CREATE TABLE pricing_settings (
      id INTEGER PRIMARY KEY CHECK(id = 1),
      capacity_two_grosze INTEGER NOT NULL CHECK(capacity_two_grosze > 0),
      capacity_four_grosze INTEGER NOT NULL CHECK(capacity_four_grosze > 0),
      extra_bed_grosze INTEGER NOT NULL CHECK(extra_bed_grosze >= 0)
    )
  ''');
  database.execute('''
    CREATE TABLE reservation_rooms (
      reservation_id INTEGER NOT NULL,
      room_id INTEGER NOT NULL,
      bed_configuration TEXT NOT NULL,
      extraBed INTEGER NOT NULL DEFAULT 0 CHECK(extraBed IN (0, 1)),
      PRIMARY KEY (reservation_id, room_id),
      FOREIGN KEY (reservation_id)
        REFERENCES reservations(id) ON DELETE CASCADE,
      FOREIGN KEY (room_id)
        REFERENCES rooms(id) ON DELETE RESTRICT
    )
  ''');
  database.execute('''
    CREATE TABLE search_index_metadata (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
  database.execute('''
    CREATE VIRTUAL TABLE guest_search USING fts5(
      guest_id UNINDEXED,
      guest_name,
      guest_surname,
      email,
      phone_number
    )
  ''');
  database.execute('''
    CREATE VIRTUAL TABLE reservation_search USING fts5(
      reservation_id,
      guest_id UNINDEXED,
      guest_name,
      guest_surname,
      email,
      phone_number,
      guest_count,
      check_in_date,
      check_out_date
    )
  ''');
  database.execute(
    'CREATE INDEX idx_reservations_dates '
    'ON reservations(check_in_date, check_out_date)',
  );
  database.execute(
    'CREATE INDEX idx_reservation_rooms_room '
    'ON reservation_rooms(room_id, reservation_id)',
  );
  database.execute('CREATE INDEX idx_guests_email ON guests(email)');
  database.execute('CREATE INDEX idx_guests_phone ON guests(phone_number)');
}

void createReservationsTable(
  Database database, {
  required bool notes,
  String totalGroszeType = 'INTEGER',
}) {
  final notesColumn = notes ? 'notes TEXT,' : '';
  database.execute('''
    CREATE TABLE reservations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      guest_id INTEGER NOT NULL,
      guest_count INTEGER NOT NULL,
      check_in_date TEXT NOT NULL,
      check_out_date TEXT NOT NULL,
      total_grosze $totalGroszeType NOT NULL DEFAULT 0
        CHECK(total_grosze >= 0),
      $notesColumn
      CHECK(guest_count > 0),
      CHECK(check_in_date < check_out_date),
      FOREIGN KEY (guest_id)
        REFERENCES guests(id) ON DELETE RESTRICT
    )
  ''');
}
