import 'package:flutter/material.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/display_format.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/app_card.dart';
import 'package:hotel_app/widgets/page_header.dart';
import 'package:hotel_app/widgets/stat_tile.dart';
import 'package:hotel_app/widgets/status_badge.dart';
import 'package:hotel_app/widgets/stay_reservation_row.dart';

/// "Pokój 7" page inside the Rooms tab: three stat tiles with the room's
/// facts and every current and future reservation.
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
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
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
          _Section(
            child: _RoomStatTiles(room: widget.room, occupied: widget.occupied),
          ),
          _Section(
            bottom: AppSpacing.md,
            child: Row(
              children: [
                Text(
                  'Nadchodzące rezerwacje',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                StatusBadge(
                  dense: true,
                  label: DisplayFormat.reservations(reservations.length),
                  colors: AppPastels.sky,
                ),
              ],
            ),
          ),
          if (reservations.isEmpty)
            const _Section(child: _EmptyReservations())
          else
            for (final reservation in reservations)
              _Section(
                bottom: AppSpacing.sm + 4,
                child: StayReservationRow(
                  reservation: reservation,
                  showGuest: true,
                  onTap: () => _openReservation(reservation),
                ),
              ),
        ],
      ),
    );
  }
}

/// Horizontal page padding shared by every block on this page.
class _Section extends StatelessWidget {
  const _Section({required this.child, this.bottom = AppSpacing.lg});

  final Widget child;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, bottom),
      child: child,
    );
  }
}

// ── Stat tiles ─────────────────────────────────────────────────────────────

/// [ Pojemność: 2 osoby ] [ Dodatkowe łóżko: Tak ] [ Dziś: Wolny ]
class _RoomStatTiles extends StatelessWidget {
  const _RoomStatTiles({required this.room, required this.occupied});

  final Room room;
  final bool occupied;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      StatTile(
        icon: Icons.people_alt_outlined,
        label: 'Pojemność',
        value: '${room.capacity}',
        unit: 'osoby',
        colors: AppPastels.sky,
      ),
      StatTile(
        icon: Icons.single_bed_outlined,
        label: 'Dodatkowe łóżko',
        value: room.extraBed ? 'Tak' : 'Nie',
        colors: AppPastels.lavender,
      ),
      StatTile(
        icon: occupied
            ? Icons.do_not_disturb_on_outlined
            : Icons.check_circle_outline_rounded,
        label: 'Dziś',
        value: occupied ? 'Zajęty' : 'Wolny',
        colors: occupied ? AppColors.occupied : AppColors.free,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Side by side when there is room, stacked on narrow windows.
        if (constraints.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final tile in tiles)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: tile,
                ),
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              Expanded(child: tiles[i]),
            ],
          ],
        );
      },
    );
  }
}

// ── Empty state ────────────────────────────────────────────────────────────

class _EmptyReservations extends StatelessWidget {
  const _EmptyReservations();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      elevated: false,
      color: AppColors.surfaceMuted,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppPastels.mint.background,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_rounded,
              size: 36,
              color: AppPastels.mint.foreground,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Brak nadchodzących rezerwacji w tym pokoju.',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pokój jest wolny. Nową rezerwację dodasz w zakładce '
            '„Nowa rezerwacja”.',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
