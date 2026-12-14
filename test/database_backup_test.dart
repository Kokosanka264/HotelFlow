import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/database/database_backup.dart';
import 'package:hotel_app/Panels/Settings/backup_settings_panel.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory temp;
  late Directory appDir;
  late Database db;
  late DateTime now;

  DatabaseBackup makeBackup({int keepCount = 30}) => DatabaseBackup(
    database: db,
    appDirectory: () async => appDir,
    clock: () => now,
    keepCount: keepCount,
  );

  setUp(() {
    temp = Directory.systemTemp.createTempSync('hotelflow_backup_test');
    appDir = Directory(p.join(temp.path, 'app'))..createSync();
    db = sqlite3.openInMemory()
      ..execute('CREATE TABLE guests (id INTEGER PRIMARY KEY, name TEXT)')
      ..execute("INSERT INTO guests (name) VALUES ('Anna')");
    now = DateTime(2026, 12, 10, 8, 15, 30);
  });

  tearDown(() {
    db.close();
    temp.deleteSync(recursive: true);
  });

  test('backup is a full, readable copy of the database', () async {
    final file = await makeBackup().backupNow();

    expect(p.basename(file.path), 'hotel-kopia-2026-12-10_081530.db');
    expect(p.dirname(file.path), p.join(appDir.path, 'kopie_zapasowe'));
    final copy = sqlite3.open(file.path);
    addTearDown(copy.close);
    expect(copy.select('SELECT name FROM guests').single['name'], 'Anna');
  });

  test('runs once a day', () async {
    final backup = makeBackup();
    expect(await backup.runIfDue(), isNotNull);

    now = now.add(const Duration(hours: 5));
    expect(await backup.runIfDue(), isNull);

    now = DateTime(2026, 12, 11, 7);
    expect(await backup.runIfDue(), isNotNull);
  });

  test('two backups in the same second get different names', () async {
    final backup = makeBackup();
    final first = await backup.backupNow();
    final second = await backup.backupNow();
    expect(first.path, isNot(second.path));
  });

  test('keeps only the newest copies', () async {
    final backup = makeBackup(keepCount: 3);
    for (var day = 1; day <= 5; day++) {
      now = DateTime(2026, 12, day, 9);
      await backup.backupNow();
    }
    final folder = await backup.folderFor(await backup.loadSettings());
    final names = (await backup.listBackups(folder))
        .map((f) => p.basename(f.path));
    expect(names, [
      'hotel-kopia-2026-12-05_090000.db',
      'hotel-kopia-2026-12-04_090000.db',
      'hotel-kopia-2026-12-03_090000.db',
    ]);
  });

  test('does not delete other files in the folder', () async {
    final chosen = Directory(p.join(temp.path, 'chmura'))..createSync();
    final other = File(p.join(chosen.path, 'faktury.xlsx'))
      ..writeAsStringSync('x');
    final backup = makeBackup(keepCount: 1);
    await backup.saveSettings(BackupSettings(folderPath: chosen.path));

    await backup.backupNow();
    now = now.add(const Duration(days: 1));
    await backup.backupNow();

    expect(other.existsSync(), isTrue);
    expect(await backup.listBackups(chosen), hasLength(1));
  });

  test('missing chosen folder: error is saved, app keeps working', () async {
    final backup = makeBackup();
    final missing = p.join(temp.path, 'pendrive');
    await backup.saveSettings(BackupSettings(folderPath: missing));

    expect(await backup.runIfDue(), isNull);
    final settings = await backup.loadSettings();
    expect(settings.lastError, contains('Nie znaleziono folderu'));
    expect(settings.lastBackupAt, isNull);
    expect(Directory(missing).existsSync(), isFalse);

    Directory(missing).createSync();
    await backup.backupNow();
    expect((await backup.loadSettings()).lastError, isNull);
  });

  group('BackupSettingsPanel', () {
    /// The panel does real file work, which only advances outside the fake
    /// test clock: let it run in short real-time steps until [finder] shows.
    Future<void> waitFor(WidgetTester tester, Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(finder, findsWidgets);
    }

    Future<void> pumpPanel(
      WidgetTester tester,
      DatabaseBackup backup, {
      Future<String?> Function()? pickFolder,
    }) async {
      tester.view.physicalSize = const Size(1400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(
        () => tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: BackupSettingsPanel(backup: backup, pickFolder: pickFolder),
            ),
          ),
        ),
      );
      await waitFor(tester, find.text('Zrób kopię teraz'));
    }

    Future<void> tapAndWait(
      WidgetTester tester,
      String label,
      Finder result,
    ) async {
      await tester.tap(find.text(label));
      await waitFor(tester, result);
    }

    testWidgets('warns about the default folder and backs up on request', (
      tester,
    ) async {
      await pumpPanel(tester, makeBackup());
      expect(find.text('Jeszcze nie zrobiono żadnej kopii.'), findsOneWidget);
      expect(find.textContaining('na tym samym dysku'), findsOneWidget);

      await tapAndWait(
        tester,
        'Zrób kopię teraz',
        find.textContaining('Kopia zapasowa gotowa'),
      );

      expect(find.textContaining('Kopia zapasowa gotowa'), findsOneWidget);
      expect(
        find.text('Ostatnia kopia: 10 grudnia 2026, godz. 08:15'),
        findsOneWidget,
      );
      expect(find.text('Przechowywanych kopii w folderze: 1'), findsOneWidget);
    });

    testWidgets('choosing a folder saves it', (tester) async {
      final chosen = Directory(p.join(temp.path, 'chmura'))..createSync();
      final backup = makeBackup();
      await pumpPanel(tester, backup, pickFolder: () async => chosen.path);

      await tapAndWait(
        tester,
        'Wybierz folder…',
        find.textContaining('Zapisano folder'),
      );

      final saved = await tester.runAsync(backup.loadSettings);
      expect(saved!.folderPath, chosen.path);
      expect(find.textContaining('na tym samym dysku'), findsNothing);
    });
  });
}
