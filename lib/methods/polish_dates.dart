/// Polish date wording used across the UI (no extra packages needed).
abstract final class PolishDates {
  static const List<String> monthNames = [
    'Styczeń',
    'Luty',
    'Marzec',
    'Kwiecień',
    'Maj',
    'Czerwiec',
    'Lipiec',
    'Sierpień',
    'Wrzesień',
    'Październik',
    'Listopad',
    'Grudzień',
  ];

  static const List<String> monthShort = [
    'sty',
    'lut',
    'mar',
    'kwi',
    'maj',
    'cze',
    'lip',
    'sie',
    'wrz',
    'paź',
    'lis',
    'gru',
  ];

  /// Month names as used after a day number: "1 grudnia".
  static const List<String> monthGenitive = [
    'stycznia',
    'lutego',
    'marca',
    'kwietnia',
    'maja',
    'czerwca',
    'lipca',
    'sierpnia',
    'września',
    'października',
    'listopada',
    'grudnia',
  ];

  /// Monday first, as in Polish calendars.
  static const List<String> weekdayShort = [
    'Pon.',
    'Wt.',
    'Śr.',
    'Czw.',
    'Pt.',
    'Sob.',
    'Niedz.',
  ];

  /// Monday first; [DateTime.weekday] 1 → index 0.
  static const List<String> weekdayFull = [
    'poniedziałek',
    'wtorek',
    'środa',
    'czwartek',
    'piątek',
    'sobota',
    'niedziela',
  ];

  /// "środa"
  static String weekday(DateTime date) => weekdayFull[date.weekday - 1];

  /// "Listopad 2026"
  static String monthTitle(DateTime date) =>
      '${monthNames[date.month - 1]} ${date.year}';

  /// "29 lis 2026" or, with [withYear] false, "29 lis".
  static String short(DateTime date, {bool withYear = true}) {
    final base = '${date.day} ${monthShort[date.month - 1]}';
    return withYear ? '$base ${date.year}' : base;
  }

  /// "1 grudnia 2026"
  static String long(DateTime date) =>
      '${date.day} ${monthGenitive[date.month - 1]} ${date.year}';

  /// "Wtorek, 1 grudnia 2026"
  static String dayTitle(DateTime date) {
    final name = weekday(date);
    return '${name[0].toUpperCase()}${name.substring(1)}, ${long(date)}';
  }

  /// "1 noc", "2 noce", "5 nocy", "22 noce", "12 nocy".
  static String nights(int count) {
    if (count == 1) {
      return '1 noc';
    }
    final lastDigit = count % 10;
    final lastTwo = count % 100;
    final few =
        lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14);
    return '$count ${few ? 'noce' : 'nocy'}';
  }
}
