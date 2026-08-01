import 'dart:convert';

import '../../../../core/utils/turkish_strings.dart';
import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_record_parser.dart';
import '../../domain/duty_pharmacy_source_adapter.dart';
import '../../domain/normalized_duty_pharmacy_record.dart';

/// Yönetici tarafından sağlanan JSON dosyasından (veya metninden) okuyan
/// adaptör. Beklenen biçim için `docs/import_examples/duty_pharmacies.example.json`.
class JsonFileDutyPharmacySourceAdapter implements DutyPharmacySourceAdapter {
  JsonFileDutyPharmacySourceAdapter({
    required this._contentLoader,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Future<String> Function() _contentLoader;
  final DateTime Function() _clock;

  @override
  String get sourceId => 'json_file';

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

    final Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException catch (error) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        failedCount: 1,
        issues: [
          ImportRowIssue(
            rowNumber: 0,
            message: 'Geçersiz JSON: ${error.message}',
          ),
        ],
      );
    }
    if (decoded is! List) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        failedCount: 1,
        issues: const [
          ImportRowIssue(rowNumber: 0, message: 'JSON kökü bir dizi olmalı'),
        ],
      );
    }

    final rows = <Map<String, Object?>>[];
    final issues = <ImportRowIssue>[];
    for (var index = 0; index < decoded.length; index++) {
      final item = decoded[index];
      if (item is Map) {
        rows.add(Map<String, Object?>.from(item));
      } else {
        issues.add(
          ImportRowIssue(
            rowNumber: index + 1,
            message: 'Nesne bekleniyordu, ${item.runtimeType} bulundu',
          ),
        );
      }
    }

    final parsed = parseAndFilterRows(
      rows,
      sourceId: sourceId,
      fetchedAt: _clock(),
      date: date,
      city: city,
      district: district,
    );
    return parsed.copyWith(
      readCount: decoded.length,
      failedCount: parsed.failedCount + issues.length,
      issues: [...issues, ...parsed.issues],
    );
  }
}

/// Ham map satırlarını ayrıştırır, tarih/bölge filtreler ve sonucu üretir.
///
/// JSON ve CSV adaptörleri tarafından paylaşılır; tek bozuk satır aktarımı
/// durdurmaz, yalnızca raporlanır.
DutyPharmacyImportResult parseAndFilterRows(
  List<Map<String, Object?>> rows, {
  required String sourceId,
  required DateTime fetchedAt,
  required DateTime date,
  String? city,
  String? district,
}) {
  final records = <NormalizedDutyPharmacyRecord>[];
  final issues = <ImportRowIssue>[];
  var failed = 0;
  var skipped = 0;

  for (var index = 0; index < rows.length; index++) {
    final outcome = parseDutyPharmacyRow(
      rows[index],
      rowNumber: index + 1,
      source: sourceId,
      fetchedAt: fetchedAt,
    );
    issues.addAll(outcome.issues);
    final record = outcome.record;
    if (record == null) {
      failed++;
      continue;
    }
    if (city != null && toLowerCaseTr(record.city) != toLowerCaseTr(city)) {
      skipped++;
      continue;
    }
    if (district != null &&
        toLowerCaseTr(record.district) != toLowerCaseTr(district)) {
      skipped++;
      continue;
    }
    if (!_dutyWindowOverlapsDay(record, date)) {
      skipped++;
      continue;
    }
    records.add(record);
  }

  return DutyPharmacyImportResult(
    sourceId: sourceId,
    records: records,
    readCount: rows.length,
    validCount: records.length,
    skippedCount: skipped,
    failedCount: failed,
    issues: issues,
  );
}

/// Nöbet penceresi, verilen tarihin (yerel) takvim günüyle kesişiyor mu?
bool _dutyWindowOverlapsDay(
  NormalizedDutyPharmacyRecord record,
  DateTime date,
) {
  final local = date.toLocal();
  final dayStart = DateTime(local.year, local.month, local.day);
  final dayEnd = dayStart.add(const Duration(days: 1));
  return record.dutyStart.toLocal().isBefore(dayEnd) &&
      record.dutyEnd.toLocal().isAfter(dayStart);
}
