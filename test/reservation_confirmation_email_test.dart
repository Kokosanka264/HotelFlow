import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/email/email_message.dart';
import 'package:hotel_app/email/hotel_info.dart';
import 'package:hotel_app/email/preview_email_sender.dart';
import 'package:hotel_app/email/reservation_confirmation_email.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';

Reservation _reservation({String? email = 'anna@example.com'}) {
  final room = Room(id: 7, roomNumber: '7', capacity: 2, extraBed: true);
  final family = Room(id: 12, roomNumber: '12', capacity: 4, extraBed: false);
  return Reservation(
    id: 42,
    reservedRooms: [room, family],
    bedConfigurations: {
      room.id: BedConfigurations.doubleBed,
      family.id: BedConfigurations.fourSingle,
    },
    extraBeds: {room.id: true, family.id: false},
    guestName: 'anna',
    guestSurname: 'kowalska',
    email: email,
    guestCount: 5,
    checkInDate: DateTime(2030, 4, 10),
    checkOutDate: DateTime(2030, 4, 12),
    totalGrosze: 192000,
  );
}

void main() {
  group('ReservationConfirmationEmail', () {
    test('is addressed from the hotel to the guest', () {
      final message = ReservationConfirmationEmail.build(_reservation());

      expect(message.to, 'anna@example.com');
      expect(message.fromAddress, HotelInfo.email);
      expect(message.fromName, HotelInfo.name);
      expect(message.subject, 'Potwierdzenie rezerwacji nr 42 – Pięć Dębów');
    });

    test('lists the stay, rooms and total in Polish', () {
      final body = ReservationConfirmationEmail.build(_reservation()).body;

      expect(body, contains('Numer rezerwacji: 42'));
      expect(body, contains('Gość: Anna Kowalska'));
      expect(body, contains('Przyjazd: Środa, 10 kwietnia 2030'));
      expect(body, contains('Wyjazd: Piątek, 12 kwietnia 2030'));
      expect(body, contains('Liczba nocy: 2 noce'));
      expect(body, contains('Liczba osób: 5'));
      expect(body, contains('Pokój 7 – podwójne łóżko, z dodatkowym łóżkiem'));
      expect(body, contains('Pokój 12 – cztery pojedyncze łóżka'));
      // 192000 grosze, formatted only for display.
      expect(body, contains('Łączna kwota: 1\u00a0920,00\u00a0zł'));
      expect(body, contains(HotelInfo.phone));
    });

    test('refuses a reservation without an e-mail address', () {
      expect(
        () => ReservationConfirmationEmail.build(_reservation(email: '  ')),
        throwsArgumentError,
      );
      expect(
        () => ReservationConfirmationEmail.build(_reservation(email: null)),
        throwsArgumentError,
      );
    });
  });

  group('PreviewEmailSender', () {
    const message = EmailMessage(
      fromName: 'Pięć Dębów',
      fromAddress: 'biuro@example.com',
      to: 'gosc@example.com',
      subject: 'Potwierdzenie rezerwacji nr 1',
      body: 'Dzień dobry,\nłóżko',
    );

    test('encodes Polish headers and keeps the body in UTF-8', () {
      final eml = PreviewEmailSender.toEml(message);

      expect(
        eml,
        contains(
          'From: =?UTF-8?B?${base64Encode(utf8.encode('Pięć Dębów'))}?= '
          '<biuro@example.com>',
        ),
      );
      expect(eml, contains('To: gosc@example.com\r\n'));
      expect(eml, contains('Subject: Potwierdzenie rezerwacji nr 1\r\n'));
      expect(eml, contains('Content-Type: text/plain; charset=UTF-8'));
      expect(eml, endsWith('\r\n\r\nDzień dobry,\r\nłóżko'));
    });

    test('saves the message to the outbox and sends nothing', () async {
      final temp = await Directory.systemTemp.createTemp('hotelflow_outbox');
      addTearDown(() => temp.delete(recursive: true));
      final outbox = Directory('${temp.path}${Platform.pathSeparator}outbox');
      final sender = PreviewEmailSender(outboxDirectory: () async => outbox);

      final delivery = await sender.send(message);

      expect(delivery.preview, isTrue);
      final saved = File(delivery.savedPath!);
      expect(saved.parent.path, outbox.path);
      expect(saved.path, endsWith('.eml'));
      expect(
        await saved.readAsString(encoding: utf8),
        PreviewEmailSender.toEml(message),
      );
    });
  });
}
