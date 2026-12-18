import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/room_details_panel.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';

class _FakeReservationRepository extends ReservationRepository {
  _FakeReservationRepository(this.reservations);

  final List<Reservation> reservations;
  final requestedRoomIds = <int>[];

  @override
  List<Reservation> getUpcomingReservationsForRoom(int roomId) {
    requestedRoomIds.add(roomId);
    return reservations;
  }
}

final _room = Room(id: 7, roomNumber: '7', capacity: 2, extraBed: true);

Reservation _reservation(int id, String name) {
  final today = DateUtils.dateOnly(DateTime.now());
  return Reservation(
    id: id,
    reservedRooms: [_room],
    bedConfigurations: {_room.id: BedConfigurations.doubleBed},
    extraBeds: {_room.id: false},
    guestName: name,
    guestSurname: 'Kowalska',
    guestCount: 2,
    checkInDate: today.add(Duration(days: id)),
    checkOutDate: today.add(Duration(days: id + 2)),
    totalGrosze: 60000,
  );
}

Future<void> _pump(
  WidgetTester tester,
  ReservationRepository repository, {
  VoidCallback? onBack,
}) async {
  tester.view.physicalSize = const Size(1400, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: RoomDetailsPanel(
        room: _room,
        occupied: false,
        onBack: onBack ?? () {},
        reservationRepository: repository,
      ),
    ),
  );
}

void main() {
  testWidgets('shows room facts and its upcoming reservations', (tester) async {
    final repository = _FakeReservationRepository([
      _reservation(3, 'anna'),
      _reservation(10, 'ewa'),
    ]);
    await _pump(tester, repository);

    expect(repository.requestedRoomIds, [7]);
    expect(find.text('Pokój 7'), findsOneWidget);
    expect(find.text('2 osoby'), findsOneWidget);
    expect(find.text('Tak'), findsOneWidget);
    expect(find.text('Wolny'), findsOneWidget);
    expect(find.text('Nadchodzące rezerwacje'), findsOneWidget);
    expect(find.text('2 rezerwacje'), findsOneWidget);
    expect(find.text('Rezerwacja #3 · Anna Kowalska'), findsOneWidget);
    expect(find.text('Rezerwacja #10 · Ewa Kowalska'), findsOneWidget);
  });

  testWidgets('shows a message when the room has no reservations', (
    tester,
  ) async {
    await _pump(tester, _FakeReservationRepository([]));

    expect(
      find.text('Brak nadchodzących rezerwacji w tym pokoju.'),
      findsOneWidget,
    );
  });

  testWidgets('back button calls onBack', (tester) async {
    var backPressed = false;
    await _pump(
      tester,
      _FakeReservationRepository([]),
      onBack: () => backPressed = true,
    );

    await tester.tap(find.text('Wróć do listy pokoi'));
    expect(backPressed, isTrue);
  });
}
