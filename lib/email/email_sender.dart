import 'email_message.dart';

/// What happened to a message handed to an [EmailSender].
class EmailDelivery {
  const EmailDelivery({required this.preview, this.savedPath});

  /// True when nothing left the computer (test mode): the message was only
  /// saved so it can be looked at.
  final bool preview;

  /// Where the preview copy was saved, if anywhere.
  final String? savedPath;
}

/// Sends e-mails. The app only talks to this interface, so the test-mode
/// sender can later be swapped for a real SMTP sender without touching
/// the screens.
abstract interface class EmailSender {
  /// Throws if the message could not be sent.
  Future<EmailDelivery> send(EmailMessage message);
}
