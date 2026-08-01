import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_import_sink.dart';
import '../../domain/duty_pharmacy_source_adapter.dart';
import '../../domain/normalized_duty_pharmacy_record.dart';

/// İçe aktarma akışının orkestratörü:
/// kaynak -> normalize -> doğrula -> parti içi tekrarları ele -> hedefe uygula.
///
/// UI bu servisi de çağırmaz; servis yönetici araçları (CLI, Edge Function)
/// ve testler tarafından kullanılır.
class DutyPharmacyImportService {
  const DutyPharmacyImportService({
    required this._adapter,
    required this._sink,
  });

  final DutyPharmacySourceAdapter _adapter;
  final DutyPharmacyImportSink _sink;

  Future<DutyPharmacyImportResult> run({
    required DateTime date,
    String? city,
    String? district,
    bool dryRun = false,
  }) async {
    final fetched = await _adapter.fetch(
      date: date,
      city: city,
      district: district,
    );

    final deduped = dedupeWithinBatch(fetched.records);
    var result = fetched.copyWith(
      records: deduped.records,
      validCount: deduped.records.length,
      skippedCount: fetched.skippedCount + deduped.duplicateCount,
      issues: [...fetched.issues, ...deduped.issues],
    );

    if (dryRun || result.records.isEmpty) return result;

    final applied = await _sink.apply(result.records);
    return result.copyWith(
      insertedCount: applied.insertedCount,
      updatedCount: applied.updatedCount,
      failedCount: result.failedCount + applied.failedCount,
      issues: [...result.issues, ...applied.issues],
    );
  }
}

class BatchDedupeResult {
  const BatchDedupeResult({
    required this.records,
    required this.duplicateCount,
    required this.issues,
  });

  final List<NormalizedDutyPharmacyRecord> records;
  final int duplicateCount;
  final List<ImportRowIssue> issues;
}

/// Aynı parti içinde tekrar eden nöbet kayıtlarını eler.
///
/// Anahtar, eczane eşleştirme anahtarı + nöbet başlangıcıdır; aynı eczanenin
/// farklı günlerdeki nöbetleri ayrı kayıt olarak korunur. İlk görülen kayıt
/// tutulur, tekrarlar atlanır ve raporlanır.
BatchDedupeResult dedupeWithinBatch(
  List<NormalizedDutyPharmacyRecord> records,
) {
  final seen = <String>{};
  final unique = <NormalizedDutyPharmacyRecord>[];
  final issues = <ImportRowIssue>[];
  var duplicates = 0;

  for (var index = 0; index < records.length; index++) {
    final record = records[index];
    if (seen.add(record.dutyMatchKey)) {
      unique.add(record);
    } else {
      duplicates++;
      issues.add(
        ImportRowIssue(
          rowNumber: index + 1,
          message:
              'Parti içinde tekrar eden kayıt atlandı: ${record.pharmacyName} '
              '(${record.city}/${record.district})',
          externalId: record.externalId.isEmpty ? null : record.externalId,
        ),
      );
    }
  }
  return BatchDedupeResult(
    records: unique,
    duplicateCount: duplicates,
    issues: issues,
  );
}
