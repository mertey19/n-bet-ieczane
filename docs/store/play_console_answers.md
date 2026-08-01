# Play Console Form Yanıtları — Nöbetçi Eczanem

Bu belge, Play Console'daki her formun uygulamanın GERÇEK davranışına göre
nasıl doldurulacağını tek yerde toplar. Formlar değişebilir; alan adları
2026 arayüzüne göredir.

## 0. Hesap türü (yükleme öncesi karar)

- Uygulama "pharmacy services" kapsamında **sağlık uygulaması** sayılır
  (Medication and Treatment Management). Google'ın rehberine göre sağlık
  hizmeti kapsamındaki uygulamalarda büyük olasılıkla **kuruluş (organization)
  hesabı** gerekir; kuruluş hesabı için **D-U-N-S numarası** şarttır.
  Kaynak: https://support.google.com/googleplay/android-developer/answer/13634885
- Mevcut kişisel hesabınla (Patiro yayıncısı) başvurup inceleme sırasında
  kuruluş hesabı istenirse süreç uzar; başvurudan ÖNCE Health apps
  beyanındaki hesap uygunluğunu kontrol et.
- **Kapalı test şartı:** Kişisel hesap 13 Kasım 2023'ten sonra açıldıysa
  production erişimi için en az **12 test kullanıcısının 14 gün kesintisiz**
  kapalı testte kalması gerekir. Patiro yayınlandığına göre hesap büyük
  olasılıkla bu şartın öncesinden; Console > Production sayfası şartı
  gösteriyorsa geçerli demektir.

## 1. Health apps beyanı

Kaynak: https://support.google.com/googleplay/android-developer/answer/14738291

| Soru | Yanıt |
|---|---|
| Uygulama sağlık kategorisinde mi? | Evet |
| Kategori | Medication and treatment management → "Pharmacy services / medication availability" en yakın seçenek |
| Tıbbi cihaz mı / tanı-tedavi öneriyor mu? | Hayır — yalnızca nöbetçi eczane KONUM/İLETİŞİM bilgisi gösterir |
| Regülasyona tabi mi? | Hayır (tıbbi içerik yok; uygulama içi uyarı: "sağlık hizmeti değildir, 112'yi arayın") |
| Sağlık verisi topluyor mu? | Hayır |

## 2. Veri Güvenliği (Data Safety) formu

Ayrıntılı dayanak: `data_safety_notes.md`. Özet giriş:

| Form alanı | Yanıt |
|---|---|
| Veri topluyor mu? | Evet |
| Veri paylaşıyor mu? | Hayır |
| Aktarım şifreli mi? | Evet (tümü HTTPS) |
| Silme talebi yolu var mı? | Evet — gizlilik politikasındaki e-posta ile |

Beyan edilecek veri türleri:

| Tür | Toplama | Zorunlu mu | Amaç | Paylaşım |
|---|---|---|---|---|
| Approximate location | Evet — YALNIZCA kullanıcı rapor formunda açıkça işaretlerse | İsteğe bağlı | App functionality (bildirimin yerinde doğrulanması) | Hayır |
| Precise location | Hayır (cihaz üzerinde işlenir, gönderilmez) | — | — | — |
| Other user-generated content (rapor açıklaması) | Evet | İsteğe bağlı | App functionality | Hayır |
| Device or other IDs | Hayır (günlük dönen anonim anahtar kalıcı kimlik değildir) | — | — | — |
| Diğer tüm kategoriler | Hayır | — | — | — |

## 3. İçerik derecelendirme (IARC)

- Kategori: Utility/Productivity (referans uygulama)
- Şiddet/cinsellik/kumar/uyuşturucu soruları: tümü Hayır
  (eczane ADI/ADRESİ göstermek ilaç satışı/tanıtımı değildir)
- Kullanıcı etkileşimi: yok (içerik paylaşımı/sohbet yok)
- Beklenen sonuç: PEGI 3 / Everyone

## 4. Diğer beyanlar

| Form | Yanıt |
|---|---|
| Reklam içeriyor mu? | Hayır (reklam SDK'sı yok) |
| Uygulama erişimi (App access) | Tüm işlevler kısıtsız; hesap GEREKMEZ → "All functionality is available without special access" |
| Hedef kitle | 18+ (veya 13+; çocuklara yönelik DEĞİL — "appeal to children" işaretleme) |
| Haberler uygulaması mı? | Hayır |
| COVID-19 durum/izleme mi? | Hayır |
| Devlet uygulaması mı? | Hayır |
| Finansal özellik var mı? | Hayır |

## 5. Mağaza girişi (Store listing)

| Alan | Değer |
|---|---|
| Uygulama adı | Nöbetçi Eczanem |
| Kısa açıklama / uzun açıklama | `google_play_description_tr.md` / `google_play_description_en.md` |
| Uygulama simgesi | 512×512 (İKON YENİLENECEK — kırmızı haç kullanılamaz; bkz. release_checklist) |
| Özellik görseli | 1024×500 — `docs/store/assets/feature_graphic.png` |
| Ekran görüntüleri | `docs/store/assets/` altındaki TR görüntüler (min 2, öneri 4-8) |
| Kategori | Medical |
| E-posta | tolbiyy@gmail.com |
| Gizlilik politikası URL'si | https://mertey19.github.io/nobetci-eczanem/gizlilik/ |

Veri kapsamı mağaza açıklamasında açıkça belirtilmelidir: uygulama şu anda
yalnızca İzmir için İzmir Büyükşehir Belediyesi Açık Veri API'sinden güncel
nöbet listesi sunar.

## 6. Yayın kanalı sırası

1. Internal testing: imzalı AAB'yi yükle, kendi cihazında smoke test
2. Closed testing: (kişisel hesap + yeni hesap şartı geçerliyse 12 kişi/14 gün)
3. Production: staged rollout %10 → %50 → %100

Her adım öncesi: `.\tool\verify_release_candidate.ps1` kararı
PASS/PASS_WITH_WARNINGS olmalı; BLOCKED ile yükleme YAPILMAZ.
