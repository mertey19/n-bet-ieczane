import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/data_import/domain/data_source_profile.dart';

const validYaml = '''
id: test_source
name: Test Source
enabled: true
format: rest
timezone: Europe/Istanbul
priority: 5
url_env: TEST_URL
token_env: TEST_TOKEN
root_path: data.items
field_mapping:
  external_id: id
  name: pharmacy_name
  city: province
  district: district
  address: address
  phone: phone
  latitude: lat
  longitude: lng
  duty_start: start_at
  duty_end: end_at
http:
  timeout_seconds: 9
  retries: 3
''';

void main() {
  group('parseDataSourceProfile', () {
    test('geçerli profil tüm alanlarıyla ayrıştırılır', () {
      final result = parseDataSourceProfile(validYaml);
      expect(result.isValid, isTrue);
      final profile = result.profile!;
      expect(profile.id, 'test_source');
      expect(profile.enabled, isTrue);
      expect(profile.priority, 5);
      expect(profile.urlEnv, 'TEST_URL');
      expect(profile.rootPath, 'data.items');
      expect(profile.fieldMapping['name'], 'pharmacy_name');
      expect(profile.http.timeoutSeconds, 9);
      expect(profile.http.retries, 3);
    });

    test('bilinmeyen kök alan çökertmez, uyarı üretir', () {
      final result = parseDataSourceProfile('$validYaml\nsurprise_field: 42\n');
      expect(result.isValid, isTrue);
      expect(
        result.issues.any((issue) => issue.contains('surprise_field')),
        isTrue,
      );
    });

    test('zorunlu id eksikse geçersizdir', () {
      final result = parseDataSourceProfile(
        validYaml.replaceFirst('id: test_source', 'id: ""'),
      );
      expect(result.isValid, isFalse);
      expect(result.issues.join(), contains('id'));
    });

    test('geçersiz format reddedilir', () {
      final result = parseDataSourceProfile(
        validYaml.replaceFirst('format: rest', 'format: xml'),
      );
      expect(result.isValid, isFalse);
    });

    test('field_mapping zorunlu hedef eksikse hata raporlanır', () {
      final result = parseDataSourceProfile(
        validYaml.replaceFirst('  name: pharmacy_name\n', ''),
      );
      expect(result.isValid, isFalse);
      expect(result.issues.join(), contains("'name'"));
    });

    test('bilinmeyen hedef alan hata sayılır', () {
      final result = parseDataSourceProfile(
        validYaml.replaceFirst(
          'field_mapping:',
          'field_mapping:\n  gizli_alan: x',
        ),
      );
      expect(result.isValid, isFalse);
      expect(result.issues.join(), contains('gizli_alan'));
    });

    test('bozuk YAML güvenli hata döner', () {
      final result = parseDataSourceProfile('id: [kapanmadi');
      expect(result.isValid, isFalse);
      expect(result.issues.single, contains('Geçersiz YAML'));
    });
  });

  group('saat dilimi uygulaması', () {
    final profile = parseDataSourceProfile(validYaml).profile!;

    test('offset içermeyen değere +03:00 eklenir', () {
      expect(
        profile.applyTimezoneIfNaive('2026-07-30T19:00:00'),
        '2026-07-30T19:00:00+03:00',
      );
    });

    test('offset içeren değere dokunulmaz', () {
      expect(
        profile.applyTimezoneIfNaive('2026-07-30T19:00:00+02:00'),
        '2026-07-30T19:00:00+02:00',
      );
      expect(
        profile.applyTimezoneIfNaive('2026-07-30T16:00:00Z'),
        '2026-07-30T16:00:00Z',
      );
    });

    test('mapRow eşleme + saat dilimini birlikte uygular', () {
      final mapped = profile.mapRow({
        'id': 'x1',
        'pharmacy_name': 'Profil Demo Eczanesi',
        'province': 'Ankara',
        'district': 'Çankaya',
        'address': 'Adres Mah. No:1',
        'start_at': '2026-07-30T19:00:00',
        'end_at': '2026-07-31T09:00:00',
      });
      expect(mapped['name'], 'Profil Demo Eczanesi');
      expect(mapped['duty_start'], '2026-07-30T19:00:00+03:00');
    });

    test('bilinmeyen timezone uyarı üretir ama profil geçerli kalır', () {
      final result = parseDataSourceProfile(
        validYaml.replaceFirst(
          'timezone: Europe/Istanbul',
          'timezone: Mars/Olympus',
        ),
      );
      expect(result.isValid, isTrue);
      expect(result.issues.join(), contains('Mars/Olympus'));
      expect(
        result.profile!.applyTimezoneIfNaive('2026-07-30T19:00:00'),
        '2026-07-30T19:00:00',
      );
    });
  });

  group('extractRowsByRootPath', () {
    test('nokta ayrılmış yol izlenir', () {
      final rows = extractRowsByRootPath({
        'data': {
          'items': [
            {'a': 1},
            {'a': 2},
          ],
        },
      }, 'data.items');
      expect(rows, hasLength(2));
    });

    test('kök dizi için yol boş bırakılabilir', () {
      final rows = extractRowsByRootPath([
        {'a': 1},
      ], null);
      expect(rows, hasLength(1));
    });

    test('yol bulunamazsa null döner', () {
      expect(extractRowsByRootPath({'data': {}}, 'data.items'), isNull);
    });
  });
}
