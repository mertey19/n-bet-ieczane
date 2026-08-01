import 'duty_pharmacy_import_result.dart';
import 'normalized_duty_pharmacy_record.dart';

/// Hedefe uygulama sonucu.
class ImportApplyResult {
  const ImportApplyResult({
    this.insertedCount = 0,
    this.updatedCount = 0,
    this.failedCount = 0,
    this.issues = const [],
  });

  final int insertedCount;
  final int updatedCount;
  final int failedCount;
  final List<ImportRowIssue> issues;
}

/// Normalize edilmiş kayıtları kalıcı hedefe (Supabase, bellek vb.) yazan
/// katman.
///
/// Sözleşme:
/// * Var olan kayıt güncellenir, yeni kayıt eklenir; çoğaltma yapılmaz.
/// * Tek kayıt hatası kalan kayıtların uygulanmasını durdurmaz.
/// * Kaynak hatası mevcut geçerli verileri silmez (toplu delete yok).
abstract interface class DutyPharmacyImportSink {
  Future<ImportApplyResult> apply(List<NormalizedDutyPharmacyRecord> records);
}

/// Test ve kuru çalıştırma (dry-run) için bellek içi sink.
class InMemoryDutyPharmacyImportSink implements DutyPharmacyImportSink {
  /// dutyMatchKey -> kayıt
  final Map<String, NormalizedDutyPharmacyRecord> store = {};

  @override
  Future<ImportApplyResult> apply(
    List<NormalizedDutyPharmacyRecord> records,
  ) async {
    var inserted = 0;
    var updated = 0;
    for (final record in records) {
      final key = record.dutyMatchKey;
      if (store.containsKey(key)) {
        updated++;
      } else {
        inserted++;
      }
      store[key] = record;
    }
    return ImportApplyResult(insertedCount: inserted, updatedCount: updated);
  }
}
