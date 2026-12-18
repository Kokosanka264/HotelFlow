import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/calendar_panel.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/widgets/occupancy_month_calendar.dart';

class _FakeReservationRepository extends ReservationRepository {
  _FakeReservationRepository(this.reservations);

  final List<Reservation> reservations;

  /// Same rule as the SQL: check-in <= date <= check-out.
  @override
  List<Reservation> getReservationsForDate(DateTime date) {
    final day = DateUtils.dateOnly(date);
    return reservations
        .where(
          (r) =>
              !day.isBefore(DateUtils.dateOnly(r.checkInDate)) &&
              !day.isAfter(DateUtils.dateOnly(r.checkOutDate)),
        )
        .toList();
  }
}

Room _room(int id) =>
    Room(id: id, roomNumber: '$id', capacity: 2, extraBed: true);

Reservation _reservation({
  required int id,
  required String name,
  required List<Room> rooms,
  required DateTime checkIn,
  required DateTime checkOut,
}) {
  return Reservation(
    id: id,
    reservedRooms: rooms,
    bedConfigurations: const {},
    extraBeds: const {},
    guestName: name,
    guestSurname: 'Testowa',
    guestCount: 2,
    checkInDate: checkIn,
    checkOutDate: checkOut,
  );
}

DateTime _plusDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

void main() {
  group('OccupancyMonthCalendar helpers', () {
    test('visibleDays covers whole weeks from Monday to Sunday', () {
      // December 2026 starts on a Tuesday and ends on a Thursday.
      final days = OccupancyMonthCalendar.visibleDays(DateTime(2026, 12));
      expect(days.first, DateTime(2026, 11, 30));
      expect(days.last, DateTime(2027, 1, 3));
      expect(days.length, 35);
      expect(days.first.weekday, DateTime.monday);
      expect(days.last.weekday, DateTime.sunday);
    });

    test('occupancyLevel splits 24 rooms into quarters', () {
      expect(OccupancyMonthCalendar.occupancyLevel(0, 24), 0);
      expect(OccupancyMonthCalendar.occupancyLevel(1, 24), 1);
      expect(OccupancyMonthCalendar.occupancyLevel(6, 24), 1);
      expect(OccupancyMonthCalendar.occupancyLevel(7, 24), 2);
      expect(OccupancyMonthCalendar.occupancyLevel(18, 24), 3);
      expect(OccupancyMonthCalendar.occupancyLevel(19, 24), 4);
      expect(OccupancyMonthCalendar.occupancyLevel(24, 24), 4);
    });
  });

  group('CalendarPanel', () {
    late DateTime today;
    late _FakeReservationRepository repository;

    setUp(() {
      today = DateUtils.dateOnly(DateTime.now());
      repository = _FakeReservationRepository([
        _reservation(
          id: 1,
          name: 'Przyjezdna',
          rooms: [_room(3)],
          checkIn: today,
          checkOut: _plusDays(today, 2),
        ),
        _reservation(
          id: 2,
          name: 'Odjezdna',
          rooms: [_room(5)],
          checkIn: _plusDays(today, -2),
          checkOut: today,
        ),
        _reservation(
          id: 3,
          name: 'Mieszkająca',
          rooms: [_room(7), _room(8)],
          checkIn: _plusDays(today, -1),
          checkOut: _plusDays(today, 1),
        ),
      ]);
    });

    Future<void> pumpPanel(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: CalendarPanel(reservationRepository: repository)),
      );
    }

    testWidgets('opens on today with arrivals, departures and stays', (
      tester,
    ) async {
      await pumpPanel(tester, const Size(1600, 1000));

      expect(find.text(PolishDates.dayTitle(today)), findsOneWidget);
      expect(
        find.text('Zajęte pokoje tej nocy: 3 z 24 · 3 rezerwacje tego dnia'),
        findsOneWidget,
      );
      expect(find.text('Przyjazdy (1)'), findsOneWidget);
      expect(find.text('Wyjazdy (1)'), findsOneWidget);
      expect(find.text('W hotelu (1)'), findsOneWidget);
      expect(find.text('Przyjezdna Testowa'), findsOneWidget);
      expect(find.text('Odjezdna Testowa'), findsOneWidget);
      expect(find.text('Mieszkająca Testowa'), findsOneWidget);
      expect(find.textContaining('Pokoje 7, 8'), findsOneWidget);
      // Today's cell shows the occupied rooms as text, not only as colour.
      expect(find.text('3 z 24'), findsWidgets);
    });

    testWidgets('previous and next day buttons change the window', (
      tester,
    ) async {
      await pumpPanel(tester, const Size(1600, 1000));

      await tester.tap(find.byTooltip('Następny dzień'));
      await tester.pumpAndSettle();
      final tomorrow = _plusDays(today, 1);
      expect(find.text(PolishDates.dayTitle(tomorrow)), findsOneWidget);
      expect(find.text('Wyjazdy (1)'), findsOneWidget);
      expect(find.text('Mieszkająca Testowa'), findsOneWidget);

      await tester.tap(find.byTooltip('Poprzedni dzień'));
      await tester.pumpAndSettle();
      expect(find.text(PolishDates.dayTitle(today)), findsOneWidget);
    });

    testWidgets('month title opens a quick month and year picker', (
      tester,
    ) async {
      await pumpPanel(tester, const Size(1600, 1000));

      await tester.tap(find.text(PolishDates.monthTitle(today)));
      await tester.pumpAndSettle();
      expect(find.text('Wybierz miesiąc i rok'), findsWidgets);

      await tester.tap(find.byTooltip('Następny rok'));
      await tester.pumpAndSettle();
      expect(find.text('${today.year + 1}'), findsOneWidget);

      await tester.tap(find.text('Marzec'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Marzec ${today.year + 1}'), findsOneWidget);

      // "Bieżący miesiąc" jumps back.
      await tester.tap(find.text('Marzec ${today.year + 1}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bieżący miesiąc'));
      await tester.pumpAndSettle();
      expect(find.text(PolishDates.monthTitle(today)), findsOneWidget);
    });

    testWidgets('a day without reservations shows the empty message', (
      tester,
    ) async {
      repository.reservations.clear();
      await pumpPanel(tester, const Size(1600, 1000));

      expect(find.text('Brak rezerwacji na wybrany dzień.'), findsOneWidget);
    });

    testWidgets('tapping a reservation opens its details', (tester) async {
      await pumpPanel(tester, const Size(1600, 1000));

      await tester.tap(find.text('Przyjezdna Testowa'));
      await tester.pumpAndSettle();

      expect(find.byType(ReservationDetailsDialog), findsOneWidget);
      expect(find.text('Szczegóły rezerwacji #1'), findsOneWidget);
    });

    for (final size in [
      const Size(800, 600),
      const Size(1280, 720),
      const Size(1920, 1080),
    ]) {
      testWidgets('fits without overflow at ${size.width}x${size.height}', (
        tester,
      ) async {
        await pumpPanel(tester, size);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Następny miesiąc'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
