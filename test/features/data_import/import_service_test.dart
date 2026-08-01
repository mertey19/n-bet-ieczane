import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/data_import/data/adapters/csv_duty_pharmacy_source_adapter.dart';
import 'package:nobetci_eczanem/features/data_import/data/adapters/json_file_duty_pharmacy_source_adapter.dart';
import 'package:nobetci_eczanem/features/data_import/data/import/duty_pharmacy_import_service.dart';
import 'package:nobetci_eczanem/features/data_import/domain/duty_pharmacy_import_sink.dart';

final _date = DateTime(2026, 7, 30, 12);

Map<String, Object?> row(
  String id, {
  Map<String, Object?> overrides = const {},
}) {
  return {
    'external_id': id,
    'name': 'Demo Eczanesi $id',
    'city': 'Ankara',
    'district': 'Çankaya',
    'address': 'Örnek Mahallesi, Test Caddesi No:1',
    'phone': '03120000000',
    'latitude': 39.92,
    'longitude': 32.85,
    'duty_start': '2026-07-30T19:00:00+03:00',
    'duty_end': '2026-07-31T09:00:00+03:00',
    ...overrides,
  };
}

JsonFileDutyPharmacySourceAdapter jsonAdapter(List<Object?> items) {
  return JsonFileDutyPharmacySourceAdapter(
    contentLoader: () async => jsonEncode(items),
    clock: () => _date,
  );
}

