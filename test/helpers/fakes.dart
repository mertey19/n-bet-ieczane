import 'package:nobetci_eczanem/features/pharmacies/domain/entities/pharmacy.dart';

/// Testlerde kullanılan kurgusal eczane üreticisi.
Pharmacy fakePharmacy({
  String id = 'test-1',
  String name = 'Test Demo Eczanesi',
  String phone = '0850 555 10 40',
  String city = 'Ankara',
  String district = 'Çankaya',
  double latitude = 39.9334,
  double longitude = 32.8597,
  DateTime? dutyStart,
  DateTime? dutyEnd,
  DateTime? lastVerifiedAt,
  bool isVerified = true,
}) {
  return Pharmacy(
    id: id,
    name: name,
    phone: phone,
    address: 'Demo Mah. Eczane Sok. No: 1, $district / $city',
    city: city,
    district: district,
    location: GeoPoint(latitude: latitude, longitude: longitude),
    source: 'test',
    isVerified: isVerified,
    duty: DutyWindow(
      start: dutyStart ?? DateTime(2026, 7, 30),
      end: dutyEnd ?? DateTime(2026, 7, 31),
    ),
    lastVerifiedAt: lastVerifiedAt,
  );
}
