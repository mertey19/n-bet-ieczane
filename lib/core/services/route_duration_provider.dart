import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Gerçek rota süresi sağlayıcı soyutlaması.
///
/// Uygulama, harici bir rota API'si olmadan yolculuk süresi UYDURMAZ;
/// bu yüzden varsayılan uygulama her zaman `null` döndürür ve arayüz
/// yalnızca kuş uçuşu "yaklaşık mesafe" gösterir. OSRM, Google Directions
/// gibi bir sağlayıcı entegre edildiğinde bu arayüz uygulanır ve
/// `ETA_ENABLED=true` ile özellik açılır; ekran kodu değişmez.
abstract class RouteDurationProvider {
  Future<Duration?> estimateTravelDuration({
    required double fromLatitude,
    required double fromLongitude,
    required double toLatitude,
    required double toLongitude,
  });
}

/// Sağlayıcı yapılandırılmadığında kullanılan pasif uygulama.
class NoopRouteDurationProvider implements RouteDurationProvider {
  const NoopRouteDurationProvider();

  @override
  Future<Duration?> estimateTravelDuration({
    required double fromLatitude,
    required double fromLongitude,
    required double toLatitude,
    required double toLongitude,
  }) async {
    // ETA bayrağı açık olsa bile gerçek sağlayıcı yoksa süre üretilmez.
    return null;
  }
}

final routeDurationProvider = Provider<RouteDurationProvider>((ref) {
  return const NoopRouteDurationProvider();
});
