import 'package:dio/dio.dart';

import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_source_adapter.dart';
import 'json_file_duty_pharmacy_source_adapter.dart' show parseAndFilterRows;

/// Resmi/izinli bir REST uç noktasından okuyan adaptör.
///
/// Beklenen sözleşme: `GET {baseUrl}{path}?date=YYYY-MM-DD&city=&district=`
/// yanıtı, JSON import biçimindeki nesnelerden oluşan bir dizi döndürür.
/// Uç nokta ve opsiyonel bearer token `.env` üzerinden verilir
/// (`DUTY_IMPORT_API_URL`, `DUTY_IMPORT_API_TOKEN`); izinsiz kaynaklara
/// bağlanılmaz.
class RestDutyPharmacySourceAdapter implements DutyPharmacySourceAdapter {
  RestDutyPharmacySourceAdapter({
    required String baseUrl,
    this._path = '/duty-pharmacies',
    String? bearerToken,
    Dio? dio,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 20),
               headers: {
                 if (bearerToken != null && bearerToken.isNotEmpty)
                   'Authorization': 'Bearer $bearerToken',
               },
             ),
           );

  final Dio _dio;
  final String _path;
  final DateTime Function() _clock;

  @override
  String get sourceId => 'rest';

  @override
  Future<DutyPharmacyImportResult> fetch({
    required DateTime date,
    String? city,
    String? district,
  }) async {
    final Object? body;
    try {
      final response = await _dio.get<Object>(
        _path,
        queryParameters: {
          'date': date.toIso8601String().substring(0, 10),
          'city': ?city,
          'district': ?district,
        },
      );
      body = response.data;
    } on DioException catch (error) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        failedCount: 1,
        issues: [
          ImportRowIssue(
            rowNumber: 0,
            message:
                'Kaynak isteği başarısız: '
                '${error.response?.statusCode ?? error.type.name}',
          ),
        ],
      );
    }

    if (body is! List) {
      return DutyPharmacyImportResult(
        sourceId: sourceId,
        failedCount: 1,
        issues: const [
          ImportRowIssue(
            rowNumber: 0,
            message: 'Kaynak yanıtı bir JSON dizisi olmalı',
          ),
        ],
      );
    }

    final rows = <Map<String, Object?>>[];
    final issues = <ImportRowIssue>[];
    for (var index = 0; index < body.length; index++) {
      final item = body[index];
      if (item is Map) {
        rows.add(Map<String, Object?>.from(item));
      } else {
        issues.add(
          ImportRowIssue(
            rowNumber: index + 1,
            message: 'Nesne bekleniyordu, ${item.runtimeType} bulundu',
          ),
        );
      }
    }

    final parsed = parseAndFilterRows(
      rows,
      sourceId: sourceId,
      fetchedAt: _clock(),
      date: date,
      city: city,
      district: district,
    );
    return parsed.copyWith(
      readCount: body.length,
      failedCount: parsed.failedCount + issues.length,
      issues: [...issues, ...parsed.issues],
    );
  }
}
