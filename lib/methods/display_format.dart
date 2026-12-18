/// Display-only formatting (the database keeps the raw values).
abstract final class DisplayFormat {
  /// Non-breaking space: keeps "9 360,00 zł" on one line.
  static const String _nbsp = ' ';

  /// 936000 grosze → "9 360,00 zł" (Polish grouping and decimal comma).
  static String money(int grosze) {
    final negative = grosze < 0;
    final abs = grosze.abs();
    final zloty = (abs ~/ 100).toString();
    final cents = (abs % 100).toString().padLeft(2, '0');

    final grouped = StringBuffer();
    for (var i = 0; i < zloty.length; i++) {
      if (i > 0 && (zloty.length - i) % 3 == 0) {
        grouped.write(_nbsp);
      }
      grouped.write(zloty[i]);
    }
    return '${negative ? '-' : ''}$grouped,$cents${_nbsp}zł';
  }

  /// "1 rezerwacja", "2 rezerwacje", "5 rezerwacji", "22 rezerwacje".
  static String reservations(int count) {
    if (count == 1) {
      return '1 rezerwacja';
    }
    final lastDigit = count % 10;
    final lastTwo = count % 100;
    final few =
        lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14);
    return '$count ${few ? 'rezerwacje' : 'rezerwacji'}';
  }

  /// "amelia skurska" → "Amelia Skurska", "anna-maria" → "Anna-Maria".
  /// Only first letters are raised; the rest is left as typed (McDonald).
  static String name(String value) {
    final buffer = StringBuffer();
    var startOfWord = true;
    for (final char in value.trim().split('')) {
      buffer.write(startOfWord ? char.toUpperCase() : char);
      startOfWord = char == ' ' || char == '-';
    }
    return buffer.toString();
  }

  /// Groups digits by three for reading aloud:
  /// "76767676" → "767 676 76", "+48123456789" → "+48 123 456 789".
  /// Anything with characters other than digits, spaces, dashes, dots,
  /// brackets or a leading "+" is shown unchanged.
  static String phone(String value) {
    final trimmed = value.trim();
    if (!RegExp(r'^\+?[0-9\s\-.()]+$').hasMatch(trimmed)) {
      return trimmed;
    }
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return trimmed;
    }

    var prefix = '';
    var rest = digits;
    if (trimmed.startsWith('+') && digits.length > 9) {
      final codeLength = digits.length - 9;
      prefix = '+${digits.substring(0, codeLength)} ';
      rest = digits.substring(codeLength);
    }

    final groups = <String>[];
    for (var i = 0; i < rest.length; i += 3) {
      groups.add(rest.substring(i, i + 3 > rest.length ? rest.length : i + 3));
    }
    return '$prefix${groups.join(' ')}';
  }
}
