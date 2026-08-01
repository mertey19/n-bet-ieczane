import '../utils/data_freshness.dart';
import 'env.dart';

/// Uygulama ortamı.
enum AppEnvironment { development, staging, production }

/// Nöbet verisinin okunacağı kaynak türü.
enum DutyDataSourceKind { mock, supabase, remote, izmirOpenApi }

/// Desteklenen harita sağlayıcıları.
///
/// Uygulama harita katmanını soyutlar; şu an OpenStreetMap uygulanmıştır.
/// Google Maps desteği eklendiğinde `MAP_PROVIDER=google` ile seçilebilir.
enum MapProviderKind { openStreetMap, googleMaps }

/// Merkezi uygulama yapılandırması.
///
/// Uygulama adı, önbellek süreleri ve özellik bayrakları gibi tüm ayarlar
/// tek yerden yönetilir; widget'lar içinde sihirli sayı kullanılmaz.
abstract final class AppConfig {
  /// Uygulamanın çalışma adı. Yeniden adlandırma tek satırdan yapılır.
  static const String appName = 'Nöbetçi Eczanem';

  /// Gösterim amaçlı sürüm etiketi (pubspec.yaml ile eşleşir).
  static const String appVersion = '1.0.0';

  /// Önbellekteki nöbet listesinin "taze" sayılacağı süre. Bu süre içinde
  /// uygulama açılışta ağa çıkmadan önbellekten hızlı yanıt verir.
  static const Duration cacheTtl = Duration(minutes: 30);

  /// Liste verisinin kullanıcıya gösterilen güncellik eşikleri:
  /// 0-30 dk taze, 30 dk - 2 saat eskiyor, üzeri eski.
  static const FreshnessThresholds freshnessThresholds = FreshnessThresholds(
    freshMaxAge: Duration(minutes: 30),
    agingMaxAge: Duration(hours: 2),
  );

  /// Kayıt bazında "güncel" filtresi: son doğrulama bu yaştan eskiyse kayıt
  /// güncel sayılmaz.
  static const Duration recordVerificationMaxAge = Duration(hours: 24);

  /// Kullanıcı konumu ile seçili bölge merkezi arasındaki mesafe bu eşiği
  /// aşarsa bilgilendirme şeridi gösterilir.
  static const double regionMismatchThresholdKm = 150;

  /// Aynı eczaneye tekrar rapor göndermek için beklenmesi gereken süre
  /// (istemci tarafı; sunucu tarafı rate limit için Edge Function notlarına
  /// bakın).
  static const Duration reportCooldown = Duration(minutes: 10);

  /// Ağ istekleri için zaman aşımı.
  static const Duration requestTimeout = Duration(seconds: 15);

  /// Konum alma işlemi için zaman aşımı.
  static const Duration locationTimeout = Duration(seconds: 12);

  /// Mock veri kaynağının gerçekçi görünmesi için simüle edilen gecikme.
  static const Duration mockNetworkDelay = Duration(milliseconds: 450);

  /// Arama kutusu debounce süresi.
  static const Duration searchDebounce = Duration(milliseconds: 300);

  /// Gece Acil Modu'nda gösterilecek en yakın eczane sayısı.
  static const int emergencyPharmacyCount = 3;

  /// Bölge seçiminde saklanacak "son kullanılanlar" sayısı.
  static const int maxRecentRegions = 5;

  /// Varsayılan OpenStreetMap karo şablonu.
  ///
  /// Genel OSM karo sunucusunun SLA'sı yoktur ve kullanım politikasına
  /// tabidir; üretimde `MAP_TILE_URL` ile lisanslı bir sağlayıcıya geçilmesi
  /// önerilir (docs/map_production.md).
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Etkin karo şablonu: `MAP_TILE_URL` tanımlıysa o, değilse varsayılan OSM.
  static String get mapTileUrl =>
      Env.mapTileUrl.isNotEmpty ? Env.mapTileUrl : osmTileUrl;

  /// Karo isteklerinde kullanılan kimlik (OSM Tile Usage Policy gereği
  /// uygulamayı tanımlayan kararlı User-Agent). Uygulama kimliğiyle birlikte
  /// tool/set_application_identity.ps1 tarafından güncellenir.
  static const String mapUserAgentPackage = 'com.nobetcieczanem.app';

