import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/data_import/cli/import_cli.dart';

class _FakeIo {
  _FakeIo({
    Map<String, String> files = const {},
    this.environment = const {},
    this.postResponses = const [],
  }) : files = Map.of(files);

  final Map<String, String> files;
  final Map<String, String> environment;
  final List<({int status, String body})> postResponses;

  final List<String> outLines = [];
  final List<String> errLines = [];
  final Map<String, String> written = {};
  final List<String> postedPayloads = [];
  int postCalls = 0;
  int failingPosts = 0;

  CliIo build() => CliIo(
    readFile: (path) async {
      final content = files[path];
      if (content == null) throw Exception('okunamadı: $path');
      return content;
    },
    fileExists: (path) => files.containsKey(path),
    out: outLines.add,
    err: errLines.add,
    writeFile: (path, content) async => written[path] = content,
    environment: environment,
    listProfilePaths: () =>
        files.keys.where((k) => k.startsWith('config/')).toList()..sort(),
    httpPost: (url, token, payload, timeout) async {
      postCalls++;
      if (failingPosts > 0) {
        failingPosts--;
        throw Exception('bağlantı koptu');
      }
      postedPayloads.add(payload);
      return postResponses.isEmpty
          ? (status: 200, body: '{"success":true}')
          : postResponses[(postCalls - 1).clamp(0, postResponses.length - 1)];
    },
    now: () => DateTime(2026, 7, 30, 12),
  );
}

String validJson(int count) => jsonEncode([
  for (var i = 0; i < count; i++)
    {
      'external_id': 'cli-$i',
      'name': 'CLI Demo Eczanesi $i',
      'city': 'Ankara',
      'district': 'Çankaya',
      'address': 'CLI Mah. No:${i + 1}',
      'phone': '08505550000',
      'latitude': 39.9,
      'longitude': 32.8,
      'duty_start': '2026-07-30T00:00:00+03:00',
      'duty_end': '2026-07-31T00:00:00+03:00',
    },
]);

