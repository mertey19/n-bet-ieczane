/// Uygulama genelinde kullanılan, kullanıcıya gösterilebilir hata türleri.
///
/// Veri ve servis katmanları platform/paket hatalarını bu türlere çevirir;
/// sunum katmanı `switch` ile yerelleştirilmiş mesaja dönüştürür. Teknik
/// ayrıntı (`details`) yalnızca geliştirme loglarında kullanılır, kullanıcıya
/// asla stack trace veya ham hata metni gösterilmez.
sealed class AppException implements Exception {
  const AppException([this.details]);

  /// Geliştirici günlükleri için teknik ayrıntı.
  final String? details;

  @override
  String toString() => '$runtimeType(${details ?? ''})';
}

/// İnternet bağlantısı yok veya sunucuya ulaşılamıyor.
final class NetworkException extends AppException {
  const NetworkException([super.details]);
}

/// Sunucu hatalı yanıt döndürdü.
final class ServerException extends AppException {
  const ServerException({this.statusCode, String? details}) : super(details);

  final int? statusCode;
}

/// Cihazın konum servisi (GPS) kapalı.
final class LocationServiceDisabledException extends AppException {
  const LocationServiceDisabledException();
}

/// Konum izni reddedildi. [permanent] true ise kalıcı olarak reddedilmiştir
/// ve kullanıcı ancak sistem ayarlarından izin verebilir.
final class LocationPermissionDeniedException extends AppException {
  const LocationPermissionDeniedException({this.permanent = false});

  final bool permanent;
}

/// İzin olmasına rağmen konum alınamadı (zaman aşımı vb.).
final class LocationUnavailableException extends AppException {
  const LocationUnavailableException([super.details]);
}

/// Seçili bölge için nöbetçi eczane bulunamadı.
final class NoResultsException extends AppException {
  const NoResultsException();
}

/// Henüz bir şehir/ilçe seçilmedi ve konum da alınamadı.
final class RegionNotSelectedException extends AppException {
  const RegionNotSelectedException();
}

/// Harici uygulama (telefon, harita vb.) açılamadı.
final class LaunchFailedException extends AppException {
  const LaunchFailedException([super.details]);
}

/// Çevrimdışı durumda gösterilecek önbellek verisi de yok.
final class CacheMissException extends AppException {
  const CacheMissException();
}

/// 401/403: oturum geçersiz veya işlem için yetki yok.
final class UnauthorizedException extends AppException {
  const UnauthorizedException([super.details]);
}

/// 404: istenen kayıt/uç nokta bulunamadı.
final class NotFoundException extends AppException {
  const NotFoundException([super.details]);
}

/// 409: kayıt çakışması (eşzamanlı değişiklik vb.).
final class ConflictException extends AppException {
  const ConflictException([super.details]);
}

/// 422: sunucu isteği anladı ancak veriyi kabul etmedi.
final class ValidationRejectedException extends AppException {
  const ValidationRejectedException([super.details]);
}

/// 429 / sunucu tarafı hız sınırı: kısa sürede çok fazla istek gönderildi.
final class RateLimitedException extends AppException {
  const RateLimitedException([super.details]);
}

/// Sınıflandırılamayan beklenmedik hata.
final class UnexpectedException extends AppException {
  const UnexpectedException([super.details]);
}
