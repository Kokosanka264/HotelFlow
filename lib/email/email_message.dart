/// One plain-text e-mail, ready to hand to an [EmailSender].
class EmailMessage {
  const EmailMessage({
    required this.fromName,
    required this.fromAddress,
    required this.to,
    required this.subject,
    required this.body,
  });

  final String fromName;
  final String fromAddress;
  final String to;
  final String subject;

  /// Plain text; lines separated by `\n`.
  final String body;
}
