// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Nöbetçi Eczanem';

  @override
  String get navNearby => 'Yakınımda';

  @override
  String get navMap => 'Harita';

  @override
  String get navFavorites => 'Favoriler';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get onboardingTitle => 'Size en yakın nöbetçi eczaneyi bulalım';

  @override
  String get onboardingBody =>
      'Konum izni verirseniz bulunduğunuz yere en yakın nöbetçi eczaneleri mesafeleriyle birlikte anında gösterebiliriz. İzin vermek istemezseniz şehir ve ilçe seçerek de kullanabilirsiniz.';

  @override
  String get onboardingPrivacyNote =>
      'Konumunuz yalnızca mesafe hesaplamak için cihazınızda kullanılır; açık izniniz olmadan kaydedilmez ve paylaşılmaz.';

  @override
  String get onboardingUseLocation => 'Konumumla devam et';

  @override
  String get onboardingPickCity => 'Şehir seçerek devam et';

  @override
  String get regionPickerTitle => 'Şehir seçin';

  @override
  String districtPickerTitle(String city) {
    return '$city ilçeleri';
  }

  @override
  String get regionSearchHint => 'Şehir veya ilçe ara';

  @override
  String get regionUseMyLocation => 'Konumumu kullan';

  @override
  String get regionRecent => 'Son kullanılanlar';

  @override
  String get regionAllDistricts => 'Tüm ilçeler';

  @override
  String get dutyBadgeOnDuty => 'Nöbetçi';

  @override
  String dutyBadgeUpcoming(String time) {
    return 'Nöbet başlangıcı: $time';
  }

  @override
  String get dutyBadgeEnded => 'Nöbet sona erdi';

  @override
  String get verifiedBadge => 'Doğrulanmış';

  @override
  String get dutyHoursLabel => 'Nöbet saatleri';

  @override
  String distanceApprox(String distance) {
    return '~$distance';
  }

  @override
  String travelDurationMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String get call => 'Ara';

  @override
  String get directions => 'Yol tarifi';

  @override
  String get showOnMap => 'Haritada göster';

  @override
  String get details => 'Detay';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get ok => 'Tamam';

  @override
  String get close => 'Kapat';

  @override
  String get share => 'Paylaş';

  @override
  String get copyAddress => 'Adresi kopyala';

  @override
  String get addressCopied => 'Adres panoya kopyalandı';

  @override
  String get reportIssue => 'Bilgi hatası bildir';

  @override
  String get favoriteAdd => 'Favorilere ekle';

  @override
  String get favoriteRemove => 'Favorilerden çıkar';

  @override
  String get addedToFavorites => 'Favorilere eklendi';

  @override
  String get removedFromFavorites => 'Favorilerden çıkarıldı';

  @override
  String get selectRegionCta => 'Bölge seçin';

  @override
  String get refreshTooltip => 'Konumu ve listeyi yenile';

  @override
  String get demoDataBadge => 'Demo veri';

  @override
  String get relativeJustNow => 'az önce';

  @override
  String relativeMinutesAgo(int minutes) {
    return '$minutes dakika önce';
  }

  @override
  String relativeHoursAgo(int hours) {
    return '$hours saat önce';
  }

  @override
  String relativeDaysAgo(int days) {
    return '$days gün önce';
  }

  @override
  String updatedRelative(String relative) {
    return '$relative güncellendi';
  }

  @override
  String updatedRelativeStale(String relative) {
    return 'Bu bilgi eski olabilir ($relative güncellendi)';
  }

  @override
  String verifiedRelative(String relative) {
    return '$relative doğrulandı';
  }

  @override
  String get freshnessUnknown => 'Güncelleme zamanı bilinmiyor';

  @override
  String get dataSourceLabel => 'Veri kaynağı';

  @override
  String get sourceSeed => 'Başlangıç veri seti';

  @override
  String get sourceImport => 'Resmî/izinli içe aktarma';

  @override
  String get sourceManual => 'Elle giriş';

  @override
  String get sourceUnknown => 'Bilinmeyen kaynak';

  @override
  String get actionDemoNotice => 'Demo veri: gerçek nöbet bilgisi değildir.';

  @override
  String get actionStaleNotice =>
      'Bu bilgi eski olabilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın.';

  @override
  String regionMismatchBanner(String distance) {
    return 'Konumunuz seçili bölgeden yaklaşık $distance uzakta. Liste, bölge seçiminize göre gösteriliyor.';
  }

  @override
  String get regionFollowLocation => 'Konumuma dön';

  @override
  String get searchHint => 'Eczane, ilçe, adres veya telefon ara';

  @override
  String get clearSearch => 'Aramayı temizle';

  @override
  String get filterVerified => 'Doğrulanmış';

  @override
  String get filterFreshRecords => 'Güncel';

  @override
  String get filterFavorites => 'Favoriler';

  @override
  String get emptySearchTitle => 'Sonuç bulunamadı';

  @override
  String get emptySearchBody =>
      'Arama veya filtre ölçütlerinize uyan eczane yok.';

  @override
  String get clearFilters => 'Filtreleri temizle';

  @override
  String get offlineBanner =>
      'Çevrimdışısınız. Kayıtlı son liste gösteriliyor.';

  @override
  String staleDataWarning(String time) {
    return 'Bu liste güncel olmayabilir. Son başarılı güncelleme: $time';
  }

  @override
  String get locationDeniedBanner =>
      'Konum izni verilmedi. Mesafeler gösterilemiyor; bölgeyi elle seçebilirsiniz.';

  @override
  String get locationDeniedForeverBanner =>
      'Konum izni kalıcı olarak reddedildi. İzin vermek için sistem ayarlarını kullanın.';

  @override
  String get locationServiceOffBanner =>
      'Konum servisi kapalı. Mesafeler için konumu açın veya bölgeyi elle seçin.';

  @override
  String get locationFailedBanner =>
      'Konum alınamadı. Bölgeyi elle seçebilir veya tekrar deneyebilirsiniz.';

  @override
  String get sortByDistance => 'En yakın';

  @override
  String get sortByName => 'Ada göre';

  @override
  String get sortByDutyEnd => 'Nöbet bitişine göre';

  @override
  String get emergencyModeButton => 'Gece Acil Modu';

  @override
  String get emergencyModeTitle => 'Gece Acil Modu';

  @override
  String get emergencyCall => 'ARA';

  @override
  String get emergencyDirections => 'YOL TARİFİ';

  @override
  String get emergencyEmpty =>
      'Bu bölge için nöbetçi eczane bulunamadı. Lütfen bölge seçiminizi kontrol edin.';

  @override
  String get emergencyStaleWarning =>
      'Bilgiler eski olabilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın.';

  @override
  String get emergencyDemoWarning =>
      'Demo veri gösteriliyor; gerçek nöbet bilgisi değildir.';

  @override
  String get emptyPharmaciesTitle => 'Nöbetçi eczane bulunamadı';

  @override
  String get emptyPharmaciesBody =>
      'Seçili bölgede şu an için kayıtlı nöbetçi eczane yok. Farklı bir ilçe veya şehir deneyin.';

  @override
  String get changeRegion => 'Bölgeyi değiştir';

  @override
  String get noRegionTitle => 'Henüz bölge seçilmedi';

  @override
  String get noRegionBody =>
      'Nöbetçi eczaneleri görebilmek için konum izni verin veya şehir seçin.';

  @override
  String get mapMyLocation => 'Konumuma git';

  @override
  String get mapBackToList => 'Listeye dön';

  @override
  String get mapZoomIn => 'Yakınlaştır';

  @override
  String get mapZoomOut => 'Uzaklaştır';

  @override
  String get detailNotFound => 'Eczane bilgisi bulunamadı';

  @override
  String get sharePhoneLabel => 'Telefon';

  @override
  String get shareDutyLabel => 'Nöbet';

  @override
  String get shareMapLabel => 'Harita';

  @override
  String get shareUpdatedLabel => 'Veri güncelleme';

  @override
  String get shareDemoNotice =>
      'Bu bilgi DEMO veridir; gerçek nöbet bilgisi değildir.';

  @override
  String get reportTitle => 'Bilgi hatası bildir';

  @override
  String get reportTypeClosed => 'Eczane kapalı';

  @override
  String get reportTypeWrongPhone => 'Telefon numarası yanlış';

  @override
  String get reportTypeWrongAddress => 'Adres yanlış';

  @override
  String get reportTypeWrongLocation => 'Haritadaki konum yanlış';

  @override
  String get reportTypeWrongDuty => 'Nöbet bilgisi yanlış';

  @override
  String get reportTypeNotInRegion => 'Eczane bu bölgede değil';

  @override
  String get reportTypeDuplicate => 'Mükerrer kayıt';

  @override
  String get reportTypeOther => 'Diğer';

  @override
  String get reportDescriptionRequired =>
      'Bu bildirim türü için açıklama zorunludur.';

  @override
  String get reportCooldown =>
      'Bu eczane için kısa süre önce bir bildirim gönderdiniz. Lütfen daha sonra tekrar deneyin.';

  @override
  String get reportDescriptionHint =>
      'İsteğe bağlı açıklama (kişisel bilgi yazmayın)';

  @override
  String get reportIncludeLocation => 'Cihaz konumumu rapora ekle';

  @override
  String get reportIncludeLocationNote =>
      'İsteğe bağlıdır; yalnızca hatanın yerini doğrulamak için kullanılır.';

  @override
  String get reportSubmit => 'Raporu gönder';

  @override
  String get reportSuccess => 'Teşekkürler, bildiriminiz alındı.';

  @override
  String get favoritesTitle => 'Favoriler';

  @override
  String get favoritesSubtitle =>
      'Kaydettiğiniz eczanelere buradan hızlıca ulaşabilirsiniz.';

  @override
  String get favoritesSearchHint => 'Favorilerimde ara...';

  @override
  String get favoritesTipTitle => 'Biliyor muydunuz?';

  @override
  String get favoritesTipBody =>
      'Favorilerinize eklediğiniz eczanelerin adres bilgilerine çevrimdışıyken de ulaşabilirsiniz.';

  @override
  String get favoriteUnlisted =>
      'Bu eczane güncel nöbet listesinde yer almıyor.';

  @override
  String get favoritesEmptyTitle => 'Henüz favori eczaneniz yok';

  @override
  String get favoritesEmptyBody =>
      'Eczane kartındaki kalp simgesine dokunarak favorilerinize ekleyebilirsiniz.';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsAppearance => 'Görünüm';

  @override
  String get themeSystem => 'Sistem temasını izle';

  @override
  String get themeLight => 'Açık tema';

  @override
  String get themeDark => 'Koyu tema';

  @override
  String get settingsRegion => 'Bölge';

  @override
  String get settingsChangeRegion => 'Şehir veya ilçeyi değiştir';

  @override
  String get settingsNotifications => 'Bildirimler';

  @override
  String get notificationsComingSoon =>
      'Bildirim gönderimi bu sürümde henüz aktif değil; tercihleriniz kaydedilir ve özellik açıldığında uygulanır.';

  @override
  String get notifDutyChanges => 'Favori bölgemde nöbetçi eczane değişince';

  @override
  String get notifDataUpdates => 'Veri güncellenince';

  @override
  String get notifCritical => 'Kritik sistem duyuruları';

  @override
  String get settingsData => 'Veri';

  @override
  String get settingsDataSource => 'Veri kaynağı';

  @override
  String get dataSourceMock => 'Demo veri (kurgusal)';

  @override
  String get dataSourceSupabase => 'Supabase';

  @override
  String get dataSourceRemote => 'Özel API';

  @override
  String get dataSourceIzmirOpenApi => 'İzmir Büyükşehir Belediyesi Açık Veri';

  @override
  String dataCoverageCityOnly(String city) {
    return 'Resmî nöbet verisi şu anda yalnızca $city için sunuluyor.';
  }

  @override
  String get settingsClearCache => 'Önbelleği temizle';

  @override
  String get settingsClearCacheConfirm =>
      'Kaydedilmiş nöbet listesi silinecek. Çevrimdışı erişim bir sonraki başarılı güncellemeye kadar kullanılamaz. Devam edilsin mi?';

  @override
  String get settingsCacheCleared => 'Önbellek temizlendi';

  @override
  String get settingsAbout => 'Hakkında';

  @override
  String settingsVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String get privacyNote =>
      'Konumunuz açık izniniz olmadan sunucuya gönderilmez ve kalıcı olarak saklanmaz.';

  @override
  String get errorNetwork =>
      'İnternet bağlantısı yok ya da sunucuya ulaşılamıyor. Bağlantınızı kontrol edip tekrar deneyin.';

  @override
  String get errorServer =>
      'Sunucuda bir sorun oluştu. Lütfen kısa bir süre sonra tekrar deneyin.';

  @override
  String get errorLocationServiceDisabled =>
      'Konum servisi kapalı. Ayarlardan konumu açabilir veya şehri elle seçebilirsiniz.';

  @override
  String get errorLocationPermission =>
      'Konum izni verilmedi. Şehir seçerek devam edebilirsiniz.';

  @override
  String get errorLocationPermissionPermanent =>
      'Konum izni kalıcı olarak reddedilmiş. İzin vermek için sistem ayarlarını açın ya da şehri elle seçin.';

  @override
  String get errorLocationUnavailable =>
      'Konum şu anda alınamadı. Tekrar deneyin veya şehri elle seçin.';

  @override
  String get errorNoResults => 'Seçili bölgede nöbetçi eczane bulunamadı.';

  @override
  String get errorRegionNotSelected =>
      'Önce bir şehir seçin veya konum izni verin.';

  @override
  String get errorLaunchFailed =>
      'İlgili uygulama açılamadı. Cihazınızda uygun bir uygulama olduğundan emin olun.';

  @override
  String get errorNoCachedData =>
      'Çevrimdışısınız ve kayıtlı veri bulunamadı. Bağlantı kurulduğunda tekrar deneyin.';

  @override
  String get errorRateLimited =>
      'Kısa sürede çok fazla istek gönderildi. Lütfen birkaç dakika sonra tekrar deneyin.';

  @override
  String get errorUnauthorized =>
      'Bu işlem için yetkiniz yok veya oturum geçersiz.';

  @override
  String get errorNotFound => 'İstenen kayıt bulunamadı.';

  @override
  String get errorConflict => 'Kayıt çakışması oluştu; lütfen tekrar deneyin.';

  @override
  String get errorValidationRejected =>
      'Gönderilen bilgi sunucu tarafından kabul edilmedi.';

  @override
  String get configErrorTitle => 'Yapılandırma hatası';

  @override
  String get configErrorBody =>
      'Uygulama, üretim yapılandırması eksik veya hatalı olduğu için başlatılamadı. Bu ekran son kullanıcı verisi içermez; kurulum ekibinin aşağıdaki maddeleri düzeltmesi gerekir.';

  @override
  String get safetyCallVerify =>
      'Nöbet bilgileri değişebilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın.';

  @override
  String get dataStatusTitle => 'Veri Durumu';

  @override
  String get dataStatusSource => 'Aktif veri kaynağı';

  @override
  String get dataStatusLastUpdate => 'Son başarılı güncelleme';

  @override
  String get dataStatusLastVerified => 'Son doğrulama';

  @override
  String get dataStatusCache => 'Önbellek durumu';

  @override
  String get dataStatusCacheLive => 'Canlı veri gösteriliyor';

  @override
  String get dataStatusCacheFresh => 'Önbellekten gösteriliyor (taze)';

  @override
  String get dataStatusCacheStale => 'Önbellekten gösteriliyor (eski olabilir)';

  @override
  String get dataStatusRegion => 'Seçili bölge';

  @override
  String get dataStatusLastError => 'Son hata';

  @override
  String get dataStatusRefresh => 'Şimdi yenile';

  @override
  String get dataStatusNoData => 'Henüz veri yüklenmedi';

  @override
  String get dataStatusDevDetails => 'Teknik detaylar (geliştirme)';

  @override
  String get privacyPolicyLinkTitle => 'Gizlilik Politikası';

  @override
  String get privacyPolicyLinkSubtitle => 'Tarayıcıda aç';

  @override
  String get contactSectionTitle => 'İletişim';

  @override
  String get addressSectionTitle => 'Adres Bilgisi';

  @override
  String get dataStatusEnvironment => 'Ortam';

  @override
  String get stagingBadge => 'Staging';

  @override
  String get stagingEnvironmentNotice =>
      'Staging (test ortamı) — veriler gerçek nöbet bilgisi olmayabilir.';

  @override
  String get errorUnexpected =>
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
}
