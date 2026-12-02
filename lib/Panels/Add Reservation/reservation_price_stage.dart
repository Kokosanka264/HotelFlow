import 'package:flutter/material.dart';
import 'package:hotel_app/database/calendar_date.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/app_card.dart';

class ReservationPriceStage extends StatelessWidget {
  const ReservationPriceStage({
    super.key,
    required this.rooms,
    required this.roomRateControllers,
    required this.extraBedRateControllers,
    required this.checkIn,
    required this.checkOut,
    required this.guestName,
    required this.guestSurname,
    required this.numberOfGuests,
    required this.parseGrosze,
    required this.calculateTotalGrosze,
    required this.onPriceChanged,
  });

  final List<Room> rooms;
  final Map<int, TextEditingController> roomRateControllers;
  final Map<int, TextEditingController> extraBedRateControllers;
  final DateTime checkIn;
  final DateTime checkOut;
  final String guestName;
  final String guestSurname;
  final int numberOfGuests;
  final int? Function(String value) parseGrosze;
  final int? Function() calculateTotalGrosze;
  final VoidCallback onPriceChanged;

  String _plnText(int grosze) => (grosze / 100).toStringAsFixed(2);

  String? _validatePrice(String? value) {
    if (value == null || parseGrosze(value) == null) {
      return 'Wpisz poprawną cenę (0 lub więcej).';
    }
    return null;
  }

  int _numberOfNights() =>
      calendarDate(checkOut).difference(calendarDate(checkIn)).inDays;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final totalGrosze = calculateTotalGrosze();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          color: AppColors.surfaceMuted,
          child: DefaultTextStyle.merge(
            style: textTheme.bodyLarge,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Podsumowanie rezerwacji',
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Gość: $guestName $guestSurname'),
                Text(
                  'Pobyt: ${calendarDateText(checkIn)} – '
                  '${calendarDateText(checkOut)}',
                ),
                Text('Liczba gości: $numberOfGuests'),
                Text('Liczba nocy: ${_numberOfNights()}'),
                Text(
                  'Pokoje: ${rooms.map((room) => room.roomNumber).join(', ')}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final room in rooms) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.meeting_room_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Pokój ${room.roomNumber}',
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md - 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: roomRateControllers[room.id],
                        style: textTheme.bodyLarge,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Cena pokoju / noc',
                          prefixIcon: Icon(Icons.payments_outlined),
                          suffixText: 'PLN',
                        ),
                        validator: _validatePrice,
                        onChanged: (_) => onPriceChanged(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: extraBedRateControllers[room.id],
                        enabled: room.extraBed,
                        style: textTheme.bodyLarge,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Dodatkowe łóżko / noc',
                          prefixIcon: Icon(Icons.single_bed_outlined),
                          suffixText: 'PLN',
                        ),
                        validator: room.extraBed ? _validatePrice : null,
                        onChanged: (_) => onPriceChanged(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md - 4,
            ),
            decoration: BoxDecoration(
              color: totalGrosze == null
                  ? AppColors.dangerContainer
                  : AppColors.primaryContainer,
              borderRadius: AppRadius.mdAll,
            ),
            child: Text(
              totalGrosze == null
                  ? 'Razem: wpisz poprawne ceny'
                  : 'Razem: ${_plnText(totalGrosze)} PLN',
              style: textTheme.titleLarge?.copyWith(
                color: totalGrosze == null
                    ? AppColors.danger
                    : AppColors.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
