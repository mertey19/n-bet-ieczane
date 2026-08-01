import 'dart:convert';

import '../data/adapters/csv_duty_pharmacy_source_adapter.dart';
import '../data/adapters/json_file_duty_pharmacy_source_adapter.dart';
import '../data/adapters/profile_duty_pharmacy_source_adapter.dart';
import '../data/import/duty_pharmacy_import_service.dart';
import '../domain/data_source_profile.dart';
import '../domain/duty_pharmacy_import_result.dart';
import '../domain/duty_pharmacy_import_sink.dart';
import '../domain/duty_pharmacy_source_adapter.dart';

/// CLI çıkış kodları.
abstract final class CliExitCodes {
  static const int ok = 0;

  /// Veri düzeyi hata: geçersiz kayıtlar veya başarısız aktarım.
  static const int dataError = 1;

  /// Yanlış kullanım (bilinmeyen komut/flag).
  static const int usage = 64;

  /// Dosya bulunamadı/okunamadı.
  static const int missingFile = 66;

  /// Ağ veya sunucu hatası.
  static const int network = 70;
}

/// CLI'nin dış dünya erişimleri; testlerde sahteleriyle değiştirilir.
class CliIo {
  const CliIo({
    required this.readFile,
    required this.fileExists,
    required this.out,
    required this.err,
    this.writeFile,
    this.httpPost,
    this.listProfilePaths,
    this.environment = const {},
    this.now,
  });

  final Future<String> Function(String path) readFile;
  final bool Function(String path) fileExists;
  final void Function(String line) out;
  final void Function(String line) err;
  final Future<void> Function(String path, String content)? writeFile;

  /// Edge Function'a gönderim; (durum kodu, gövde) döner.
  final Future<({int status, String body})> Function(
    String url,
    String token,
    String payload,
    Duration timeout,
  )?
  httpPost;

  /// `config/data_sources` altındaki profil dosyalarının yolları.
  final List<String> Function()? listProfilePaths;

  final Map<String, String> environment;
  final DateTime Function()? now;
}

class _Options {
  String? file;
  String? format;
  String? source;
  String? endpoint;
  String? token;
  String? jsonSummaryPath;
  DateTime? date;
  String? city;
  String? district;
  bool dryRun = false;
  bool verbose = false;
  bool quiet = false;
  int? maxRecords;
  int timeoutSeconds = 30;
  int retries = 0;
}

const String _usageText = '''
Nöbetçi Eczanem içe aktarma aracı

Kullanım:
  dart run tool/import_duty_pharmacies.dart <komut> [seçenekler]

Komutlar:
  validate   Dosyayı doğrula (hedefe yazmaz). Geçersiz kayıt varsa exit 1.
  import     İçe aktar. --dry-run ile yalnızca doğrular; --endpoint ile
             güvenli Edge Function üzerinden gönderir (admin JWT gerekir).
  status     Kaynak profillerini ve ortam hazırlığını özetler.
  help       Bu metni gösterir.

Seçenekler:
  --file <yol>          JSON/CSV girdi dosyası
  --format json|csv     Uzantıdan bağımsız biçim zorla
  --source <id>         config/data_sources/<id>.yaml profiliyle çalış
  --date YYYY-MM-DD     Nöbet günü filtresi (varsayılan: bugün)
  --city <il>           İl filtresi
  --district <ilçe>     İlçe filtresi
  --dry-run             Hedefe yazma
  --endpoint <url>      import-duty-pharmacies Edge Function adresi
  --token <jwt>         Admin JWT (yoksa DUTY_IMPORT_ADMIN_JWT ortamından)
  --json-summary <yol>  Özeti JSON olarak dosyaya yaz
  --max-records <n>     Bu sayıdan fazla geçerli kayıt varsa hata ver
  --timeout <sn>        HTTP zaman aşımı (varsayılan 30)
  --retries <n>         Gönderim tekrar sayısı (varsayılan 0)
  --verbose             Ayrıntılı çıktı
  --quiet               Yalnızca özet ve hatalar
  --help                Yardım

Örnekler:
  dart run tool/import_duty_pharmacies.dart validate --file data.json
  dart run tool/import_duty_pharmacies.dart import --file data.json --dry-run
  dart run tool/import_duty_pharmacies.dart import --source example_official_source --dry-run
  dart run tool/import_duty_pharmacies.dart status
''';

