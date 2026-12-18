import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guest_manage_panel.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/methods/display_format.dart';
import 'package:hotel_app/models/guest.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/details_dialog.dart';
import 'package:hotel_app/widgets/stay_reservation_row.dart';

/// Opens the "Szczegóły gościa" popup (same look as "Szczegóły rezerwacji").
Future<void> showGuestDetailsDialog(
  BuildContext context, {
  required Guest guest,
  required GuestRepository guestRepository,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        GuestDetailsDialog(guest: guest, guestRepository: guestRepository),
  );
}

class GuestDetailsDialog extends StatefulWidget {
  const GuestDetailsDialog({
    super.key,
    required this.guest,
    required this.guestRepository,
  });

  final Guest guest;
  final GuestRepository guestRepository;

  @override
  State<GuestDetailsDialog> createState() => _GuestDetailsDialogState();
}

class _GuestDetailsDialogState extends State<GuestDetailsDialog> {
  late Guest guest = widget.guest;
  late List<Reservation> reservations = widget.guestRepository
      .getReservationsByGuestId(guest.id);

  Future<void> _openGuestManagement() async {
    final result = await showDialog<Object?>(
      context: context,
      builder: (_) => Dialog(
        child: SizedBox(
          width: 500,
          child: GuestManagePanel(
            guest: guest,
            guestRepository: widget.guestRepository,
          ),
        ),
      ),
    );
    if (result == true && mounted) {
      // Guest deleted.
      Navigator.of(context).pop();
    } else if (result is Guest && mounted) {
      setState(() {
        guest = result;
        reservations = widget.guestRepository.getReservationsByGuestId(
          guest.id,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullName = DisplayFormat.name('${guest.name} ${guest.surname}');
    return DetailsDialog(
      icon: Icons.person_outline_rounded,
      title: 'Szczegóły gościa',
      subtitle:
          '$fullName · ${DisplayFormat.reservations(reservations.length)}',
      leadingAction: OutlinedButton.icon(
        onPressed: _openGuestManagement,
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Zarządzaj gościem'),
      ),
      tabs: [
        DetailsTab(
          icon: Icons.badge_outlined,
          label: 'Dane',
          fillPanel: true,
          child: _GuestData(guest: guest),
        ),
        DetailsTab(
          icon: Icons.receipt_long_rounded,
          label: 'Rezerwacje',
          badge: '${reservations.length}',
          child: _GuestReservations(reservations: reservations),
        ),
      ],
    );
  }
}

// ── "Dane" tab ─────────────────────────────────────────────────────────────

/// [ Gość: name, surname, e-mail, phone ]
class _GuestData extends StatelessWidget {
  const _GuestData({required this.guest});

  final Guest guest;

  static bool _isBlank(String? value) => value == null || value.trim().isEmpty;

  @override
  Widget build(BuildContext context) {
    return DetailsFill(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DetailsSectionCard(
              icon: Icons.person_outline_rounded,
              title: 'Gość',
              fields: [
                DetailField(
                  label: 'Imię',
                  value: DisplayFormat.name(guest.name),
                ),
                DetailField(
                  label: 'Nazwisko',
                  value: DisplayFormat.name(guest.surname),
                ),
                DetailField(
                  label: 'Adres e-mail',
                  value: _isBlank(guest.email) ? null : guest.email!.trim(),
                  singleLine: true,
                ),
                DetailField(
                  label: 'Numer telefonu',
                  value: _isBlank(guest.phoneNumber)
                      ? null
                      : DisplayFormat.phone(guest.phoneNumber!),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── "Rezerwacje" tab ───────────────────────────────────────────────────────

class _GuestReservations extends StatelessWidget {
  const _GuestReservations({required this.reservations});

  final List<Reservation> reservations;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (reservations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          'Brak rezerwacji.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in reservations)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: StayReservationRow(reservation: r),
          ),
      ],
    );
  }
}
