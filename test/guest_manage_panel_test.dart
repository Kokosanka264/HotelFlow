import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guest_manage_panel.dart';
import 'package:hotel_app/database/database_helper.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/models/guest.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Database database;
  late GuestRepository repository;
  late Guest guest;

  setUp(() {
    database = sqlite3.openInMemory();
    DatabaseHelper.useDatabaseForTesting(database);
    DatabaseHelper.setDatabase();
    repository = GuestRepository(database: database);
    final id = repository.addGuest(
      'Anna',
      'Kowalska',
      'anna@example.com',
      '+48 123 456 789',
    );
    guest = Guest(
      id: id,
      name: 'Anna',
      surname: 'Kowalska',
      email: 'anna@example.com',
      phoneNumber: '+48 123 456 789',
    );
  });

  tearDown(DatabaseHelper.closeDatabase);

  Future<void> openPanel(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuestManagePanel(guest: guest, guestRepository: repository),
        ),
      ),
    );
  }

  Map<String, Object?> savedGuest() =>
      database.select('SELECT * FROM guests WHERE id = ?', [guest.id]).single;

  testWidgets('an emptied e-mail field removes the e-mail', (tester) async {
    await openPanel(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Adres e-mail'),
      '',
    );
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();

    expect(savedGuest()['email'], isNull);
    expect(savedGuest()['phone_number'], '+48 123 456 789');
  });

  testWidgets('an empty name shows a message and saves nothing', (
    tester,
  ) async {
    await openPanel(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Imię'), '');
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();

    expect(find.text('Pole „Imię” jest wymagane.'), findsOneWidget);
    expect(savedGuest()['guest_name'], 'Anna');
  });

  testWidgets('a wrong e-mail shows a message and saves nothing', (
    tester,
  ) async {
    await openPanel(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Adres e-mail'),
      'anna-at-example',
    );
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();

    expect(find.text('Wpisz poprawny adres e-mail.'), findsOneWidget);
    expect(savedGuest()['email'], 'anna@example.com');
  });
}
