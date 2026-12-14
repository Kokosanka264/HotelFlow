import 'dart:io' show SocketException;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/Add Reservation/add_reservation_panel.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/email/email_message.dart';
import 'package:hotel_app/email/email_sender.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/room.dart';
import 'package:sqlite3/sqlite3.dart';

Widget _buildForm({
  required List<Room> rooms,
  int numberOfGuests = 3,
  ReservationRepository? reservationRepository,
  GuestRepository? guestRepository,
  EmailSender? emailSender,
}) {
  return MaterialApp(
    home: Scaffold(
      body: AddReservationPanel(
        checkIn: DateTime(2030, 4, 10),
        checkOut: DateTime(2030, 4, 12),
        numberOfGuests: numberOfGuests,
        selectedRooms: rooms,
        reservationRepository: reservationRepository,
        guestRepository: guestRepository,
        emailSender: emailSender ?? _FakeEmailSender(),
      ),
    ),
  );
}

class _FakeReservationRepository extends ReservationRepository {
  int? guestId;
  Map<Room, bool> extraBeds = const {};
  int addReservationCalls = 0;
  int? totalGrosze;

  /// False = someone booked the rooms meanwhile: saving fails like the
  /// real repository does.
  bool roomsStillAvailable = true;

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
    if (!roomsStillAvailable) {
      throw RoomsTakenException([
        for (final room in reservedRooms.keys) room.roomNumber,
      ]);
    }
    this.guestId = guestId;
    this.extraBeds = extraBeds;
    this.totalGrosze = totalGrosze;
    addReservationCalls++;
    return 100 + addReservationCalls;
  }
}

class _FakeEmailSender implements EmailSender {
  _FakeEmailSender({this.fails = false});

  final bool fails;
  final sent = <EmailMessage>[];

  @override
  Future<EmailDelivery> send(EmailMessage message) async {
    if (fails) {
      throw const SocketException('offline');
    }
    sent.add(message);
    return const EmailDelivery(preview: true);
  }
}

Room _room({required int id, required int capacity, bool extraBed = false}) {
  return Room(
    id: id,
    roomNumber: id.toString(),
    capacity: capacity,
    extraBed: extraBed,
  );
}

Future<void> _fillGuestStage(
  WidgetTester tester, {
  String email = '',
  String firstName = 'Alex',
  String lastName = 'Guest',
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), firstName);
  await tester.enterText(fields.at(1), lastName);
  if (email.isNotEmpty) {
    await tester.enterText(fields.at(2), email);
  }
}

Future<void> _goToRoomStage(WidgetTester tester) async {
  await tester.tap(find.text('Dalej'));
  await tester.pumpAndSettle();
}

