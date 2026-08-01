# Veri Kaynağı Pilot Planı

Amaç: Yeni bir resmî/izinli kaynağı **önce tek şehir veya sınırlı ilçe** ile
canlıya almadan doğrulamak. Pilot tamamlanmadan kaynak tüm kapsamıyla
production'a bağlanmaz.

## Ön koşullar

- [ ] Due diligence tamamlandı (`docs/data_source_due_diligence_checklist.md`).
- [ ] Yazılı izin dosyalandı.
- [ ] Kaynak profili hazır: `config/data_sources/<kaynak>.yaml` (enabled: false ile başlar).
- [ ] Staging ortamı hazır (`.env.staging`, ayrı Supabase projesi).

## Pilot kapsamı

```text
Kaynak         :
Pilot il       :
Pilot ilçeler  :
Başlangıç      :
Bitiş (hedef)  : başlangıç + 7 gün
Sorumlu        :
```

## 1. hafta: paralel veri kontrolü (kullanıcıya AÇILMAZ)

Günlük döngü (staging'e, AUTO_PUBLISH=false ile — her batch elle incelenir):

1. **Günlük import:** `dart run tool/import_duty_pharmacies.dart import
   --source <kaynak> --endpoint <staging-fn> ...`
2. **Duplicate ölçümü:** import özetindeki `updated/received` oranı ve
   `data_quality_runs.duplicate_ratio` kaydedilir.
3. **Eski kayıt ölçümü:** `stale_record_count` ve son `last_verified_at`
   yaşları kaydedilir.
4. **Örnek doğrulama:** her gün rastgele 3 eczane telefonla/resmî listeyle
   karşılaştırılır (ad, adres, telefon, nöbet penceresi).
5. **Kullanıcı raporu provası:** staging uygulamasından test raporu akışı
   çalıştırılır; raporun panelde göründüğü doğrulanır.
6. **Günlük not:** sapmalar ve kaynak gecikmesi not edilir.

## Kesinti simülasyonu (1 kez, pilot içinde)

- Bir gün import bilinçli atlanır.
- Beklenen: uygulama son geçerli veriyi tazelik uyarısıyla göstermeye devam
  eder; hiçbir kayıt silinmez; `source_stale` durumu operasyon notuna düşer.

## Başarı ölçütleri (yaygınlaştırma kararı)

| Ölçüt | Eşik |
|---|---|
| Satır hata oranı (`error_ratio`) | < %5 |
| Bilinmeyen il/ilçe | 0 kayıt |
| Duplicate oranı | beklenen güncelleme deseline uygun (açıklanabilir) |
| Telefon doluluğu | > %90 (pilot bölge için) |
| Koordinat doluluğu | > %80 veya adresle telafi edilebilir |
| Örnek doğrulama uyuşmazlığı | 0 kritik (yanlış nöbet) |
| Kaynak gecikmesi | nöbet değişiminden < 2 saat |

## Yaygınlaştırma kararı

```text
Karar            : YAYGINLAŞTIR / PİLOTU UZAT / VAZGEÇ
Gerekçe          :
Karar tarihi     :
Sonraki kapsam   : (ör. +2 il, sonra bölge, sonra ülke geneli)
```

Yaygınlaştırmada da her yeni kapsam artışı ilk 3 gün `AUTO_PUBLISH=false`
(elle onay) ile izlenir; kalite eşikleri aşılırsa batch otomatik karantinaya
düşer ve `rollback_import_batch` ile güvenli geri dönüş her zaman mümkündür.
