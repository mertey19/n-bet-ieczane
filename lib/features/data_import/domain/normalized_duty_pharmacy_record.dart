import '../../../core/utils/phone_utils.dart';
import '../../../core/utils/turkish_strings.dart';

/// Farklı kaynaklardan (REST, JSON, CSV, mock) gelen ham verinin ortak,
/// normalize edilmiş temsili.
///
/// UI bu modeli hiçbir zaman doğrudan görmez; kayıtlar önce doğrulanır,
/// sonra backend'e (Supabase) upsert edilir.
class NormalizedDutyPharmacyRecord {
  const NormalizedDutyPharmacyRecord({
    required this.externalId,
    required this.pharmacyName,
    required this.city,
    required this.district,
    required this.address,
    this.phone,
    this.latitude,
    this.longitude,
    required this.dutyStart,
    required this.dutyEnd,
    required this.source,
    this.sourceReference,
    required this.fetchedAt,
  });

  final String externalId;
  final String pharmacyName;
  final String city;
  final String district;
  final String address;
  final String? phone;
  final double? latitude;
  final double? longitude;

  /// UTC olarak saklanır; görüntüleme katmanı yerel saate çevirir.
  final DateTime dutyStart;
  final DateTime dutyEnd;

  final String source;
  final String? sourceReference;
  final DateTime fetchedAt;

  /// Eczaneyi eşleştirmek için kullanılan anahtar.
  ///
  /// Dış kaynak kimliği varsa `kaynak+externalId` yeterlidir; yoksa ad tek
  /// başına benzersiz sayılmaz, şehir/ilçe/ad/telefon birlikte kullanılır.
  String get pharmacyMatchKey {
    if (externalId.isNotEmpty) return 'ext:$source:$externalId';
    final phoneKey = normalizePhoneNumber(phone ?? '');
    return 'tr:${toLowerCaseTr(city)}|${toLowerCaseTr(district)}'
        '|${toLowerCaseTr(pharmacyName)}|$phoneKey';
  }

  /// Nöbet kaydını eşleştirmek için anahtar: aynı eczanenin farklı günlerdeki
  /// nöbetleri ayrı kayıtlardır.
  String get dutyMatchKey =>
      '$pharmacyMatchKey#${dutyStart.toUtc().toIso8601String()}';

  NormalizedDutyPharmacyRecord copyWith({
    double? Function()? latitude,
    double? Function()? longitude,
    String? Function()? phone,
  }) {
    return NormalizedDutyPharmacyRecord(
      externalId: externalId,
      pharmacyName: pharmacyName,
      city: city,
      district: district,
      address: address,
      phone: phone == null ? this.phone : phone(),
      latitude: latitude == null ? this.latitude : latitude(),
      longitude: longitude == null ? this.longitude : longitude(),
      dutyStart: dutyStart,
      dutyEnd: dutyEnd,
      source: source,
      sourceReference: sourceReference,
      fetchedAt: fetchedAt,
    );
  }
}