  /// OSM atıf sayfası; harita üzerindeki atıf tıklanınca açılır.
  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';

  /// Yayımlanmış gizlilik politikası adresi (boşsa bağlantı gösterilmez).
  static String get privacyPolicyUrl => Env.privacyPolicyUrl;

  /// Harita karo önbelleğinin disk üst sınırı (bayt). Sınırsız büyüme
  /// engellenir; boyut aşıldığında flutter_map arka planda eski karoları siler.
  static const int mapTileCacheMaxBytes = 128 * 1024 * 1024;

  /// Etkin uygulama ortamı. Tanınmayan değer, korumaların devrede kalması
  /// için production kabul edilir.
  static AppEnvironment get environment => switch (Env.appEnv) {
    'development' => AppEnvironment.development,
    'staging' => AppEnvironment.staging,
    _ => AppEnvironment.production,
  };

  static bool get isProduction => environment == AppEnvironment.production;

  static bool get isStaging => environment == AppEnvironment.staging;

  /// Yerel depolama anahtarı kapsamı.
  ///
  /// Staging build'leri favori/rapor/önbellek anahtarlarını production ile
  /// PAYLAŞMAZ; staging test verisi kullanıcının gerçek favorilerine sızmaz.
  /// Production ve development boş kapsam kullanır (mevcut veriler korunur).
  static const String storageScope = Env.appEnv == 'staging' ? 'staging.' : '';

  /// Kullanıcıya gösterilen uygulama adı; staging build'leri ayırt edilir.
  static String get appDisplayName =>
      isStaging ? '$appName (Staging)' : appName;

  /// Supabase yapılandırılmış mı?
  static bool get supabaseConfigured =>
      Env.supabaseUrl.isNotEmpty && Env.supabaseAnonKey.isNotEmpty;

  /// Etkin nöbet verisi kaynağı.
  ///
  /// * Development/staging: yapılandırma eksikse güvenli şekilde mock'a
  ///   düşer; geliştirme deneyimi kesintiye uğramaz.
  /// * Production: SESSİZ fallback YOKTUR. Eksik yapılandırma
  ///   [validateProductionConfig] tarafından açık hataya çevrilir ve
  ///   uygulama veri yerine yapılandırma hatası ekranı gösterir.
  static DutyDataSourceKind get dutyDataSource {
    switch (Env.dataSource) {
      case 'supabase':
        if (supabaseConfigured) return DutyDataSourceKind.supabase;
        return isProduction
            ? DutyDataSourceKind.supabase
            : DutyDataSourceKind.mock;
      case 'remote':
        if (Env.remoteApiBaseUrl.isNotEmpty) return DutyDataSourceKind.remote;
        return isProduction
            ? DutyDataSourceKind.remote
            : DutyDataSourceKind.mock;
      case 'izmir_open_api':
        if (Env.izmirOpenApiUrl.isNotEmpty) {
          return DutyDataSourceKind.izmirOpenApi;
        }
        return isProduction
            ? DutyDataSourceKind.izmirOpenApi
            : DutyDataSourceKind.mock;
      default:
        return DutyDataSourceKind.mock;
    }
  }

  /// Seçilen kaynak yalnızca tek bir ili kapsıyorsa o il; ülke geneli veya
  /// demo kaynaklarda `null`.
  static String? get dataCoverageCity =>
      dutyDataSource == DutyDataSourceKind.izmirOpenApi ? 'İzmir' : null;

  /// Mock kaynak kullanılıyorsa arayüzde "Demo veri" etiketi gösterilir.
  static bool get isDemoData => dutyDataSource == DutyDataSourceKind.mock;

  /// Etkin harita sağlayıcısı.
  static MapProviderKind get mapProvider => Env.mapProvider == 'google'
      ? MapProviderKind.googleMaps
      : MapProviderKind.openStreetMap;

  /// Tahmini yolculuk süresi gösterimi. Gerçek rota sağlayıcısı olmadan
  /// süre uydurulmaz; bayrak kapalıyken arayüz yalnızca kuş uçuşu
  /// "yaklaşık mesafe" gösterir.
  static bool get etaEnabled => Env.etaEnabled;
}
