import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'email_message.dart';
import 'email_sender.dart';

/// Test-mode sender: sends nothing. Each message is saved as an `.eml` file
/// in the `outbox` folder next to the database, so it can be opened in
/// Outlook or another mail program to see exactly what the guest would get.
///
/// The files contain guest data, like the database itself; they stay on
/// this computer and must not be committed or shared.
class PreviewEmailSender implements EmailSender {
  PreviewEmailSender({Future<Directory> Function()? outboxDirectory})
    : _outboxDirectory = outboxDirectory ?? _defaultOutbox;

  final Future<Directory> Function() _outboxDirectory;

  static Future<Directory> _defaultOutbox() async {
    final support = await getApplicationSupportDirectory();
    return Directory(p.join(support.path, 'outbox'));
  }

  @override
  Future<EmailDelivery> send(EmailMessage message) async {
    final directory = await _outboxDirectory();
    await directory.create(recursive: true);

    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(RegExp(r'[^0-9]'), '')
        .substring(0, 14);
    final file = File(p.join(directory.path, 'email-$stamp.eml'));
    await file.writeAsString(toEml(message), encoding: utf8);
    return EmailDelivery(preview: true, savedPath: file.path);
  }

  /// The message in the standard e-mail file format (RFC 5322). `X-Unsent`
  /// makes Outlook open it as a draft.
  static String toEml(EmailMessage message) {
    final body = message.body.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n');
    return [
      'From: ${_encodeHeader(message.fromName)} <${message.fromAddress}>',
      'To: ${message.to}',
      'Subject: ${_encodeHeader(message.subject)}',
      'MIME-Version: 1.0',
      'Content-Type: text/plain; charset=UTF-8',
      'Content-Transfer-Encoding: 8bit',
      'X-Unsent: 1',
      '',
      body,
    ].join('\r\n');
  }

  /// Polish letters in headers must be encoded: `=?UTF-8?B?...?=`.
  static String _encodeHeader(String value) {
    final isAscii = value.codeUnits.every((unit) => unit < 128);
    return isAscii ? value : '=?UTF-8?B?${base64Encode(utf8.encode(value))}?=';
  }
}
