# Release Kontrol Listesi — Nöbetçi Eczanem

## Kod ve test
- [ ] `dart format --output=none --set-exit-if-changed .` temiz
- [ ] `flutter analyze` 0 sorun
- [ ] `flutter test` tamamı yeşil
- [ ] `flutter test integration_test -d <cihaz>` tamamı yeşil
- [ ] Secret taraması temiz (`rg -n -i "service_role|api.?key|secret|password|bearer|private.?key|access.?token" lib android ios supabase`)

## Veri
- [x] `APP_DATA_SOURCE=izmir_open_api` ve resmî HTTPS endpoint yapılandırıldı
- [x] İzmir Büyükşehir Belediyesi Açık Veri endpoint'i dolu sonuç dönüyor
- [ ] Demo modda YAYINLANMAYACAKSA: mock ile yayın yapılacaksa mağaza
      metninde demo uyarısının korunduğu doğrulandı
- [ ] Migration'lar üretim projesine uygulandı (`supabase db push`)
- [ ] RLS politikaları aktif (Studio > Authentication > Policies)
- [ ] `user_roles` tablosunda yalnızca gerçek adminler var
- [ ] `import-duty-pharmacies` fonksiyonu deploy edildi ve admin-dışı JWT ile 403 dönüyor

## Android
- [ ] `android/key.properties` gerçek keystore ile dolduruldu (Git dışı)
- [ ] `flutter build appbundle --release` başarılı ve **debug imzalı değil**
      (`keytool -printcert -jarfile app-release.aab` ile doğrula)
- [ ] versionCode artırıldı (pubspec `version: x.y.z+N`)
- [ ] Uygulama adı, ikon ve splash gerçek cihazda doğru görünüyor
- [ ] Android 12/13/14+ gerçek cihaz veya emülatörde smoke test
- [ ] İzinler yalnızca: INTERNET, ACCESS_COARSE_LOCATION, ACCESS_FINE_LOCATION

## Mağaza
- [ ] Ekran görüntüleri güncel sürümden alındı
- [ ] TR/EN açıklamalar (docs/store) yüklendi
- [ ] Gizlilik politikası yayınlandı ve URL forma girildi
- [ ] Data Safety formu `data_safety_notes.md` ile uyumlu dolduruldu
- [ ] "Nöbet bilgileri değişebilir; eczaneyi telefonla doğrulayın" uyarısı
      açıklamada mevcut
- [ ] Sağlık hizmeti garantisi verilmediği kontrol edildi

## Yayın sonrası
- [ ] Veri senkron zamanlaması (cron) çalışıyor; `data_sync_logs` başarılı
- [ ] Rapor kutusu (pharmacy_reports) düzenli inceleniyor
- [ ] Çökme/hata raporlayıcı (Sentry/Crashlytics) bağlanacaksa
      `AppErrorReporter` adaptörü ile eklenip Data Safety formu güncellenecek
