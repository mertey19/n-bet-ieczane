/// Kullanıcının bildirebileceği bilgi hatası türleri.
enum ReportType {
  pharmacyClosed('pharmacy_closed'),
  wrongPhone('wrong_phone'),
  wrongAddress('wrong_address'),
  wrongLocation('wrong_location'),
  wrongDutyInfo('wrong_duty_info'),
  notInRegion('not_in_region'),
  duplicateEntry('duplicate_entry'),
  other('other');

  const ReportType(this.dbValue);

  /// Backend'de saklanan değer.
  final String dbValue;

  /// Bu türler serbest metin açıklaması olmadan anlamlandırılamaz;
  /// boş açıklamayla gönderime izin verilmez.
  bool get requiresDescription =>
      this == ReportType.duplicateEntry || this == ReportType.other;
}

/// Bilgi hatası bildirimi. Kişisel veri içermez; konum yalnızca kullanıcı
/// açıkça izin verdiyse eklenir.
class PharmacyReport {
  const PharmacyReport({
    required this.pharmacyId,
    required this.type,
    this.description,
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  final String pharmacyId;
  final ReportType type;
  final String? description;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'pharmacy_id': pharmacyId,
    'report_type': type.dbValue,
    'description': description,
    'latitude': latitude,
    'longitude': longitude,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}
