/// Production yapılandırma denetimi.
///
/// Kurallar:
/// * Production mock (demo) veriyle YALNIZCA `ALLOW_DEMO_DATA=true` açıkça
///   verilmişse açılabilir; sessiz fallback yoktur.
/// * Production'da localhost/geliştirme adresleri kullanılamaz.
/// * Seçilen kaynağın zorunlu yapılandırması eksikse açık hata üretilir.
///
/// Saf fonksiyondur; bootstrap gerçek [Env] değerleriyle, testler sahte
/// değerlerle çağırır. Hata listesi boş değilse uygulama veri ekranı yerine
/// yapılandırma hatası ekranı gösterir.
library;

import 'app_config.dart';

const List<String> _developmentHosts = ['localhost', '127.0.0.1', '10.0.2.2'];

bool _isDevelopmentUrl(String url) {
  final lower = url.toLowerCase();
  return _developmentHosts.any((host) => lower.contains(host));
}

List<String> validateProductionConfig({
  required AppEnvironment environment,
  required String requestedSource,
  required String supabaseUrl,
  required String supabaseAnonKey,
  required String remoteApiBaseUrl,
  required String izmirOpenApiUrl,
  required bool allowDemoData,
}) {
  if (environment != AppEnvironment.production) return const [];

  final errors = <String>[];
  switch (requestedSource) {
    case 'mock':
      if (!allowDemoData) {
        errors.add(
          'APP_DATA_SOURCE=mock production ortamında yalnızca '
          'ALLOW_DEMO_DATA=true ile açılabilir.',
        );
      }
    case 'supabase':
      if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
        errors.add(
          'SUPABASE_URL ve SUPABASE_ANON_KEY production için zorunludur.',
        );
      } else if (_isDevelopmentUrl(supabaseUrl)) {
        errors.add(
          'Production build localhost Supabase adresi kullanamaz '
          '($supabaseUrl).',
        );
      }
    case 'remote':
      if (remoteApiBaseUrl.isEmpty) {
        errors.add('REMOTE_API_BASE_URL production için zorunludur.');
      } else if (_isDevelopmentUrl(remoteApiBaseUrl)) {
        errors.add(
          'Production build localhost API adresi kullanamaz '
          '($remoteApiBaseUrl).',
        );
      }
    case 'izmir_open_api':
      final uri = Uri.tryParse(izmirOpenApiUrl);
      if (izmirOpenApiUrl.isEmpty) {
        errors.add('IZMIR_OPEN_API_URL production için zorunludur.');
      } else if (_isDevelopmentUrl(izmirOpenApiUrl)) {
        errors.add(
          'Production build localhost İzmir API adresi kullanamaz '
          '($izmirOpenApiUrl).',
        );
      } else if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'openapi.izmir.bel.tr' ||
          uri.path != '/api/ibb/nobetcieczaneler') {
        errors.add(
          'IZMIR_OPEN_API_URL resmî HTTPS endpoint olmalıdır: '
          'https://openapi.izmir.bel.tr/api/ibb/nobetcieczaneler',
        );
      }
    default:
      errors.add("Bilinmeyen APP_DATA_SOURCE değeri: '$requestedSource'.");
  }
  return errors;
}
