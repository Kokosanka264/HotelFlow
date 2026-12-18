import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/reservation_panel.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/methods/reservation_preview.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';

class _FakeReservationRepository extends ReservationRepository {
  _FakeReservationRepository(this.reservationCount);

  final int reservationCount;
  final requestedPages = <int>[];
  final requestedQueries = <String>[];
  List<Reservation> reservations = [];
  int removeReservationCalls = 0;

  final countedQueries = <String>[];

  @override
  int countReservations([String query = '']) {
    countedQueries.add(query);
    return reservationCount;
  }

  @override
  List<Reservation> getReservationsPage(
    int page,
    int pageSize, [
    String query = '',
  ]) {
    requestedPages.add(page);
    requestedQueries.add(query);
    return reservations;
  }

  @override
  bool removeReservationFromDb(Reservation reservation) {
    removeReservationCalls++;
    return true;
  }
}

Reservation _sampleReservation() {
  final firstRoom = Room(
    id: 11,
    roomNumber: '101',
    capacity: 2,
    extraBed: true,
  );
  final secondRoom = Room(
    id: 12,
    roomNumber: '202',
    capacity: 4,
    extraBed: true,
  );
  return Reservation(
    id: 42,
    reservedRooms: [firstRoom, secondRoom],
    bedConfigurations: {
      firstRoom.id: BedConfigurations.twin,
      secondRoom.id: BedConfigurations.fourSingle,
    },
    extraBeds: {firstRoom.id: true, secondRoom.id: false},
    guestName: 'Anna',
    guestSurname: 'Kowalska',
    email: 'anna@example.com',
    phoneNumber: '+48123456789',
    guestCount: 3,
    checkInDate: DateTime(2030, 4, 10),
    checkOutDate: DateTime(2030, 4, 12),
  );
}

