import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_duty_model.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_mapper.dart';

void main() {
  final json = <String, dynamic>{
    'id': 'abc-123',
    'name': 'Merkez Demo Eczanesi',
    'phone': '0850 555 10 40',
    'address': 'Demo Mah. Eczane Sok. No: 1',
    'city': 'Ankara',
    'district': 'Çankaya',
    'latitude': 39.9368,
    'longitude': 32.8649,
    'photo_url': null,
    'source': 'supabase',
    'is_verified': true,
    'duty_start': '2026-07-30T18:00:00.000',
    'duty_end': '2026-07-31T08:30:00.000',
  };

  test('API modelinden domain modele dönüşüm alanları korur', () {
    final model = PharmacyDutyModel.fromJson(json);
    final entity = model.toEntity();

    expect(entity.id, 'abc-123');
    expect(entity.name, 'Merkez Demo Eczanesi');
    expect(entity.location.latitude, 39.9368);
    expect(entity.location.longitude, 32.8649);
    expect(entity.isVerified, isTrue);
    expect(entity.duty.start, DateTime(2026, 7, 30, 18));
    expect(entity.duty.end, DateTime(2026, 7, 31, 8, 30));
  });

  test('varsayılanlar: source ve is_verified eksikse güvenli değer alır', () {
    final reduced = Map<String, dynamic>.from(json)
      ..remove('source')
      ..remove('is_verified')
      ..remove('photo_url');
    final model = PharmacyDutyModel.fromJson(reduced);
    expect(model.source, 'unknown');
    expect(model.isVerified, isFalse);
    expect(model.photoUrl, isNull);
  });

  test('entity -> model -> json gidiş dönüşü kayıpsızdır', () {
    final model = PharmacyDutyModel.fromJson(json);
    final roundTrip = model.toEntity().toModel();
    expect(roundTrip, model);
  });

  test('nöbet durumu doğru hesaplanır', () {
    final entity = PharmacyDutyModel.fromJson(json).toEntity();
    expect(entity.isOnDutyAt(DateTime(2026, 7, 30, 23)), isTrue);
    expect(entity.isOnDutyAt(DateTime(2026, 7, 30, 12)), isFalse);
    expect(entity.isDutyUpcomingAt(DateTime(2026, 7, 30, 12)), isTrue);
    expect(entity.isOnDutyAt(DateTime(2026, 7, 31, 9)), isFalse);
  });
}
