import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:hotel_app/database/database_backup.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Settings for the automatic daily database backup.
class BackupSettingsPanel extends StatefulWidget {
  const BackupSettingsPanel({
    super.key,
    this.backup,
    this.pickFolder,
    this.pickBackupFile,
    this.onRestored,
  });

  final DatabaseBackup? backup;

  /// Asks the user for a folder; replaced in tests.
  final Future<String?> Function()? pickFolder;

  /// Asks the user for a backup file anywhere on disk; replaced in tests.
  final Future<String?> Function()? pickBackupFile;

  /// Called after data was restored from a backup, so the screens behind
  /// Settings load the restored data.
  final VoidCallback? onRestored;

  @override
  State<BackupSettingsPanel> createState() => _BackupSettingsPanelState();
}

class _BackupSettingsPanelState extends State<BackupSettingsPanel> {
  late final DatabaseBackup _backup = widget.backup ?? DatabaseBackup();
  BackupSettings _settings = const BackupSettings();
  String _folderPath = '';
  int _backupCount = 0;
  bool _loading = true;
  bool _busy = false;

  /// Result of the last action, shown under the buttons.
  ({String text, bool ok})? _message;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final settings = await _backup.loadSettings();
    final folder = await _backup.folderFor(settings);
    final backups = await _backup.listBackups(folder);
    if (!mounted) {
      return;
    }
    setState(() {
      _settings = settings;
      _folderPath = folder.path;
      _backupCount = backups.length;
      _loading = false;
    });
  }

  Future<void> _backupNow() async {
    setState(() => _busy = true);
    try {
      final file = await _backup.backupNow();
      _message = (text: 'Kopia zapasowa gotowa: ${file.path}', ok: true);
    } on BackupException catch (error) {
      debugPrint('Backup failed: ${error.cause}');
      _message = (text: error.message, ok: false);
    }
    await _refresh();
    if (mounted) {
      setState(() => _busy = false);
    }
  }

  Future<void> _chooseFolder() async {
    final path = await (widget.pickFolder ?? _systemPicker)();
    if (path == null) {
      return;
    }
    await _backup.saveSettings(
      BackupSettings(folderPath: path, lastBackupAt: _settings.lastBackupAt),
    );
    _message = (
      text: 'Zapisano folder. Następne kopie trafią do: $path',
      ok: true,
    );
    await _refresh();
  }

  /// Lets the user pick a backup, asks for confirmation and restores it.
  Future<void> _restore() async {
    final backups = await _backup.listBackups(Directory(_folderPath));
    if (!mounted) {
      return;
    }
    final file = await showDialog<File>(
      context: context,
      builder: (dialogContext) => _ChooseBackupDialog(
        backups: backups,
        pickOtherFile: () async {
          final path = await (widget.pickBackupFile ?? _systemFilePicker)();
          if (path != null && dialogContext.mounted) {
            Navigator.of(dialogContext).pop(File(path));
          }
        },
      ),
    );
    if (file == null || !mounted) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.danger,
          size: 40,
        ),
        title: const Text('Przywrócić dane z kopii?'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            'Wybrana kopia: ${_backupLabel(file)}.\n\n'
            'Wszystkie obecne dane – rezerwacje, goście i ceny – zostaną '
            'zastąpione danymi z tej kopii. Zmiany zrobione po jej '
            'utworzeniu znikną.\n\n'
            'Przed przywróceniem program sam zrobi kopię obecnych danych, '
            'więc w razie pomyłki można do nich wrócić.',
            style: Theme.of(dialogContext).textTheme.bodyLarge,
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          ElevatedButton(
            style: AppButtonStyles.danger,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Przywróć dane z kopii'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      final safetyCopy = await _backup.restoreFrom(file);
      _message = (
        text:
            'Przywrócono dane z kopii: ${_backupLabel(file)}. '
            'Dane sprzed przywrócenia zapisano w pliku ${safetyCopy.path}.',
        ok: true,
      );
      widget.onRestored?.call();
    } on BackupException catch (error) {
      debugPrint('Restore failed: ${error.cause}');
      _message = (text: error.message, ok: false);
    }
    await _refresh();
    if (mounted) {
      setState(() => _busy = false);
    }
  }

  Future<String?> _systemFilePicker() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Kopia bazy HotelFlow', extensions: ['db']),
      ],
      confirmButtonText: 'Wybierz tę kopię',
    );
    return file?.path;
  }

  Future<String?> _systemPicker() => getDirectoryPath(
    confirmButtonText: 'Wybierz ten folder',
    canCreateDirectories: true,
  );

  Future<void> _useDefaultFolder() async {
    await _backup.saveSettings(
      BackupSettings(lastBackupAt: _settings.lastBackupAt),
    );
    _message = (text: 'Kopie będą zapisywane w folderze domyślnym.', ok: true);
    await _refresh();
  }

  Future<void> _openFolder() async {
    final folder = Directory(_folderPath);
    if (!await folder.exists()) {
      setState(() {
        _message = (text: 'Ten folder jeszcze nie istnieje.', ok: false);
      });
      return;
    }
    await Process.run('explorer', [folder.path]);
  }

  String _lastBackupText() {
    final last = _settings.lastBackupAt;
    if (last == null) {
      return 'Jeszcze nie zrobiono żadnej kopii.';
    }
    final time =
        '${last.hour.toString().padLeft(2, '0')}:'
        '${last.minute.toString().padLeft(2, '0')}';
    return 'Ostatnia kopia: ${PolishDates.long(last)}, godz. $time';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final usesDefaultFolder = _settings.folderPath == null;
    return SingleChildScrollView(
      padding: AppSpacing.page,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kopia zapasowa', style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Program sam robi kopię bazy raz dziennie. '
              'Przechowuje ${_backup.keepCount} ostatnich kopii, starsze '
              'usuwa. Kopie zawierają dane gości – zapisuj je tylko na '
              'dyskach lub w chmurze hotelu.',
              style: textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Message(
              text: _lastBackupText(),
              ok: _settings.lastBackupAt != null,
              neutral: _settings.lastBackupAt == null,
            ),
            if (_settings.lastError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _Message(
                text: 'Ostatnia próba się nie udała: ${_settings.lastError}',
                ok: false,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Przechowywanych kopii w folderze: $_backupCount',
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Folder na kopie', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            SelectableText(_folderPath, style: textTheme.bodyLarge),
            if (usesDefaultFolder) ...[
              const SizedBox(height: AppSpacing.sm),
              const _Message(
                text:
                    'Kopie leżą na tym samym dysku co baza. Nie ochronią '
                    'danych, gdy dysk się zepsuje. Wybierz folder w chmurze '
                    'hotelu (np. OneDrive, Google Drive) albo na innym dysku.',
                ok: false,
                warning: true,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : _chooseFolder,
                  icon: const Icon(Icons.folder_open_outlined),
                  label: const Text('Wybierz folder…'),
                ),
                if (!usesDefaultFolder)
                  TextButton.icon(
                    onPressed: _busy ? null : _useDefaultFolder,
                    icon: const Icon(Icons.undo_rounded),
                    label: const Text('Użyj folderu domyślnego'),
                  ),
                TextButton.icon(
                  onPressed: _busy ? null : _openFolder,
                  icon: const Icon(Icons.launch_rounded),
                  label: const Text('Pokaż kopie w folderze'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: _busy ? null : _backupNow,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('Zrób kopię teraz'),
            ),
            if (_message != null) ...[
              const SizedBox(height: AppSpacing.md),
              _Message(text: _message!.text, ok: _message!.ok),
            ],
            const SizedBox(height: AppSpacing.xl),
            Text('Przywracanie danych z kopii', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Użyj tego, gdy dane zostały przypadkowo usunięte albo '
              'zepsute. Obecne dane zostaną zastąpione danymi z wybranej '
              'kopii. Przedtem program sam zapisze kopię obecnych danych.',
              style: textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _busy ? null : _restore,
              icon: const Icon(Icons.settings_backup_restore_rounded),
              label: const Text('Przywróć dane z kopii…'),
            ),
          ],
        ),
      ),
    );
  }
}

