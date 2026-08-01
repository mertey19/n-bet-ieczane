import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/location/domain/entities/user_location.dart';
import 'package:nobetci_eczanem/features/pharmacies/domain/usecases/pharmacy_list_utils.dart';

import '../../helpers/fakes.dart';

void main() {
  const userLocation = UserLocation(latitude: 39.9334, longitude: 32.8597);

  final nearPharmacy = fakePharmacy(id: 'near', name: 'Umut Demo Eczanesi');
  final farPharmacy = fakePharmacy(
    id: 'far',
    name: 'Çınar Demo Eczanesi',
    latitude: 39.99,
    longitude: 32.90,
    district: 'Keçiören',
  );

  group('attachDistances', () {
    test('konum varsa mesafe hesaplanır', () {
      final items = attachDistances([nearPharmacy, farPharmacy], userLocation);
      expect(items.first.distanceMeters, closeTo(0, 1));
      expect(items.last.distanceMeters, greaterThan(5000));
    });

    test('konum yoksa mesafe null kalır', () {
      final items = attachDistances([nearPharmacy], null);
      expect(items.single.distanceMeters, isNull);
    });
  });

  group('sortPharmacies', () {
    test('mesafeye göre artan sıralar', () {
      final items = attachDistances([farPharmacy, nearPharmacy], userLocation);
      final sorted = sortPharmacies(items, PharmacySortMode.distance);
      expect(sorted.first.pharmacy.id, 'near');
    });

    test('mesafesi bilinmeyenler sona atılır', () {
      final withDistance = attachDistances([nearPharmacy], userLocation).single;
      final withoutDistance = attachDistances([farPharmacy], null).single;
      final sorted = sortPharmacies([
        withoutDistance,
        withDistance,
      ], PharmacySortMode.distance);
      expect(sorted.first.pharmacy.id, 'near');
      expect(sorted.last.distanceMeters, isNull);
    });

    test('ada göre Türkçe alfabeyle sıralar', () {
      final cinar = attachDistances([farPharmacy], null).single; // Çınar
      final umut = attachDistances([nearPharmacy], null).single; // Umut
      final sorted = sortPharmacies([umut, cinar], PharmacySortMode.name);
      expect(sorted.first.pharmacy.name, 'Çınar Demo Eczanesi');
    });

    test('nöbet bitişine göre sıralar', () {
      final earlyEnd = fakePharmacy(
        id: 'early',
        dutyEnd: DateTime(2026, 7, 30, 22),
      );
      final lateEnd = fakePharmacy(
        id: 'late',
        dutyEnd: DateTime(2026, 7, 31, 8, 30),
      );
      final sorted = sortPharmacies(
        attachDistances([lateEnd, earlyEnd], null),
        PharmacySortMode.dutyEnd,
      );
      expect(sorted.first.pharmacy.id, 'early');
    });

    test('girdi listesini değiştirmez', () {
      final items = attachDistances([farPharmacy, nearPharmacy], userLocation);
      sortPharmacies(items, PharmacySortMode.distance);
      expect(items.first.pharmacy.id, 'far');
    });
  });

  group('filterPharmacies', () {
    final items = attachDistances([nearPharmacy, farPharmacy], userLocation);

    test('ilçeye göre filtreler', () {
      final filtered = filterPharmacies(items, district: 'keçiören');
      expect(filtered.single.pharmacy.id, 'far');
    });

    test('ada göre Türkçe duyarlı arar', () {
      final filtered = filterPharmacies(items, query: 'ÇINAR');
      expect(filtered.single.pharmacy.id, 'far');
    });

    test('boş sorgu tüm listeyi döner', () {
      expect(filterPharmacies(items, query: '  ').length, 2);
    });
  });
}
