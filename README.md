# Nöbetçi Eczanem

Türkiye için modern, hızlı ve güvenilir **nöbetçi eczane bulma** uygulaması.
Kullanıcı uygulamayı açtığında mümkün olan en kısa sürede konumuna en yakın
nöbetçi eczaneleri görür; tek dokunuşla arar, yol tarifi alır ve gece/acil
kullanım için sadeleştirilmiş **Gece Acil Modu**'nu kullanır.

**Proje durumu: üretim öncesi beta.** Mimari, testler, build'ler ve veri
aktarım altyapısı hazır; migration/RLS/RPC/rate-limit davranışları **gerçek
PostgreSQL üzerinde**, import Edge Function'ı **gerçek Deno çalışma
zamanında** test edilmiştir. Üretim nöbet listesi, İzmir Büyükşehir Belediyesi
Açık Veri API'sine bağlanmıştır ve şu anda yalnızca İzmir'i kapsar.

> ⚠️ **Demo veri:** Uygulama varsayılan olarak *tamamen kurgusal* demo
> verisiyle çalışır ve bunu arayüzde **"Demo veri"** rozetiyle, aksiyon
> uyarılarıyla ve paylaşım metninde açıkça belirtir. İzinsiz web scraping
> yapılmaz.

> ⚠️ **Veri güvenilirliği:** Nöbet bilgileri değişebilir. Uygulama her
> kaydın güncellik durumunu gösterir; yine de yola çıkmadan önce eczaneyi
> telefonla doğrulayın.

---

## Özellikler

- **Yakınımdakiler:** Konuma göre mesafe hesaplı (haversine, "yaklaşık
  mesafe") liste; mesafe / ad / nöbet bitişine göre sıralama
- **Arama ve filtreler:** Debounce'lu arama (ad, il, ilçe, adres, telefon;
  Türkçe `İ/ı` duyarlı) + Doğrulanmış / Güncel / Favoriler filtreleri;
  filtre durumu sekme geçişlerinde korunur
- **Veri güncelliği göstergesi:** "12 dakika önce güncellendi" etiketi,
  eskiyen veri uyarıları, kayıt bazında kaynak ve son doğrulama bilgisi;
  eski/demo veriyle arama-tarif başlatılırken görünür uyarı
- **Gece Acil Modu:** En yakın 3 eczane, koyu tema, büyük yazılar, dev ARA
  ve YOL TARİFİ butonları, eski/demo veri için belirgin uyarı, ekran açık
  tutma altyapısı, büyük yazı ölçeğinde taşmayan yerleşim
- **Harita:** OpenStreetMap (flutter_map), marker kümeleme (aynı
  koordinattaki kayıtlar dahil), geçersiz koordinat filtreleme, sınırlı
  disk karo önbelleği (128 MB), kullanıcı konumu, seçili eczane paneli
- **Eczane detayı:** Adres, telefon (dahili numara güvenli), nöbet
  saatleri, veri kaynağı satırı, harita önizleme; arama, koordinat yoksa
  adresle çalışan yol tarifi, kopyalama, zengin paylaşım metni, favori,
  hata bildirimi
- **Konum-bölge uyumu:** Elle seçim konumla asla ezilmez; konum seçili
  bölgeden çok uzaktaysa (ör. emülatörün Kaliforniya konumu) bilgi şeridi
  + "Konumuma dön" aksiyonu
- **Favoriler:** Sürümlü yerel depolama (v1→v2 otomatik migration), bozuk
  kayıt toleransı, güncel listede olmayan favoriler için "artık
  listelenmiyor" uyarısı, çevrimdışı erişim
- **Bilgi hatası bildirimi:** 8 rapor türü (kapalı, telefon/adres/konum/
  nöbet yanlış, bölgede değil, mükerrer, diğer), açıklama zorunluluğu,
  cihaz bazlı cooldown, başarısızlıkta taslak korunur
- **Çevrimdışı:** Son başarılı liste cihazda; ağ yokken yaşıyla birlikte
  gösterilir
- **Hata altyapısı:** Sağlayıcıdan bağımsız `AppErrorReporter` (Flutter +
  Riverpod hataları merkezi yakalanır; Sentry/Crashlytics sonradan
  bağlanabilir); 401/403/404/409/422/429/5xx ayrı kullanıcı mesajlarına
  eşlenir, teknik gövde asla gösterilmez
