import 'package:flutter/material.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/display_format.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/app_card.dart';
import 'package:hotel_app/widgets/page_header.dart';
import 'package:hotel_app/widgets/stay_reservation_row.dart';
import 'package:hotel_app/widgets/status_badge.dart';

/// "Pokój 7" page inside the Rooms tab: a strip with the room's facts and,
/// below, every current and future reservation of this room.
class RoomDetailsPanel extends StatefulWidget {
  const RoomDetailsPanel({
    super.key,
    required this.room,
    required this.occupied,
    required this.onBack,
    this.reservationRepository,
  });

  final Room room;

  /// Whether the room is taken tonight.
  final bool occupied;
  final VoidCallback onBack;
  final ReservationRepository? reservationRepository;

  @override
  State<RoomDetailsPanel> createState() => _RoomDetailsPanelState();
}

class _RoomDetailsPanelState extends State<RoomDetailsPanel> {
  late final ReservationRepository reservationRepository =
      widget.reservationRepository ?? ReservationRepository();
  late List<Reservation> reservations = _load();

  List<Reservation> _load() =>
      reservationRepository.getUpcomingReservationsForRoom(widget.room.id);

  Future<void> _openReservation(Reservation reservation) async {
    final removed = await showReservationDetailsDialog(
      context,
      reservation: reservation,
      repositoryForDelete: reservationRepository,
    );
    if (removed == true && mounted) {
      setState(() => reservations = _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Pokój ${widget.room.roomNumber}',
            subtitle: 'Rezerwacje tego pokoju – obecne i przyszłe',
            trailing: OutlinedButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Wróć do listy pokoi'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: _RoomInfoStrip(room: widget.room, occupied: widget.occupied),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Text(
              'Nadchodzące rezerwacje '
              '(${DisplayFormat.reservations(reservations.length)})',
              style: textTheme.titleLarge,
            ),
          ),
          Expanded(
            child: reservations.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'Brak nadchodzących rezerwacji w tym pokoju.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    itemCount: reservations.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm + 2),
                    itemBuilder: (context, index) {
                      final reservation = reservations[index];
                      return StayReservationRow(
                        reservation: reservation,
                        showGuest: true,
                        onTap: () => _openReservation(reservation),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// [ Pojemność: 2 osoby | Dodatkowe łóżko: Tak | Dziś: Wolny ]
class _RoomInfoStrip extends StatelessWidget {
  const _RoomInfoStrip({required this.room, required this.occupied});

  final Room room;
  final bool occupied;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _InfoItem(
            icon: Icons.people_alt_outlined,
            label: 'Pojemność',
            child: _value(context, '${room.capacity} osoby'),
          ),
          _InfoItem(
            icon: Icons.single_bed_outlined,
            label: 'Dodatkowe łóżko',
            child: _value(context, room.extraBed ? 'Tak' : 'Nie'),
          ),
          _InfoItem(
            icon: Icons.today_outlined,
            label: 'Dziś',
            child: StatusBadge(
              dense: true,
              label: occupied ? 'Zajęty' : 'Wolny',
              colors: occupied ? AppColors.occupied : AppColors.free,
              icon: occupied
                  ? Icons.do_not_disturb_on_outlined
                  : Icons.check_circle_outline_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _value(BuildContext context, String text) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700),
  );
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.icon,
    required this.label,
    required this.child,
  });

  final IconData icon;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 24, color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        Text('$label:', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(width: AppSpacing.sm),
        child,
      ],
    );
  }
}
