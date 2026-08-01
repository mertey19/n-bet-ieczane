# Android Release İmzalama

## Kavramlar

**Upload keystore nedir?** Play Console'a AAB yüklerken kullanılan anahtarın
bulunduğu dosyadır (`upload-keystore.jks`). Google Play, yüklemenin sizden
geldiğini bu anahtarın imzasıyla doğrular.

**Google Play App Signing nedir?** Kullanıcı cihazlarına giden APK'ları
imzalayan **app signing key** Google'da saklanır; sizde yalnızca **upload
key** kalır. Yeni uygulamalarda Play Console varsayılanıdır ve önerilir:

- Upload key kaybolursa Google'dan **upload key reset** talep edilebilir
  (app signing key kaybolmadığı için uygulama ölmez).
- Play App Signing yoksa ve tek anahtar kaybolursa uygulama kimliği kalıcı
  olarak kaybedilir; bu nedenle Play App Signing'i kapatmayın.

**Debug ile release imzası farkı:** Debug imzası, SDK'nın makinede otomatik
ürettiği `CN=Android Debug` sertifikasıdır; yalnızca geliştirme kurulumları
içindir, mağaza kabul etmez ve her makinede farklıdır. Release (upload)
imzası sizin ürettiğiniz, uzun ömürlü ve YEDEKLENEN anahtardır.

## Bu projedeki davranış (kod ile doğrulanmıştır)

`android/app/build.gradle.kts` üç durumu destekler; **sessiz debug fallback
yoktur**:

| Durum | Sonuç |
|---|---|
| Keystore tanımlı (env veya key.properties) | Gerçek imzalı release ✔ |
| `ALLOW_DEBUG_SIGNED_RELEASE=true` | Debug imzalı release (yalnızca yerel deneme; mağazaya YÜKLENEMEZ) |
| Hiçbiri | **İMZASIZ** çıktı + build logunda açık uyarı (mağazaya yüklenemez) |

## Keystore üretimi (bir kez, güvenli makinede)

> Araçlar keystore'u arka planda otomatik ÜRETMEZ; üretim bilinçli ve
> geliştirici tarafından yapılır. Tek komutluk interaktif yardımcı:

```powershell
.\tool\create_upload_keystore.ps1
```

Yardımcı; parolaları gizli ister (ekrana/loga yazmaz), keystore'u proje
DIŞINDA üretir (`%USERPROFILE%\NobetciEczanemKeys`), `android/key.properties`
dosyasını yazar ve alias'ı doğrular. Elle üretim tercih edilirse:

```powershell
keytool -genkeypair `
  -v `
  -keystore upload-keystore.jks `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000 `
  -alias upload
```

## Saklama kuralları

1. **Nerede saklanmalı:** Repo DIŞINDA, tam disk şifreli bir konumda
   (ör. kullanıcı profili altında ayrılmış bir dizin). Proje klasörüne,
   Downloads'a veya paylaşılan sürücülere KONMAZ.
2. **Parola yöneticisi:** `storePassword` ve `keyPassword` yalnızca parola
   yöneticisinde saklanır; dosyaya, komut geçmişine, belgeye yazılmaz.
   (Bu belgede örnek şifre YOKTUR; örnek şifre yazmayın.)
3. **En az iki güvenli yedek:** keystore dosyasının şifreli iki ayrı yedeği
   (ör. şifreli harici disk + güvenilir bulut kasası). Yedeğin geri
   okunabildiği yılda bir test edilir.
4. **Git'e girmez:** `key.properties`, `*.jks`, `*.keystore`
   `android/.gitignore` içindedir (doğrulandı). Yeni bir kopyayı yanlışlıkla
   proje içine koymayın.

## Yapılandırma — Seçenek 1: key.properties (yerel)

```powershell
copy android\key.properties.example android\key.properties
# storeFile/storePassword/keyAlias/keyPassword doldurun.
```

## Yapılandırma — Seçenek 2: Environment (CI)

```powershell
$env:KEYSTORE_PATH="<guvenli-konum>\upload-keystore.jks"
$env:KEYSTORE_PASSWORD="<parola yoneticisinden>"
$env:KEY_ALIAS="upload"
$env:KEY_PASSWORD="<parola yoneticisinden>"
flutter build appbundle --release
```

Secret'lar Gradle çıktısına yazdırılmaz. Bu yol, tek kullanımlık bir test
keystore'u ile uçtan uca DOĞRULANMIŞTIR; mağaza keystore'u depoda
üretilmemiştir.

## Doğrulama

Tek komut (APK + AAB + keystore + fingerprint):

```powershell
.\tool\verify_android_signing.ps1
```

Sınıflandırma: `UNSIGNED` / `DEBUG_SIGNED` / `UPLOAD_SIGNED` /
`UNKNOWN_CERTIFICATE`. Debug sertifikalı paket UPLOAD_SIGNED **sayılmaz**;
script şifreleri terminale yazmadan (`-storepass:env`) çalışır.

Elle doğrulama:

```powershell
# APK imza ve sertifika
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.1.0\apksigner.bat" `
  verify --print-certs build\app\outputs\flutter-apk\app-release.apk

# AAB imza (jar imzası)
jarsigner -verify -verbose -certs build\app\outputs\bundle\release\app-release.aab

# Sertifika SHA-1 / SHA-256 fingerprint (Play Console ile karşılaştırın)
keytool -printcert -jarfile build\app\outputs\flutter-apk\app-release.apk
```

**Fingerprint doğrulaması:** İlk yüklemeden sonra Play Console > Setup >
App integrity sayfasındaki upload key SHA-256'sının yereldeki değerle
birebir aynı olduğunu doğrulayın; farklıysa yanlış keystore kullanıyorsunuz.

## Upload key kaybolursa

1. Panik yok: Play App Signing açıksa uygulama kaybolmaz.
2. Play Console > Setup > App integrity > "Request upload key reset".
3. Yeni keystore üretin (yukarıdaki komut), yeni sertifikanın `.pem` çıktısını
   Google'a yükleyin.
4. Reset onaylanana dek yeni sürüm yüklenemez (genellikle birkaç gün).
5. Olayı `docs/incident_response.md` düzenine göre kayıt altına alın ve yedek
   stratejisini güncelleyin.

## Sık hatalar

- "DOES NOT VERIFY / Missing META-INF": çıktı imzasız — keystore
  yapılandırmasını kontrol edin.
- `CN=Android Debug` görülüyorsa: `ALLOW_DEBUG_SIGNED_RELEASE` açık kalmış
  olabilir; mağaza için kapatın.
- `jarsigner` bulunamıyorsa: Android Studio JBR (`C:\Program Files\Android\
  Android Studio\jbr\bin`) veya JDK `bin` dizinini PATH'e ekleyin.
