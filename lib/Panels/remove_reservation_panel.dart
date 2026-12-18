import 'package:flutter/material.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

class RemoveReservationPanel extends StatelessWidget {
  RemoveReservationPanel({
    super.key,
    required this.reservation,
    ReservationRepository? reservationRepository,
  }) : _reservationRepository =
           reservationRepository ?? ReservationRepository();

  final Reservation reservation;
  final ReservationRepository _reservationRepository;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.warning_amber_rounded,
        color: AppColors.danger,
        size: 40,
      ),
      title: const Text('Potwierdzenie usunięcia rezerwacji'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Text(
          'Czy na pewno chcesz usunąć tę rezerwację?\n'
          'Tej operacji nie można cofnąć.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Anuluj'),
        ),
        ElevatedButton(
          onPressed: () {
            try {
              final removed = _reservationRepository.removeReservationFromDb(
                reservation,
              );
              if (!removed) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ta rezerwacja już nie istnieje'),
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            } on SqliteException catch (error) {
              debugPrint('Could not remove reservation: $error');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Nie można usunąć rezerwacji. Spróbuj ponownie.',
                  ),
                ),
              );
            }
          },
          style: AppButtonStyles.danger,
          child: const Text('Usuń rezerwację'),
        ),
      ],
    );
  }
}
