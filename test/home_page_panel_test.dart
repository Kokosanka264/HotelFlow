import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/home_page_panel.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/database/room_repository.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/widgets/room_configuration_section.dart';
import 'package:hotel_app/widgets/stay_search_bar.dart';

class _FakeRoomRepository extends RoomRepository {
  _FakeRoomRepository(this.rooms);

  final List<Room> rooms;

  @override
  List<Room> getAvaliableRooms(DateTime checkIn, DateTime checkOut) => rooms;
}

class _FakeReservationRepository extends ReservationRepository {
  int addReservationCalls = 0;

  @override
  int addReservation({
    required int totalGrosze,
    required Map<Room, BedConfigurations> reservedRooms,
    Map<Room, bool> extraBeds = const {},
    required String guestName,
    required String guestSurname,
    String? email,
    String? phoneNumber,
    int? guestId,
    required int guestCount,
    required DateTime checkInDate,
    required DateTime checkOutDate,
  }) {
    addReservationCalls++;
    return 100 + addReservationCalls;
  }
}

/// The reservation form opens on the guest data step; fill it in and go
/// on to the room configuration step.
Future<void> _fillGuestAndGoToRooms(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Alex');
  await tester.enterText(find.byType(TextFormField).at(1), 'Guest');
  await tester.tap(find.text('Dalej'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('searching again with the same dates reloads the free rooms', (
    tester,
  ) async {
    final rooms = [
      Room(id: 1, roomNumber: '101', capacity: 2, extraBed: false),
      Room(id: 2, roomNumber: '202', capacity: 4, extraBed: false),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: HomePagePanel(roomRepository: _FakeRoomRepository(rooms)),
      ),
    );

    await tester.enterText(find.byKey(StaySearchBar.guestFieldKey), '1');
    await tester.tap(find.text('Szukaj'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pokój 101'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 1'), findsOneWidget);

    // Room 101 was booked meanwhile, e.g. by a phone call.
    rooms.removeAt(0);
    await tester.tap(find.text('Szukaj'));
    await tester.pumpAndSettle();

    expect(find.text('Pokój 101'), findsNothing);
    expect(find.text('Pokój 202'), findsOneWidget);
    expect(find.text('0 / 1'), findsOneWidget);
  });

  testWidgets(
    'changing guest count clears earlier room selection before the next search',
    (tester) async {
      final rooms = [
        Room(id: 1, roomNumber: '101', capacity: 2, extraBed: false),
        Room(id: 2, roomNumber: '202', capacity: 4, extraBed: false),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: HomePagePanel(roomRepository: _FakeRoomRepository(rooms)),
        ),
      );

      await tester.enterText(find.byKey(StaySearchBar.guestFieldKey), '1');
      await tester.tap(find.text('Szukaj'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pokój 101'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(StaySearchBar.guestFieldKey), '3');
      await tester.pumpAndSettle();
      expect(find.text('Pokój 101'), findsNothing);

      await tester.tap(find.text('Szukaj'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pokój 202'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Dodaj rezerwację'));
      await tester.tap(find.text('Dodaj rezerwację'));
      await tester.pumpAndSettle();
      await _fillGuestAndGoToRooms(tester);

      final configurationSection = find.byType(RoomConfigurationSection);
      expect(
        find.descendant(
          of: configurationSection,
          matching: find.text('Pokój 202'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: configurationSection,
          matching: find.text('Pokój 101'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('resets the home page only after a successful reservation', (
    tester,
  ) async {
    final reservationRepository = _FakeReservationRepository();
    final rooms = [
      Room(id: 1, roomNumber: '101', capacity: 2, extraBed: false),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: HomePagePanel(
          roomRepository: _FakeRoomRepository(rooms),
          reservationRepository: reservationRepository,
        ),
      ),
    );

    await tester.enterText(find.byKey(StaySearchBar.guestFieldKey), '1');
    await tester.tap(find.text('Szukaj'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pokój 101'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Dodaj rezerwację'));
    await tester.tap(find.text('Dodaj rezerwację'));
    await tester.pumpAndSettle();
    await _fillGuestAndGoToRooms(tester);
    final singleBedTile = find.text('Pojedyncze łóżko');
    await tester.ensureVisible(singleBedTile);
    await tester.tap(singleBedTile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zarezerwuj'));
    await tester.pumpAndSettle();
    // Close the "reservation saved" message.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(reservationRepository.addReservationCalls, 1);
    expect(find.text('Dodaj rezerwację'), findsNothing);
    expect(find.text('Pokój 101'), findsNothing);
    expect(find.byKey(StaySearchBar.guestFieldKey), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(StaySearchBar.guestFieldKey))
          .controller!
          .text,
      '0',
    );
  });

  testWidgets('does not reset home page when reservation form is canceled', (
    tester,
  ) async {
    final rooms = [
      Room(id: 1, roomNumber: '101', capacity: 2, extraBed: false),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: HomePagePanel(roomRepository: _FakeRoomRepository(rooms)),
      ),
    );

    await tester.enterText(find.byKey(StaySearchBar.guestFieldKey), '1');
    await tester.tap(find.text('Szukaj'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pokój 101'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Dodaj rezerwację'));
    await tester.tap(find.text('Dodaj rezerwację'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anuluj'));
    await tester.pumpAndSettle();

    expect(find.text('Dodaj rezerwację'), findsOneWidget);
    expect(find.text('Pokój 101'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(StaySearchBar.guestFieldKey))
          .controller!
          .text,
      '1',
    );
  });
}