/// CLI giriş noktası; çıkış kodunu döndürür (process'i sonlandırmaz).
Future<int> runImportCli(List<String> args, CliIo io) async {
  if (args.isEmpty) {
    io.err('Komut gerekli. --help ile kullanım bilgisi alın.');
    return CliExitCodes.usage;
  }
  final command = args.first;
  final options = _Options();
  final parseError = _parseOptions(args.skip(1).toList(), options, io);
  if (parseError != null) {
    io.err(parseError);
    return CliExitCodes.usage;
  }
  if (command == 'help' || args.contains('--help')) {
    io.out(_usageText);
    return CliExitCodes.ok;
  }

  switch (command) {
    case 'validate':
      return _runValidate(options, io);
    case 'import':
      return _runImport(options, io);
    case 'status':
      return _runStatus(options, io);
    default:
      io.err("Bilinmeyen komut: '$command'. --help ile kullanım bilgisi alın.");
      return CliExitCodes.usage;
  }
}

String? _parseOptions(List<String> args, _Options options, CliIo io) {
  for (var i = 0; i < args.length; i++) {
    String? next() => i + 1 < args.length ? args[++i] : null;
    switch (args[i]) {
      case '--file':
        options.file = next();
      case '--format':
        options.format = next();
      case '--source':
        options.source = next();
      case '--endpoint':
        options.endpoint = next();
      case '--token':
        options.token = next();
      case '--json-summary':
        options.jsonSummaryPath = next();
      case '--date':
        final raw = next();
        final parsed = raw == null ? null : DateTime.tryParse(raw);
        if (parsed == null) return 'Geçersiz --date değeri: $raw';
        options.date = parsed;
      case '--city':
        options.city = next();
      case '--district':
        options.district = next();
      case '--dry-run':
        options.dryRun = true;
      case '--max-records':
        options.maxRecords = int.tryParse(next() ?? '');
        if (options.maxRecords == null) return 'Geçersiz --max-records değeri';
      case '--timeout':
        options.timeoutSeconds = int.tryParse(next() ?? '') ?? -1;
        if (options.timeoutSeconds <= 0) return 'Geçersiz --timeout değeri';
      case '--retries':
        options.retries = int.tryParse(next() ?? '') ?? -1;
        if (options.retries < 0) return 'Geçersiz --retries değeri';
      case '--verbose':
        options.verbose = true;
      case '--quiet':
        options.quiet = true;
      case '--help':
        break;
      default:
        return "Bilinmeyen seçenek: '${args[i]}'";
    }
  }
  return null;
}

Future<({DutyPharmacySourceAdapter? adapter, int? errorCode})> _buildAdapter(
  _Options options,
  CliIo io,
) async {
  if (options.source != null) {
    final path = 'config/data_sources/${options.source}.yaml';
    if (!io.fileExists(path)) {
      io.err('Kaynak profili bulunamadı: $path');
      return (adapter: null, errorCode: CliExitCodes.missingFile);
    }
    final parse = parseDataSourceProfile(await io.readFile(path));
    for (final issue in parse.issues) {
      io.err('profil: $issue');
    }
    final profile = parse.profile;
    if (profile == null) {
      return (adapter: null, errorCode: CliExitCodes.dataError);
    }
    if (!profile.enabled) {
      io.err(
        "Kaynak '${profile.id}' devre dışı (enabled: false); çalıştırılmadı.",
      );
      return (adapter: null, errorCode: CliExitCodes.dataError);
    }
    return (
      adapter: ProfileDutyPharmacySourceAdapter(
        profile: profile,
        environment: io.environment,
        fileLoader: io.readFile,
        clock: io.now,
      ),
      errorCode: null,
    );
  }

  final file = options.file;
  if (file == null) {
    io.err('--file veya --source gerekli.');
    return (adapter: null, errorCode: CliExitCodes.usage);
  }
  if (!io.fileExists(file)) {
    io.err('Dosya bulunamadı: $file');
    return (adapter: null, errorCode: CliExitCodes.missingFile);
  }
  final isCsv =
      options.format == 'csv' ||
      (options.format == null && file.toLowerCase().endsWith('.csv'));
  return (
    adapter: isCsv
        ? CsvDutyPharmacySourceAdapter(
            contentLoader: () => io.readFile(file),
            clock: io.now,
          )
        : JsonFileDutyPharmacySourceAdapter(
            contentLoader: () => io.readFile(file),
            clock: io.now,
          ),
    errorCode: null,
  );
}

