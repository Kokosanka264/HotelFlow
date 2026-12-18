import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guest_reservations_panel.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guests_panel.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Database database;
  late GuestRepository guestRepository;

  setUp(() {
    database = sqlite3.openInMemory();
    database.execute('''
      CREATE TABLE guests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        guest_name TEXT NOT NULL,
        guest_surname TEXT NOT NULL,
        email TEXT,
        phone_number TEXT
      )
    ''');
    // Tables the guest details window reads (reservations of the guest).
    database.execute('''
      CREATE TABLE rooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_number TEXT NOT NULL UNIQUE,
        capacity INTEGER NOT NULL,
        extra_bed INTEGER NOT NULL DEFAULT 0
      )
    ''');
    database.execute('''
      CREATE TABLE reservations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        guest_id INTEGER NOT NULL,
        guest_count INTEGER NOT NULL,
        check_in_date TEXT NOT NULL,
        check_out_date TEXT NOT NULL,
        total_grosze INTEGER NOT NULL DEFAULT 0,
        notes TEXT
      )
    ''');
    database.execute('''
      CREATE TABLE reservation_rooms (
        reservation_id INTEGER NOT NULL,
        room_id INTEGER NOT NULL,
        bed_configuration TEXT NOT NULL,
        extraBed INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (reservation_id, room_id)
      )
    ''');
    guestRepository = GuestRepository(database: database);
  });

  tearDown(() {
    database.close();
  });

  testWidgets('shows an empty state when there are no guests', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: GuestsPanel(guestRepository: guestRepository)),
    );

    expect(find.text('Nie znaleziono gości.'), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
  });

  testWidgets('lists guests and opens their details dialog', (tester) async {
    final guestId = guestRepository.addGuest(
      'Alex',
      'Guest',
      null,
      '123456789',
    );
    guestRepository.addGuest('Bea', 'Example', 'bea@example.com', null);

    await tester.pumpWidget(
      MaterialApp(home: GuestsPanel(guestRepository: guestRepository)),
    );

    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNWidgets(2));
    expect(find.text('Alex Guest'), findsOneWidget);
    expect(find.text('Bea Example'), findsOneWidget);

    // One past stay for Alex: 2030-04-10 → 2030-04-13, 900 zł, room 101.
    database.execute(
      "INSERT INTO rooms (room_number, capacity, extra_bed) VALUES ('101', 2, 1)",
    );
    database.execute(
      '''
      INSERT INTO reservations
        (guest_id, guest_count, check_in_date, check_out_date, total_grosze)
      VALUES (?, 2, '2030-04-10', '2030-04-13', 90000)
      ''',
      [guestId],
    );
    database.execute("INSERT INTO reservation_rooms VALUES (1, 1, 'twin', 0)");

    await tester.tap(find.widgetWithText(ElevatedButton, 'Alex Guest'));
    await tester.pumpAndSettle();

    final dialog = find.byType(GuestDetailsDialog);
    Finder inDialog(String text) =>
        find.descendant(of: dialog, matching: find.text(text));

    // Header + "Dane" tab.
    expect(inDialog('Szczegóły gościa'), findsOneWidget);
    expect(inDialog('Alex Guest · 1 rezerwacja'), findsOneWidget);
    expect(inDialog('Gość'), findsOneWidget);
    expect(inDialog('Alex'), findsOneWidget);
    expect(inDialog('Guest'), findsOneWidget);
    expect(inDialog('Nie podano'), findsOneWidget); // no e-mail
    expect(inDialog('123 456 789'), findsOneWidget); // grouped phone
    // No "Pobyty" section any more — stays are in the "Rezerwacje" tab.
    expect(inDialog('Pobyty'), findsNothing);
    expect(inDialog('Najbliższy pobyt'), findsNothing);
    // The guest's total spending is not shown.
    expect(inDialog('Suma wszystkich rezerwacji'), findsNothing);
    expect(inDialog('1 rezerwacja · 3 noce'), findsNothing);
    expect(inDialog('Zarządzaj gościem'), findsOneWidget);

    // "Rezerwacje" tab lists the stay and opens its details.
    await tester.tap(inDialog('Rezerwacje'));
    await tester.pumpAndSettle();
    expect(inDialog('Imię'), findsNothing);
    expect(inDialog('Rezerwacja #1'), findsOneWidget);
    expect(inDialog('Pobyt zakończony'), findsNothing); // 2030 = upcoming
    expect(inDialog('Nadchodzący pobyt'), findsOneWidget);

    await tester.tap(inDialog('Rezerwacja #1'));
    await tester.pumpAndSettle();
    expect(find.text('Szczegóły rezerwacji #1'), findsOneWidget);
    await tester.tap(find.text('Zamknij').last);
    await tester.pumpAndSettle();
    expect(find.text('Szczegóły rezerwacji #1'), findsNothing);

    await tester.tap(inDialog('Zamknij'));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });

  testWidgets('filters the guest list as the search text changes', (
    tester,
  ) async {
    guestRepository.addGuest('Alex', 'Guest', 'alex@example.com', null);
    guestRepository.addGuest('Bea', 'Example', 'bea@example.com', null);

    await tester.pumpWidget(
      MaterialApp(home: GuestsPanel(guestRepository: guestRepository)),
    );

    await tester.enterText(find.byType(TextField), 'bea');
    await tester.pumpAndSettle();

    expect(find.text('Bea Example'), findsOneWidget);
    expect(find.text('Alex Guest'), findsNothing);
  });
}
