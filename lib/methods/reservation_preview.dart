import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/remove_reservation_panel.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/display_format.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/details_dialog.dart';
import 'package:hotel_app/widgets/status_badge.dart';

/// Opens the "Szczegóły rezerwacji" popup.
///
/// Pass [repositoryForDelete] to show the "Usuń rezerwację" button; the
/// returned future then completes with `true` when the reservation was
/// deleted.
Future<bool?> showReservationDetailsDialog(
  BuildContext context, {
  required Reservation reservation,
  ReservationRepository? repositoryForDelete,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => ReservationDetailsDialog(
      reservation: reservation,
      repositoryForDelete: repositoryForDelete,
    ),
  );
}

class ReservationDetailsDialog extends StatefulWidget {
  const ReservationDetailsDialog({
    super.key,
    required this.reservation,
    this.repositoryForDelete,
  });

  final Reservation reservation;
  final ReservationRepository? repositoryForDelete;

  @override
  State<ReservationDetailsDialog> createState() =>
      _ReservationDetailsDialogState();
}

class _ReservationDetailsDialogState extends State<ReservationDetailsDialog> {
  Reservation get r => widget.reservation;

  Future<void> _delete() async {
    final removed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RemoveReservationPanel(
        reservation: r,
        reservationRepository: widget.repositoryForDelete,
      ),
    );
    if (removed == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailsDialog(
      icon: Icons.receipt_long_rounded,
      title: 'Szczegóły rezerwacji #${r.id}',
      subtitle:
          '${DisplayFormat.name('${r.guestName} ${r.guestSurname}')} · '
          '${PolishDates.short(r.checkInDate)} – '
          '${PolishDates.short(r.checkOutDate)}',
      onClose: () => Navigator.of(context).pop(false),
      leadingAction: widget.repositoryForDelete == null
          ? null
          : TextButton.icon(
              style: AppButtonStyles.dangerText,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Usuń rezerwację'),
            ),
      tabs: [
        DetailsTab(
          icon: Icons.badge_outlined,
          label: 'Dane',
          fillPanel: true,
          child: _GuestAndStayDetails(r),
        ),
        DetailsTab(
          icon: Icons.bed_outlined,
          label: 'Zarezerwowane pokoje',
          badge: '${r.reservedRooms.length}',
          child: _RoomsDetails(r),
        ),
      ],
    );
  }
}

// ── "Dane" tab ─────────────────────────────────────────────────────────────

/// Two calm white cards side by side (Gość | Pobyt), each with four rows of
/// the same height so the rows line up across both cards, and a summary bar
/// with the total underneath. Fills the panel; no scrolling on normal screens.
class _GuestAndStayDetails extends StatelessWidget {
  const _GuestAndStayDetails(this.r);

  final Reservation r;

  static bool _isBlank(String? value) => value == null || value.trim().isEmpty;

  @override
  Widget build(BuildContext context) {
    final nights = DateUtils.dateOnly(r.checkOutDate)
        .difference(DateUtils.dateOnly(r.checkInDate))
        .inDays;
    final status = stayStatusOf(r.checkInDate, r.checkOutDate);

    return DetailsFill(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: DetailsSectionCard(
                    icon: Icons.person_outline_rounded,
                    title: 'Gość',
                    fields: [
                      DetailField(
                        label: 'Imię',
                        value: DisplayFormat.name(r.guestName),
                      ),
                      DetailField(
                        label: 'Nazwisko',
                        value: DisplayFormat.name(r.guestSurname),
                      ),
                      DetailField(
                        label: 'Adres e-mail',
                        value: _isBlank(r.email) ? null : r.email!.trim(),
                        singleLine: true,
                      ),
                      DetailField(
                        label: 'Numer telefonu',
                        value: _isBlank(r.phoneNumber)
                            ? null
                            : DisplayFormat.phone(r.phoneNumber!),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DetailsSectionCard(
                    icon: Icons.event_outlined,
                    title: 'Pobyt',
                    trailing: StatusBadge(
                      dense: true,
                      label: status.label,
                      colors: status.colors,
                    ),
                    fields: [
                      DetailField(
                        label: 'Zameldowanie',
                        value: PolishDates.short(r.checkInDate),
                        trailing: PolishDates.weekday(r.checkInDate),
                      ),
                      DetailField(
                        label: 'Wymeldowanie',
                        value: PolishDates.short(r.checkOutDate),
                        trailing: PolishDates.weekday(r.checkOutDate),
                      ),
                      DetailField(
                        label: 'Długość pobytu',
                        value: PolishDates.nights(nights),
                      ),
                      DetailField(
                        label: 'Liczba gości',
                        value: '${r.guestCount}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          DetailsTotalBar(
            title: 'Suma rezerwacji',
            details:
                '${PolishDates.nights(nights)} · '
                'liczba gości: ${r.guestCount}',
            amount: DisplayFormat.money(r.totalGrosze),
          ),
        ],
      ),
    );
  }
}

// ── "Zarezerwowane pokoje" tab ─────────────────────────────────────────────

class _RoomsDetails extends StatelessWidget {
  const _RoomsDetails(this.r);

  final Reservation r;

  static String _configurationName(BedConfigurations? configuration) {
    return switch (configuration) {
      BedConfigurations.single => 'Pojedyncze łóżko',
      BedConfigurations.twin => 'Dwa oddzielne łóżka',
      BedConfigurations.doubleBed => 'Podwójne łóżko',
      BedConfigurations.fourSingle => 'Cztery pojedyncze łóżka',
      BedConfigurations.doubleAndTwoSingle => 'Podwójne łóżko i dwa pojedyncze',
      null => 'Nie podano',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (r.reservedRooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          'Brak przypisanych pokoi.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge,
        ),
      );
    }

    return DetailsTileGrid(
      minTileWidth: 300,
      children: [for (final room in r.reservedRooms) _roomCard(context, room)],
    );
  }

  Widget _roomCard(BuildContext context, Room room) {
    final textTheme = Theme.of(context).textTheme;
    final extraBed = r.extraBeds[room.id] == true;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg - 4),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(
                  Icons.meeting_room_outlined,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.md - 4),
              Expanded(
                child: Text(
                  'Pokój ${room.roomNumber}',
                  style: textTheme.headlineSmall,
                ),
              ),
              Text(
                'do ${room.capacity} os.',
                style: textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          _RoomFact(
            icon: Icons.bed_outlined,
            label: 'Konfiguracja łóżek',
            value: _configurationName(r.bedConfigurations[room.id]),
          ),
          const SizedBox(height: AppSpacing.md - 4),
          _RoomFact(
            icon: extraBed
                ? Icons.check_circle_rounded
                : Icons.remove_circle_outline_rounded,
            iconColor: extraBed
                ? AppColors.free.foreground
                : AppColors.textSecondary,
            label: 'Dodatkowe łóżko',
            value: extraBed ? 'Tak' : 'Nie',
          ),
        ],
      ),
    );
  }
}

class _RoomFact extends StatelessWidget {
  const _RoomFact({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor = AppColors.primary,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, color: iconColor),
        const SizedBox(width: AppSpacing.md - 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: detailLabelStyle(textTheme),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}
