import 'package:flutter/material.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/reservation_list_card.dart';

class ListViewPanelReservations extends StatefulWidget {
  const ListViewPanelReservations({
    super.key,
    required this.page,
    required this.pageSize,
    required this.onReservationPressed,
    required this.refreshVersion,
    this.searchQuery = '',
    this.onSearchChanged,
    this.totalCount,
    this.reservationRepository,
  });

  final int page;
  final int pageSize;
  final int refreshVersion;

  /// The search text; the list shows only matching reservations.
  final String searchQuery;

  /// Called when the user types in the search field. The parent goes back
  /// to the first page and passes the new [searchQuery].
  final ValueChanged<String>? onSearchChanged;

  /// All matching reservations on all pages; shown as "Znaleziono".
  final int? totalCount;
  final void Function(Reservation) onReservationPressed;
  final ReservationRepository? reservationRepository;

  @override
  State<ListViewPanelReservations> createState() =>
      _ListViewPanelReservationsState();
}

class _ListViewPanelReservationsState extends State<ListViewPanelReservations> {
  late final ReservationRepository reservationRepository =
      widget.reservationRepository ?? ReservationRepository();
  List<Reservation> reservations = [];

  @override
  void didUpdateWidget(covariant ListViewPanelReservations oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.page != widget.page ||
        oldWidget.pageSize != widget.pageSize ||
        oldWidget.refreshVersion != widget.refreshVersion ||
        oldWidget.searchQuery != widget.searchQuery) {
      reservations = reservationRepository.getReservationsPage(
        widget.page,
        widget.pageSize,
        widget.searchQuery,
      );
    }
  }

  @override
  void initState() {
    super.initState();

    reservations = reservationRepository.getReservationsPage(
      widget.page,
      widget.pageSize,
      widget.searchQuery,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Wyszukaj rezerwacje',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: widget.onSearchChanged,
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Znaleziono: ${widget.totalCount ?? reservations.length}',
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
                onTap: () => widget.onReservationPressed(reservation),
              );
            },
          ),
        ),
      ],
    );
  }
}
