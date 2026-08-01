import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'Nöbetçi Eczanem'**
  String get appTitle;

  /// No description provided for @navNearby.
  ///
  /// In tr, this message translates to:
  /// **'Yakınımda'**
  String get navNearby;

  /// No description provided for @navMap.
  ///
  /// In tr, this message translates to:
  /// **'Harita'**
  String get navMap;

  /// No description provided for @navFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favoriler'**
  String get navFavorites;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @onboardingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Size en yakın nöbetçi eczaneyi bulalım'**
  String get onboardingTitle;

  /// No description provided for @onboardingBody.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni verirseniz bulunduğunuz yere en yakın nöbetçi eczaneleri mesafeleriyle birlikte anında gösterebiliriz. İzin vermek istemezseniz şehir ve ilçe seçerek de kullanabilirsiniz.'**
  String get onboardingBody;

  /// No description provided for @onboardingPrivacyNote.
  ///
  /// In tr, this message translates to:
  /// **'Konumunuz yalnızca mesafe hesaplamak için cihazınızda kullanılır; açık izniniz olmadan kaydedilmez ve paylaşılmaz.'**
  String get onboardingPrivacyNote;

  /// No description provided for @onboardingUseLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumumla devam et'**
  String get onboardingUseLocation;

  /// No description provided for @onboardingPickCity.
  ///
  /// In tr, this message translates to:
  /// **'Şehir seçerek devam et'**
  String get onboardingPickCity;

  /// No description provided for @regionPickerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Şehir seçin'**
  String get regionPickerTitle;

  /// No description provided for @districtPickerTitle.
  ///
  /// In tr, this message translates to:
  /// **'{city} ilçeleri'**
  String districtPickerTitle(String city);

  /// No description provided for @regionSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Şehir veya ilçe ara'**
  String get regionSearchHint;

  /// No description provided for @regionUseMyLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumumu kullan'**
  String get regionUseMyLocation;

  /// No description provided for @regionRecent.
  ///
  /// In tr, this message translates to:
  /// **'Son kullanılanlar'**
  String get regionRecent;

  /// No description provided for @regionAllDistricts.
  ///
  /// In tr, this message translates to:
  /// **'Tüm ilçeler'**
  String get regionAllDistricts;

  /// No description provided for @dutyBadgeOnDuty.
  ///
  /// In tr, this message translates to:
  /// **'Nöbetçi'**
  String get dutyBadgeOnDuty;

  /// No description provided for @dutyBadgeUpcoming.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet başlangıcı: {time}'**
  String dutyBadgeUpcoming(String time);

  /// No description provided for @dutyBadgeEnded.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet sona erdi'**
  String get dutyBadgeEnded;

  /// No description provided for @verifiedBadge.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulanmış'**
  String get verifiedBadge;

  /// No description provided for @dutyHoursLabel.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet saatleri'**
  String get dutyHoursLabel;

  /// Kuş uçuşu yaklaşık mesafe
  ///
  /// In tr, this message translates to:
  /// **'~{distance}'**
  String distanceApprox(String distance);

  /// No description provided for @travelDurationMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String travelDurationMinutes(int minutes);

  /// No description provided for @call.
  ///
  /// In tr, this message translates to:
  /// **'Ara'**
  String get call;

  /// No description provided for @directions.
  ///
  /// In tr, this message translates to:
  /// **'Yol tarifi'**
  String get directions;

  /// No description provided for @showOnMap.
  ///
  /// In tr, this message translates to:
  /// **'Haritada göster'**
  String get showOnMap;

  /// No description provided for @details.
  ///
  /// In tr, this message translates to:
  /// **'Detay'**
  String get details;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get ok;

  /// No description provided for @close.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// No description provided for @share.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get share;

  /// No description provided for @copyAddress.
  ///
  /// In tr, this message translates to:
  /// **'Adresi kopyala'**
  String get copyAddress;

  /// No description provided for @addressCopied.
  ///
  /// In tr, this message translates to:
  /// **'Adres panoya kopyalandı'**
  String get addressCopied;

  /// No description provided for @reportIssue.
  ///
  /// In tr, this message translates to:
  /// **'Bilgi hatası bildir'**
  String get reportIssue;

  /// No description provided for @favoriteAdd.
  ///
  /// In tr, this message translates to:
  /// **'Favorilere ekle'**
  String get favoriteAdd;

  /// No description provided for @favoriteRemove.
  ///
  /// In tr, this message translates to:
  /// **'Favorilerden çıkar'**
  String get favoriteRemove;

  /// No description provided for @addedToFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favorilere eklendi'**
  String get addedToFavorites;

  /// No description provided for @removedFromFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favorilerden çıkarıldı'**
  String get removedFromFavorites;

  /// No description provided for @selectRegionCta.
  ///
  /// In tr, this message translates to:
  /// **'Bölge seçin'**
  String get selectRegionCta;

  /// No description provided for @refreshTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Konumu ve listeyi yenile'**
  String get refreshTooltip;

  /// No description provided for @demoDataBadge.
  ///
  /// In tr, this message translates to:
  /// **'Demo veri'**
  String get demoDataBadge;

  /// No description provided for @relativeJustNow.
  ///
  /// In tr, this message translates to:
  /// **'az önce'**
  String get relativeJustNow;

  /// No description provided for @relativeMinutesAgo.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dakika önce'**
  String relativeMinutesAgo(int minutes);

  /// No description provided for @relativeHoursAgo.
  ///
  /// In tr, this message translates to:
  /// **'{hours} saat önce'**
  String relativeHoursAgo(int hours);

  /// No description provided for @relativeDaysAgo.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün önce'**
  String relativeDaysAgo(int days);

  /// No description provided for @updatedRelative.
  ///
  /// In tr, this message translates to:
  /// **'{relative} güncellendi'**
  String updatedRelative(String relative);

  /// No description provided for @updatedRelativeStale.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgi eski olabilir ({relative} güncellendi)'**
  String updatedRelativeStale(String relative);

  /// No description provided for @verifiedRelative.
  ///
  /// In tr, this message translates to:
  /// **'{relative} doğrulandı'**
  String verifiedRelative(String relative);

  /// No description provided for @freshnessUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Güncelleme zamanı bilinmiyor'**
  String get freshnessUnknown;

  /// No description provided for @dataSourceLabel.
  ///
  /// In tr, this message translates to:
  /// **'Veri kaynağı'**
  String get dataSourceLabel;

  /// No description provided for @sourceSeed.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç veri seti'**
  String get sourceSeed;

  /// No description provided for @sourceImport.
  ///
  /// In tr, this message translates to:
  /// **'Resmî/izinli içe aktarma'**
  String get sourceImport;

  /// No description provided for @sourceManual.
  ///
  /// In tr, this message translates to:
  /// **'Elle giriş'**
  String get sourceManual;

  /// No description provided for @sourceUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen kaynak'**
  String get sourceUnknown;

  /// No description provided for @actionDemoNotice.
  ///
  /// In tr, this message translates to:
  /// **'Demo veri: gerçek nöbet bilgisi değildir.'**
  String get actionDemoNotice;

  /// No description provided for @actionStaleNotice.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgi eski olabilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın.'**
  String get actionStaleNotice;

  /// No description provided for @regionMismatchBanner.
  ///
  /// In tr, this message translates to:
  /// **'Konumunuz seçili bölgeden yaklaşık {distance} uzakta. Liste, bölge seçiminize göre gösteriliyor.'**
  String regionMismatchBanner(String distance);

  /// No description provided for @regionFollowLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumuma dön'**
  String get regionFollowLocation;

  /// No description provided for @searchHint.
  ///
  /// In tr, this message translates to:
  /// **'Eczane, ilçe, adres veya telefon ara'**
  String get searchHint;

  /// No description provided for @clearSearch.
  ///
  /// In tr, this message translates to:
  /// **'Aramayı temizle'**
  String get clearSearch;

  /// No description provided for @filterVerified.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulanmış'**
  String get filterVerified;

  /// No description provided for @filterFreshRecords.
  ///
  /// In tr, this message translates to:
  /// **'Güncel'**
  String get filterFreshRecords;

  /// No description provided for @filterFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favoriler'**
  String get filterFavorites;

  /// No description provided for @emptySearchTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç bulunamadı'**
  String get emptySearchTitle;

  /// No description provided for @emptySearchBody.
  ///
  /// In tr, this message translates to:
  /// **'Arama veya filtre ölçütlerinize uyan eczane yok.'**
  String get emptySearchBody;

  /// No description provided for @clearFilters.
  ///
  /// In tr, this message translates to:
  /// **'Filtreleri temizle'**
  String get clearFilters;

  /// No description provided for @offlineBanner.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışısınız. Kayıtlı son liste gösteriliyor.'**
  String get offlineBanner;

  /// No description provided for @staleDataWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bu liste güncel olmayabilir. Son başarılı güncelleme: {time}'**
  String staleDataWarning(String time);

  /// No description provided for @locationDeniedBanner.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni verilmedi. Mesafeler gösterilemiyor; bölgeyi elle seçebilirsiniz.'**
  String get locationDeniedBanner;

  /// No description provided for @locationDeniedForeverBanner.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni kalıcı olarak reddedildi. İzin vermek için sistem ayarlarını kullanın.'**
  String get locationDeniedForeverBanner;

  /// No description provided for @locationServiceOffBanner.
  ///
  /// In tr, this message translates to:
  /// **'Konum servisi kapalı. Mesafeler için konumu açın veya bölgeyi elle seçin.'**
  String get locationServiceOffBanner;

  /// No description provided for @locationFailedBanner.
  ///
  /// In tr, this message translates to:
  /// **'Konum alınamadı. Bölgeyi elle seçebilir veya tekrar deneyebilirsiniz.'**
  String get locationFailedBanner;

  /// No description provided for @sortByDistance.
  ///
  /// In tr, this message translates to:
  /// **'En yakın'**
  String get sortByDistance;

  /// No description provided for @sortByName.
  ///
  /// In tr, this message translates to:
  /// **'Ada göre'**
  String get sortByName;

  /// No description provided for @sortByDutyEnd.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet bitişine göre'**
  String get sortByDutyEnd;

  /// No description provided for @emergencyModeButton.
  ///
  /// In tr, this message translates to:
  /// **'Gece Acil Modu'**
  String get emergencyModeButton;

  /// No description provided for @emergencyModeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gece Acil Modu'**
  String get emergencyModeTitle;

  /// No description provided for @emergencyCall.
  ///
  /// In tr, this message translates to:
  /// **'ARA'**
  String get emergencyCall;

  /// No description provided for @emergencyDirections.
  ///
  /// In tr, this message translates to:
  /// **'YOL TARİFİ'**
  String get emergencyDirections;

  /// No description provided for @emergencyEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bu bölge için nöbetçi eczane bulunamadı. Lütfen bölge seçiminizi kontrol edin.'**
  String get emergencyEmpty;

  /// No description provided for @emergencyStaleWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bilgiler eski olabilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın.'**
  String get emergencyStaleWarning;

  /// No description provided for @emergencyDemoWarning.
  ///
  /// In tr, this message translates to:
  /// **'Demo veri gösteriliyor; gerçek nöbet bilgisi değildir.'**
  String get emergencyDemoWarning;

  /// No description provided for @emptyPharmaciesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Nöbetçi eczane bulunamadı'**
  String get emptyPharmaciesTitle;

  /// No description provided for @emptyPharmaciesBody.
  ///
  /// In tr, this message translates to:
  /// **'Seçili bölgede şu an için kayıtlı nöbetçi eczane yok. Farklı bir ilçe veya şehir deneyin.'**
  String get emptyPharmaciesBody;

  /// No description provided for @changeRegion.
  ///
  /// In tr, this message translates to:
  /// **'Bölgeyi değiştir'**
  String get changeRegion;

  /// No description provided for @noRegionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bölge seçilmedi'**
  String get noRegionTitle;

  /// No description provided for @noRegionBody.
  ///
  /// In tr, this message translates to:
  /// **'Nöbetçi eczaneleri görebilmek için konum izni verin veya şehir seçin.'**
  String get noRegionBody;

  /// No description provided for @mapMyLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumuma git'**
  String get mapMyLocation;

  /// No description provided for @mapBackToList.
  ///
  /// In tr, this message translates to:
  /// **'Listeye dön'**
  String get mapBackToList;

  /// No description provided for @mapZoomIn.
  ///
  /// In tr, this message translates to:
  /// **'Yakınlaştır'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In tr, this message translates to:
  /// **'Uzaklaştır'**
  String get mapZoomOut;

  /// No description provided for @detailNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Eczane bilgisi bulunamadı'**
  String get detailNotFound;

  /// No description provided for @sharePhoneLabel.
  ///
  /// In tr, this message translates to:
  /// **'Telefon'**
  String get sharePhoneLabel;

  /// No description provided for @shareDutyLabel.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet'**
  String get shareDutyLabel;

  /// No description provided for @shareMapLabel.
  ///
  /// In tr, this message translates to:
  /// **'Harita'**
  String get shareMapLabel;

  /// No description provided for @shareUpdatedLabel.
  ///
  /// In tr, this message translates to:
  /// **'Veri güncelleme'**
  String get shareUpdatedLabel;

  /// No description provided for @shareDemoNotice.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgi DEMO veridir; gerçek nöbet bilgisi değildir.'**
  String get shareDemoNotice;

  /// No description provided for @reportTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgi hatası bildir'**
  String get reportTitle;

  /// No description provided for @reportTypeClosed.
  ///
  /// In tr, this message translates to:
  /// **'Eczane kapalı'**
  String get reportTypeClosed;

  /// No description provided for @reportTypeWrongPhone.
  ///
  /// In tr, this message translates to:
  /// **'Telefon numarası yanlış'**
  String get reportTypeWrongPhone;

  /// No description provided for @reportTypeWrongAddress.
  ///
  /// In tr, this message translates to:
  /// **'Adres yanlış'**
  String get reportTypeWrongAddress;

  /// No description provided for @reportTypeWrongLocation.
  ///
  /// In tr, this message translates to:
  /// **'Haritadaki konum yanlış'**
  String get reportTypeWrongLocation;

  /// No description provided for @reportTypeWrongDuty.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet bilgisi yanlış'**
  String get reportTypeWrongDuty;

  /// No description provided for @reportTypeNotInRegion.
  ///
  /// In tr, this message translates to:
  /// **'Eczane bu bölgede değil'**
  String get reportTypeNotInRegion;

  /// No description provided for @reportTypeDuplicate.
  ///
  /// In tr, this message translates to:
  /// **'Mükerrer kayıt'**
  String get reportTypeDuplicate;

  /// No description provided for @reportTypeOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get reportTypeOther;

  /// No description provided for @reportDescriptionRequired.
  ///
  /// In tr, this message translates to:
  /// **'Bu bildirim türü için açıklama zorunludur.'**
  String get reportDescriptionRequired;

  /// No description provided for @reportCooldown.
  ///
  /// In tr, this message translates to:
  /// **'Bu eczane için kısa süre önce bir bildirim gönderdiniz. Lütfen daha sonra tekrar deneyin.'**
  String get reportCooldown;

  /// No description provided for @reportDescriptionHint.
  ///
  /// In tr, this message translates to:
  /// **'İsteğe bağlı açıklama (kişisel bilgi yazmayın)'**
  String get reportDescriptionHint;

  /// No description provided for @reportIncludeLocation.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz konumumu rapora ekle'**
  String get reportIncludeLocation;

  /// No description provided for @reportIncludeLocationNote.
  ///
  /// In tr, this message translates to:
  /// **'İsteğe bağlıdır; yalnızca hatanın yerini doğrulamak için kullanılır.'**
  String get reportIncludeLocationNote;

  /// No description provided for @reportSubmit.
  ///
  /// In tr, this message translates to:
  /// **'Raporu gönder'**
  String get reportSubmit;

  /// No description provided for @reportSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Teşekkürler, bildiriminiz alındı.'**
  String get reportSuccess;

  /// No description provided for @favoritesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Favoriler'**
  String get favoritesTitle;

  /// No description provided for @favoritesSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Kaydettiğiniz eczanelere buradan hızlıca ulaşabilirsiniz.'**
  String get favoritesSubtitle;

  /// No description provided for @favoritesSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Favorilerimde ara...'**
  String get favoritesSearchHint;

  /// No description provided for @favoritesTipTitle.
  ///
  /// In tr, this message translates to:
  /// **'Biliyor muydunuz?'**
  String get favoritesTipTitle;

  /// No description provided for @favoritesTipBody.
  ///
  /// In tr, this message translates to:
  /// **'Favorilerinize eklediğiniz eczanelerin adres bilgilerine çevrimdışıyken de ulaşabilirsiniz.'**
  String get favoritesTipBody;

  /// No description provided for @favoriteUnlisted.
  ///
  /// In tr, this message translates to:
  /// **'Bu eczane güncel nöbet listesinde yer almıyor.'**
  String get favoriteUnlisted;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz favori eczaneniz yok'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyBody.
  ///
  /// In tr, this message translates to:
  /// **'Eczane kartındaki kalp simgesine dokunarak favorilerinize ekleyebilirsiniz.'**
  String get favoritesEmptyBody;

  /// No description provided for @settingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get settingsAppearance;

  /// No description provided for @themeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem temasını izle'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık tema'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu tema'**
  String get themeDark;

  /// No description provided for @settingsRegion.
  ///
  /// In tr, this message translates to:
  /// **'Bölge'**
  String get settingsRegion;

  /// No description provided for @settingsChangeRegion.
  ///
  /// In tr, this message translates to:
  /// **'Şehir veya ilçeyi değiştir'**
  String get settingsChangeRegion;

  /// No description provided for @settingsNotifications.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler'**
  String get settingsNotifications;

  /// No description provided for @notificationsComingSoon.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim gönderimi bu sürümde henüz aktif değil; tercihleriniz kaydedilir ve özellik açıldığında uygulanır.'**
  String get notificationsComingSoon;

  /// No description provided for @notifDutyChanges.
  ///
  /// In tr, this message translates to:
  /// **'Favori bölgemde nöbetçi eczane değişince'**
  String get notifDutyChanges;

  /// No description provided for @notifDataUpdates.
  ///
  /// In tr, this message translates to:
  /// **'Veri güncellenince'**
  String get notifDataUpdates;

  /// No description provided for @notifCritical.
  ///
  /// In tr, this message translates to:
  /// **'Kritik sistem duyuruları'**
  String get notifCritical;

  /// No description provided for @settingsData.
  ///
  /// In tr, this message translates to:
  /// **'Veri'**
  String get settingsData;

  /// No description provided for @settingsDataSource.
  ///
  /// In tr, this message translates to:
  /// **'Veri kaynağı'**
  String get settingsDataSource;

  /// No description provided for @dataSourceMock.
  ///
  /// In tr, this message translates to:
  /// **'Demo veri (kurgusal)'**
  String get dataSourceMock;

  /// No description provided for @dataSourceSupabase.
  ///
  /// In tr, this message translates to:
  /// **'Supabase'**
  String get dataSourceSupabase;

  /// No description provided for @dataSourceRemote.
  ///
  /// In tr, this message translates to:
  /// **'Özel API'**
  String get dataSourceRemote;

  /// No description provided for @dataSourceIzmirOpenApi.
  ///
  /// In tr, this message translates to:
  /// **'İzmir Büyükşehir Belediyesi Açık Veri'**
  String get dataSourceIzmirOpenApi;

  /// No description provided for @dataCoverageCityOnly.
  ///
  /// In tr, this message translates to:
  /// **'Resmî nöbet verisi şu anda yalnızca {city} için sunuluyor.'**
  String dataCoverageCityOnly(String city);

  /// No description provided for @settingsClearCache.
  ///
  /// In tr, this message translates to:
  /// **'Önbelleği temizle'**
  String get settingsClearCache;

  /// No description provided for @settingsClearCacheConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedilmiş nöbet listesi silinecek. Çevrimdışı erişim bir sonraki başarılı güncellemeye kadar kullanılamaz. Devam edilsin mi?'**
  String get settingsClearCacheConfirm;

  /// No description provided for @settingsCacheCleared.
  ///
  /// In tr, this message translates to:
  /// **'Önbellek temizlendi'**
  String get settingsCacheCleared;

  /// No description provided for @settingsAbout.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm {version}'**
  String settingsVersion(String version);

  /// No description provided for @privacyNote.
  ///
  /// In tr, this message translates to:
  /// **'Konumunuz açık izniniz olmadan sunucuya gönderilmez ve kalıcı olarak saklanmaz.'**
  String get privacyNote;

  /// No description provided for @errorNetwork.
  ///
  /// In tr, this message translates to:
  /// **'İnternet bağlantısı yok ya da sunucuya ulaşılamıyor. Bağlantınızı kontrol edip tekrar deneyin.'**
  String get errorNetwork;

  /// No description provided for @errorServer.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuda bir sorun oluştu. Lütfen kısa bir süre sonra tekrar deneyin.'**
  String get errorServer;

  /// No description provided for @errorLocationServiceDisabled.
  ///
  /// In tr, this message translates to:
  /// **'Konum servisi kapalı. Ayarlardan konumu açabilir veya şehri elle seçebilirsiniz.'**
  String get errorLocationServiceDisabled;

  /// No description provided for @errorLocationPermission.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni verilmedi. Şehir seçerek devam edebilirsiniz.'**
  String get errorLocationPermission;

  /// No description provided for @errorLocationPermissionPermanent.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni kalıcı olarak reddedilmiş. İzin vermek için sistem ayarlarını açın ya da şehri elle seçin.'**
  String get errorLocationPermissionPermanent;

  /// No description provided for @errorLocationUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Konum şu anda alınamadı. Tekrar deneyin veya şehri elle seçin.'**
  String get errorLocationUnavailable;

  /// No description provided for @errorNoResults.
  ///
  /// In tr, this message translates to:
  /// **'Seçili bölgede nöbetçi eczane bulunamadı.'**
  String get errorNoResults;

  /// No description provided for @errorRegionNotSelected.
  ///
  /// In tr, this message translates to:
  /// **'Önce bir şehir seçin veya konum izni verin.'**
  String get errorRegionNotSelected;

  /// No description provided for @errorLaunchFailed.
  ///
  /// In tr, this message translates to:
  /// **'İlgili uygulama açılamadı. Cihazınızda uygun bir uygulama olduğundan emin olun.'**
  String get errorLaunchFailed;

  /// No description provided for @errorNoCachedData.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışısınız ve kayıtlı veri bulunamadı. Bağlantı kurulduğunda tekrar deneyin.'**
  String get errorNoCachedData;

  /// No description provided for @errorRateLimited.
  ///
  /// In tr, this message translates to:
  /// **'Kısa sürede çok fazla istek gönderildi. Lütfen birkaç dakika sonra tekrar deneyin.'**
  String get errorRateLimited;

  /// No description provided for @errorUnauthorized.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem için yetkiniz yok veya oturum geçersiz.'**
  String get errorUnauthorized;

  /// No description provided for @errorNotFound.
  ///
  /// In tr, this message translates to:
  /// **'İstenen kayıt bulunamadı.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt çakışması oluştu; lütfen tekrar deneyin.'**
  String get errorConflict;

  /// No description provided for @errorValidationRejected.
  ///
  /// In tr, this message translates to:
  /// **'Gönderilen bilgi sunucu tarafından kabul edilmedi.'**
  String get errorValidationRejected;

  /// No description provided for @configErrorTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yapılandırma hatası'**
  String get configErrorTitle;

  /// No description provided for @configErrorBody.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama, üretim yapılandırması eksik veya hatalı olduğu için başlatılamadı. Bu ekran son kullanıcı verisi içermez; kurulum ekibinin aşağıdaki maddeleri düzeltmesi gerekir.'**
  String get configErrorBody;

  /// No description provided for @safetyCallVerify.
  ///
  /// In tr, this message translates to:
  /// **'Nöbet bilgileri değişebilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın.'**
  String get safetyCallVerify;

  /// No description provided for @dataStatusTitle.
  ///
  /// In tr, this message translates to:
  /// **'Veri Durumu'**
  String get dataStatusTitle;

  /// No description provided for @dataStatusSource.
  ///
  /// In tr, this message translates to:
  /// **'Aktif veri kaynağı'**
  String get dataStatusSource;

  /// No description provided for @dataStatusLastUpdate.
  ///
  /// In tr, this message translates to:
  /// **'Son başarılı güncelleme'**
  String get dataStatusLastUpdate;

  /// No description provided for @dataStatusLastVerified.
  ///
  /// In tr, this message translates to:
  /// **'Son doğrulama'**
  String get dataStatusLastVerified;

  /// No description provided for @dataStatusCache.
  ///
  /// In tr, this message translates to:
  /// **'Önbellek durumu'**
  String get dataStatusCache;

  /// No description provided for @dataStatusCacheLive.
  ///
  /// In tr, this message translates to:
  /// **'Canlı veri gösteriliyor'**
  String get dataStatusCacheLive;

  /// No description provided for @dataStatusCacheFresh.
  ///
  /// In tr, this message translates to:
  /// **'Önbellekten gösteriliyor (taze)'**
  String get dataStatusCacheFresh;

  /// No description provided for @dataStatusCacheStale.
  ///
  /// In tr, this message translates to:
  /// **'Önbellekten gösteriliyor (eski olabilir)'**
  String get dataStatusCacheStale;

  /// No description provided for @dataStatusRegion.
  ///
  /// In tr, this message translates to:
  /// **'Seçili bölge'**
  String get dataStatusRegion;

  /// No description provided for @dataStatusLastError.
  ///
  /// In tr, this message translates to:
  /// **'Son hata'**
  String get dataStatusLastError;

  /// No description provided for @dataStatusRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi yenile'**
  String get dataStatusRefresh;

  /// No description provided for @dataStatusNoData.
  ///
  /// In tr, this message translates to:
  /// **'Henüz veri yüklenmedi'**
  String get dataStatusNoData;

  /// No description provided for @dataStatusDevDetails.
  ///
  /// In tr, this message translates to:
  /// **'Teknik detaylar (geliştirme)'**
  String get dataStatusDevDetails;

  /// No description provided for @privacyPolicyLinkTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik Politikası'**
  String get privacyPolicyLinkTitle;

  /// No description provided for @privacyPolicyLinkSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Tarayıcıda aç'**
  String get privacyPolicyLinkSubtitle;

  /// No description provided for @contactSectionTitle.
  ///
  /// In tr, this message translates to:
  /// **'İletişim'**
  String get contactSectionTitle;

  /// No description provided for @addressSectionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Adres Bilgisi'**
  String get addressSectionTitle;

  /// No description provided for @dataStatusEnvironment.
  ///
  /// In tr, this message translates to:
  /// **'Ortam'**
  String get dataStatusEnvironment;

  /// No description provided for @stagingBadge.
  ///
  /// In tr, this message translates to:
  /// **'Staging'**
  String get stagingBadge;

  /// No description provided for @stagingEnvironmentNotice.
  ///
  /// In tr, this message translates to:
  /// **'Staging (test ortamı) — veriler gerçek nöbet bilgisi olmayabilir.'**
  String get stagingEnvironmentNotice;

  /// No description provided for @errorUnexpected.
  ///
  /// In tr, this message translates to:
  /// **'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.'**
  String get errorUnexpected;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
