import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/datasources/mock_pharmacy_duty_data_source.dart';

void main() {
  final source = MockPharmacyDutyDataSource(
    delay: Duration.zero,
    clock: () => DateTime(2026, 7, 30, 22),
  );

  test('en az 12 kurgusal eczane üretir ve adlar demo içerir', () async {
    final models = await source.getDutyPharmacies(city: 'Ankara');
    expect(models.length, greaterThanOrEqualTo(12));
    for (final model in models) {
      expect(model.name, contains('Demo'));
      expect(model.city, 'Ankara');
      expect(model.source, 'mock');
    }
  });

  test('koordinatlar il merkezine göre üretilir', () async {
    final ankara = await source.getDutyPharmacies(city: 'Ankara');
    final izmir = await source.getDutyPharmacies(city: 'İzmir');
    expect(ankara.first.latitude, closeTo(39.93, 0.1));
    expect(izmir.first.latitude, closeTo(38.42, 0.1));
  });

  test('ilçe filtresi uygulanır', () async {
    final filtered = await source.getDutyPharmacies(
      city: 'Ankara',
      district: 'Çankaya',
    );
    expect(filtered, isNotEmpty);
    for (final model in filtered) {
      expect(model.district, 'Çankaya');
    }
  });

  test('bilinmeyen şehir boş liste döner', () async {
    final models = await source.getDutyPharmacies(city: 'Atlantis');
    expect(models, isEmpty);
  });

  test('saat 22:00 iken tüm nöbet pencereleri aktiftir', () async {
    final now = DateTime(2026, 7, 30, 22);
    final models = await source.getDutyPharmacies(city: 'Ankara');
    for (final model in models) {
      expect(
        !now.isBefore(model.dutyStart) && now.isBefore(model.dutyEnd),
        isTrue,
        reason: '${model.name} penceresi: ${model.dutyStart}-${model.dutyEnd}',
      );
    }
  });

  test('deterministiktir: aynı girdiyle aynı çıktı', () async {
    final first = await source.getDutyPharmacies(city: 'Ankara');
    final second = await source.getDutyPharmacies(city: 'Ankara');
    expect(first, second);
  });
}
