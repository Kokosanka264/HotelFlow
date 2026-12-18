/// Checks for the guest's e-mail and phone fields, shared by the new
/// reservation form and the guest edit panel. Both fields are optional:
/// an empty field is always accepted.
library;

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _phonePattern = RegExp(r'^[0-9+().\-\s]{6,20}$');

String? validateOptionalEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isNotEmpty && !_emailPattern.hasMatch(email)) {
    return 'Wpisz poprawny adres e-mail.';
  }
  return null;
}

String? validateOptionalPhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isNotEmpty && !_phonePattern.hasMatch(phone)) {
    return 'Wpisz poprawny numer telefonu.';
  }
  return null;
}
