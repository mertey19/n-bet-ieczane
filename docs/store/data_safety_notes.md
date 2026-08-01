# Google Play "Veri Güvenliği" Formu Notları

Bu notlar, Play Console'daki Data Safety formunu uygulamanın GERÇEK
davranışına göre doldurmak içindir (mevcut kod tabanı: v1.0.0).

## Veri toplama ve paylaşım özeti

| Soru | Yanıt | Dayanak |
|---|---|---|
| Uygulama kullanıcı verisi topluyor mu? | Evet, sınırlı (aşağıda) | Rapor gönderimi sunucuya gider |
| Uygulama kullanıcı verisi paylaşıyor mu? | Hayır | Üçüncü tarafa aktarım yok |
| Veriler şifreli aktarılıyor mu? | Evet | Tüm uçlar HTTPS |
| Kullanıcı veri silme talep edebiliyor mu? | Raporlar için yayıncıya başvuru | Hesap sistemi yok |

## Tür bazında beyan

- **Konum (yaklaşık/kesin):** Cihaz ÜZERİNDE işlenir; varsayılan olarak
  TOPLANMAZ. Yalnızca kullanıcı "bilgi hatası bildir" formunda konum eklemeyi
  açıkça işaretlerse, tek seferlik olarak raporla birlikte gönderilir.
  Formda: "Collected — optional, user-initiated, not shared" olarak beyan edin.
- **Kişisel bilgiler (ad, e-posta, telefon):** Toplanmaz.
- **Sağlık verileri:** Toplanmaz.
- **Mesajlar / fotoğraflar / dosyalar:** Toplanmaz.
- **Uygulama etkinliği:** Toplanmaz (analitik SDK yok).
- **Cihaz kimlikleri / reklam kimliği:** Toplanmaz (reklam SDK yok).
- **Serbest metin (rapor açıklaması):** Kullanıcının yazdığı açıklama
  sunucuya gider. Kullanıcıdan kişisel veri YAZMAMASI istenir; formda
  "App functionality" amacıyla "Other user-generated content" olarak beyan edin.
- **Anonim istemci anahtarı (client_key):** Rapor gönderimlerinde, rate limit
  için cihazda rastgele üretilen ve GÜNLÜK dönen kısa ömürlü anahtar
  raporla birlikte gider. Kalıcı cihaz tanımlayıcısı DEĞİLDİR ve kimlikle
  ilişkilendirilemez; formda "Device or other IDs" beyanı GEREKTİRMEZ
  (kalıcı olmadığı ve tekil takibe uygun olmadığı için), ancak gizlilik
  politikasında açıkça anlatılmıştır.

## Teknik zorunlu aktarımlar
- Harita karoları OpenStreetMap'ten çekilir; IP adresi ve istenen bölge
  OSM'ye iletilir. Play formunda bu "veri toplama" sayılmaz (cihaz dışına
  uygulama geliştiricisine veri gitmiyor) ancak gizlilik politikasında
  açıkça belirtilmiştir.

## Değişiklik takibi
Aşağıdaki özellikler eklenirse form GÜNCELLENMELİDİR:
- Hesap/oturum (Supabase Auth) → kişisel bilgiler beyanı
- Crashlytics/Sentry → tanılama verileri beyanı
- Push bildirimleri (FCM) → cihaz tanımlayıcı beyanı
