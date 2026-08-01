import '../../../core/utils/geo_utils.dart';
import '../../../core/utils/phone_utils.dart';
import '../../location/data/turkey_provinces.dart';
import 'duty_pharmacy_import_result.dart';
import 'normalized_duty_pharmacy_record.dart';

/// Tek bir ham satırın ayrıştırma sonucu: kayıt üretilemediyse [record]
/// `null` kalır; uyarılar (ör. düşürülen koordinat) kayıt geçerliyken de
/// [issues] içinde raporlanır.
class RowParseOutcome {
  const RowParseOutcome({this.record, this.issues = const []});

  final NormalizedDutyPharmacyRecord? record;
  final List<ImportRowIssue> issues;

  bool get isValid => record != null;
}

/// JSON/CSV satırlarının ortak alan adları.
abstract final class ImportFields {
  static const externalId = 'external_id';
  static const name = 'name';
  static const city = 'city';
  static const district = 'district';
  static const address = 'address';
  static const phone = 'phone';
  static const latitude = 'latitude';
  static const longitude = 'longitude';
  static const dutyStart = 'duty_start';
  static const dutyEnd = 'duty_end';

  static const required = [name, city, district, address, dutyStart, dutyEnd];
}

/// En uzun kabul edilen nöbet penceresi; bunun üzeri veri hatası sayılır.
const Duration maxReasonableDutyWindow = Duration(hours: 48);

/// Ham bir map satırını doğrulayıp [NormalizedDutyPharmacyRecord] üretir.
///
/// Kurallar:
/// * Zorunlu alanlar boş olamaz; il, bilinen 81 ilden biri olmalıdır.
/// * Nöbet bitişi başlangıçtan sonra ve pencere makul uzunlukta olmalıdır.
/// * Geçersiz koordinat kaydı düşürmez; koordinat atılır ve uyarı yazılır.
/// * Geçersiz telefon kaydı düşürmez; telefon atılır ve uyarı yazılır.
RowParseOutcome parseDutyPharmacyRow(
  Map<String, Object?> row, {
  required int rowNumber,
  required String source,
  required DateTime fetchedAt,
}) {
  final issues = <ImportRowIssue>[];
  final externalId = _asTrimmedString(row[ImportFields.externalId]) ?? '';

  ImportRowIssue error(String message) => ImportRowIssue(
    rowNumber: rowNumber,
    message: message,
    externalId: externalId.isEmpty ? null : externalId,
  );

  final missing = [
    for (final field in ImportFields.required)
      if ((_asTrimmedString(row[field]) ?? '').isEmpty) field,
  ];
  if (missing.isNotEmpty) {
    return RowParseOutcome(
      issues: [error('Zorunlu alanlar eksik: ${missing.join(', ')}')],
    );
  }

  final name = _asTrimmedString(row[ImportFields.name])!;
  if (name.length < 2 || name.length > 200) {
    return RowParseOutcome(issues: [error('Eczane adı 2-200 karakter olmalı')]);
  }

  final cityRaw = _asTrimmedString(row[ImportFields.city])!;
  final province = provinceByName(cityRaw);
  if (province == null) {
    return RowParseOutcome(issues: [error('Bilinmeyen il: $cityRaw')]);
  }

  final district = _asTrimmedString(row[ImportFields.district])!;
  final address = _asTrimmedString(row[ImportFields.address])!;
  if (address.length < 5) {
    return RowParseOutcome(issues: [error('Adres çok kısa')]);
  }

  final dutyStart = _asDateTime(row[ImportFields.dutyStart]);
  final dutyEnd = _asDateTime(row[ImportFields.dutyEnd]);
  if (dutyStart == null || dutyEnd == null) {
    return RowParseOutcome(
      issues: [error('Nöbet tarihleri ISO 8601 biçiminde olmalı')],
    );
  }
  if (!dutyEnd.isAfter(dutyStart)) {
    return RowParseOutcome(
      issues: [error('Nöbet bitişi başlangıçtan sonra olmalı')],
    );
  }
  if (dutyEnd.difference(dutyStart) > maxReasonableDutyWindow) {
    return RowParseOutcome(
      issues: [
        error(
          'Nöbet penceresi ${maxReasonableDutyWindow.inHours} saatten uzun olamaz',
        ),
      ],
    );
  }

  var latitude = _asDouble(row[ImportFields.latitude]);
  var longitude = _asDouble(row[ImportFields.longitude]);
  final hasAnyCoordinate =
      row[ImportFields.latitude] != null || row[ImportFields.longitude] != null;
  if (hasAnyCoordinate && !isValidCoordinate(latitude, longitude)) {
    issues.add(
      ImportRowIssue(
        rowNumber: rowNumber,
        message: 'Geçersiz koordinat atlandı ($latitude, $longitude)',
        externalId: externalId.isEmpty ? null : externalId,
      ),
    );
    latitude = null;
    longitude = null;
  }

  String? phone = _asTrimmedString(row[ImportFields.phone]);
  if (phone != null && phone.isNotEmpty) {
    final normalized = normalizePhoneNumber(phone);
    if (normalized.replaceAll('+', '').length < 7) {
      issues.add(
        ImportRowIssue(
          rowNumber: rowNumber,
          message: 'Geçersiz telefon atlandı ($phone)',
          externalId: externalId.isEmpty ? null : externalId,
        ),
      );
      phone = null;
    } else {
      phone = normalized;
    }
  } else {
    phone = null;
  }

  return RowParseOutcome(
    record: NormalizedDutyPharmacyRecord(
      externalId: externalId,
      pharmacyName: name,
      city: province.name,
      district: district,
      address: address,
      phone: phone,
      latitude: latitude,
      longitude: longitude,
      dutyStart: dutyStart.toUtc(),
      dutyEnd: dutyEnd.toUtc(),
      source: source,
      sourceReference: externalId.isEmpty ? null : externalId,
      fetchedAt: fetchedAt,
    ),
    issues: issues,
  );
}

String? _asTrimmedString(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

double? _asDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim().replaceAll(',', '.'));
}

DateTime? _asDateTime(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString().trim());
}
