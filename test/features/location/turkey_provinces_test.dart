import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/location/data/turkey_provinces.dart';

void main() {
  test('81 il tanımlıdır ve plaka kodları benzersizdir', () {
    expect(turkeyProvinces, hasLength(81));
    final plates = turkeyProvinces
        .map((province) => province.plateCode)
        .toSet();
    expect(plates, hasLength(81));
    expect(plates.reduce((a, b) => a < b ? a : b), 1);
    expect(plates.reduce((a, b) => a > b ? a : b), 81);
  });

  test('her ilin en az bir ilçesi vardır', () {
    for (final province in turkeyProvinces) {
      expect(province.districts, isNotEmpty, reason: province.name);
    }
  });

  group('provinceByName', () {
    test('Türkçe harf duyarlı eşleşir', () {
      expect(provinceByName('istanbul')?.plateCode, 34);
      expect(provinceByName('İSTANBUL')?.plateCode, 34);
      expect(provinceByName('ığdır')?.plateCode, 76);
    });

    test('bilinmeyen il null döner', () {
      expect(provinceByName('Atlantis'), isNull);
    });
  });

  group('nearestProvince', () {
    test('Eskişehir merkezine yakın nokta Eskişehir döner', () {
      expect(nearestProvince(39.78, 30.51).name, 'Eskişehir');
    });

    test('Ankara Kızılay civarı Ankara döner', () {
      expect(nearestProvince(39.92, 32.85).name, 'Ankara');
    });
  });
}
