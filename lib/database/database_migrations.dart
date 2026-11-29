import 'package:sqlite3/sqlite3.dart';

import 'database_validator.dart';

typedef DatabaseMigration = void Function(Database database);

class DatabaseMigrations {
  static const int currentDatabaseVersion = 2;
  static final Map<int, DatabaseMigration> migrations = {};

  static void setMigrations() {
    migrations
      ..clear()
      ..[1] = (database) {
        final columns = database.select('PRAGMA table_info(reservations)');
        final hasNotes = columns.any((column) => column['name'] == 'notes');
        if (!hasNotes) {
          database.execute('ALTER TABLE reservations ADD COLUMN notes TEXT');
        }
      };
  }

  static void runMigration(Database database, int fromVersion) {
    if (migrations.isEmpty) {
      setMigrations();
    }
    final migration = migrations[fromVersion];
    if (migration == null) {
      throw StateError('Unknown database version: $fromVersion');
    }
    if (_databaseVersion(database) != fromVersion) {
      throw StateError(
        'Cannot run migration V$fromVersion -> V${fromVersion + 1}: '
        'database declares V${_databaseVersion(database)}.',
      );
    }

    DatabaseValidator.validate(database, version: fromVersion);

    database.execute('BEGIN TRANSACTION');
    try {
      migration(database);
      final targetVersion = fromVersion + 1;
      DatabaseValidator.validate(database, version: targetVersion);
      database.execute('PRAGMA user_version = $targetVersion');
      database.execute('COMMIT');
    } catch (_) {
      database.execute('ROLLBACK');
      rethrow;
    }
  }

  static void runMigrations(Database database) {
    setMigrations();
    int version = _databaseVersion(database);
    if (version < 1) {
      throw StateError(
        'Database version $version is not supported. '
        'Supported baseline versions start at 1.',
      );
    }
    if (version > currentDatabaseVersion) {
      throw StateError(
        'Database version is newer than expected. '
        'Please update the application.',
      );
    }

    DatabaseValidator.validate(database, version: version);

    while (version < currentDatabaseVersion) {
      final migration = migrations[version];
      if (migration == null) {
        throw StateError('Unknown database version: $version');
      }

      database.execute('BEGIN TRANSACTION');
      try {
        migration(database);
        final targetVersion = version + 1;
        DatabaseValidator.validate(database, version: targetVersion);
        database.execute('PRAGMA user_version = $targetVersion');
        database.execute('COMMIT');
        version = targetVersion;
      } catch (_) {
        database.execute('ROLLBACK');
        rethrow;
      }
    }
  }

  static int _databaseVersion(Database database) {
    final result = database.select('PRAGMA user_version');
    return result.first['user_version'] as int;
  }
}
