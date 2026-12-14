import 'hotel_info.dart';

/// How the connection to the mail server is encrypted.
enum SmtpSecurity {
  /// Encrypted from the first byte (usually port 465).
  ssl,

  /// Starts plain, then switches to encryption (usually port 587).
  startTls,
}

/// Settings of the hotel mailbox used to send e-mails to guests.
///
/// Stored only on this computer, in Windows' encrypted storage
/// (see `SecureSmtpSettingsStore`), never in the database or the repository.
class SmtpSettings {
  const SmtpSettings({
    required this.enabled,
    required this.host,
    required this.port,
    required this.security,
    required this.username,
    required this.password,
    required this.sendCopyToHotel,
  });

  /// Values given by the hotel's hosting provider. The password is empty:
  /// it has to be typed in on this computer.
  static const SmtpSettings defaults = SmtpSettings(
    enabled: false,
    host: 'h10.i-host.pl',
    port: 465,
    security: SmtpSecurity.ssl,
    username: HotelInfo.email,
    password: '',
    sendCopyToHotel: true,
  );

  /// False = test mode: e-mails are only saved as a preview.
  final bool enabled;
  final String host;
  final int port;
  final SmtpSecurity security;

  /// Full mailbox address; also used as the sender address.
  final String username;
  final String password;

  /// Send a hidden copy (BCC) of every e-mail to the hotel mailbox, so the
  /// hotel keeps a record of what guests received.
  final bool sendCopyToHotel;

  /// True when there is enough to try connecting.
  bool get isComplete =>
      host.trim().isNotEmpty &&
      port > 0 &&
      port <= 65535 &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;

  SmtpSettings copyWith({
    bool? enabled,
    String? host,
    int? port,
    SmtpSecurity? security,
    String? username,
    String? password,
    bool? sendCopyToHotel,
  }) {
    return SmtpSettings(
      enabled: enabled ?? this.enabled,
      host: host ?? this.host,
      port: port ?? this.port,
      security: security ?? this.security,
      username: username ?? this.username,
      password: password ?? this.password,
      sendCopyToHotel: sendCopyToHotel ?? this.sendCopyToHotel,
    );
  }

  /// Everything except the password, which is stored under its own key.
  Map<String, Object> toJson() => {
    'enabled': enabled,
    'host': host,
    'port': port,
    'security': security.name,
    'username': username,
    'sendCopyToHotel': sendCopyToHotel,
  };

  factory SmtpSettings.fromJson(Map<String, Object?> json, String password) {
    const d = defaults;
    return SmtpSettings(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : d.enabled,
      host: json['host'] is String ? json['host'] as String : d.host,
      port: json['port'] is int ? json['port'] as int : d.port,
      security: SmtpSecurity.values.firstWhere(
        (value) => value.name == json['security'],
        orElse: () => d.security,
      ),
      username: json['username'] is String
          ? json['username'] as String
          : d.username,
      password: password,
      sendCopyToHotel: json['sendCopyToHotel'] is bool
          ? json['sendCopyToHotel'] as bool
          : d.sendCopyToHotel,
    );
  }
}
