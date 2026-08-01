import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/phone_utils.dart';

void main() {
  group('primaryPhoneSegment', () {
    test('dahili bölümü atılır', () {
      expect(
        primaryPhoneSegment('0312 454 76 10 dahili 113'),
        '0312 454 76 10',
      );
      expect(primaryPhoneSegment('0312 454 76 10 / 113'), '0312 454 76 10');
      expect(
        primaryPhoneSegment('0312 454 76 10; 0312 454 76 11'),
        '0312 454 76 10',
      );
    });

    test('düz numara olduğu gibi döner', () {
      expect(primaryPhoneSegment('0312 454 76 10'), '0312 454 76 10');
    });

    test('normalize ile birlikte aranabilir numara üretir', () {
      expect(
        normalizePhoneNumber(primaryPhoneSegment('0312 454 76 10 dahili 2')),
        '03124547610',
      );
    });
  });
}
