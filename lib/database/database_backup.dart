import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'database_helper.dart';
import 'database_migrations.dart';
import 'database_validator.dart';

/// Where backups go and when the last one was made.
///
/// Kept in `backup_settings.json` next to `hotel.db`, outside the database,
/// so backups never depend on the schema.
class BackupSettings {
  const BackupSettings({this.folderPath, this.lastBackupAt, this.lastError});

  /// Chosen backup folder; null = the default folder next to the database.
  final String? folderPath;

  /// When the last backup succeeded.
  final DateTime? lastBackupAt;

  /// Polish message from the last failed attempt; cleared on success.
  final String? lastError;

  Map<String, Object?> toJson() => {
    'folderPath': folderPath,
    'lastBackupAt': lastBackupAt?.toIso8601String(),
    'lastError': lastError,
  };

  factory BackupSettings.fromJson(Map<String, Object?> json) {
    final folder = json['folderPath'];
    final last = json['lastBackupAt'];
    final error = json['lastError'];
    return BackupSettings(
      folderPath: folder is String && folder.isNotEmpty ? folder : null,
      lastBackupAt: last is String ? DateTime.tryParse(last) : null,
      lastError: error is String ? error : null,
    );
  }
}

/// Makes copies of the database: automatically once a day at startup and
/// on request from Settings. Keeps the newest [keepCount] copies.
///
/// Copies hold guest data, like `hotel.db` itself: they belong only on the
/// hotel's own disks or cloud storage, never in the project folder.
class DatabaseBackup {
  DatabaseBackup({
    this.database,
    Future<Directory> Function()? appDirectory,
    DateTime Function()? clock,
    this.keepCount = 30,
  }) : _appDirectory = appDirectory ?? getApplicationSupportDirectory,
       _clock = clock ?? DateTime.now;

  final Database? database;
  final Future<Directory> Function() _appDirectory;
  final DateTime Function() _clock;
  final int keepCount;

  static const _settingsFileName = 'backup_settings.json';
  static const _defaultFolderName = 'kopie_zapasowe';
  static final _backupName = RegExp(
    r'^hotel-kopia-\d{4}-\d{2}-\d{2}_\d{6}(-\d+)?\.db$',
  );

  Database get _db => database ?? DatabaseHelper.database;

  Future<File> _settingsFile() async =>
      File(p.join((await _appDirectory()).path, _settingsFileName));

  Future<BackupSettings> loadSettings() async {
    try {
      final file = await _settingsFile();
      if (!await file.exists()) {
        return const BackupSettings();
      }
      final json = jsonDecode(await file.readAsString());
      if (json is Map<String, Object?>) {
        return BackupSettings.fromJson(json);
      }
    } on FormatException {
      // Damaged file: start again with defaults.
    } on FileSystemException {
      // Unreadable file: start again with defaults.
    }
    return const BackupSettings();
  }

