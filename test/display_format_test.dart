import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/methods/display_format.dart';

void main() {
  const nbsp = ' ';

  group('money (grosze → Polish format)', () {
    test('groups thousands and uses a decimal comma and "zł"', () {
      expect(DisplayFormat.money(936000), '9${nbsp}360,00${nbsp}zł');
      expect(
        DisplayFormat.money(123456789),
        '1${nbsp}234${nbsp}567,89${nbsp}zł',
      );
    });

    test('small amounts', () {
      expect(DisplayFormat.money(0), '0,00${nbsp}zł');
      expect(DisplayFormat.money(5), '0,05${nbsp}zł');
      expect(DisplayFormat.money(30000), '300,00${nbsp}zł');
    });
  });

  group('name', () {
    test('capitalises each word, also after a hyphen', () {
      expect(DisplayFormat.name('amelia skurska'), 'Amelia Skurska');
      expect(DisplayFormat.name('anna-maria nowak'), 'Anna-Maria Nowak');
      expect(DisplayFormat.name('łucja żak'), 'Łucja Żak');
    });

    test('keeps the rest of the word as typed', () {
      expect(DisplayFormat.name('McDonald'), 'McDonald');
      expect(DisplayFormat.name('  jan  '), 'Jan');
    });
  });

  group('phone', () {
    test('groups digits by three', () {
      expect(DisplayFormat.phone('76767676'), '767 676 76');
      expect(DisplayFormat.phone('600700800'), '600 700 800');
      expect(DisplayFormat.phone('600-700-800'), '600 700 800');
    });

    test('keeps the country code separate', () {
      expect(DisplayFormat.phone('+48123456789'), '+48 123 456 789');
      expect(DisplayFormat.phone('+48 600 700 800'), '+48 600 700 800');
    });

    test('leaves anything unusual unchanged', () {
      expect(DisplayFormat.phone('wew. 12'), 'wew. 12');
    });
  });
}
