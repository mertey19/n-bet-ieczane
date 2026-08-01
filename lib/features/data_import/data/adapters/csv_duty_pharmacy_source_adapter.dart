import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_record_parser.dart';
import '../../domain/duty_pharmacy_source_adapter.dart';
import '../parsers/csv_table_parser.dart';
import 'json_file_duty_pharmacy_source_adapter.dart' show parseAndFilterRows;

/// Yönetici tarafından sağlanan CSV dosyasından okuyan adaptör.
///
/// İlk satır başlık olmalıdır; beklenen sütunlar için
/// `docs/import_examples/duty_pharmacies.example.csv` dosyasına bakın.
class CsvDutyPharmacySourceAdapter implements DutyPharmacySourceAdapter {
  CsvDutyPharmacySourceAdapter({
    required this._contentLoader,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Future<String> Function() _contentLoader;
  final DateTime Function() _clock;

  @override
  String get sourceId => 'csv_file';

  @override
  Future<DutyPharmacyImportResult> fetch({
    required DateTime date,
    String? city,
    String? district,
  }) async {
    final String content;
    try {
      content = await _contentLoader();
    } on Object catch (error) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        failedCount: 1,
        issues: [
          ImportRowIssue(rowNumber: 0, message: 'Dosya okunamadı: $error'),
        ],
      );
    }

    final rows = parseCsvWithHeader(content);
    if (rows.isEmpty) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        issues: const [
          ImportRowIssue(
            rowNumber: 0,
            message: 'CSV boş veya yalnızca başlık satırı içeriyor',
          ),
        ],
      );
    }

    final missingColumns = [
      for (final field in ImportFields.required)
        if (!rows.first.containsKey(field)) field,
    ];
    if (missingColumns.isNotEmpty) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        readCount: rows.length,
        failedCount: rows.length,
        issues: [
          ImportRowIssue(
            rowNumber: 0,
            message:
                'CSV başlığında zorunlu sütunlar eksik: ${missingColumns.join(', ')}',
          ),
        ],
      );
    }

    return parseAndFilterRows(
      rows,
      sourceId: sourceId,
      fetchedAt: _clock(),
      date: date,
      city: city,
      district: district,
    );
  }
}
