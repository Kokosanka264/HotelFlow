import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/email/email_message.dart';
import 'package:hotel_app/email/email_sender.dart';
import 'package:hotel_app/email/smtp_email_sender.dart';
import 'package:hotel_app/email/smtp_settings.dart';
import 'package:hotel_app/email/smtp_settings_store.dart';
import 'package:hotel_app/Panels/Settings/email_settings_panel.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';

const _message = EmailMessage(
  fromName: 'Pięć Dębów',
  fromAddress: 'biuro@piecdebow.pl',
  to: 'gosc@example.com',
  subject: 'Potwierdzenie rezerwacji',
  body: 'Dzień dobry',
);

final _configured = SmtpSettings.defaults.copyWith(
  enabled: true,
  password: 'tajne',
);

class _RecordingTransport {
  final messages = <mailer.Message>[];
  final servers = <SmtpServer>[];
  Object? error;

  Future<void> call(mailer.Message message, SmtpServer server) async {
    messages.add(message);
    servers.add(server);
    if (error != null) {
      throw error!;
    }
  }
}

class _FakePreviewSender implements EmailSender {
  int calls = 0;

  @override
  Future<EmailDelivery> send(EmailMessage message) async {
    calls++;
    return const EmailDelivery(preview: true);
  }
}

void main() {
  group('SmtpEmailSender', () {
    test(
      'sends from the mailbox login with a hidden copy to the hotel',
      () async {
        final transport = _RecordingTransport();
        final delivery = await SmtpEmailSender(
          _configured,
          transport: transport.call,
        ).send(_message);

        expect(delivery.preview, isFalse);
        final sent = transport.messages.single;
        expect((sent.from as mailer.Address).mailAddress, 'biuro@piecdebow.pl');
        expect(sent.recipients, ['gosc@example.com']);
        expect(sent.bccRecipients, ['biuro@piecdebow.pl']);
        expect(sent.subject, 'Potwierdzenie rezerwacji');
        expect(sent.text, 'Dzień dobry');

        final server = transport.servers.single;
        expect(server.host, 'h10.i-host.pl');
        expect(server.port, 465);
        expect(server.ssl, isTrue);
        expect(server.allowInsecure, isFalse);
        expect(server.username, 'biuro@piecdebow.pl');
      },
    );

    test('STARTTLS does not use implicit SSL', () {
      final sender = SmtpEmailSender(
        _configured.copyWith(security: SmtpSecurity.startTls, port: 587),
      );
      expect(sender.server.ssl, isFalse);
      expect(sender.server.port, 587);
    });

    test('no hidden copy when turned off', () {
      final sent = SmtpEmailSender(_configured.copyWith(sendCopyToHotel: false))
          .buildMessage(_message);
      expect(sent.bccRecipients, isEmpty);
    });

    test('wraps failures in a Polish message', () async {
      final transport = _RecordingTransport()
        ..error = mailer.SmtpClientAuthenticationException('bad');
      await expectLater(
        SmtpEmailSender(_configured, transport: transport.call).send(_message),
        throwsA(
          isA<EmailSendException>().having(
            (e) => e.message,
            'message',
            contains('hasła'),
          ),
        ),
      );
      expect(
        SmtpEmailSender.polishMessageFor(const SocketException('x')),
        contains('połączyć'),
      );
    });
  });

  group('ConfiguredEmailSender', () {
    test('uses test mode when sending is turned off', () async {
      final preview = _FakePreviewSender();
      final transport = _RecordingTransport();
      final delivery = await ConfiguredEmailSender(
        store: InMemorySmtpSettingsStore(_configured.copyWith(enabled: false)),
        previewSender: preview,
        transport: transport.call,
      ).send(_message);

      expect(delivery.preview, isTrue);
      expect(preview.calls, 1);
      expect(transport.messages, isEmpty);
    });

    test('uses test mode when the password is missing', () async {
      final preview = _FakePreviewSender();
      await ConfiguredEmailSender(
        store: InMemorySmtpSettingsStore(_configured.copyWith(password: '')),
        previewSender: preview,
      ).send(_message);
      expect(preview.calls, 1);
    });

    test('sends through SMTP when turned on and complete', () async {
      final preview = _FakePreviewSender();
      final transport = _RecordingTransport();
      final delivery = await ConfiguredEmailSender(
        store: InMemorySmtpSettingsStore(_configured),
        previewSender: preview,
        transport: transport.call,
      ).send(_message);

      expect(delivery.preview, isFalse);
      expect(preview.calls, 0);
      expect(transport.messages, hasLength(1));
    });
  });

  test('settings survive a JSON round trip without the password', () {
    final json = _configured.toJson();
    expect(json.containsKey('password'), isFalse);
    final restored = SmtpSettings.fromJson(json, 'tajne');
    expect(restored.enabled, isTrue);
    expect(restored.host, 'h10.i-host.pl');
    expect(restored.security, SmtpSecurity.ssl);
    expect(restored.password, 'tajne');
  });

  group('EmailSettingsPanel', () {
    Future<void> pumpPanel(
      WidgetTester tester,
      SmtpSettingsStore store, {
      SmtpTransport? transport,
    }) async {
      tester.view.physicalSize = const Size(1400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: EmailSettingsPanel(store: store, transport: transport),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the hosting defaults', (tester) async {
      await pumpPanel(tester, InMemorySmtpSettingsStore());
      expect(find.text('h10.i-host.pl'), findsOneWidget);
      expect(find.text('465'), findsOneWidget);
      expect(find.text('biuro@piecdebow.pl'), findsOneWidget);
    });

    testWidgets('will not turn sending on without a password', (tester) async {
      final store = InMemorySmtpSettingsStore();
      await pumpPanel(tester, store);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text('Zapisz ustawienia'));
      await tester.pumpAndSettle();

      expect(find.text('Wpisz hasło do skrzynki pocztowej.'), findsOneWidget);
      expect(store.settings.enabled, isFalse);
    });

    testWidgets('saves settings with the password', (tester) async {
      final store = InMemorySmtpSettingsStore();
      await pumpPanel(tester, store);

      await tester.tap(find.byType(Switch));
      await tester.enterText(
        find.widgetWithText(TextField, 'Hasło do skrzynki'),
        'tajne',
      );
      await tester.tap(find.text('Zapisz ustawienia'));
      await tester.pumpAndSettle();

      expect(store.settings.enabled, isTrue);
      expect(store.settings.password, 'tajne');
      expect(find.textContaining('Zapisano.'), findsOneWidget);
    });

    testWidgets('sends a test e-mail to the mailbox itself', (tester) async {
      final transport = _RecordingTransport();
      await pumpPanel(
        tester,
        InMemorySmtpSettingsStore(_configured),
        transport: transport.call,
      );

      await tester.tap(find.text('Wyślij wiadomość testową'));
      await tester.pumpAndSettle();

      expect(transport.messages.single.recipients, ['biuro@piecdebow.pl']);
      expect(
        find.textContaining('Wiadomość testowa została wysłana'),
        findsOneWidget,
      );
    });

    testWidgets('switching to STARTTLS changes the port', (tester) async {
      await pumpPanel(tester, InMemorySmtpSettingsStore());
      await tester.tap(find.text('STARTTLS (port 587)'));
      await tester.pump();
      expect(find.text('587'), findsOneWidget);
    });
  });
}
