# Google Play Yayın Rehberi

## Ürün kimliği

| Öğe | Mevcut değer | Not |
|---|---|---|
| Uygulama adı | Nöbetçi Eczanem | `AppConfig.appName` + AndroidManifest label + iOS CFBundleDisplayName |
| Application ID | `com.nobetcieczanem.nobetci_eczanem` | GEÇİCİ güvenli kimliktir; yayınlanmış bir markanın/domainin sahipliği varsayılmamıştır |
| iOS bundle id | `com.nobetcieczanem.nobetciEczanem` (Xcode ayarı) | Android ile aynı kararla birlikte netleştirilmeli |
| versionName/versionCode | pubspec `version: 1.0.0+1` | Her mağaza yüklemesinde `+N` artırılır |

### Application ID'yi değiştirme (yayından ÖNCE, bir kez)

Play'e ilk yüklemeden sonra application id DEĞİŞTİRİLEMEZ. Sahip olduğunuz
bir domain'e karar verip (ör. `tr.com.ornek.nobetcieczanem`) şu noktaları
birlikte güncelleyin:

1. `android/app/build.gradle.kts` → `applicationId` ve `namespace`
2. Kotlin paket dizini: `android/app/src/main/kotlin/<yeni/yol>/MainActivity.kt`
   (package satırı dahil)
3. `integration_test` / smoke komutlarındaki paket adı geçen yerler
   (`adb ... com.nobetcieczanem.nobetci_eczanem`)
4. `lib/features/pharmacies/presentation/widgets/pharmacy_map_view.dart`
   → `userAgentPackageName`
5. Deep link/App Links eklendiyse `AndroidManifest.xml` intent filtreleri
6. Firebase/Maps eklendiyse ilgili konsollarda yeni id ile kayıt
7. iOS: Runner target > Bundle Identifier

Arama komutu:

```powershell
rg -n "com.nobetcieczanem" --glob "!build/**"
```

## Yükleme öncesi zorunlular

- [ ] Gerçek upload keystore ile imzalı AAB (docs/release_signing.md);
      `apksigner verify` çıktısında `CN=Android Debug` OLMAMALI
- [ ] `APP_ENV=production` + gerçek `SUPABASE_URL/ANON_KEY` dart-define'ları
      (localhost production build'de reddedilir — doğrulanmış davranış)
- [ ] Resmî veri kaynağı bağlı ve "Veri Durumu" ekranı canlı veri gösteriyor
      (demo veriyle mağaza yayını yapılmaz; `ALLOW_DEMO_DATA` kapalı)
- [ ] `flutter build appbundle --release` + boyut analizi gözden geçirildi
- [ ] docs/store/release_checklist.md tamamen işaretlendi

## Konsol adımları

1. Play Console > Create app (Türkçe varsayılan dil).
2. App content: Data Safety formunu `docs/store/data_safety_notes.md` ile
   birebir doldurun; gizlilik politikası URL'si yayınlanmış olmalı
   (taslak: `docs/store/privacy_policy_draft_tr.md`).
3. Store listing: `docs/store/google_play_description_tr.md` / `_en.md`.
4. İç test kanalına AAB yükleyin → fiziksel cihazda kurulum + smoke test
   (bkz. README > Smoke test akışları).
5. Kapalı test (en az birkaç gün, gerçek kullanıcı) → Production'a staged
   rollout (%10 → %50 → %100).

## Yayın sonrası

- Crash izleme: `AppErrorReporter` adaptörüne Sentry/Crashlytics bağlanınca
  Data Safety formu GÜNCELLENMELİ.
- `pharmacy_reports` kuyruğu ve `data_sync_logs` günlük kontrol.
- Sürüm geri çekme prosedürü: docs/incident_response.md §6.