- **Sunucu tarafı rate limit:** Rapor gönderimi veritabanı tetikleyicisiyle
  (kimlik/kısa ömürlü anahtar başına 10 dk penceresi), import Edge
  Function'da çağrı/kayıt/gövde sınırlarıyla korunur; istemci cooldown'u
  yalnızca UX katmanıdır
- **Ortam modeli:** `APP_ENV=development|staging|production`; production'da
  sessiz mock fallback ve localhost adresleri engellidir, eksik yapılandırma
  açık hata ekranı üretir
- **Veri Durumu ekranı:** Ayarlar'da aktif kaynak, son güncelleme/doğrulama,
  önbellek ve demo durumu + "Şimdi yenile" (development'ta teknik panel)
- Açık/koyu tema, TR/EN yerelleştirme, erişilebilirlik (ikon+metin
  durumlar, semantik etiketler, 48dp+ dokunma alanları)

## Teknolojiler

| Katman | Teknoloji |
|---|---|
| UI | Flutter 3.44+, Dart 3.12+, Material 3 |
| Durum yönetimi | Riverpod (`flutter_riverpod`) |
| Yönlendirme | GoRouter (`StatefulShellRoute` ile alt sekmeler) |
| Ağ | Dio (özel API), `supabase_flutter` (Supabase) |
| Modeller | Freezed + json_serializable |
| Harita | flutter_map (OpenStreetMap) — sağlayıcı soyutlanmıştır |
| Konum | geolocator + permission_handler |
| Depolama | shared_preferences (önbellek/tercih), flutter_secure_storage (gelecek auth) |
| Backend | Supabase (PostgreSQL, Auth, RLS, Edge Functions) |

## Mimari

Feature-first Clean Architecture; UI hiçbir zaman doğrudan API çağırmaz:

```text
lib/
  app/                  # Kök widget, bootstrap (merkezi hata yakalama), kabuk
  core/
    config/             # Env (dart-define) + merkezi AppConfig (eşikler dahil)
    errors/             # Sealed AppException + AppErrorReporter + l10n eşleme
    network/            # Dio istemcisi, bağlantı durumu
    routing/            # GoRouter + rota sabitleri
    services/           # Önbellek, launcher, ekran-uyanık, güvenli depolama
    theme/              # Material 3 tema + semantik renk extension'ı
    utils/              # Haversine, freshness, saat, TR string, geo, kümeleme
    widgets/            # Hata/boş durum/skeleton/banner/freshness bileşenleri
  features/
    data_import/        # Kaynak adaptörleri + normalize + doğrulama + sink
    onboarding/ location/ pharmacies/ pharmacy_detail/
    favorites/ reports/ notifications/ settings/
  l10n/                 # app_tr.arb (şablon), app_en.arb + üretilen kod
supabase/
  migrations/           # Şema, indexler, RPC, RLS, import desteği
  seed.sql              # Kurgusal demo verisi
  functions/            # import-duty-pharmacies + sync-duty-schedules
tool/
  import_duty_pharmacies.dart          # Yönetici içe aktarma CLI'si
  verify_local_backend.ps1             # Docker'sız backend doğrulama zinciri
  preflight_supabase_production.ps1    # Production ön kontrolü (PASS/WARNING/BLOCKER)
  deploy_supabase_production.ps1       # Idempotent migration + function deploy
  verify_remote_supabase.ps1           # Gerçek projeye karşı RLS/RPC smoke testleri
  verify_android_signing.ps1           # UNSIGNED/DEBUG_SIGNED/UPLOAD_SIGNED analizi
  create_upload_keystore.ps1           # İnteraktif upload keystore üretimi (proje dışına)
  set_application_identity.ps1         # Application/bundle id değiştirme (DryRun varsayılan)
  verify_release_candidate.ps1         # Uçtan uca RC kontrol zinciri + rapor
docs/
  import_examples/      # JSON ve CSV örnek biçimleri
  store/                # Mağaza metinleri, gizlilik taslağı, checklist
.github/workflows/
  verify.yml            # CI şablonu (repo GitHub'a taşındığında)
```

**Veri kaynağı soyutlaması (okuma):** `PharmacyDutyDataSource` — Mock /
Supabase RPC / özel REST / İzmir Büyükşehir Belediyesi Açık Veri API'si +
hepsini saran `Cached` (TTL 30 dk). `APP_DATA_SOURCE` ile seçilir; UI
etkilenmez.

**Veri aktarım soyutlaması (yazma):** `DutyPharmacySourceAdapter` —
`RestDutyPharmacySourceAdapter`, `JsonFileDutyPharmacySourceAdapter`,
`CsvDutyPharmacySourceAdapter`, `MockDutyPharmacySourceAdapter`. Akış:
**kaynak → normalize (`NormalizedDutyPharmacyRecord`) → doğrulama → parti
içi tekilleştirme → hedef (sink)**. Eşleştirme dış kimlik `(source,
external_id)` veya `(ad, il, ilçe, telefon)` birleşimiyle yapılır; ad tek
başına benzersiz sayılmaz. Tek bozuk satır aktarımı durdurmaz; hatalar satır
bazında raporlanır; toplu silme asla yapılmaz.

## Kurulum

```bash
git clone <repo-url>
cd eczane
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # üretilen kod yoksa
flutter run                                                # demo mod
```

### Environment variables

```bash
cp .env.example .env      # değerleri doldurun (.env gitignore'dadır)
flutter run --dart-define-from-file=.env
```

| Değişken | Açıklama | Varsayılan |
|---|---|---|
| `APP_ENV` | `development` \| `staging` \| `production` | `development` |
| `ALLOW_DEMO_DATA` | Production'da demo verinin AÇIKÇA izni | `false` |
| `APP_DATA_SOURCE` | `mock` \| `supabase` \| `remote` \| `izmir_open_api` | `mock` |
| `SUPABASE_URL` | Supabase proje URL'i | — |
| `SUPABASE_ANON_KEY` | Herkese açık (publishable/anon) anahtar | — |
| `REMOTE_API_BASE_URL` | Özel REST API kökü | — |
| `IZMIR_OPEN_API_URL` | İzmir Belediyesi resmî nöbet endpoint'i | — |
| `DUTY_IMPORT_API_URL` | İçe aktarma kaynağı (yönetici araçları) | — |
| `DUTY_IMPORT_API_TOKEN` | Kaynak API token'ı (mobil pakete girmez) | — |
| `MAP_PROVIDER` | `osm` \| `google` | `osm` |
| `ETA_ENABLED` | Tahmini süre (rota sağlayıcısı gerekir) | `false` |

> Supabase **service_role** anahtarı hiçbir koşulda mobil uygulamaya,
> `.env.example`'a veya kaynak koda konmaz. Yalnızca Edge Function
> ortamında yaşar.

### Supabase kurulumu

```bash
supabase login
supabase link --project-ref <proje-ref>
supabase db push            # 7 migration: şema, roller/RPC, RLS, import, rate limit, batch/kalite
supabase db reset           # (opsiyonel, YALNIZCA yerel/dev) seed dahil sıfırdan kur
supabase functions deploy import-duty-pharmacies
supabase functions deploy sync-duty-schedules   # zamanlanmış senkron iskeleti
```

Production için elle komut yerine güvenli zincir önerilir (idempotent,
seed/reset çalıştırmaz, secret loglamaz):

```powershell
.\tool\deploy_supabase_production.ps1 -ProjectRef <ref> -RunMigrations -DeployFunctions -VerifyAfterDeploy
```

Admin rolü ataması yalnızca service_role ile yapılır:

```sql
insert into public.user_roles (user_id, role) values ('<auth-uid>', 'admin');
```

## Gerçek veri bağlama

Üç yol vardır; hepsi aynı normalize/doğrulama hattından geçer:

**1) JSON/CSV dosyası (yönetici):** Biçimler için
[docs/import_examples](docs/import_examples/), tam sözleşme için
[docs/data_source_contract.md](docs/data_source_contract.md).

