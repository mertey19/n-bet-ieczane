# Harita Altyapısı — Üretim Hazırlığı

## Mevcut mimari

- Karo katmanı `PharmacyMapView` içinde tek `TileLayer`'dır; şablon adresi
  **`MAP_TILE_URL`** dart-define'ı ile uygulama kodu değişmeden
  değiştirilebilir. Boşsa varsayılan genel OSM sunucusu kullanılır
  (`AppConfig.osmTileUrl`).
- **User-Agent:** `AppConfig.mapUserAgentPackage`
  (`com.nobetcieczanem.app`) ile uygulamayı tanımlayan kararlı bir kimlik
  gönderilir; uygulama kimliği değişirse
  `tool/set_application_identity.ps1` bu değeri otomatik günceller.
  Operatör iletişim bilgisi: tolbiyy@gmail.com (OSM operasyon
  ekibi gerektiğinde bu adresten ulaşabilir; adres OSM hesabı/iletişimiyle
  eşleşmelidir).
- **Atıf:** Harita üzerinde tıklanabilir "© OpenStreetMap contributors"
  atfı gösterilir; dokunulduğunda
  https://www.openstreetmap.org/copyright açılır. (Önceki çift "© ©"
  gösterimi düzeltilmiştir: atıf widget'ı © önekini kendisi basar.)

## OSM Tile Usage Policy uyumu

Politika: https://operations.osmfoundation.org/policies/tiles/

| Gereksinim | Durum |
|---|---|
| Uygulamayı tanımlayan User-Agent | ✔ `userAgentPackageName` ile |
| Geçerli atıf | ✔ tıklanabilir "© OpenStreetMap contributors" |
| Cache başlıklarına uyum | ✔ flutter_map `BuiltInMapCachingProvider` HTTP cache kurallarına göre saklar; disk üst sınırı `AppConfig.mapTileCacheMaxBytes` (128 MB) |
| Toplu indirme / prefetch yasağı | ✔ uygulamada bölge indirme veya karo prefetch özelliği YOKTUR ve eklenmemelidir |
| Ağır kullanım yasağı | ⚠ genel sunucu SLA'sızdır; kullanıcı tabanı büyüdüğünde lisanslı sağlayıcıya geçin |

## Lisanslı sağlayıcıya geçiş (önerilen)

Uygulama güncellemesi GEREKMEZ; yalnızca build tanımı değişir:

```text
# MapTiler (https://www.maptiler.com/ — API anahtarı gerekir)
MAP_TILE_URL=https://api.maptiler.com/maps/streets-v2/{z}/{x}/{y}.png?key=<ANAHTAR>

# Stadia Maps (https://stadiamaps.com/)
MAP_TILE_URL=https://tiles.stadiamaps.com/tiles/osm_bright/{z}/{x}/{y}.png?api_key=<ANAHTAR>
```

Notlar:

- Anahtarlı karo adresleri de herkese açık anahtar sınıfındadır (istemciden
  görülebilir); sağlayıcı panelinden alan adı/paket kısıtı tanımlayın.
- Sağlayıcı değişince atıf gereksinimi de değişebilir (ör. MapTiler kendi
  atfını ister); `SimpleAttributionWidget` kaynağı buna göre güncellenmelidir.
- Sağlayıcı seçiminde `docs/data_source_due_diligence_checklist.md`
  bölüm A (lisans/koşullar) mantığı uygulanır.

## Doğrulama

- `.env.production` içinde `MAP_TILE_URL` localhost içeremez
  (preflight/RC denetimi).
- Karo yüklenemediğinde uygulama çökmez (`silenceExceptions: true`);
  çevrimdışı durumda liste akışı önbellekten çalışmaya devam eder.