/// "10 grudnia 2026, godz. 08:15" for a backup made by the program,
/// otherwise the file name.
String _backupLabel(File file) {
  final time = DatabaseBackup.backupTime(file);
  if (time == null) {
    return file.uri.pathSegments.last;
  }
  final clock =
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
  return '${PolishDates.long(time)}, godz. $clock';
}

/// Lists the backups in the backup folder, newest first, and lets the
/// user pick one or look for a file somewhere else.
class _ChooseBackupDialog extends StatelessWidget {
  const _ChooseBackupDialog({
    required this.backups,
    required this.pickOtherFile,
  });

  final List<File> backups;
  final Future<void> Function() pickOtherFile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Wybierz kopię do przywrócenia'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                backups.isEmpty
                    ? 'W folderze na kopie nie ma żadnej kopii. Możesz '
                          'wskazać plik kopii zapisany w innym miejscu.'
                    : 'Kopie od najnowszej do najstarszej:',
                style: textTheme.bodyLarge,
              ),
              for (final file in backups) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(file),
                  icon: const Icon(Icons.history_rounded),
                  label: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(_backupLabel(file)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        TextButton.icon(
          onPressed: pickOtherFile,
          icon: const Icon(Icons.folder_open_outlined),
          label: const Text('Wybierz plik z innego miejsca…'),
        ),
      ],
    );
  }
}

/// Wrapping message box with an icon, so it never relies on colour alone.
class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.ok,
    this.warning = false,
    this.neutral = false,
  });

  final String text;
  final bool ok;
  final bool warning;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final (colors, icon) = switch ((ok, warning, neutral)) {
      (_, _, true) => (AppPastels.sky, Icons.info_outline),
      (_, true, _) => (AppPastels.peach, Icons.warning_amber_rounded),
      (true, _, _) => (AppPastels.mint, Icons.check_circle_outline),
      _ => (AppPastels.rose, Icons.error_outline),
    };
    return Container(
      width: double.infinity,
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: colors.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