void main() {
  test('help komutu kullanım metnini basar ve 0 döner', () async {
    final io = _FakeIo();
    final code = await runImportCli(['help'], io.build());
    expect(code, CliExitCodes.ok);
    expect(io.outLines.join('\n'), contains('Kullanım'));
  });

  test('komut verilmezse usage (64) döner', () async {
    final io = _FakeIo();
    expect(await runImportCli([], io.build()), CliExitCodes.usage);
  });

  test('bilinmeyen seçenek usage (64) döner', () async {
    final io = _FakeIo(files: {'d.json': validJson(1)});
    expect(
      await runImportCli([
        'validate',
        '--file',
        'd.json',
        '--bilinmeyen',
      ], io.build()),
      CliExitCodes.usage,
    );
  });

  test('olmayan dosya missingFile (66) döner', () async {
    final io = _FakeIo();
    expect(
      await runImportCli(['validate', '--file', 'yok.json'], io.build()),
      CliExitCodes.missingFile,
    );
  });

  test('geçerli dosya validate 0 döner', () async {
    final io = _FakeIo(files: {'d.json': validJson(2)});
    final code = await runImportCli([
      'validate',
      '--file',
      'd.json',
    ], io.build());
    expect(code, CliExitCodes.ok);
    expect(io.outLines.last, contains('gecerli=2'));
  });

  test('hatalı satır içeren dosyada validate 1 döner', () async {
    final rows = jsonDecode(validJson(2)) as List;
    (rows[1] as Map)['city'] = 'Atlantis';
    final io = _FakeIo(files: {'d.json': jsonEncode(rows)});
    expect(
      await runImportCli(['validate', '--file', 'd.json'], io.build()),
      CliExitCodes.dataError,
    );
  });

  test('tamamen bozuk dosyada exit 1 ve satır hataları raporlanır', () async {
    final io = _FakeIo(files: {'d.json': '{"bozuk": true}'});
    final code = await runImportCli([
      'validate',
      '--file',
      'd.json',
    ], io.build());
    expect(code, CliExitCodes.dataError);
    expect(io.outLines.join('\n'), contains('dizi olmalı'));
  });

  test('import --dry-run başarılıysa 0 döner ve hedefe yazmaz', () async {
    final io = _FakeIo(files: {'d.json': validJson(3)});
    final code = await runImportCli([
      'import',
      '--file',
      'd.json',
      '--dry-run',
    ], io.build());
    expect(code, CliExitCodes.ok);
    expect(io.postCalls, 0);
  });

  test('--max-records aşılırsa 1 döner', () async {
    final io = _FakeIo(files: {'d.json': validJson(5)});
    expect(
      await runImportCli([
        'validate',
        '--file',
        'd.json',
        '--max-records',
        '3',
      ], io.build()),
      CliExitCodes.dataError,
    );
  });

  test('--json-summary özet dosyası üretir', () async {
    final io = _FakeIo(files: {'d.json': validJson(2)});
    await runImportCli([
      'validate',
      '--file',
      'd.json',
      '--json-summary',
      'out.json',
    ], io.build());
    final summary = jsonDecode(io.written['out.json']!) as Map<String, dynamic>;
    expect(summary['valid'], 2);
    expect(summary['failed'], 0);
  });

  test('endpoint gönderimi: 200 yanıtında 0 döner, token loglanmaz', () async {
    final io = _FakeIo(files: {'d.json': validJson(1)});
    final code = await runImportCli([
      'import',
      '--file',
      'd.json',
      '--endpoint',
      'https://ornek.local/f',
      '--token',
      'GIZLI-JWT',
    ], io.build());
    expect(code, CliExitCodes.ok);
    expect(io.postCalls, 1);
    final allOutput = [...io.outLines, ...io.errLines].join('\n');
    expect(allOutput.contains('GIZLI-JWT'), isFalse);
  });

  test('token yoksa usage döner ve gönderim yapılmaz', () async {
    final io = _FakeIo(files: {'d.json': validJson(1)});
    expect(
      await runImportCli([
        'import',
        '--file',
        'd.json',
        '--endpoint',
        'https://x.local',
      ], io.build()),
      CliExitCodes.usage,
    );
    expect(io.postCalls, 0);
  });

  test('ağ hatasında --retries kadar tekrar dener; hepsi düşerse 70', () async {
    final io = _FakeIo(files: {'d.json': validJson(1)})..failingPosts = 5;
    final code = await runImportCli([
      'import',
      '--file',
      'd.json',
      '--endpoint',
      'https://x.local',
      '--token',
      't',
      '--retries',
      '2',
    ], io.build());
    expect(code, CliExitCodes.network);
    expect(io.postCalls, 3); // 1 deneme + 2 tekrar
  });

  test('sunucuya ulaşan istek yanıt hatalı olsa bile tekrar edilmez', () async {
    final io = _FakeIo(
      files: {'d.json': validJson(1)},
      postResponses: const [(status: 500, body: '{"success":false}')],
    );
    final code = await runImportCli([
      'import',
      '--file',
      'd.json',
      '--endpoint',
      'https://x.local',
      '--token',
      't',
      '--retries',
      '3',
    ], io.build());
    expect(code, CliExitCodes.dataError);
    expect(io.postCalls, 1, reason: 'non-idempotent istek tekrar edilmemeli');
  });

  group('kaynak profili ile', () {
    final profileYaml = '''
id: test_kaynak
name: Test Kaynak
enabled: true
format: json
timezone: Europe/Istanbul
url_env: TEST_KAYNAK_DOSYA
field_mapping:
  external_id: id
  name: name
  city: city
  district: district
  address: address
  duty_start: duty_start
  duty_end: duty_end
''';

    test('etkin profil dosyadan okur ve doğrular', () async {
      final io = _FakeIo(
        files: {
          'config/data_sources/test_kaynak.yaml': profileYaml,
          'veri.json': validJson(2),
        },
        environment: {'TEST_KAYNAK_DOSYA': 'veri.json'},
      );
      final code = await runImportCli([
        'import',
        '--source',
        'test_kaynak',
        '--dry-run',
      ], io.build());
      expect(code, CliExitCodes.ok);
      expect(io.outLines.join('\n'), contains('gecerli=2'));
    });

    test('devre dışı profil çalıştırılmaz', () async {
      final io = _FakeIo(
        files: {
          'config/data_sources/kapali.yaml': profileYaml.replaceFirst(
            'enabled: true',
            'enabled: false',
          ),
        },
      );
      final code = await runImportCli([
        'import',
        '--source',
        'kapali',
        '--dry-run',
      ], io.build());
      expect(code, CliExitCodes.dataError);
      expect(io.errLines.join('\n'), contains('devre dışı'));
    });

    test('status profilleri ve ortam hazırlığını özetler', () async {
      final io = _FakeIo(
        files: {'config/data_sources/test_kaynak.yaml': profileYaml},
      );
      final code = await runImportCli(['status'], io.build());
      expect(code, CliExitCodes.ok);
      final output = io.outLines.join('\n');
      expect(output, contains('test_kaynak'));
      expect(output, contains('etkin'));
      expect(output, contains('tanımsız'));
    });
  });
}
