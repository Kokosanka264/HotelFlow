import 'dart:async';
import 'dart:io';

import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';

import 'email_message.dart';
import 'email_sender.dart';
import 'preview_email_sender.dart';
import 'smtp_settings.dart';
import 'smtp_settings_store.dart';

/// Sends the actual mail transfer; swapped out in tests.
typedef SmtpTransport = Future<void> Function(
  mailer.Message message,
  SmtpServer server,
);

Future<void> _defaultTransport(mailer.Message message, SmtpServer server) =>
    mailer.send(message, server, timeout: const Duration(seconds: 30));

/// Sends e-mails through the hotel mailbox over SMTP.
class SmtpEmailSender implements EmailSender {
  SmtpEmailSender(this.settings, {SmtpTransport? transport})
    : _transport = transport ?? _defaultTransport;

  final SmtpSettings settings;
  final SmtpTransport _transport;

  SmtpServer get server => SmtpServer(
    settings.host.trim(),
    port: settings.port,
    ssl: settings.security == SmtpSecurity.ssl,
    // With STARTTLS, refuse to log in if the server does not encrypt.
    allowInsecure: false,
    username: settings.username.trim(),
    password: settings.password,
  );

  /// The message as it goes out. The sender address is the mailbox login:
  /// the server refuses to send "from" any other address.
  mailer.Message buildMessage(EmailMessage message) {
    final mailbox = settings.username.trim();
    return mailer.Message()
      ..from = mailer.Address(mailbox, message.fromName)
      ..recipients = [message.to.trim()]
      ..bccRecipients = [
        if (settings.sendCopyToHotel && mailbox != message.to.trim()) mailbox,
      ]
      ..subject = message.subject
      ..text = message.body;
  }

  @override
  Future<EmailDelivery> send(EmailMessage message) async {
    try {
      await _transport(buildMessage(message), server);
    } catch (error) {
      throw EmailSendException(polishMessageFor(error), error);
    }
    return const EmailDelivery(preview: false);
  }

  /// A plain-language Polish explanation of why sending failed.
  static String polishMessageFor(Object error) {
    if (error is mailer.SmtpClientAuthenticationException) {
      return 'Serwer poczty nie przyjął loginu lub hasła. '
          'Sprawdź adres skrzynki i hasło.';
    }
    if (error is mailer.SmtpUnsecureException) {
      return 'Serwer poczty nie zgodził się na bezpieczne połączenie. '
          'Spróbuj portu 465 z szyfrowaniem SSL/TLS.';
    }
    if (error is mailer.SmtpMessageValidationException) {
      return 'Adres e-mail odbiorcy jest nieprawidłowy.';
    }
    if (error is SocketException || error is TimeoutException) {
      return 'Nie udało się połączyć z serwerem poczty. '
          'Sprawdź internet, adres serwera i port.';
    }
    if (error is HandshakeException || error is TlsException) {
      return 'Nie udało się nawiązać szyfrowanego połączenia. '
          'Sprawdź port i rodzaj szyfrowania.';
    }
    if (error is mailer.MailerException) {
      return 'Serwer poczty odrzucił wiadomość: ${error.message}';
    }
    return 'Nie udało się wysłać e-maila.';
  }
}

/// Sending failed; [message] is ready to show to the user (in Polish).
class EmailSendException implements Exception {
  const EmailSendException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'EmailSendException: $message ($cause)';
}

/// Picks the sender each time a message goes out, based on the saved
/// settings: the real mailbox when sending is turned on and complete,
/// otherwise test mode ([PreviewEmailSender]).
class ConfiguredEmailSender implements EmailSender {
  ConfiguredEmailSender({
    SmtpSettingsStore? store,
    EmailSender? previewSender,
    this.transport,
  }) : _store = store ?? SecureSmtpSettingsStore(),
       _previewSender = previewSender ?? PreviewEmailSender();

  final SmtpSettingsStore _store;
  final EmailSender _previewSender;
  final SmtpTransport? transport;

  @override
  Future<EmailDelivery> send(EmailMessage message) async {
    final settings = await _store.load();
    if (!settings.enabled || !settings.isComplete) {
      return _previewSender.send(message);
    }
    return SmtpEmailSender(settings, transport: transport).send(message);
  }
}
