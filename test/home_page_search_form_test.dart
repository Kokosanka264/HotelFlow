import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/home_page_panel.dart';
import 'package:hotel_app/database/room_repository.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/widgets/stay_range_calendar.dart';
import 'package:hotel_app/widgets/stay_search_bar.dart';

class _FakeRoomRepository extends RoomRepository {
  @override
  List<Room> getAvaliableRooms(DateTime checkIn, DateTime checkOut) => [];
}

void _wideWindow(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

String _guestText(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(StaySearchBar.guestFieldKey))
    .controller!
    .text;

/// Search bar on its own, starting in April 2030 (independent of today).
class _BarHarness extends StatefulWidget {
  const _BarHarness({required this.log});

  final List<(DateTime, DateTime)> log;

  @override
  State<_BarHarness> createState() => _BarHarnessState();
}

class _BarHarnessState extends State<_BarHarness> {
  final guests = TextEditingController(text: '2');
  DateTime checkIn = DateTime(2030, 4, 1);
  DateTime checkOut = DateTime(2030, 4, 2);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Align(
            alignment: Alignment.topCenter,
            child: StaySearchBar(
              checkIn: checkIn,
              checkOut: checkOut,
              firstDate: DateTime(2030, 4, 1),
              guestController: guests,
              onDatesChanged: (start, end) {
                widget.log.add((start, end));
                setState(() {
                  checkIn = start;
                  checkOut = end;
                });
              },
              onGuestsChanged: (_) {},
              onSearch: () {},
            ),
          ),
        ),
      ),
    );
  }
}

void main() {
  group('home page – guests', () {
    testWidgets('guest count changes with the + and − buttons', (tester) async {
      _wideWindow(tester);
      await tester.pumpWidget(
        MaterialApp(home: HomePagePanel(roomRepository: _FakeRoomRepository())),
      );

      expect(_guestText(tester), '0');
      await tester.tap(find.byTooltip('Więcej gości'));
      await tester.tap(find.byTooltip('Więcej gości'));
      await tester.tap(find.byTooltip('Więcej gości'));
      await tester.pump();
      expect(_guestText(tester), '3');

      await tester.tap(find.byTooltip('Mniej gości'));
      await tester.pump();
      expect(_guestText(tester), '2');
    });

    testWidgets('typing the guest count works and ignores letters', (
      tester,
    ) async {
      _wideWindow(tester);
      await tester.pumpWidget(
        MaterialApp(home: HomePagePanel(roomRepository: _FakeRoomRepository())),
      );

      await tester.enterText(find.byKey(StaySearchBar.guestFieldKey), '4a');
      await tester.pump();
      expect(_guestText(tester), '4');
    });

    testWidgets('search bar stays on one line', (tester) async {
      _wideWindow(tester);
      await tester.pumpWidget(
        MaterialApp(home: HomePagePanel(roomRepository: _FakeRoomRepository())),
      );

      // All labels on the same line…
      final y = tester.getCenter(find.text('Przyjazd')).dy;
      expect(tester.getCenter(find.text('Wyjazd')).dy, y);
      expect(tester.getCenter(find.text('Goście')).dy, y);
      // …and the search button inside the same single-row bar.
      final bar = tester.getRect(find.byType(StaySearchBar));
      expect(bar.height, lessThan(100));
      final button = tester.getRect(find.text('Szukaj'));
      expect(button.top, greaterThan(bar.top));
      expect(button.bottom, lessThan(bar.bottom));
    });
  });

  group('stay calendar', () {
    testWidgets('picks arrival and departure and shows the nights', (
      tester,
    ) async {
      _wideWindow(tester);
      final log = <(DateTime, DateTime)>[];
      await tester.pumpWidget(_BarHarness(log: log));

      await tester.tap(find.text('Przyjazd'));
      await tester.pumpAndSettle();
      expect(find.byType(StayRangeCalendar), findsOneWidget);
      expect(find.text('Kwiecień 2030'), findsOneWidget);
      expect(find.text('Maj 2030'), findsOneWidget);

      await tester.tap(find.text('20').first);
      await tester.pumpAndSettle();
      expect(find.text('Wybierz dzień wyjazdu'), findsOneWidget);

      await tester.tap(find.text('23').first);
      await tester.pumpAndSettle();
      expect(find.text('3 noce'), findsOneWidget);
      expect(log.last, (DateTime(2030, 4, 20), DateTime(2030, 4, 23)));

      await tester.tap(find.text('Gotowe'));
      await tester.pumpAndSettle();
      expect(find.byType(StayRangeCalendar), findsNothing);
      expect(find.text('20 kwi 2030'), findsOneWidget);
      expect(find.text('23 kwi 2030'), findsOneWidget);
    });

    testWidgets('closing with only the arrival chosen books one night', (
      tester,
    ) async {
      _wideWindow(tester);
      final log = <(DateTime, DateTime)>[];
      await tester.pumpWidget(_BarHarness(log: log));

      await tester.tap(find.text('Przyjazd'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gotowe'));
      await tester.pumpAndSettle();

      expect(log.last, (DateTime(2030, 4, 15), DateTime(2030, 4, 16)));
    });

    testWidgets('next month arrow and Escape work', (tester) async {
      _wideWindow(tester);
      final log = <(DateTime, DateTime)>[];
      await tester.pumpWidget(_BarHarness(log: log));

      await tester.tap(find.text('Wyjazd'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Następny miesiąc'));
      await tester.pumpAndSettle();
      expect(find.text('Maj 2030'), findsOneWidget);
      expect(find.text('Czerwiec 2030'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(StayRangeCalendar), findsNothing);
    });

    testWidgets('days before the first allowed date cannot be picked', (
      tester,
    ) async {
      _wideWindow(tester);
      DateTime? tapped;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 900,
              child: StayRangeCalendar(
                firstDate: DateTime(2030, 4, 10),
                lastDate: DateTime(2031, 4, 10),
                start: null,
                end: null,
                onDayTapped: (day) => tapped = day,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('5').first);
      expect(tapped, isNull);
      await tester.tap(find.text('12').first);
      expect(tapped, DateTime(2030, 4, 12));
    });
  });
}