void main() {
  testWidgets('20 reservations do not enable a second page', (tester) async {
    final repository = _FakeReservationRepository(20);
    await tester.pumpWidget(
      MaterialApp(home: ReservationPanel(reservationRepository: repository)),
    );

    final nextPageButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.arrow_forward_ios),
    );
    expect(nextPageButton.onPressed, isNull);
    expect(repository.requestedPages, [0]);
  });

  testWidgets('21 reservations enable the second page', (tester) async {
    final repository = _FakeReservationRepository(21);
    await tester.pumpWidget(
      MaterialApp(home: ReservationPanel(reservationRepository: repository)),
    );

    final nextPageButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.arrow_forward_ios),
    );
    expect(nextPageButton.onPressed, isNotNull);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_forward_ios));
    await tester.pumpAndSettle();

    expect(repository.requestedPages, [0, 1]);
  });

  testWidgets('search text is passed to the reservation repository', (
    tester,
  ) async {
    final repository = _FakeReservationRepository(0);
    await tester.pumpWidget(
      MaterialApp(home: ReservationPanel(reservationRepository: repository)),
    );

    await tester.enterText(find.byType(TextField), 'Alex');
    await tester.pumpAndSettle();

    expect(repository.requestedQueries.last, 'Alex');
  });

  testWidgets('searching from a later page goes back to the first page', (
    tester,
  ) async {
    final repository = _FakeReservationRepository(45);
    await tester.pumpWidget(
      MaterialApp(home: ReservationPanel(reservationRepository: repository)),
    );

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_forward_ios));
    await tester.pumpAndSettle();
    expect(repository.requestedPages.last, 1);

    await tester.enterText(find.byType(TextField), 'Kowalska');
    await tester.pumpAndSettle();

    expect(repository.requestedPages.last, 0);
    expect(repository.requestedQueries.last, 'Kowalska');
    expect(repository.countedQueries.last, 'Kowalska');
    expect(find.text('Znaleziono: 45'), findsOneWidget);
  });

  testWidgets('shows reservation summary and detailed preview on selection', (
    tester,
  ) async {
    final reservation = _sampleReservation();
    final repository = _FakeReservationRepository(1)
      ..reservations = [reservation];
    await tester.pumpWidget(
      MaterialApp(home: ReservationPanel(reservationRepository: repository)),
    );

    expect(find.text('Rezerwacja #42'), findsOneWidget);
    expect(find.text('Anna Kowalska'), findsOneWidget);
    expect(find.text('anna@example.com'), findsOneWidget);

    await tester.tap(find.text('Rezerwacja #42'));
    await tester.pumpAndSettle();

    final dialog = find.byType(ReservationDetailsDialog);
    Finder inDialog(String text) =>
        find.descendant(of: dialog, matching: find.text(text));

    expect(inDialog('Szczegóły rezerwacji #42'), findsOneWidget);
    expect(inDialog('Dane'), findsOneWidget);
    expect(inDialog('Zarezerwowane pokoje'), findsOneWidget);

    // "Dane" tab (shown first): two section cards + the total.
    expect(inDialog('Gość'), findsOneWidget);
    expect(inDialog('Pobyt'), findsOneWidget);
    // The number is already in the title, so it has no separate box.
    expect(inDialog('Numer rezerwacji'), findsNothing);
    expect(inDialog('Suma rezerwacji'), findsOneWidget);
    expect(inDialog('0,00 zł'), findsOneWidget);
    expect(inDialog('Anna'), findsOneWidget);
    expect(inDialog('Kowalska'), findsOneWidget);
    expect(inDialog('anna@example.com'), findsOneWidget);
    expect(inDialog('+48 123 456 789'), findsOneWidget);
    expect(inDialog('3'), findsOneWidget);
    expect(inDialog('10 kwi 2030'), findsOneWidget);
    expect(inDialog('12 kwi 2030'), findsOneWidget);
    expect(inDialog('2 noce'), findsOneWidget);
    expect(inDialog('Pokój 101'), findsNothing);

    // "Zarezerwowane pokoje" tab.
    await tester.tap(inDialog('Zarezerwowane pokoje'));
    await tester.pumpAndSettle();
    expect(inDialog('Adres e-mail'), findsNothing);
    expect(inDialog('Pokój 101'), findsOneWidget);
    expect(inDialog('Dwa oddzielne łóżka'), findsOneWidget);
    expect(inDialog('Tak'), findsOneWidget);
    expect(inDialog('Pokój 202'), findsOneWidget);
    expect(inDialog('Cztery pojedyncze łóżka'), findsOneWidget);
    expect(inDialog('Nie'), findsOneWidget);

    expect(inDialog('Zamknij'), findsOneWidget);
    expect(inDialog('Usuń rezerwację'), findsOneWidget);

    await tester.tap(inDialog('Zamknij'));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });

  for (final size in [const Size(800, 600), const Size(1600, 1000)]) {
    testWidgets(
      'details popup fits without overflow at ${size.width}x${size.height}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showReservationDetailsDialog(
                      context,
                      reservation: _sampleReservation(),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Zarezerwowane pokoje'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('details preview retains the reservation deletion workflow', (
    tester,
  ) async {
    final repository = _FakeReservationRepository(1)
      ..reservations = [_sampleReservation()];
    await tester.pumpWidget(
      MaterialApp(home: ReservationPanel(reservationRepository: repository)),
    );

    await tester.tap(find.text('Rezerwacja #42'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usuń rezerwację').first);
    await tester.pumpAndSettle();

    expect(find.text('Potwierdzenie usunięcia rezerwacji'), findsOneWidget);
    await tester.tap(find.text('Usuń rezerwację').last);
    await tester.pumpAndSettle();

    expect(repository.removeReservationCalls, 1);
    expect(find.text('Potwierdzenie usunięcia rezerwacji'), findsNothing);
    expect(find.text('Szczegóły rezerwacji #42'), findsNothing);
  });
}
