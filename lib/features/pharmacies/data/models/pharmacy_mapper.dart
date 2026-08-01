import '../../domain/entities/pharmacy.dart';
import 'pharmacy_duty_model.dart';

/// Veri modeli ile domain varlığı arasındaki dönüşümler.
///
/// Backend timestamptz değerleri offset'li ISO metin olarak gelir ve Dart
/// bunları UTC olarak ayrıştırır. Karşılaştırmalar (isBefore/isAfter) epoch
/// tabanlı olduğu için zaten doğrudur; ancak GÖRÜNTÜLEME saatin cihazın
/// yerel dilimine çevrilmesini gerektirir. Bu yüzden domain varlığı her
/// zaman yerel saat taşır.
extension PharmacyDutyModelMapper on PharmacyDutyModel {
  Pharmacy toEntity() {
    return Pharmacy(
      id: id,
      name: name,
      phone: phone,
      address: address,
      city: city,
      district: district,
      location: GeoPoint(latitude: latitude, longitude: longitude),
      photoUrl: photoUrl,
      source: source,
      isVerified: isVerified,
      duty: DutyWindow(start: dutyStart.toLocal(), end: dutyEnd.toLocal()),
      lastVerifiedAt: lastVerifiedAt?.toLocal(),
    );
  }
}

/// Favorilerin çevrimdışı saklanabilmesi için ters dönüşüm.
extension PharmacyEntityMapper on Pharmacy {
  PharmacyDutyModel toModel() {
    return PharmacyDutyModel(
      id: id,
      name: name,
      phone: phone,
      address: address,
      city: city,
      district: district,
      latitude: location.latitude,
      longitude: location.longitude,
      photoUrl: photoUrl,
      source: source,
      isVerified: isVerified,
      dutyStart: duty.start,
      dutyEnd: duty.end,
      lastVerifiedAt: lastVerifiedAt,
    );
  }
}
