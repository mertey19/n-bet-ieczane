/// Derleme zamanı ortam değişkenleri.
///
/// Değerler `--dart-define` veya `--dart-define-from-file=.env` ile verilir.
/// Örnek anahtarlar için proje kökündeki `.env.example` dosyasına bakın.
/// Gizli servis anahtarları (service_role vb.) ASLA mobil uygulamaya konmaz;
/// burada yalnızca herkese açık (anon) anahtarlar okunur.
abstract final class Env {
  /// Uygulama ortamı: `development` | `staging` | `production`.
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// Production'da demo (mock) verinin AÇIKÇA etkinleştirilmesi.
  /// Varsayılan kapalıdır; production asla sessizce demo veriye düşmez.
  static const bool allowDemoData = bool.fromEnvironment('ALLOW_DEMO_DATA');

  /// Supabase proje URL'i (ör. https://xyz.supabase.co).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase herkese açık anon anahtarı. RLS politikaları ile korunur.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Nöbet verisi kaynağı:
  /// `mock` | `supabase` | `remote` | `izmir_open_api`.
  static const String dataSource = String.fromEnvironment(
    'APP_DATA_SOURCE',
    defaultValue: 'mock',
  );

  /// `remote` kaynağı seçildiğinde kullanılacak REST API kök adresi.
  static const String remoteApiBaseUrl = String.fromEnvironment(
    'REMOTE_API_BASE_URL',
  );

  /// İzmir Büyükşehir Belediyesi anonim nöbetçi eczane endpoint'i.
  static const String izmirOpenApiUrl = String.fromEnvironment(
    'IZMIR_OPEN_API_URL',
  );

  /// Harita sağlayıcısı: `osm` | `google`.
  static const String mapProvider = String.fromEnvironment(
    'MAP_PROVIDER',
    defaultValue: 'osm',
  );

  /// Karo sunucusu şablonu. Boşsa varsayılan OSM karo sunucusu kullanılır.
  /// Üretimde MapTiler/Stadia gibi lisanslı bir sağlayıcıya bu değişkenle,
  /// uygulama kodu değişmeden geçilebilir (docs/map_production.md).
  static const String mapTileUrl = String.fromEnvironment('MAP_TILE_URL');

  /// Yayımlanmış gizlilik politikası adresi; Ayarlar ekranındaki bağlantı.
  static const String privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
  );

  /// Tahmini yolculuk süresi özelliği. Gerçek bir rota sağlayıcısı
  /// yapılandırılmadan açılmamalıdır; aksi halde süre gösterilmez.
  static const bool etaEnabled = bool.fromEnvironment('ETA_ENABLED');
}
