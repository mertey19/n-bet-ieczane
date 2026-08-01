import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/duty_time_utils.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_duty_model.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_mapper.dart';

/// Gece nöbeti ve saat dilimi doğruluğu testleri.
///
/// Nöbet aktifliği tam DateTime karşılaştırmasıyla (epoch tabanlı) yapılır;
/// bu yüzden cihaz saat dilimi ne olursa olsun UTC ve yerel değerlerin
/// karışımı doğru sonuç verir.
void main() {
  group('19:00 - 09:00 gece nöbeti sınırları', () {
    // Türkiye saatiyle (UTC+3) 19:00 - ertesi gün 09:00.
    final start = DateTime.utc(2026, 7, 30, 16); // TR 19:00
    final end = DateTime.utc(2026, 7, 31, 6); // TR 09:00

    bool active(DateTime now) =>
        isWithinDutyWindow(start: start, end: end, now: now);

    test('başlamadan bir dakika önce aktif değildir', () {
      expect(active(DateTime.utc(2026, 7, 30, 15, 59)), isFalse);
    });

    test('başladıktan bir dakika sonra aktiftir', () {
      expect(active(DateTime.utc(2026, 7, 30, 16, 1)), isTrue);
    });

    test('bitmeden bir dakika önce aktiftir', () {
      expect(active(DateTime.utc(2026, 7, 31, 5, 59)), isTrue);
    });

    test('bittikten bir dakika sonra aktif değildir', () {
      expect(active(DateTime.utc(2026, 7, 31, 6, 1)), isFalse);
    });

    test('gece yarısı sınırında aktiftir', () {
      // TR gece yarısı = 21:00 UTC
      expect(active(DateTime.utc(2026, 7, 30, 21)), isTrue);
      expect(active(DateTime.utc(2026, 7, 30, 20, 59, 59)), isTrue);
    });

    test('farklı cihaz saat dilimi sonucu değiştirmez', () {
      // Aynı an, yerel temsille (test ortamının dilimi ne olursa olsun
      // epoch karşılaştırması kullanılır).
      final sameInstantLocal = DateTime.utc(2026, 7, 30, 20).toLocal();
      expect(active(sameInstantLocal), isTrue);
    });
  });

  group('saat kontrolü tam DateTime ile yapılır (now.hour tuzağı yok)', () {
    test(
      'nöbet saatinden büyük saatli ama önceki güne ait an aktif değildir',
      () {
        final start = DateTime(2026, 7, 30, 19);
        final end = DateTime(2026, 7, 31, 9);
        // Saat 23:00 ama BİR GÜN ÖNCE: yalnızca saat karşılaştıran hatalı
        // mantık true derdi.
        final dayBefore = DateTime(2026, 7, 29, 23);
        expect(
          isWithinDutyWindow(start: start, end: end, now: dayBefore),
          isFalse,
        );
      },
    );
  });

  group('backend timestamp -> görüntüleme dönüşümü', () {
    test('offsetli ISO metin yerel saate çevrilerek gösterilir', () {
      final model = PharmacyDutyModel.fromJson({
        'id': 'tz-1',
        'name': 'Saat Dilimi Demo Eczanesi',
        'phone': '0850 555 00 00',
        'address': 'Demo Mah. No: 1',
        'city': 'Ankara',
        'district': 'Çankaya',
        'latitude': 39.9,
        'longitude': 32.8,
        'duty_start': '2026-07-30T19:00:00+03:00',
        'duty_end': '2026-07-31T09:00:00+03:00',
        'last_verified_at': '2026-07-30T12:00:00Z',
      });
      final entity = model.toEntity();

      // Domain değerleri yerel dilimdedir ve mutlak an korunur.
      expect(entity.duty.start.isUtc, isFalse);
      expect(entity.duty.start.toUtc(), DateTime.utc(2026, 7, 30, 16));
      expect(entity.lastVerifiedAt!.toUtc(), DateTime.utc(2026, 7, 30, 12));

      // Aktiflik: TR 20:00 (17:00 UTC) anında nöbet süruyor.
      expect(
        entity.isOnDutyAt(DateTime.utc(2026, 7, 30, 17).toLocal()),
        isTrue,
      );
    });

    test('saat bilgisi eksik/bozuksa kayıt güvenle reddedilir', () {
      expect(
        () => PharmacyDutyModel.fromJson({
          'id': 'tz-2',
          'name': 'Bozuk Demo Eczanesi',
          'phone': '0850 555 00 00',
          'address': 'Demo Mah. No: 1',
          'city': 'Ankara',
          'district': 'Çankaya',
          'latitude': 39.9,
          'longitude': 32.8,
          'duty_start': 'gecersiz-tarih',
          'duty_end': '2026-07-31T09:00:00+03:00',
        }),
        throwsFormatException,
      );
    });
  });
}