  Future<void> saveSettings(BackupSettings settings) async {
    final file = await _settingsFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(settings.toJson()));
  }

  /// The folder backups currently go to.
  Future<Directory> folderFor(BackupSettings settings) async {
    final chosen = settings.folderPath;
    if (chosen != null) {
      return Directory(chosen);
    }
    return Directory(p.join((await _appDirectory()).path, _defaultFolderName));
  }

  /// True when no backup has been made today.
  bool isDue(BackupSettings settings) {
    final last = settings.lastBackupAt;
    if (last == null) {
      return true;
    }
    final now = _clock();
    return last.year != now.year ||
        last.month != now.month ||
        last.day != now.day;
  }

  /// Makes a backup if none was made today. Never throws: a failed
  /// automatic backup must not stop the hotel from working; the reason is
  /// saved and shown in Settings instead. Returns the new file, if any.
  Future<File?> runIfDue() async {
    final settings = await loadSettings();
    if (!isDue(settings)) {
      return null;
    }
    try {
      return await backupNow();
    } on BackupException {
      return null;
    }
  }

  /// Makes a backup right away and removes the oldest ones over
  /// [keepCount]. Throws [BackupException] with a Polish message.
  Future<File> backupNow() => _backup(removeOld: true);

  /// Replaces all data in the database with the data from [backupFile].
  ///
  /// Checks the file first, then saves a copy of the current data (so the
  /// restore can be undone) and returns that copy. An older backup is
  /// upgraded to the current schema. Throws [BackupException] with a
  /// Polish message; in that case the current data is left unchanged.
  Future<File> restoreFrom(File backupFile) async {
    final Database source;
    try {
      source = sqlite3.open(backupFile.path, mode: OpenMode.readOnly);
    } on SqliteException catch (error) {
      throw BackupException(
        'Nie udało się otworzyć pliku ${backupFile.path}. '
        'Sprawdź, czy dysk lub pendrive jest podłączony.',
        error,
      );
    }
    try {
      _checkRestorable(source);
      // Kept, not pruned: the file being restored may be the oldest copy.
      final File safetyCopy;
      try {
        safetyCopy = await _backup(removeOld: false);
      } on BackupException catch (error) {
        throw BackupException(
          'Nie przywrócono kopii, bo nie udało się najpierw zabezpieczyć '
          'obecnych danych. ${error.message}',
          error.cause,
        );
      }
      try {
        // Copies the whole file in one step: either everything is replaced
        // or nothing is.
        await source.backup(_db, nPage: -1).drain<void>();
        DatabaseMigrations.runMigrations(_db);
        DatabaseHelper.rebuildSearchIndexes(_db);
      } catch (error) {
        throw BackupException(
          'Nie udało się przywrócić kopii. Obecne dane zapisano wcześniej '
          'w pliku ${safetyCopy.path}.',
          error,
        );
      }
      return safetyCopy;
    } finally {
      source.close();
    }
  }

  /// Throws [BackupException] unless [source] is an undamaged HotelFlow
  /// database this version of the program can open.
  void _checkRestorable(Database source) {
    const notHotelFlow =
        'Ten plik nie jest kopią bazy HotelFlow albo jest uszkodzony. '
        'Wybierz inną kopię.';
    try {
      final integrity = source.select('PRAGMA integrity_check');
      if (integrity.isEmpty || integrity.first.values.first != 'ok') {
        throw const BackupException(notHotelFlow);
      }
      final version =
          source.select('PRAGMA user_version').first['user_version'] as int;
      if (version > DatabaseMigrations.currentDatabaseVersion) {
        throw const BackupException(
          'Ta kopia pochodzi z nowszej wersji programu HotelFlow. '
          'Zaktualizuj program, zanim ją przywrócisz.',
        );
      }
      if (version < 1) {
        throw const BackupException(notHotelFlow);
      }
      DatabaseValidator.validate(source, version: version);
    } on BackupException {
      rethrow;
    } catch (error) {
      throw BackupException(notHotelFlow, error);
    }
  }

  /// The date and time a backup was made, read from its file name
  /// (`hotel-kopia-2026-12-10_081530.db`); null for other names.
  static DateTime? backupTime(File file) {
    final match = RegExp(
      r'^hotel-kopia-(\d{4})-(\d{2})-(\d{2})_(\d{2})(\d{2})(\d{2})',
    ).firstMatch(p.basename(file.path));
    if (match == null) {
      return null;
    }
    final parts = [for (var i = 1; i <= 6; i++) int.parse(match.group(i)!)];
    return DateTime(parts[0], parts[1], parts[2], parts[3], parts[4], parts[5]);
  }

  Future<File> _backup({required bool removeOld}) async {
    final settings = await loadSettings();
    final folder = await folderFor(settings);
    try {
      if (settings.folderPath != null && !await folder.exists()) {
        throw BackupException(
          'Nie znaleziono folderu na kopie: ${folder.path}. '
          'Sprawdź, czy dysk lub pendrive jest podłączony, '
          'albo wybierz inny folder.',
        );
      }
      await folder.create(recursive: true);
      final file = _newBackupFile(folder);
      // VACUUM INTO writes a consistent copy even while the app is using
      // the database.
      _db.execute('VACUUM INTO ?', [file.path]);
      if (removeOld) {
        await _removeOldBackups(folder);
      }
      await saveSettings(
        BackupSettings(folderPath: settings.folderPath, lastBackupAt: _clock()),
      );
      return file;
    } catch (error) {
      final message = error is BackupException
          ? error.message
          : 'Nie udało się zrobić kopii zapasowej w folderze ${folder.path}.';
      await _saveError(settings, message);
      throw BackupException(message, error);
    }
  }

  /// Backups in [folder], newest first.
  Future<List<File>> listBackups(Directory folder) async {
    if (!await folder.exists()) {
      return [];
    }
    final files = <File>[];
    await for (final entity in folder.list()) {
      if (entity is File && _backupName.hasMatch(p.basename(entity.path))) {
        files.add(entity);
      }
    }
    files.sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
    return files;
  }

  File _newBackupFile(Directory folder) {
    final now = _clock();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${now.year}-${two(now.month)}-${two(now.day)}_'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}';
    var file = File(p.join(folder.path, 'hotel-kopia-$stamp.db'));
    // VACUUM INTO refuses to overwrite: add a number if needed.
    for (var i = 2; file.existsSync(); i++) {
      file = File(p.join(folder.path, 'hotel-kopia-$stamp-$i.db'));
    }
    return file;
  }

  Future<void> _removeOldBackups(Directory folder) async {
    final backups = await listBackups(folder);
    for (final old in backups.skip(keepCount)) {
      try {
        await old.delete();
      } on FileSystemException {
        // Locked by another program (e.g. cloud sync); try next time.
      }
    }
  }

  Future<void> _saveError(BackupSettings settings, String message) async {
    try {
      await saveSettings(
        BackupSettings(
          folderPath: settings.folderPath,
          lastBackupAt: settings.lastBackupAt,
          lastError: message,
        ),
      );
    } on FileSystemException {
      // Nothing more we can do; the caller still gets the error.
    }
  }
}

/// A backup failed; [message] is ready to show to the user (in Polish).
class BackupException implements Exception {
  const BackupException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'BackupException: $message ($cause)';
}
