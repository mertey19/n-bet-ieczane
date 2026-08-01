import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/data_source_profile.dart';
import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_source_adapter.dart';
import '../parsers/csv_table_parser.dart';
import 'json_file_duty_pharmacy_source_adapter.dart' show parseAndFilterRows;

/// Konfigürasyon profiline göre çalışan kaynak adaptörü.
///
/// Ham veriyi (REST uç noktası veya yerel dosya) okur, profilin alan
/// eşlemesini ve saat dilimi düzeltmesini uygular, ardından standart
/// doğrulama/normalizasyon hattına verir. Böylece yeni kaynak = yeni YAML
/// profili; yeni kod değil.
class ProfileDutyPharmacySourceAdapter implements DutyPharmacySourceAdapter {
  ProfileDutyPharmacySourceAdapter({
    required this.profile,
    Map<String, String>? environment,
    this._fileLoader,
    this._dio,
    DateTime Function()? clock,
  }) : _environment = environment ?? const {},
       _clock = clock ?? DateTime.now;

  final DataSourceProfile profile;
  final Map<String, String> _environment;
  final Future<String> Function(String path)? _fileLoader;
  final Dio? _dio;
  final DateTime Function() _clock;

  @override
  String get sourceId => profile.id;

  @override
  Future<DutyPharmacyImportResult> fetch({
    required DateTime date,
    String? city,
    String? district,
  }) async {
    if (!profile.enabled) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        failedCount: 1,
        issues: const [
          ImportRowIssue(
            rowNumber: 0,
            message: 'Kaynak profili devre dışı (enabled: false)',
          ),
        ],
      );
    }

    final issues = <String>[];
    List<Map<String, Object?>>? rawRows;
    switch (profile.format) {
      case 'rest':
        final result = await _fetchRest();
        if (result.error != null) {
          return DutyPharmacyImportResult(
            sourceId: sourceId,
            failedCount: 1,
            issues: [ImportRowIssue(rowNumber: 0, message: result.error!)],
          );
        }
        rawRows = result.rows;
      case 'json':
        final loader = _fileLoader;
        if (loader == null) {
          return _configError('json biçimi için dosya yükleyici gerekli');
        }
        final path = _environment[profile.urlEnv ?? ''] ?? '';
        if (path.isEmpty) {
          return _configError(
            "Dosya yolu environment'ta yok (${profile.urlEnv})",
          );
        }
        final Object? decoded;
        try {
          decoded = jsonDecode(await loader(path));
        } on Object catch (error) {
          return _configError('Dosya okunamadı/geçersiz JSON: $error');
        }
        rawRows = extractRowsByRootPath(decoded, profile.rootPath);
      case 'csv':
        final loader = _fileLoader;
        if (loader == null) {
          return _configError('csv biçimi için dosya yükleyici gerekli');
        }
        final path = _environment[profile.urlEnv ?? ''] ?? '';
        if (path.isEmpty) {
          return _configError(
            "Dosya yolu environment'ta yok (${profile.urlEnv})",
          );
        }
        try {
          rawRows = parseCsvWithHeader(await loader(path));
        } on Object catch (error) {
          return _configError('CSV okunamadı: $error');
        }
      default:
        return _configError("Bilinmeyen format: '${profile.format}'");
    }

    if (rawRows == null) {
      return _configError(
        "Kayıt listesi bulunamadı (root_path: '${profile.rootPath ?? ''}')",
      );
    }

    // Alan eşlemesi: eksik kaynak alanları satır doğrulamasında yakalanır;
    // mapping hatası burada açıkça raporlanır.
    final mappedRows = <Map<String, Object?>>[];
    for (var i = 0; i < rawRows.length; i++) {
      final mapped = profile.mapRow(rawRows[i]);
      final allNull = mapped.values.every((value) => value == null);
      if (allNull) {
        issues.add(
          'Satır ${i + 1}: alan eşlemesi hiçbir değeri bulamadı '
          '(field_mapping kaynak alan adlarını kontrol edin)',
        );
        continue;
      }
      mappedRows.add(mapped);
    }

    final parsed = parseAndFilterRows(
      mappedRows,
      sourceId: sourceId,
      fetchedAt: _clock(),
      date: date,
      city: city,
      district: district,
    );
    return parsed.copyWith(
      readCount: rawRows.length,
      failedCount: parsed.failedCount + issues.length,
      issues: [
        for (final issue in issues)
          ImportRowIssue(rowNumber: 0, message: issue),
        ...parsed.issues,
      ],
    );
  }

  DutyPharmacyImportResult _configError(String message) {
    return DutyPharmacyImportResult(
      sourceId: sourceId,
      failedCount: 1,
      issues: [ImportRowIssue(rowNumber: 0, message: message)],
    );
  }

  Future<({List<Map<String, Object?>>? rows, String? error})>
  _fetchRest() async {
    final urlEnv = profile.urlEnv ?? '';
    final baseUrl = _environment[urlEnv] ?? '';
    if (baseUrl.isEmpty) {
      return (
        rows: null,
        error: "Kaynak URL'si environment'ta tanımlı değil ($urlEnv)",
      );
    }
    final token = profile.tokenEnv == null
        ? null
        : _environment[profile.tokenEnv!];
    final dio =
        _dio ??
        Dio(
          BaseOptions(
            connectTimeout: Duration(seconds: profile.http.timeoutSeconds),
            receiveTimeout: Duration(seconds: profile.http.timeoutSeconds),
          ),
        );

    Object? body;
    DioException? lastError;
    for (var attempt = 0; attempt <= profile.http.retries; attempt++) {
      try {
        final response = await dio.get<Object>(
          baseUrl,
          options: Options(
            headers: {
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          ),
        );
        body = response.data;
        lastError = null;
        break;
      } on DioException catch (error) {
        lastError = error;
      }
    }
    if (lastError != null) {
      return (
        rows: null,
        error:
            'Kaynak isteği başarısız '
            '(${lastError.response?.statusCode ?? lastError.type.name})',
      );
    }
    if (body is String) {
      try {
        body = jsonDecode(body);
      } on Object {
        return (rows: null, error: 'Kaynak yanıtı JSON değil');
      }
    }
    final rows = extractRowsByRootPath(body, profile.rootPath);
    if (rows == null) {
      return (
        rows: null,
        error: "Kayıt listesi bulunamadı (root_path: '${profile.rootPath}')",
      );
    }
    return (rows: rows, error: null);
  }
}
