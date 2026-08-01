import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/config/app_config.dart';
import 'package:nobetci_eczanem/core/utils/data_freshness.dart';

void main() {
  const thresholds = FreshnessThresholds(
    freshMaxAge: Duration(minutes: 30),
    agingMaxAge: Duration(hours: 2),
  );

  DataFreshness of(Duration? age) =>
      freshnessForAge(age, thresholds: thresholds);

  group('freshnessForAge', () {
    test('0-30 dakika taze', () {
      expect(of(Duration.zero), DataFreshness.fresh);
      expect(of(const Duration(minutes: 30)), DataFreshness.fresh);
    });

    test('30 dakika - 2 saat eskiyor', () {
      expect(of(const Duration(minutes: 31)), DataFreshness.aging);
      expect(of(const Duration(hours: 2)), DataFreshness.aging);
    });

    test('2 saat üzeri eski', () {
      expect(of(const Duration(hours: 2, minutes: 1)), DataFreshness.stale);
      expect(of(const Duration(days: 3)), DataFreshness.stale);
    });

    test('bilinmeyen yaş unknown döner', () {
      expect(of(null), DataFreshness.unknown);
      expect(of(const Duration(minutes: -5)), DataFreshness.unknown);
    });

    test('eşikler config üzerinden yönetilir', () {
      expect(
        AppConfig.freshnessThresholds.freshMaxAge,
        const Duration(minutes: 30),
      );
      expect(
        AppConfig.freshnessThresholds.agingMaxAge,
        const Duration(hours: 2),
      );
    });
  });

  group('relativeAge', () {
    test('1 dakikadan az "az önce"', () {
      expect(
        relativeAge(const Duration(seconds: 40)).unit,
        RelativeUnit.justNow,
      );
    });

    test('dakika, saat ve gün birimleri', () {
      expect(relativeAge(const Duration(minutes: 12)), (
        unit: RelativeUnit.minutes,
        value: 12,
      ));
      expect(relativeAge(const Duration(hours: 3, minutes: 20)), (
        unit: RelativeUnit.hours,
        value: 3,
      ));
      expect(relativeAge(const Duration(days: 2, hours: 5)), (
        unit: RelativeUnit.days,
        value: 2,
      ));
    });
  });
}
