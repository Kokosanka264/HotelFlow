import 'package:flutter/material.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// One reservation row (number, guest, e-mail) shown as a card.
/// Used by the Reservations list, reservation history and the calendar.
class ReservationListCard extends StatelessWidget {
  const ReservationListCard({
    super.key,
    required this.reservation,
    required this.onTap,
    this.trailing,
  });

  final Reservation reservation;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasEmail = reservation.email?.trim().isNotEmpty == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          leading: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: AppRadius.mdAll,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.primary,
            ),
          ),
          title: Text('Rezerwacja #${reservation.id}'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${reservation.guestName} ${reservation.guestSurname}',
                style: textTheme.bodyLarge,
              ),
              Text(
                hasEmail ? reservation.email! : 'Brak adresu e-mail',
                style: textTheme.bodySmall,
              ),
            ],
          ),
          trailing:
              trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
          onTap: onTap,
        ),
      ),
    );
  }
}
