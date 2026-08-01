import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/turkish_strings.dart';

void main() {
  group('toLowerCaseTr', () {
    test('I harfi ı olur, İ harfi i olur', () {
      expect(toLowerCaseTr('IĞDIR'), 'ığdır');
      expect(toLowerCaseTr('İSTANBUL'), 'istanbul');
    });

    test('diğer karakterler standart küçülür', () {
      expect(toLowerCaseTr('ÇANKAYA'), 'çankaya');
    });
  });

  group('toUpperCaseTr', () {
    test('i harfi İ olur, ı harfi I olur', () {
      expect(toUpperCaseTr('istanbul'), 'İSTANBUL');
      expect(toUpperCaseTr('ığdır'), 'IĞDIR');
      // Standart toUpperCase 'Bildirimler' için 'BILDIRIMLER' üretirdi.
      expect(toUpperCaseTr('Bildirimler'), 'BİLDİRİMLER');
    });

    test('diğer karakterler standart büyür', () {
      expect(toUpperCaseTr('çankaya'), 'ÇANKAYA');
    });
  });

  group('containsTr', () {
    test('Türkçe harf duyarlı arama yapar', () {
      expect(containsTr('İstanbul', 'ist'), isTrue);
      expect(containsTr('Iğdır', 'ığd'), isTrue);
      expect(containsTr('Ankara', 'izmir'), isFalse);
    });
  });

  group('compareTr', () {
    test('ç harfi c ile d arasına sıralanır', () {
      expect(compareTr('Çankırı', 'Denizli'), lessThan(0));
      expect(compareTr('Çankırı', 'Corum olmayan'), greaterThan(0));
    });

    test('büyük/küçük harf bağımsızdır', () {
      expect(compareTr('ANKARA', 'ankara'), 0);
    });

    test('önek daha kısa olan önce gelir', () {
      expect(compareTr('Van', 'Vann'), lessThan(0));
    });
  });
}
