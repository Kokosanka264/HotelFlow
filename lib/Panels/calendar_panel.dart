import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/month_year_picker.dart';
import 'package:hotel_app/widgets/occupancy_month_calendar.dart';
import 'package:hotel_app/widgets/page_header.dart';
import 'package:hotel_app/widgets/status_badge.dart';

class CalendarPanel extends StatefulWidget {
  const CalendarPanel({super.key, this.reservationRepository});

  final ReservationRepository? reservationRepository;

  @override
  State<CalendarPanel> createState() => _CalendarPanelState();
}

class _CalendarPanelState extends State<CalendarPanel> {
  late final ReservationRepository reservationRepository =
      widget.reservationRepository ?? ReservationRepository();

  /// The hotel has 24 fixed rooms (seeded in the database).
  static const int _totalRooms = 24;

  /// Below this width the calendar and the day window are stacked.
  static const double _twoColumnBreakpoint = 900;
  static const double _maxCalendarWidth = 760;
  static const double _minDayWindowWidth = 380;

  late DateTime today;
  late DateTime selectedDate;
  late DateTime visibleMonth;
  List<Reservation> reservations = [];
  Map<DateTime, int> occupiedRooms = {};

  @override
  void initState() {
    super.initState();
    today = DateUtils.dateOnly(DateTime.now());
    selectedDate = today;
    visibleMonth = DateTime(today.year, today.month);
    _loadMonth();
    reservations = reservationRepository.getReservationsForDate(selectedDate);
  }

  /// Counts the occupied rooms for every night shown in the month grid.
  void _loadMonth() {
    final counts = <DateTime, int>{};
    for (final day in OccupancyMonthCalendar.visibleDays(visibleMonth)) {
      var rooms = 0;
      for (final reservation in reservationRepository.getReservationsForDate(
        day,
      )) {
        final checkIn = DateUtils.dateOnly(reservation.checkInDate);
        final checkOut = DateUtils.dateOnly(reservation.checkOutDate);
        // Stays are [check-in, check-out): the departure night is free.
        if (!day.isBefore(checkIn) && day.isBefore(checkOut)) {
          rooms += reservation.reservedRooms.length;
        }
      }
      counts[day] = rooms;
    }
    occupiedRooms = counts;
  }

  void _selectDay(DateTime day) {
    day = DateUtils.dateOnly(day);
    setState(() {
      selectedDate = day;
      if (day.year != visibleMonth.year || day.month != visibleMonth.month) {
        visibleMonth = DateTime(day.year, day.month);
        _loadMonth();
      }
      reservations = reservationRepository.getReservationsForDate(day);
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      visibleMonth = DateTime(visibleMonth.year, visibleMonth.month + delta);
      _loadMonth();
    });
  }

  Future<void> _pickMonth() async {
    final chosen = await showMonthYearPicker(
      context,
      initialMonth: visibleMonth,
      today: today,
    );
    if (chosen == null || !mounted) {
      return;
    }
    setState(() {
      visibleMonth = DateTime(chosen.year, chosen.month);
      _loadMonth();
    });
  }

  void _reload() {
    setState(() {
      _loadMonth();
      reservations = reservationRepository.getReservationsForDate(selectedDate);
    });
  }

  Future<void> _showReservationDetails(Reservation reservation) async {
    final deleted = await showReservationDetailsDialog(
      context,
      reservation: reservation,
      repositoryForDelete: reservationRepository,
    );
    if (deleted == true && mounted) {
      _reload();
    }
  }

