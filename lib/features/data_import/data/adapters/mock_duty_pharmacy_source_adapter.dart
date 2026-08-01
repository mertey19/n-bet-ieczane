import '../../../pharmacies/data/datasources/mock_pharmacy_duty_data_source.dart';
import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_source_adapter.dart';
import '../../domain/normalized_duty_pharmacy_record.dart';

/// Uçtan uca içe aktarma akışını gerçek kaynak olmadan test etmek için
/// kurgusal kayıt üreten adaptör. Uygulamadaki mock veri kaynağıyla aynı
/// kurgusal seti kullanır; kayıtlar `source=mock` etiketiyle işaretlenir ve
/// asla gerçek nöbet verisi gibi sunulmaz.
class MockDutyPharmacySourceAdapter implements DutyPharmacySourceAdapter {
  MockDutyPharmacySourceAdapter({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _inner = MockPharmacyDutyDataSource(delay: Duration.zero, clock: clock);

  final DateTime Function() _clock;
  final MockPharmacyDutyDataSource _inner;

  @override
  String get sourceId => 'mock';

  @override
  Future<DutyPharmacyImportResult> fetch({
    required DateTime date,
    String? city,
    String? district,
  }) async {
    final models = await _inner.getDutyPharmacies(
      city: city ?? 'Ankara',
      district: district,
      date: date,
    );
    final fetchedAt = _clock();
    final records = [
      for (final model in models)
        NormalizedDutyPharmacyRecord(
          externalId: model.id,
          pharmacyName: model.name,
          city: model.city,
          district: model.district,
          address: model.address,
          phone: model.phone,
          latitude: model.latitude,
          longitude: model.longitude,
          dutyStart: model.dutyStart.toUtc(),
          dutyEnd: model.dutyEnd.toUtc(),
          source: sourceId,
          sourceReference: model.id,
          fetchedAt: fetchedAt,
        ),
    ];
    return DutyPharmacyImportResult(
      sourceId: sourceId,
      records: records,
      readCount: records.length,
      validCount: records.length,
    );
  }
}
