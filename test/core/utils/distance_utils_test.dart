import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/distance_utils.dart';

void main() {
  group('haversineDistanceMeters', () {
    test('aynı nokta için 0 döner', () {
      final distance = haversineDistanceMeters(
        startLatitude: 39.9334,
        startLongitude: 32.8597,
        endLatitude: 39.9334,
        endLongitude: 32.8597,
      );
      expect(distance, 0);
    });

    test('1 derece enlem farkı yaklaşık 111 km eder', () {
      final distance = haversineDistanceMeters(
        startLatitude: 39,
        startLongitude: 32,
        endLatitude: 40,
        endLongitude: 32,
      );
      expect(distance, closeTo(111195, 300));
    });

    test('simetriktir', () {
      final forward = haversineDistanceMeters(
        startLatitude: 41.0082,
        startLongitude: 28.9784,
        endLatitude: 39.9334,
        endLongitude: 32.8597,
      );
      final backward = haversineDistanceMeters(
        startLatitude: 39.9334,
        startLongitude: 32.8597,
        endLatitude: 41.0082,
        endLongitude: 28.9784,
      );
      expect(forward, closeTo(backward, 0.001));
    });

    test('İstanbul-Ankara arası yaklaşık 350 km', () {
      final distance = haversineDistanceMeters(
        startLatitude: 41.0082,
        startLongitude: 28.9784,
        endLatitude: 39.9334,
        endLongitude: 32.8597,
      );
      expect(distance / 1000, closeTo(350, 15));
    });
  });

  group('formatDistance', () {
    test('1 km altı metre olarak yazılır', () {
      expect(formatDistance(850), '850 m');
      expect(formatDistance(999.4), '999 m');
      expect(formatDistance(0), '0 m');
    });

    test('1 km ve üzeri kilometre olarak tek ondalıkla yazılır (tr)', () {
      expect(formatDistance(1000), '1,0 km');
      expect(formatDistance(2340), '2,3 km');
    });

    test('100 km üzeri ondalıksız yazılır', () {
      expect(formatDistance(132000), '132 km');
    });

    test('negatif değer 0 kabul edilir', () {
      expect(formatDistance(-5), '0 m');
    });

    test('en locale nokta kullanır', () {
      expect(formatDistance(2340, locale: 'en'), '2.3 km');
    });
  });
}
