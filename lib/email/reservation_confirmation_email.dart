import 'package:flutter/material.dart' show DateUtils;
import 'package:hotel_app/methods/display_format.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/reservation.dart';

import 'email_message.dart';
import 'hotel_info.dart';

/// Builds the "Potwierdzenie rezerwacji" e-mail sent to the guest after
/// a reservation is saved. Money is formatted from grosze for display only.
abstract final class ReservationConfirmationEmail {
  /// Throws [ArgumentError] when the reservation has no e-mail address.
  static EmailMessage build(Reservation reservation) {
    final to = reservation.email?.trim() ?? '';
    if (to.isEmpty) {
      throw ArgumentError('Reservation has no e-mail address.');
    }

    final r = reservation;
    final nights = DateUtils.dateOnly(r.checkOutDate)
        .difference(DateUtils.dateOnly(r.checkInDate))
        .inDays;
    final guest = DisplayFormat.name('${r.guestName} ${r.guestSurname}');

    final rooms = [
      for (final room in r.reservedRooms)
        '  • Pokój ${room.roomNumber} – '
            '${_bedName(r.bedConfigurations[room.id])}'
            '${r.extraBeds[room.id] == true ? ', z dodatkowym łóżkiem' : ''}',
    ];

    final body = [
      'Dzień dobry,',
      '',
      'dziękujemy za rezerwację w ${HotelInfo.name}. '
          'Poniżej przesyłamy jej szczegóły.',
      '',
      'Numer rezerwacji: ${r.id}',
      'Gość: $guest',
      'Przyjazd: ${PolishDates.dayTitle(r.checkInDate)}',
      'Wyjazd: ${PolishDates.dayTitle(r.checkOutDate)}',
      'Liczba nocy: ${PolishDates.nights(nights)}',
      'Liczba osób: ${r.guestCount}',
      'Pokoje:',
      ...rooms,
      'Łączna kwota: ${DisplayFormat.money(r.totalGrosze)}',
      '',
      'W razie pytań lub zmian prosimy o kontakt telefoniczny pod numerem '
          '${HotelInfo.phone} lub o odpowiedź na tę wiadomość.',
      '',
      'Do zobaczenia!',
      '',
      HotelInfo.name,
      '${HotelInfo.street}, ${HotelInfo.postalCodeAndCity}',
      'tel. ${HotelInfo.phone}',
      HotelInfo.email,
      HotelInfo.website,
    ].join('\n');

    return EmailMessage(
      fromName: HotelInfo.name,
      fromAddress: HotelInfo.email,
      to: to,
      subject: 'Potwierdzenie rezerwacji nr ${r.id} – ${HotelInfo.name}',
      body: body,
    );
  }

  static String _bedName(BedConfigurations? configuration) {
    return switch (configuration) {
      BedConfigurations.single => 'pojedyncze łóżko',
      BedConfigurations.twin => 'dwa oddzielne łóżka',
      BedConfigurations.doubleBed => 'podwójne łóżko',
      BedConfigurations.fourSingle => 'cztery pojedyncze łóżka',
      BedConfigurations.doubleAndTwoSingle => 'podwójne łóżko i dwa pojedyncze',
      null => 'układ łóżek do ustalenia',
    };
  }
}
