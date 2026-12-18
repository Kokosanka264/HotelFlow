import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'smtp_settings.dart';

/// Loads and saves [SmtpSettings]. Screens talk to this interface so tests
/// can use [InMemorySmtpSettingsStore].
abstract interface class SmtpSettingsStore {
  /// The saved settings, or [SmtpSettings.defaults] if nothing was saved.
  Future<SmtpSettings> load();

  Future<void> save(SmtpSettings settings);
}

/// Keeps the settings in Windows' encrypted storage for the current user.
/// The mailbox password must never end up in `hotel.db` or in the code.
class SecureSmtpSettingsStore implements SmtpSettingsStore {
  SecureSmtpSettingsStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _settingsKey = 'hotelflow.smtp.settings';
  static const _passwordKey = 'hotelflow.smtp.password';

  final FlutterSecureStorage _storage;

  @override
  Future<SmtpSettings> load() async {
    final raw = await _storage.read(key: _settingsKey);
    final password = await _storage.read(key: _passwordKey) ?? '';
    if (raw == null) {
      return SmtpSettings.defaults.copyWith(password: password);
    }
    try {
      final json = jsonDecode(raw);
      if (json is Map<String, Object?>) {
        return SmtpSettings.fromJson(json, password);
      }
    } on FormatException {
      // Damaged entry: fall back to defaults below.
    }
    return SmtpSettings.defaults.copyWith(password: password);
  }

  @override
  Future<void> save(SmtpSettings settings) async {
    await _storage.write(
      key: _settingsKey,
      value: jsonEncode(settings.toJson()),
    );
    await _storage.write(key: _passwordKey, value: settings.password);
  }
}

/// Keeps the settings in memory only; for tests.
class InMemorySmtpSettingsStore implements SmtpSettingsStore {
  InMemorySmtpSettingsStore([this.settings = SmtpSettings.defaults]);

  SmtpSettings settings;

  @override
  Future<SmtpSettings> load() async => settings;

  @override
  Future<void> save(SmtpSettings settings) async => this.settings = settings;
}
