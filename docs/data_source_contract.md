# Nöbet Verisi Kaynak Sözleşmesi

Bu belge, Nöbetçi Eczanem'e **resmî veya yazılı izinli** bir nöbetçi eczane
veri kaynağı bağlanırken uyulması gereken teknik ve idari sözleşmeyi tanımlar.
İzinsiz web scraping hiçbir koşulda yapılmaz.

## 1. Kaynak uygunluk şartları

Bir kaynak ancak şu özellikleri taşıyorsa bağlanır:

- **Resmî veya yazılı izinli** (eczacı odası, il sağlık müdürlüğü, belediye
  veya sahibiyle yazılı anlaşma yapılmış servis)
- **Düzenli güncellenen** (en az günde bir; nöbet değişimlerinde daha sık)
- **Kullanım koşulları açık** (lisans/izin metni dosyalanmış)
- **Tarih ve saat içeren** nöbet pencereleri
- **İl ve ilçe bilgisi bulunan** kayıtlar
- Sağlık bağlamında kullanmaya uygun **makul güvenilirlik**

Kaynak sahibi iletişim bilgisi (doldurulacak):

```text
Kaynak sahibi : [kurum adı]
Yetkili       : [ad soyad]
E-posta       : [adres]
İzin belgesi  : [dosya/He referans no]
```

## 2. Kabul edilen veri biçimleri

| Biçim | Taşıyıcı | Not |
|---|---|---|
| JSON dizisi | REST uç noktası veya dosya | Tercih edilen |
| JSON nesnesi + `root_path` | REST/dosya | Liste, kökten `data.items` gibi bir yolda olabilir |
| CSV (UTF-8, başlık satırlı) | Dosya | RFC 4180 tırnaklama |

## 3. Alanlar

### Zorunlu

| Alan | Tür | Kural |
|---|---|---|
| `name` | string | 2–200 karakter |
| `city` | string | 81 ilden biri (Türkçe harf duyarlı eşleşir, kanonik ada çevrilir) |
| `district` | string | Boş olamaz |
| `address` | string | ≥ 5 karakter |
| `duty_start` | string | ISO 8601 |
| `duty_end` | string | ISO 8601, `duty_start`'tan sonra |

### Opsiyonel

| Alan | Tür | Kural |
|---|---|---|
| `external_id` | string | Kaynak sistemin kalıcı kimliği (ŞİDDETLE önerilir) |
| `phone` | string | Normalize sonrası ≥ 7 hane; geçersizse kayıt düşmez, telefon atılır |
| `latitude`/`longitude` | number | Aralık içinde ve (0,0) değil; geçersizse koordinat atılır, kayıt kalır |

## 4. Saat dilimi şartı

- Zaman değerleri **offset içermelidir** (`2026-07-30T19:00:00+03:00`).
- Offset yoksa kaynak profili `timezone` alanına göre sabit fark uygulanır;
  Türkiye 2016'dan beri kalıcı UTC+3 kullandığı için `Europe/Istanbul`
  güvenle `+03:00` kabul edilir. Bilinmeyen dilim → içe aktarma uyarı üretir.
- Veritabanında tüm zamanlar `timestamptz` olarak saklanır; görüntüleme
  cihazın yerel saatindedir.
- Gece yarısını aşan nöbetler (19:00 → ertesi 09:00) doğal olarak desteklenir;
  pencere üst sınırı 48 saattir.

## 5. External ID stratejisi

- Kaynak kalıcı bir kimlik veriyorsa `external_id` olarak aynen taşınır.
- Kaynak kimlik vermiyorsa **üretmeyin**; boş bırakın. Sistem doğal anahtara
  düşer (bkz. §6). Yapay üretilmiş kararsız kimlikler mükerrer kayıt üretir.

## 6. Eczane eşleştirme stratejisi

Sırasıyla:

1. `(source, external_id)` — kaynak kimliği varsa tek gerçek anahtar.
2. Doğal anahtar `(name, city, district)` — dış kimlik yoksa.

Ad tek başına ASLA benzersiz kabul edilmez. Aynı `(name, city, district)`
ile farklı adresli iki gerçek eczane varsa kaynak sahibinden `external_id`
talep edilir; bu çakışma içe aktarmada güncelleme olarak görünür ve pilot
testte yakalanmalıdır.

Nöbet kaydı `(pharmacy_id, duty_start)` ile teklenir; aynı kayıt tekrar
geldiğinde **güncellenir, çoğaltılmaz** (veritabanı benzersiz index'i ile
zorlanır).

## 7. Normalizasyon kuralları

- **Şehir:** Türkçe harf duyarlı eşleşme (`İSTANBUL` → `İstanbul`); 81 il
  listesi dışındaki değer satır hatasıdır.
- **İlçe:** Kırpılır; şimdilik serbest metindir (il içi tutarlılık kaynaktan
  beklenir).
- **Telefon:** Rakam dışı karakterler ayıklanır, `+` korunur; "dahili"
  bölümleri arama sırasında atılır.
- **Koordinat:** [-90,90]/[-180,180] aralığı ve (0,0) yasağı; string sayılar
  ve virgüllü ondalık kabul edilir.

## 8. Tekrar (duplicate) davranışı

- Parti içi aynı `(eczane anahtarı + duty_start)` → ilk kayıt işlenir,
  tekrarlar `skipped` sayılır ve raporlanır.
- Partiler arası aynı kayıt → `updated` olarak işlenir.
- Özet her koşulda `received/valid/inserted/updated/skipped/failed` sayar.

## 9. Hata ve kesinti davranışı

- **Tek bozuk satır** aktarımı durdurmaz; satır bazlı raporlanır.
- **Kaynak tamamen başarısızsa** mevcut geçerli veri SİLİNMEZ; uygulama son
  başarılı veriyi yaşıyla birlikte göstermeye devam eder.
- İçe aktarma hattı hiçbir zaman toplu `DELETE` çalıştırmaz.

## 10. Silme / pasife alma stratejisi

Kaynaktan düşen eczane kaydı silinmez; `is_verified=false` işaretlenir ve
nöbet penceresi bitince listeden doğal olarak düşer. Kalıcı temizlik yalnızca
yönetici kararıyla, yedek alınarak yapılır (bkz. docs/backup_and_restore.md).

## 11. Çoklu kaynak ve öncelik

- Her profil `priority` taşır (küçük değer üstün).
- Aynı eczane iki kaynaktan gelirse `external_id` uzayları `source` ile
  ayrıldığından kayıtlar ayrışır; doğal anahtar çakışırsa YÜKSEK öncelikli
  kaynağın koşusu son yazan olacak şekilde zamanlanır ve düşük öncelikli
  kaynak o il için devre dışı bırakılır. Otomatik alan birleştirme yapılmaz;
  çakışma logu insan incelemesine düşer.

## 12. Son doğrulama zamanı

Her başarılı içe aktarma, nöbet kaydının `last_verified_at` alanını günceller;
uygulama bunu "{X} önce doğrulandı" olarak gösterir ve "Güncel" filtresinde
kullanır (eşik: 24 saat, `AppConfig.recordVerificationMaxAge`).

## 13. Uygulama noktaları

- Profil şeması: `config/data_sources/*.yaml` (kimlik bilgisi İÇERMEZ;
  URL/token yalnızca environment değişkeni adıyla referanslanır)
- Doğrulama/normalizasyon: `lib/features/data_import/domain/duty_pharmacy_record_parser.dart`
- Güvenli yazma: `supabase/functions/import-duty-pharmacies` (admin JWT +
  sunucu tarafı rol kontrolü + rate limit + boyut sınırı)
