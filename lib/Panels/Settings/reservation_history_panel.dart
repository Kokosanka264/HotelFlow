import 'package:flutter/material.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/reservation_list_card.dart';

class ReservationHistoryPanel extends StatefulWidget {
  const ReservationHistoryPanel({super.key, this.reservationRepository});

  final ReservationRepository? reservationRepository;

  @override
  State<ReservationHistoryPanel> createState() =>
      _ReservationHistoryPanelState();
}

class _ReservationHistoryPanelState extends State<ReservationHistoryPanel> {
  late final ReservationRepository reservationRepository =
      widget.reservationRepository ?? ReservationRepository();
  List<Reservation> reservations = [];
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    reservations = reservationRepository.getPastReservations();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Historia rezerwacji', style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  hintText: 'Wyszukaj rezerwacje',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                    reservations = reservationRepository.getPastReservations(
                      searchQuery,
                    );
                  });
                },
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Znaleziono: ${reservations.length}',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            itemCount: reservations.length,
            itemBuilder: (context, index) {
              final reservation = reservations[index];
              return ReservationListCard(
                reservation: reservation,
                onTap: () => showReservationDetailsDialog(
                  context,
                  reservation: reservation,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