```bash
# Doğrula (geçersiz kayıt varsa exit 1):
dart run tool/import_duty_pharmacies.dart validate --file veriler.json

# Kuru çalıştırma (hedefe yazmaz):
dart run tool/import_duty_pharmacies.dart import --file veriler.json --dry-run

# Supabase'e güvenli gönderim (admin JWT; service role DEĞİL):
dart run tool/import_duty_pharmacies.dart import --file veriler.csv \
  --endpoint https://<proje>.functions.supabase.co/import-duty-pharmacies \
  --token <ADMIN_JWT>

# Profil durumları:
dart run tool/import_duty_pharmacies.dart status
```

Ek seçenekler: `--json-summary`, `--max-records`, `--timeout`, `--retries`,
`--verbose/--quiet` (`help` komutuna bakın). Sunucuya ulaşan istekler
non-idempotent olduğundan yalnızca AĞ hatasında yeniden denenir.

**2) Kaynak profili (kod yazmadan):** `config/data_sources/*.yaml` — alan
eşlemesi, saat dilimi, `root_path`, öncelik ve HTTP ayarları profille
tanımlanır; URL/token yalnızca environment değişkeni adıyla referanslanır.
`import --source <id>` ile çalıştırılır. Rehber:
[docs/official_source_onboarding.md](docs/official_source_onboarding.md).