void main() {
  group('JSON içe aktarma', () {
    test('geçerli kayıtlar okunur ve sayaçlar doğru hesaplanır', () async {
      final sink = InMemoryDutyPharmacyImportSink();
      final service = DutyPharmacyImportService(
        adapter: jsonAdapter([row('a'), row('b')]),
        sink: sink,
      );
      final result = await service.run(date: _date);

      expect(result.readCount, 2);
      expect(result.validCount, 2);
      expect(result.insertedCount, 2);
      expect(result.updatedCount, 0);
      expect(result.failedCount, 0);
      expect(sink.store, hasLength(2));
    });

    test('bozuk satır diğer kayıtları durdurmaz ve raporlanır', () async {
      final service = DutyPharmacyImportService(
        adapter: jsonAdapter([
          row('a'),
          row('b', overrides: {'city': 'Atlantis'}),
          'dizi elemanı nesne değil',
          row('c'),
        ]),
        sink: InMemoryDutyPharmacyImportSink(),
      );
      final result = await service.run(date: _date);

      expect(result.readCount, 4);
      expect(result.validCount, 2);
      expect(result.insertedCount, 2);
      expect(result.failedCount, 2);
      expect(result.issues, hasLength(2));
    });

    test('aynı kayıt ikinci kez gelirse güncellenir, çoğaltılmaz', () async {
      final sink = InMemoryDutyPharmacyImportSink();
      final first = DutyPharmacyImportService(
        adapter: jsonAdapter([row('a')]),
        sink: sink,
      );
      await first.run(date: _date);

      final second = DutyPharmacyImportService(
        adapter: jsonAdapter([
          row('a', overrides: {'address': 'Yeni Adres Caddesi No:9'}),
        ]),
        sink: sink,
      );
      final result = await second.run(date: _date);

      expect(result.insertedCount, 0);
      expect(result.updatedCount, 1);
      expect(sink.store, hasLength(1));
      expect(sink.store.values.single.address, 'Yeni Adres Caddesi No:9');
    });

    test('parti içi tekrar atlanır ve raporlanır', () async {
      final sink = InMemoryDutyPharmacyImportSink();
      final service = DutyPharmacyImportService(
        adapter: jsonAdapter([row('a'), row('a')]),
        sink: sink,
      );
      final result = await service.run(date: _date);

      expect(result.validCount, 1);
      expect(result.skippedCount, 1);
      expect(result.insertedCount, 1);
      expect(result.issues.single.message, contains('tekrar'));
    });

    test('şehir filtresi uygulanır', () async {
      final service = DutyPharmacyImportService(
        adapter: jsonAdapter([
          row('a'),
          row('b', overrides: {'city': 'İzmir', 'district': 'Konak'}),
        ]),
        sink: InMemoryDutyPharmacyImportSink(),
      );
      final result = await service.run(date: _date, city: 'izmir');
      expect(result.validCount, 1);
      expect(result.records.single.city, 'İzmir');
      expect(result.skippedCount, 1);
    });

    test('tarih penceresi dışındaki kayıtlar atlanır', () async {
      final service = DutyPharmacyImportService(
        adapter: jsonAdapter([
          row('a'),
          row(
            'b',
            overrides: {
              'duty_start': '2026-08-15T19:00:00+03:00',
              'duty_end': '2026-08-16T09:00:00+03:00',
            },
          ),
        ]),
        sink: InMemoryDutyPharmacyImportSink(),
      );
      final result = await service.run(date: _date);
      expect(result.validCount, 1);
      expect(result.skippedCount, 1);
    });

    test('dryRun hedefe yazmaz', () async {
      final sink = InMemoryDutyPharmacyImportSink();
      final service = DutyPharmacyImportService(
        adapter: jsonAdapter([row('a')]),
        sink: sink,
      );
      final result = await service.run(date: _date, dryRun: true);
      expect(result.validCount, 1);
      expect(result.insertedCount, 0);
      expect(sink.store, isEmpty);
    });

    test('geçersiz JSON kökü hata olarak raporlanır', () async {
      final adapter = JsonFileDutyPharmacySourceAdapter(
        contentLoader: () async => '{"not": "a list"}',
        clock: () => _date,
      );
      final result = await adapter.fetch(date: _date);
      expect(result.failedCount, 1);
      expect(result.issues.single.message, contains('dizi'));
    });
  });

  group('CSV içe aktarma', () {
    test('örnek biçim başarıyla okunur', () async {
      const csv =
          'external_id,name,city,district,address,phone,latitude,longitude,duty_start,duty_end\n'
          'ex-1,Merkez Demo Eczanesi,Ankara,Çankaya,"Örnek Mah, No:1",03120000000,39.92,32.85,2026-07-30T19:00:00+03:00,2026-07-31T09:00:00+03:00\n'
          'ex-2,Sağlık Demo Eczanesi,Ankara,Keçiören,"Örnek Mah, No:2",,,,2026-07-30T00:00:00+03:00,2026-07-31T00:00:00+03:00\n';
      final adapter = CsvDutyPharmacySourceAdapter(
        contentLoader: () async => csv,
        clock: () => _date,
      );
      final result = await adapter.fetch(date: _date);

      expect(result.readCount, 2);
      expect(result.validCount, 2);
      expect(result.records.first.address, 'Örnek Mah, No:1');
      expect(result.records.last.phone, isNull);
    });

    test('zorunlu sütun eksikse tüm dosya hatalı raporlanır', () async {
      final adapter = CsvDutyPharmacySourceAdapter(
        contentLoader: () async => 'name,city\nMerkez,Ankara\n',
        clock: () => _date,
      );
      final result = await adapter.fetch(date: _date);
      expect(result.validCount, 0);
      expect(result.issues.single.message, contains('sütun'));
    });

    test('bozuk satır atlanır, kalanlar işlenir', () async {
      const csv =
          'external_id,name,city,district,address,phone,latitude,longitude,duty_start,duty_end\n'
          'ex-1,Merkez Demo Eczanesi,Ankara,Çankaya,"Örnek Mah, No:1",,,,2026-07-30T19:00:00+03:00,2026-07-31T09:00:00+03:00\n'
          'ex-2,,Ankara,Keçiören,"Örnek Mah, No:2",,,,gecersiz,tarih\n';
      final adapter = CsvDutyPharmacySourceAdapter(
        contentLoader: () async => csv,
        clock: () => _date,
      );
      final result = await adapter.fetch(date: _date);
      expect(result.validCount, 1);
      expect(result.failedCount, 1);
    });
  });
}
