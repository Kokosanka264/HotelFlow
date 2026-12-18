import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/list_view_panel_reservations.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/page_header.dart';

class ReservationPanel extends StatefulWidget {
  const ReservationPanel({super.key, this.reservationRepository});

  final ReservationRepository? reservationRepository;

  @override
  State<ReservationPanel> createState() => _ReservationPanelState();
}

class _ReservationPanelState extends State<ReservationPanel> {
  int page = 0;
  final int pageSize = 20;
  int _refreshVersion = 0;
  late final ReservationRepository reservationRepository =
      widget.reservationRepository ?? ReservationRepository();
  late int maxPage;
  late int _totalCount;
  String _searchQuery = '';

  int _lastPageIndex(int reservationCount) {
    if (reservationCount <= 0) {
      return 0;
    }
    return (reservationCount - 1) ~/ pageSize;
  }

  @override
  void initState() {
    super.initState();
    _updateCount();
  }

  /// Counts the reservations matching the search and the pages they fill.
  void _updateCount() {
    _totalCount = reservationRepository.countReservations(_searchQuery);
    maxPage = _lastPageIndex(_totalCount);
  }

  /// A new search always starts on the first page, so matches on other
  /// pages are never hidden.
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      page = 0;
      _updateCount();
    });
  }

  Future<void> _showReservationDetails(Reservation reservation) async {
    final deleted = await showReservationDetailsDialog(
      context,
      reservation: reservation,
      repositoryForDelete: reservationRepository,
    );

    if (deleted == true && mounted) {
      final currentPageReservations = reservationRepository.getReservationsPage(
        page,
        pageSize,
        _searchQuery,
      );
      setState(() {
        if (page > 0 && currentPageReservations.isEmpty) {
          page--;
        }
        _updateCount();
        _refreshVersion++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          children: [
            PageHeader(
              title: 'Rezerwacje',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Poprzednia strona',
                    icon: const Icon(Icons.arrow_back_ios),
                    onPressed: page > 0
                        ? () {
                            setState(() {
                              page--;
                            });
                          }
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filledTonal(
                    tooltip: 'Następna strona',
                    icon: const Icon(Icons.arrow_forward_ios),
                    onPressed: page < maxPage
                        ? () {
                            setState(() {
                              page++;
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListViewPanelReservations(
                page: page,
                pageSize: pageSize,
                refreshVersion: _refreshVersion,
                searchQuery: _searchQuery,
                onSearchChanged: _onSearchChanged,
                totalCount: _totalCount,
                reservationRepository: reservationRepository,
                onReservationPressed: _showReservationDetails,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