  Widget _buildCalendarCard() {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
              0,
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Poprzedni miesiąc',
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Center(
                    child: Tooltip(
                      message: 'Wybierz miesiąc i rok',
                      child: TextButton.icon(
                        onPressed: _pickMonth,
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_drop_down_rounded),
                        label: Text(
                          PolishDates.monthTitle(visibleMonth),
                          style: textTheme.titleLarge,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Następny miesiąc',
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: OccupancyLegend(totalRooms: _totalRooms),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: OccupancyMonthCalendar(
              month: visibleMonth,
              selectedDate: selectedDate,
              today: today,
              occupiedRooms: occupiedRooms,
              totalRooms: _totalRooms,
              onDaySelected: _selectDay,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayWindow() {
    return _DayReservationsWindow(
      date: selectedDate,
      reservations: reservations,
      occupiedRooms: occupiedRooms[selectedDate] ?? 0,
      totalRooms: _totalRooms,
      onPreviousDay: () => _selectDay(
        DateTime(selectedDate.year, selectedDate.month, selectedDate.day - 1),
      ),
      onNextDay: () => _selectDay(
        DateTime(selectedDate.year, selectedDate.month, selectedDate.day + 1),
      ),
      onReservationTap: _showReservationDetails,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Kalendarz',
            trailing: OutlinedButton.icon(
              onPressed: () => _selectDay(today),
              icon: const Icon(Icons.today_rounded),
              label: const Text('Dzisiaj'),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= _twoColumnBreakpoint) {
                    final calendarWidth = math.min(
                      _maxCalendarWidth,
                      constraints.maxWidth - _minDayWindowWidth - AppSpacing.lg,
                    );
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: calendarWidth,
                          child: _buildCalendarCard(),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(child: _buildDayWindow()),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: _buildCalendarCard()),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(flex: 2, child: _buildDayWindow()),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Right-hand window: every reservation touching the selected day, split
/// into arrivals, departures and guests staying in the hotel.
class _DayReservationsWindow extends StatelessWidget {
  const _DayReservationsWindow({
    required this.date,
    required this.reservations,
    required this.occupiedRooms,
    required this.totalRooms,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onReservationTap,
  });

  final DateTime date;
  final List<Reservation> reservations;
  final int occupiedRooms;
  final int totalRooms;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final ValueChanged<Reservation> onReservationTap;

  static String _reservationsWord(int count) {
    if (count == 1) {
      return 'rezerwacja';
    }
    final lastDigit = count % 10;
    final lastTwo = count % 100;
    final few =
        lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14);
    return few ? 'rezerwacje' : 'rezerwacji';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final arrivals = <Reservation>[];
    final departures = <Reservation>[];
    final staying = <Reservation>[];
    for (final reservation in reservations) {
      if (DateUtils.isSameDay(reservation.checkInDate, date)) {
        arrivals.add(reservation);
      } else if (DateUtils.isSameDay(reservation.checkOutDate, date)) {
        departures.add(reservation);
      } else {
        staying.add(reservation);
      }
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.surfaceMuted,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        PolishDates.dayTitle(date),
                        style: textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Poprzedni dzień',
                      onPressed: onPreviousDay,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    IconButton(
                      tooltip: 'Następny dzień',
                      onPressed: onNextDay,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Zajęte pokoje tej nocy: $occupiedRooms z $totalRooms · '
                  '${reservations.length} '
                  '${_reservationsWord(reservations.length)} tego dnia',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: reservations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          size: 56,
                          color: AppColors.accent,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Brak rezerwacji na wybrany dzień.',
                          style: textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      ..._group(
                        context,
                        label: 'Przyjazdy',
                        colors: AppColors.arrival,
                        icon: Icons.login_rounded,
                        items: arrivals,
                        emptyText: 'Nikt tego dnia nie przyjeżdża.',
                      ),
                      ..._group(
                        context,
                        label: 'Wyjazdy',
                        colors: AppColors.departure,
                        icon: Icons.logout_rounded,
                        items: departures,
                        emptyText: 'Nikt tego dnia nie wyjeżdża.',
                      ),
                      ..._group(
                        context,
                        label: 'W hotelu',
                        colors: AppColors.current,
                        icon: Icons.hotel_rounded,
                        items: staying,
                        emptyText: 'Brak trwających pobytów.',
                        isLast: true,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _group(
    BuildContext context, {
    required String label,
    required StatusColors colors,
    required IconData icon,
    required List<Reservation> items,
    required String emptyText,
    bool isLast = false,
  }) {
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: StatusBadge(
          label: '$label (${items.length})',
          colors: colors,
          icon: icon,
        ),
      ),
      const SizedBox(height: AppSpacing.sm + 2),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xs),
          child: Text(emptyText, style: Theme.of(context).textTheme.bodyMedium),
        )
      else
        for (final reservation in items)
          _DayReservationCard(
            reservation: reservation,
            onTap: () => onReservationTap(reservation),
          ),
      if (!isLast) const SizedBox(height: AppSpacing.lg),
    ];
  }
}

/// Guest, rooms and stay dates of one reservation; opens the details.
class _DayReservationCard extends StatelessWidget {
  const _DayReservationCard({required this.reservation, required this.onTap});

  final Reservation reservation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final checkIn = reservation.checkInDate;
    final checkOut = reservation.checkOutDate;
    // Counted in UTC so a daylight-saving change can't drop a night.
    final nights = DateTime.utc(
      checkOut.year,
      checkOut.month,
      checkOut.day,
    ).difference(DateTime.utc(checkIn.year, checkIn.month, checkIn.day)).inDays;
    final roomNumbers = reservation.reservedRooms
        .map((room) => room.roomNumber)
        .toList();
    final roomsText = roomNumbers.length == 1
        ? 'Pokój ${roomNumbers.first}'
        : 'Pokoje ${roomNumbers.join(', ')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          title: Text('${reservation.guestName} ${reservation.guestSurname}'),
          subtitle: Text(
            '$roomsText · ${PolishDates.short(checkIn, withYear: false)} – '
            '${PolishDates.short(checkOut, withYear: false)} '
            '(${PolishDates.nights(nights)})',
          ),
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
