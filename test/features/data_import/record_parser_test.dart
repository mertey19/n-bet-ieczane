import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/data_import/domain/duty_pharmacy_record_parser.dart';

Map<String, Object?> validRow({Map<String, Object?> overrides = const {}}) {
  return {
    'external_id': 'ex-1',
    'name': 'Merkez Demo Eczanesi',
    'city': 'Ankara',
    'district': 'Çankaya',
    'address': 'Örnek Mahallesi, Test Caddesi No:1',
    'phone': '0312 000 00 00',
    'latitude': 39.92,
    'longitude': 32.85,
    'duty_start': '2026-07-30T19:00:00+03:00',
    'duty_end': '2026-07-31T09:00:00+03:00',
    ...overrides,
  };
}

RowParseOutcome parse(Map<String, Object?> row) => parseDutyPharmacyRow(
  row,
  rowNumber: 1,
  source: 'test',
  fetchedAt: DateTime.utc(2026, 7, 30, 12),
);

void main() {
  test('geçerli satır normalize kayda dönüşür', () {
    final outcome = parse(validRow());
    expect(outcome.isValid, isTrue);
    final record = outcome.record!;
    expect(record.pharmacyName, 'Merkez Demo Eczanesi');
    expect(record.city, 'Ankara');
    expect(record.phone, '03120000000');
    // +03:00 -> UTC dönüşümü
    expect(record.dutyStart, DateTime.utc(2026, 7, 30, 16));
    expect(record.dutyEnd, DateTime.utc(2026, 7, 31, 6));
    expect(record.source, 'test');
    expect(record.sourceReference, 'ex-1');
  });

  test('zorunlu alan eksikse kayıt reddedilir', () {
    final outcome = parse(validRow(overrides: {'name': ''}));
    expect(outcome.isValid, isFalse);
    expect(outcome.issues.single.message, contains('name'));
  });

  test('bilinmeyen il reddedilir', () {
    final outcome = parse(validRow(overrides: {'city': 'Atlantis'}));
    expect(outcome.isValid, isFalse);
    expect(outcome.issues.single.message, contains('Bilinmeyen il'));
  });

  test('il adı Türkçe harf duyarlı eşleşir ve kanonik ada çevrilir', () {
    final outcome = parse(validRow(overrides: {'city': 'ISPARTA'}));
    expect(outcome.isValid, isTrue);
    expect(outcome.record!.city, 'Isparta');
  });

  test('bitiş başlangıçtan önceyse reddedilir', () {
    final outcome = parse(
      validRow(
        overrides: {
          'duty_start': '2026-07-31T09:00:00+03:00',
          'duty_end': '2026-07-30T19:00:00+03:00',
        },
      ),
    );
    expect(outcome.isValid, isFalse);
  });

  test('48 saatten uzun pencere reddedilir', () {
    final outcome = parse(
      validRow(
        overrides: {
          'duty_start': '2026-07-30T00:00:00+03:00',
          'duty_end': '2026-08-05T00:00:00+03:00',
        },
      ),
    );
    expect(outcome.isValid, isFalse);
    expect(outcome.issues.single.message, contains('48'));
  });

  test('geçersiz tarih biçimi reddedilir', () {
    final outcome = parse(validRow(overrides: {'duty_start': '30/07/2026'}));
    expect(outcome.isValid, isFalse);
  });

  test('geçersiz koordinat kaydı düşürmez, koordinat atılır', () {
    final outcome = parse(
      validRow(overrides: {'latitude': 250, 'longitude': 32.85}),
    );
    expect(outcome.isValid, isTrue);
    expect(outcome.record!.latitude, isNull);
    expect(outcome.record!.longitude, isNull);
    expect(outcome.issues.single.message, contains('koordinat'));
  });

  test('(0,0) koordinatı geçersiz sayılır', () {
    final outcome = parse(validRow(overrides: {'latitude': 0, 'longitude': 0}));
    expect(outcome.isValid, isTrue);
    expect(outcome.record!.latitude, isNull);
  });

  test('string sayılar ve virgüllü ondalık desteklenir', () {
    final outcome = parse(
      validRow(overrides: {'latitude': '39,92', 'longitude': '32.85'}),
    );
    expect(outcome.record!.latitude, closeTo(39.92, 0.001));
  });

  test('geçersiz telefon kaydı düşürmez, telefon atılır', () {
    final outcome = parse(validRow(overrides: {'phone': '12'}));
    expect(outcome.isValid, isTrue);
    expect(outcome.record!.phone, isNull);
  });

  group('eşleştirme anahtarları', () {
    test('external_id varsa kaynak+id kullanılır', () {
      final record = parse(validRow()).record!;
      expect(record.pharmacyMatchKey, 'ext:test:ex-1');
    });

    test(
      'external_id yoksa ad tek başına değil; şehir/ilçe/telefon birleşimi',
      () {
        final record = parse(validRow(overrides: {'external_id': ''})).record!;
        expect(record.pharmacyMatchKey, contains('ankara'));
        expect(record.pharmacyMatchKey, contains('çankaya'));
        expect(record.pharmacyMatchKey, contains('merkez demo eczanesi'));
        expect(record.pharmacyMatchKey, contains('03120000000'));
      },
    );

    test('aynı eczanenin farklı günlerdeki nöbetleri farklı anahtardır', () {
      final first = parse(validRow()).record!;
      final second = parse(
        validRow(
          overrides: {
            'duty_start': '2026-08-01T19:00:00+03:00',
            'duty_end': '2026-08-02T09:00:00+03:00',
          },
        ),
      ).record!;
      expect(first.pharmacyMatchKey, second.pharmacyMatchKey);
      expect(first.dutyMatchKey, isNot(second.dutyMatchKey));
    });
  });
}
