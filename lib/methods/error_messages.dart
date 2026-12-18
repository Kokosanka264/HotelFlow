/// Polish texts for validation errors thrown by the repositories.
///
/// The repositories (backend) throw `ArgumentError`s with English messages.
/// The UI must never show those directly, so it passes them through
/// [polishErrorMessage] before putting them on screen.
const Map<String, String> _knownMessages = {
  'Multiple guest records match the supplied email or phone number.':
      'Ten adres e-mail lub numer telefonu pasuje do kilku gości w bazie.',
  'Guest name and surname cannot be empty.':
      'Imię i nazwisko gościa nie mogą być puste.',
  'Prices must be valid non-negative amounts.':
      'Ceny muszą być poprawnymi kwotami (0 lub więcej).',
  'Reservation total cannot be negative.':
      'Suma rezerwacji nie może być ujemna.',
  'Invalid reservation data.': 'Nieprawidłowe dane rezerwacji.',
  'Invalid data error.': 'Nieprawidłowe dane.',
  'Check-out date must be after check-in date.':
      'Data wymeldowania musi być późniejsza niż data zameldowania.',
};

/// Returns a Polish message for [error]; unknown messages fall back to
/// [fallback] so English text never reaches the screen.
String polishErrorMessage(ArgumentError error, {required String fallback}) {
  final message = error.message?.toString().trim();
  return _knownMessages[message] ?? fallback;
}
