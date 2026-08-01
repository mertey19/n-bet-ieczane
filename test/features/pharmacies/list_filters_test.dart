import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/marker_clusterer.dart';
import 'package:nobetci_eczanem/features/location/domain/entities/user_location.dart';
import 'package:nobetci_eczanem/features/pharmacies/domain/usecases/pharmacy_list_utils.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime(2026, 7, 30, 12);

  group('applyListFilters', () {
    final verified = attachDistances([
      fakePharmacy(
        id: 'v',
        lastVerifiedAt: now.subtract(const Duration(hours: 1)),
      ),
    ], null).single;
    final unverified = attachDistances([
      fakePharmacy(id: 'u', isVerified: false),
    ], null).single;
    final staleRecord = attachDistances([
      fakePharmacy(
        id: 's',
        lastVerifiedAt: now.subtract(const Duration(days: 3)),
      ),
    ], null).single;
    final items = [verified, unverified, staleRecord];

    test('filtre kapalıyken liste aynen döner', () {
      final result = applyListFilters(
        items,
        const PharmacyListFilters(),
        now: now,
        verificationMaxAge: const Duration(hours: 24),
      );
      expect(result, hasLength(3));
    });

    test('yalnızca doğrulanmış filtresi', () {
      final result = applyListFilters(
        items,
        const PharmacyListFilters(onlyVerified: true),
        now: now,
        verificationMaxAge: const Duration(hours: 24),
      );
      expect(result.map((item) => item.pharmacy.id), ['v', 's']);
    });

    test('yalnızca güncel filtresi doğrulama yaşına bakar', () {
      final result = applyListFilters(
        items,
        const PharmacyListFilters(onlyFresh: true),
        now: now,
        verificationMaxAge: const Duration(hours: 24),
      );
      expect(result.single.pharmacy.id, 'v');
    });

    test('yalnızca favoriler filtresi', () {
      final result = applyListFilters(
        items,
        const PharmacyListFilters(onlyFavorites: true),
        favoriteIds: {'u'},
        now: now,
        verificationMaxAge: const Duration(hours: 24),
      );
      expect(result.single.pharmacy.id, 'u');
    });
  });

  group('filterPharmacies genişletilmiş arama', () {
    final items = attachDistances([
      fakePharmacy(
        id: 'a',
        name: 'Çınar Demo Eczanesi',
        phone: '0312 454 76 10',
      ),
      fakePharmacy(id: 'b', name: 'Umut Demo Eczanesi', district: 'Keçiören'),
    ], null);

    test('ilçe adıyla arama', () {
      expect(
        filterPharmacies(items, query: 'keçiören').single.pharmacy.id,
        'b',
      );
    });

    test('il adıyla arama', () {
      expect(filterPharmacies(items, query: 'ankara'), hasLength(2));
    });

    test('telefon rakamlarıyla arama', () {
      expect(filterPharmacies(items, query: '454 76').single.pharmacy.id, 'a');
    });

    test('kısa rakam dizisi telefonla eşleşmez (yanlış pozitif önlenir)', () {
      expect(filterPharmacies(items, query: '03'), isEmpty);
    });
  });

  group('geçersiz koordinat', () {
    test('mesafe hesaplanmaz ve kayıt listede kalır', () {
      final items = attachDistances([
        fakePharmacy(id: 'bad', latitude: 0, longitude: 0),
      ], const UserLocation(latitude: 39.9, longitude: 32.8));
      expect(items.single.distanceMeters, isNull);
    });
  });

  group('aynı koordinattaki kayıtlar yüksek zoomda gruplanır', () {
    test('exact koordinat grubu tek küme işaretçisi olur', () {
      const points = [
        ClusterPoint(latitude: 39.92, longitude: 32.85, data: 'a'),
        ClusterPoint(latitude: 39.92, longitude: 32.85, data: 'b'),
        ClusterPoint(latitude: 39.93, longitude: 32.86, data: 'c'),
      ];
      final clusters = clusterByGrid(points: points, zoom: 17);
      expect(clusters, hasLength(2));
      final overlapping = clusters.firstWhere((cluster) => cluster.isCluster);
      expect(overlapping.items, containsAll(['a', 'b']));
    });
  });
}