Future<void> _selectConfiguration(
  WidgetTester tester,
  BedConfigurations configuration,
) async {
  final label = switch (configuration) {
    BedConfigurations.single => 'Pojedyncze łóżko',
    BedConfigurations.twin => 'Dwa oddzielne łóżka',
    _ => throw ArgumentError('Test helper only supports one/two beds.'),
  };
  final tile = find.text(label);
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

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
    database.execute('CREATE INDEX idx_guests_email ON guests(email)');
    database.execute('CREATE INDEX idx_guests_phone ON guests(phone_number)');
    guestRepository = GuestRepository(database: database);
  });

  tearDown(() {
    database.close();
  });

  testWidgets('stage one rejects a malformed optional email address', (
    tester,
  ) async {
    await tester.pumpWidget(_buildForm(rooms: [_room(id: 1, capacity: 2)]));

    await _fillGuestStage(tester, email: 'not-an-email');
    await _goToRoomStage(tester);

    expect(find.text('Wpisz poprawny adres e-mail.'), findsOneWidget);
    expect(find.text('Konfiguracja pokoi'), findsNothing);
  });

  testWidgets('stage two requires a bed configuration for every room', (
    tester,
  ) async {
    await tester.pumpWidget(_buildForm(rooms: [_room(id: 1, capacity: 2)]));

    await _fillGuestStage(tester);
    await _goToRoomStage(tester);
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();

    expect(find.text('Wybierz konfigurację łóżek.'), findsOneWidget);
    expect(find.text('Nowa rezerwacja - Konfiguracja pokoi'), findsOneWidget);
  });

  testWidgets('stage two rejects insufficient configured capacity', (
    tester,
  ) async {
    await tester.pumpWidget(_buildForm(rooms: [_room(id: 1, capacity: 2)]));

    await _fillGuestStage(tester);
    await _goToRoomStage(tester);
    await _selectConfiguration(tester, BedConfigurations.single);
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();

    expect(
      find.text('Wybrane pokoje mają za mało miejsc dla wszystkich gości.'),
      findsOneWidget,
    );
    expect(find.text('Ceny i potwierdzenie'), findsNothing);
  });

  testWidgets('room stage only offers configurations supported by capacity', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildForm(rooms: [_room(id: 1, capacity: 2), _room(id: 2, capacity: 4)]),
    );

    await _fillGuestStage(tester);
    await _goToRoomStage(tester);

    // Each option appears once: the 2-person room offers the first three,
    // the 4-person room the last two.
    expect(find.text('Pojedyncze łóżko'), findsOneWidget);
    expect(find.text('Dwa oddzielne łóżka'), findsOneWidget);
    expect(find.text('Podwójne łóżko'), findsOneWidget);
    expect(find.text('Cztery pojedyncze łóżka'), findsOneWidget);
    expect(find.text('Podwójne łóżko i dwa pojedyncze'), findsOneWidget);
  });

  testWidgets('4-person room has no extra bed option', (tester) async {
    await tester.pumpWidget(
      _buildForm(
        rooms: [
          _room(id: 1, capacity: 2, extraBed: true),
          _room(id: 2, capacity: 4),
        ],
      ),
    );

    await _fillGuestStage(tester);
    await _goToRoomStage(tester);

    // Only the 2-person room shows the extra bed switch.
    expect(find.text('Dodatkowe łóżko'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('choosing a bed layout clears the missing-layout error', (
    tester,
  ) async {
    await tester.pumpWidget(_buildForm(rooms: [_room(id: 1, capacity: 2)]));

    await _fillGuestStage(tester);
    await _goToRoomStage(tester);
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    expect(find.text('Wybierz konfigurację łóżek.'), findsOneWidget);

    await _selectConfiguration(tester, BedConfigurations.twin);
    expect(find.text('Wybierz konfigurację łóżek.'), findsNothing);
  });

  for (final useExistingGuest in [true, false]) {
    testWidgets(
      useExistingGuest
          ? 'reuses a guest after confirmation'
          : 'creates a new guest when the match is rejected',
      (tester) async {
        final guestId = guestRepository.addGuest(
          'Alex',
          'Guest',
          'alex@example.com',
          null,
        );
        final reservationRepository = _FakeReservationRepository();
        await tester.pumpWidget(
          _buildForm(
            rooms: [_room(id: 1, capacity: 2)],
            numberOfGuests: 1,
            reservationRepository: reservationRepository,
            guestRepository: guestRepository,
          ),
        );

        await _fillGuestStage(tester, email: 'alex@example.com');
        await _goToRoomStage(tester);

        // Asked right after the guest data step, before the rooms.
        expect(find.text('Czy to ten sam gość?'), findsOneWidget);
        expect(find.text('Konfiguracja pokoi'), findsNothing);
        await tester.tap(
          find.text(useExistingGuest ? 'Tak' : 'Nie, dodaj nowego gościa'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Konfiguracja pokoi'), findsOneWidget);

        // Going back and forward again with the same contact doesn't ask
        // a second time.
        await tester.tap(find.text('Wstecz'));
        await tester.pumpAndSettle();
        await _goToRoomStage(tester);
        expect(find.text('Czy to ten sam gość?'), findsNothing);

        await _selectConfiguration(tester, BedConfigurations.single);
        await tester.tap(find.text('Dalej'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Zarezerwuj'));
        await tester.pumpAndSettle();

        expect(find.text('Czy to ten sam gość?'), findsNothing);
        expect(reservationRepository.addReservationCalls, 1);
        expect(
          reservationRepository.guestId,
          useExistingGuest ? guestId : isNull,
        );
      },
    );
  }

  for (final pickExisting in [true, false]) {
    testWidgets(
      pickExisting
          ? 'lets the user pick one of several guests sharing a contact'
          : 'adds a new guest when several guests share a contact',
      (tester) async {
        guestRepository.addGuest('Alex', 'Guest', 'family@example.com', null);
        final secondId = guestRepository.addGuest(
          'Sam',
          'Guest',
          'family@example.com',
          null,
        );
        final reservationRepository = _FakeReservationRepository();
        await tester.pumpWidget(
          _buildForm(
            rooms: [_room(id: 1, capacity: 2)],
            numberOfGuests: 1,
            reservationRepository: reservationRepository,
            guestRepository: guestRepository,
          ),
        );

        await _fillGuestStage(tester, email: 'family@example.com');
        await _goToRoomStage(tester);

        // Used to throw and leave the wizard stuck on the first step.
        expect(
          find.text('Znaleziono kilku gości z tym kontaktem'),
          findsOneWidget,
        );
        expect(find.text('Alex Guest'), findsOneWidget);
        expect(find.text('Sam Guest'), findsOneWidget);
        await tester.tap(
          find.text(pickExisting ? 'Sam Guest' : 'Nie, dodaj nowego gościa'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Konfiguracja pokoi'), findsOneWidget);

        await _selectConfiguration(tester, BedConfigurations.single);
        await tester.tap(find.text('Dalej'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Zarezerwuj'));
        await tester.pumpAndSettle();

        expect(reservationRepository.addReservationCalls, 1);
        expect(reservationRepository.guestId, pickExisting ? secondId : isNull);
      },
    );
  }

  for (final useExtraBed in [true, false]) {
    testWidgets('passes extra bed selection $useExtraBed to the reservation', (
      tester,
    ) async {
      final room = _room(id: 1, capacity: 2, extraBed: true);
      final reservationRepository = _FakeReservationRepository();
      await tester.pumpWidget(
        _buildForm(
          rooms: [room],
          numberOfGuests: 2,
          reservationRepository: reservationRepository,
          guestRepository: guestRepository,
        ),
      );

      await _fillGuestStage(tester);
      await _goToRoomStage(tester);
      await _selectConfiguration(tester, BedConfigurations.twin);
      final extraBedSwitch = find.byType(Switch);
      await tester.ensureVisible(extraBedSwitch);
      if (useExtraBed) {
        await tester.tap(extraBedSwitch);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Dalej'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zarezerwuj'));
      await tester.pumpAndSettle();

      expect(reservationRepository.extraBeds[room], useExtraBed);
      // Default prices, 2 nights: 300 zł per room (+ 60 zł extra bed).
      expect(
        reservationRepository.totalGrosze,
        useExtraBed ? 2 * (30000 + 6000) : 2 * 30000,
      );
    });
  }

  testWidgets('shows an error when selected rooms are no longer available', (
    tester,
  ) async {
    final reservationRepository = _FakeReservationRepository()
      ..roomsStillAvailable = false;
    await tester.pumpWidget(
      _buildForm(
        rooms: [_room(id: 1, capacity: 2)],
        numberOfGuests: 1,
        reservationRepository: reservationRepository,
        guestRepository: guestRepository,
      ),
    );

    await _fillGuestStage(tester);
    await _goToRoomStage(tester);
    await _selectConfiguration(tester, BedConfigurations.single);
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zarezerwuj'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Pokój 1 jest już zajęty w tym terminie. Rezerwacja nie została '
        'zapisana. Zamknij okno i wyszukaj wolne pokoje jeszcze raz.',
      ),
      findsOneWidget,
    );
    expect(reservationRepository.addReservationCalls, 0);
    // The form stays open so nothing typed in is lost.
    expect(find.text('Zarezerwuj'), findsOneWidget);
  });

  test('rooms-taken message names every taken room', () {
    expect(
      roomsTakenMessage(['3', '12']),
      startsWith('Pokoje 3, 12 są już zajęte w tym terminie.'),
    );
  });

  Future<void> submitSingleRoomReservation(
    WidgetTester tester, {
    required _FakeReservationRepository reservationRepository,
    required _FakeEmailSender emailSender,
    String email = '',
  }) async {
    await tester.pumpWidget(
      _buildForm(
        rooms: [_room(id: 1, capacity: 2)],
        numberOfGuests: 1,
        reservationRepository: reservationRepository,
        guestRepository: guestRepository,
        emailSender: emailSender,
      ),
    );
    await _fillGuestStage(tester, email: email);
    await _goToRoomStage(tester);
    await _selectConfiguration(tester, BedConfigurations.single);
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zarezerwuj'));
    await tester.pumpAndSettle();
  }

  testWidgets('sends a confirmation e-mail after saving the reservation', (
    tester,
  ) async {
    final reservationRepository = _FakeReservationRepository();
    final emailSender = _FakeEmailSender();

    await submitSingleRoomReservation(
      tester,
      reservationRepository: reservationRepository,
      emailSender: emailSender,
      email: 'alex@example.com',
    );

    expect(reservationRepository.addReservationCalls, 1);
    expect(emailSender.sent, hasLength(1));
    final message = emailSender.sent.single;
    expect(message.to, 'alex@example.com');
    // The number returned by the repository goes into the e-mail.
    expect(message.subject, contains('nr 101'));
    expect(message.body, contains('Gość: Alex Guest'));
    expect(
      find.textContaining('Rezerwacja nr 101 została pomyślnie dodana.'),
      findsOneWidget,
    );
    expect(find.textContaining('Tryb testowy'), findsOneWidget);

    await tester.tap(find.text('Pokaż e-mail'));
    await tester.pumpAndSettle();
    expect(find.text('Podgląd e-maila do gościa'), findsOneWidget);
    expect(find.textContaining('Numer rezerwacji: 101'), findsOneWidget);
  });

  testWidgets('sends no e-mail when the guest gave no address', (tester) async {
    final reservationRepository = _FakeReservationRepository();
    final emailSender = _FakeEmailSender();

    await submitSingleRoomReservation(
      tester,
      reservationRepository: reservationRepository,
      emailSender: emailSender,
    );

    expect(reservationRepository.addReservationCalls, 1);
    expect(emailSender.sent, isEmpty);
    expect(find.text('Pokaż e-mail'), findsNothing);
  });

  testWidgets('a failed e-mail keeps the reservation and says so', (
    tester,
  ) async {
    final reservationRepository = _FakeReservationRepository();

    await submitSingleRoomReservation(
      tester,
      reservationRepository: reservationRepository,
      emailSender: _FakeEmailSender(fails: true),
      email: 'alex@example.com',
    );

    expect(reservationRepository.addReservationCalls, 1);
    expect(
      find.textContaining('Rezerwacja nr 101 została pomyślnie dodana.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Nie udało się wysłać potwierdzenia e-mail'),
      findsOneWidget,
    );
  });
}
