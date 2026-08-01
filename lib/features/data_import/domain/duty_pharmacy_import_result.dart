import 'normalized_duty_pharmacy_record.dart';

/// Tek bir satır/kayıt için hata veya bilgi notu.
class ImportRowIssue {
  const ImportRowIssue({
    required this.rowNumber,
    required this.message,
    this.externalId,
  });

  /// 1 tabanlı satır numarası (CSV'de başlık satırı hariç veri sırası,
  /// JSON'da dizi sırası).
  final int rowNumber;
  final String message;
  final String? externalId;

  @override
  String toString() =>
      'Satır $rowNumber${externalId == null ? '' : ' ($externalId)'}: $message';
}

/// Bir içe aktarma çalışmasının özeti.
///
/// Adaptörün `fetch` aşamasında yalnızca okuma/doğrulama sayaçları dolar;
/// `insertedCount`/`updatedCount`/`skippedCount` hedefe (Supabase) uygulama
/// tamamlandığında doldurulur.
class DutyPharmacyImportResult {
  const DutyPharmacyImportResult({
    required this.sourceId,
    this.records = const [],
    this.readCount = 0,
    this.validCount = 0,
    this.insertedCount = 0,
    this.updatedCount = 0,
    this.skippedCount = 0,
    this.failedCount = 0,
    this.issues = const [],
  });

  final String sourceId;

  /// Doğrulamayı geçen normalize kayıtlar.
  final List<NormalizedDutyPharmacyRecord> records;

  final int readCount;
  final int validCount;
  final int insertedCount;
  final int updatedCount;
  final int skippedCount;
  final int failedCount;
  final List<ImportRowIssue> issues;

  DutyPharmacyImportResult copyWith({
    List<NormalizedDutyPharmacyRecord>? records,
    int? readCount,
    int? validCount,
    int? insertedCount,
    int? updatedCount,
    int? skippedCount,
    int? failedCount,
    List<ImportRowIssue>? issues,
  }) {
    return DutyPharmacyImportResult(
      sourceId: sourceId,
      records: records ?? this.records,
      readCount: readCount ?? this.readCount,
      validCount: validCount ?? this.validCount,
      insertedCount: insertedCount ?? this.insertedCount,
      updatedCount: updatedCount ?? this.updatedCount,
      skippedCount: skippedCount ?? this.skippedCount,
      failedCount: failedCount ?? this.failedCount,
      issues: issues ?? this.issues,
    );
  }

  /// İnsan okunur özet (CLI ve loglar için).
  String get summary =>
      'kaynak=$sourceId okunan=$readCount gecerli=$validCount '
      'eklenen=$insertedCount guncellenen=$updatedCount '
      'atlanan=$skippedCount hatali=$failedCount';
}