**3) Uygulamanın doğrudan okuması:** `APP_DATA_SOURCE=supabase` (önerilen)
veya `remote`. Uygulama `get_duty_pharmacies` RPC'sini çağırır.

## Çalıştırma ve testler

```bash
flutter analyze                          # 0 sorun beklenir
flutter test                             # 226 unit + widget testi
flutter test integration_test -d <id>    # 10 uçtan uca senaryo (cihaz gerekir)
```

Staging yapılandırma davranışları ortam değişkeniyle ayrıca doğrulanır:

```bash
flutter test --dart-define=APP_ENV=staging test/features/settings test/core/config
```

Gerçek (staging) Supabase projesine karşı uçtan uca akış — yalnızca
credential verildiğinde çalışır, verilmezse kendini SKIPPED işaretler:

```bash
flutter test integration_test/remote_supabase_test.dart -d <id> \
  --dart-define=APP_ENV=staging --dart-define=APP_DATA_SOURCE=supabase \
  --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=REMOTE_TEST_PHARMACY=RC_TEST_Eczanesi_1
```

### Backend doğrulaması (Docker gerekmez)

```powershell
.\tool\verify_local_backend.ps1
```

Gömülü PostgreSQL 17 üzerinde bootstrap + 7 migration + seed'i sıfırdan
kurar; **52 veritabanı davranış testi** (RLS anonim/kullanıcı/admin, veri
bütünlüğü, RPC sınırları, rapor rate limit, batch/karantina/rollback) ve
**26 Edge Function HTTP senaryosu** (import: 401/403/400/413/429, kısmi
hata, duplicate, karantina kararları, kalite ölçümü; zamanlanmış senkron:
CRON_SECRET, kaynak kesintisi, çoğalma yok, karantina) çalıştırır; import
CLI'yi örnek dosyalarla doğrular. Ayrıntı ve Docker'lı tam yığın:
[docs/backend_local_setup.md](docs/backend_local_setup.md).

### Release Candidate zinciri

```powershell
.\tool\preflight_supabase_production.ps1   # statik + credential ön kontrolleri
.\tool\verify_release_candidate.ps1        # format→analyze→test→backend→build→imza→rapor
```

Rapor: `build/reports/release_candidate_report.md` (karar:
`PASS / PASS_WITH_WARNINGS / BLOCKED`). Karantina/rollback operasyonu:
[docs/operations_runbook.md](docs/operations_runbook.md).

Emülatörde Türkiye konumu simüle etmek için:

```bash
adb -s emulator-5554 emu geo fix 32.8597 39.9334   # Ankara (lng lat sırası!)
```

## Android build

```bash
flutter build apk --debug
flutter build apk --release        # imza yoksa debug anahtarıyla imzalanır
flutter build appbundle --release  # Play yüklemesi için keystore ZORUNLU
```

**Release imzalama (sessiz fallback yok):** Keystore `android/key.properties`
veya `KEYSTORE_PATH/KEYSTORE_PASSWORD/KEY_ALIAS/KEY_PASSWORD` environment
değişkenleriyle verilir. Keystore yoksa çıktı **imzasızdır** (mağazaya
yüklenemez, build logunda açık uyarı); yerel deneme için debug imzası ancak
`ALLOW_DEBUG_SIGNED_RELEASE=true` ile bilinçli açılır. Kurulum ve doğrulama:
[docs/release_signing.md](docs/release_signing.md). Yayın öncesi tam liste:
[docs/store/release_checklist.md](docs/store/release_checklist.md).

## Güvenlik notları

