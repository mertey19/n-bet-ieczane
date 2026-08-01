import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/phone_utils.dart';

void main() {
  group('normalizePhoneNumber', () {
    test('boşluk ve ayraçları temizler', () {
      expect(normalizePhoneNumber('0312 454 76 10'), '03124547610');
      expect(normalizePhoneNumber('(0312) 454-76-10'), '03124547610');
    });

    test('uluslararası önek korunur', () {
      expect(normalizePhoneNumber('+90 312 454 76 10'), '+903124547610');
    });

    test('boş girişte boş döner', () {
      expect(normalizePhoneNumber('   '), '');
    });
  });

  group('formatPhoneNumber', () {
    test('11 haneli ulusal numarayı biçimlendirir', () {
      expect(formatPhoneNumber('03124547610'), '0312 454 76 10');
    });

    test('+90 önekli numarayı biçimlendirir', () {
      expect(formatPhoneNumber('+903124547610'), '+90 312 454 76 10');
    });

    test('tanınmayan biçim olduğu gibi döner (veri uydurulmaz)', () {
      expect(formatPhoneNumber('112'), '112');
      expect(formatPhoneNumber('12345'), '12345');
    });
  });
}
