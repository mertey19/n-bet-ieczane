import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../errors/app_exception.dart';

/// Ortak ayarlarla yapılandırılmış bir [Dio] istemcisi üretir.
///
/// Günlükleme yalnızca debug derlemede açıktır ve gövde içeriği (olası
/// kişisel veri) loglanmaz.
Dio createDioClient({String? baseUrl}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? '',
      connectTimeout: AppConfig.requestTimeout,
      receiveTimeout: AppConfig.requestTimeout,
      sendTimeout: AppConfig.requestTimeout,
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        requestBody: false,
        responseBody: false,
        logPrint: (message) => debugPrint('[HTTP] $message'),
      ),
    );
  }
  return dio;
}

/// HTTP durum kodunu kullanıcıya doğru anlatılabilir hata türüne çevirir.
///
/// Teknik response body hiçbir zaman son kullanıcıya gösterilmez; yalnızca
/// tür üzerinden yerelleştirilmiş mesaj seçilir.
AppException mapHttpStatus(int? statusCode, [String? details]) {
  return switch (statusCode) {
    401 || 403 => UnauthorizedException(details),
    404 => NotFoundException(details),
    409 => ConflictException(details),
    422 => ValidationRejectedException(details),
    429 => RateLimitedException(details),
    _ => ServerException(statusCode: statusCode, details: details),
  };
}

/// [DioException] hatalarını uygulama hata türlerine çevirir.
AppException mapDioException(DioException exception) {
  switch (exception.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.connectionError:
      return NetworkException(exception.message);
    case DioExceptionType.badResponse:
      return mapHttpStatus(exception.response?.statusCode, exception.message);
    case DioExceptionType.cancel:
    case DioExceptionType.badCertificate:
    case DioExceptionType.unknown:
      return UnexpectedException(exception.message);
  }
}