Future<DutyPharmacyImportResult> _fetchAndDedupe(
  DutyPharmacySourceAdapter adapter,
  _Options options,
  CliIo io,
) async {
  final service = DutyPharmacyImportService(
    adapter: adapter,
    sink: InMemoryDutyPharmacyImportSink(),
  );
  // Saat her zaman CliIo üzerinden alınır; adapter'lardaki `clock: io.now`
  // ile aynı kaynağı paylaşmazsa gün sınırında filtre tutarsızlaşır.
  return service.run(
    date: options.date ?? (io.now?.call() ?? DateTime.now()),
    city: options.city,
    district: options.district,
    dryRun: true,
  );
}

Future<void> _report(
  DutyPharmacyImportResult result,
  _Options options,
  CliIo io,
) async {
  if (!options.quiet) {
    for (final issue in result.issues) {
      io.out('  ! $issue');
    }
    if (options.verbose) {
      for (final record in result.records) {
        io.out(
          '  + ${record.pharmacyName} (${record.city}/${record.district}) '
          '${record.dutyStart.toIso8601String()}',
        );
      }
    }
  }
  io.out(result.summary);

  final summaryPath = options.jsonSummaryPath;
  if (summaryPath != null && io.writeFile != null) {
    await io.writeFile!(
      summaryPath,
      jsonEncode({
        'sourceId': result.sourceId,
        'received': result.readCount,
        'valid': result.validCount,
        'inserted': result.insertedCount,
        'updated': result.updatedCount,
        'skipped': result.skippedCount,
        'failed': result.failedCount,
        'errors': [for (final issue in result.issues) issue.toString()],
      }),
    );
    if (!options.quiet) io.out('Özet yazıldı: $summaryPath');
  }
}

Future<int> _runValidate(_Options options, CliIo io) async {
  final built = await _buildAdapter(options, io);
  if (built.adapter == null) return built.errorCode!;
  final result = await _fetchAndDedupe(built.adapter!, options, io);
  await _report(result, options, io);

  if (options.maxRecords != null && result.validCount > options.maxRecords!) {
    io.err(
      'Geçerli kayıt sayısı sınırı aşıyor: '
      '${result.validCount} > ${options.maxRecords}',
    );
    return CliExitCodes.dataError;
  }
  // validate katıdır: tek geçersiz kayıt bile hata koduyla döner.
  return result.failedCount == 0 && result.validCount > 0
      ? CliExitCodes.ok
      : CliExitCodes.dataError;
}

