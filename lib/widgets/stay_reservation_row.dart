import 'package:flutter/material.dart';
import 'package:hotel_app/methods/display_format.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/details_dialog.dart';
import 'package:hotel_app/widgets/status_badge.dart';

/// One reservation row, used in "Szczegóły gościa" and the room details page:
///
///   [icon]  Rezerwacja #3 · Anna Kowalska                 600,00 zł  >
///           2 gru 2026 – 4 gru 2026 · 2 noce · pokoje: 7
///           (Nadchodzący pobyt)
///
/// Clicking calls [onTap]; without it the row opens "Szczegóły rezerwacji".
class StayReservationRow extends StatelessWidget {
  const StayReservationRow({
    super.key,
    required this.reservation,
    this.showGuest = false,
    this.onTap,
  });

  final Reservation reservation;

  /// Adds the guest's name next to the reservation number.
  final bool showGuest;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final r = reservation;
    final nights = DateUtils.dateOnly(r.checkOutDate)
        .difference(DateUtils.dateOnly(r.checkInDate))
        .inDays;
    final status = stayStatusOf(r.checkInDate, r.checkOutDate);
    final rooms = r.reservedRooms.map((room) => room.roomNumber).join(', ');
    final guest = DisplayFormat.name('${r.guestName} ${r.guestSurname}');

    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.mdAll,
        boxShadow: AppShadows.subtle,
      ),
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap:
              onTap ??
              () => showReservationDetailsDialog(context, reservation: r),
          hoverColor: AppColors.surfaceMuted,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg - 4,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppPastels.sky.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: AppPastels.sky.foreground,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showGuest
                            ? 'Rezerwacja #${r.id} · $guest'
                            : 'Rezerwacja #${r.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${PolishDates.short(r.checkInDate)} – '
                        '${PolishDates.short(r.checkOutDate)} · '
                        '${PolishDates.nights(nights)}'
                        '${rooms.isEmpty ? '' : ' · pokoje: $rooms'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      StatusBadge(
                        dense: true,
                        label: status.label,
                        colors: status.colors,
                        icon: status.icon,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  DisplayFormat.money(r.totalGrosze),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