- RLS aktiftir: eczane/nöbet verisi herkese okunur; yazma yalnızca `admin`
  rolüne; favoriler yalnızca sahibine; raporlar oluşturulabilir ama
  kullanıcılar birbirinin raporunu okuyamaz.
- `import-duty-pharmacies` fonksiyonu JWT doğrular ve rolü **sunucu
  tarafında** `user_roles` üzerinden denetler; istemcinin "adminim"
  demesine güvenilmez.
- `security definer` fonksiyonlarda `search_path` sabitlenmiştir.
- Rapor gönderiminde istemci tarafı cooldown vardır; sunucu tarafı rate
  limit için Edge Function'da hazır genişleme noktası bırakılmıştır
  (istemci kontrolü tek başına güvenlik sayılmaz).
- Hata raporlayıcı konum, telefon, anahtar gibi hassas verileri loglamaz.

## Mağaza hazırlığı

[docs/store/](docs/store/) altında: TR/EN Play Store metinleri, gizlilik
politikası taslağı, Data Safety form notları ve release kontrol listesi.
Metinler uygulamanın gerçek davranışıyla uyumludur; "anlık/kesin veri" veya
sağlık hizmeti garantisi verilmez.

## Dokümantasyon

| Belge | İçerik |
|---|---|
| [docs/backend_local_setup.md](docs/backend_local_setup.md) | Docker'sız ve Docker'lı yerel backend |
| [docs/backend_production_setup.md](docs/backend_production_setup.md) | Production Supabase kurulumu |
| [docs/data_source_contract.md](docs/data_source_contract.md) | Kaynak veri sözleşmesi |
| [docs/official_source_onboarding.md](docs/official_source_onboarding.md) | Resmî kaynak bağlama süreci |
| [docs/release_signing.md](docs/release_signing.md) | Android imzalama |
| [docs/google_play_release.md](docs/google_play_release.md) | Mağaza yayın rehberi + uygulama kimliği |
| [docs/incident_response.md](docs/incident_response.md) | Olay müdahale |
| [docs/backup_and_restore.md](docs/backup_and_restore.md) | Yedekleme/geri yükleme |

## Bilinen sınırlamalar

- **Veri kapsamı İzmir ile sınırlıdır** — resmî belediye API'si diğer illeri
  sağlamaz; uygulama başka bir şehre İzmir kaydı atamaz.
- **Tam Supabase yığını (PostgREST/GoTrue) yerelde doğrulanmadı** — bu
  makinede Docker bulunmadığından SQL/RLS/RPC gömülü PostgreSQL'de, Edge
  Function gerçek Deno + mock istemciyle test edildi; uygulamanın Supabase
  API'siyle uçtan uca çalışması Docker'lı ortam veya gerçek proje gerektirir.
- **Tahmini yolculuk süresi kapalıdır** — rota sağlayıcısı olmadan süre
  uydurulmaz (`RouteDurationProvider` arayüzü hazırdır).
- İlçe listeleri büyükşehirler için ayrıntılı, diğer illerde "Merkez"
  düzeyindedir; backend'den genişletilebilir.
- Bildirim **gönderimi** pasiftir; tercih + servis soyutlaması hazırdır.
- Google Maps katmanı eklenmemiştir (soyutlama hazır, OSM kullanılır).
- Hesap girişi (Supabase Auth UI) yoktur; favori senkronizasyonu oturum
  açıldığında devreye girecek şekilde kodlanmıştır, uçtan uca test
  edilmemiştir.
- Ekran açık tutma (`ScreenWakeService`) ve hata raporlama
  (`AppErrorReporter`) altyapıdır; gerçek wakelock/Sentry paketleri
  bilinçli olarak eklenmemiştir.
- Rapor rate limit'i veritabanı tetikleyicisiyle sunucu tarafında zorlanır;
  IP bazlı ek koruma istenirse Edge Function katmanına eklenebilir.

## Veri etiği ve gizlilik

Demo verisindeki tüm eczane adları, adresler ve telefon numaraları
**kurgusaldır**. Kullanıcı konumu yalnızca cihazda mesafe hesaplamak için
kullanılır; açık izin olmadan sunucuya gönderilmez ve kalıcı saklanmaz.
Ayrıntılar: [docs/store/privacy_policy_draft_tr.md](docs/store/privacy_policy_draft_tr.md).