Future<int> _runImport(_Options options, CliIo io) async {
  final built = await _buildAdapter(options, io);
  if (built.adapter == null) return built.errorCode!;
  final result = await _fetchAndDedupe(built.adapter!, options, io);
  await _report(result, options, io);

  if (options.maxRecords != null && result.validCount > options.maxRecords!) {
    io.err(
      'Geçerli kayıt sayısı sınırı aşıyor: '
      '${result.validCount} > ${options.maxRecords}',
    );
    return CliExitCodes.dataError;
  }
  if (result.validCount == 0) {
    io.err('Gönderilecek geçerli kayıt yok.');
    return CliExitCodes.dataError;
  }
  if (options.dryRun || options.endpoint == null) {
    if (options.endpoint == null && !options.dryRun) {
      io.out(
        'Not: --endpoint verilmediği için kuru çalıştırma yapıldı; '
        'gerçek yazma yalnızca güvenli Edge Function üzerinden olur.',
      );
    }
    return CliExitCodes.ok;
  }

  final token = options.token ?? io.environment['DUTY_IMPORT_ADMIN_JWT'] ?? '';
  if (token.isEmpty) {
    io.err('--token veya DUTY_IMPORT_ADMIN_JWT gerekli (değer loglanmaz).');
    return CliExitCodes.usage;
  }
  final post = io.httpPost;
  if (post == null) {
    io.err('HTTP gönderimi bu ortamda kullanılamıyor.');
    return CliExitCodes.network;
  }

  final payload = jsonEncode({
    'records': [
      for (final record in result.records)
        {
          'external_id': record.externalId.isEmpty ? null : record.externalId,
          'name': record.pharmacyName,
          'city': record.city,
          'district': record.district,
          'address': record.address,
          'phone': record.phone,
          'latitude': record.latitude,
          'longitude': record.longitude,
          'duty_start': record.dutyStart.toUtc().toIso8601String(),
          'duty_end': record.dutyEnd.toUtc().toIso8601String(),
        },
    ],
  });

  ({int status, String body})? response;
  Object? lastError;
  for (var attempt = 0; attempt <= options.retries; attempt++) {
    try {
      response = await post(
        options.endpoint!,
        token,
        payload,
        Duration(seconds: options.timeoutSeconds),
      );
      // Non-idempotent işlem: sunucuya ULAŞTIYSA yanıt ne olursa olsun
      // otomatik tekrar edilmez; yalnızca ağ hatasında yeniden denenir.
      break;
    } on Object catch (error) {
      lastError = error;
      if (attempt < options.retries && !options.quiet) {
        io.out('Gönderim hatası, tekrar deneniyor (${attempt + 1})...');
      }
    }
  }
  if (response == null) {
    io.err('Gönderim başarısız: $lastError');
    return CliExitCodes.network;
  }

  io.out('Sunucu yanıtı (HTTP ${response.status}):');
  io.out(response.body);
  return response.status >= 200 && response.status < 300
      ? CliExitCodes.ok
      : CliExitCodes.dataError;
}

Future<int> _runStatus(_Options options, CliIo io) async {
  io.out('Kaynak profilleri:');
  final paths = io.listProfilePaths?.call() ?? const [];
  if (paths.isEmpty) {
    io.out('  (config/data_sources altında profil yok)');
  }
  for (final path in paths) {
    final parse = parseDataSourceProfile(await io.readFile(path));
    final profile = parse.profile;
    if (profile == null) {
      io.out('  $path -> GEÇERSİZ (${parse.issues.join('; ')})');
      continue;
    }
    final urlReady =
        profile.urlEnv != null &&
        (io.environment[profile.urlEnv!] ?? '').isNotEmpty;
    io.out(
      '  ${profile.id}: '
      '${profile.enabled ? 'etkin' : 'devre dışı'}, '
      'öncelik=${profile.priority}, format=${profile.format}, '
      "url=${urlReady ? 'hazır' : 'ortamda tanımsız (${profile.urlEnv ?? '-'})'}",
    );
    if (options.verbose) {
      for (final issue in parse.issues) {
        io.out('    ! $issue');
      }
    }
  }
  final adminTokenReady =
      (io.environment['DUTY_IMPORT_ADMIN_JWT'] ?? '').isNotEmpty;
  io.out(
    'Admin JWT (DUTY_IMPORT_ADMIN_JWT): '
    '${adminTokenReady ? 'tanımlı' : 'tanımsız'}',
  );
  return CliExitCodes.ok;
}
