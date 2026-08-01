# Operasyon Runbook'u

Günlük/haftalık operasyon görevleri ve izleme modeli. Olay anında ne
yapılacağı için: `docs/incident_response.md`.

## 1. Olay modeli (sağlayıcıdan bağımsız)

Backend olayları `supabase/functions/_shared/ops_events.ts` üzerinden tek
satırlık yapısal JSON olarak loglanır. Harici ücretli monitoring servisi
BAĞLI DEĞİLDİR; herhangi bir log toplayıcı bu formatı tüketebilir.

Alanlar:

```json
{
  "ts": "2026-07-31T12:00:00.000Z",
  "event": "import_quarantined",
  "severity": "warning",
  "source": "import-duty-pharmacies",
  "batch_id": "<uuid|null>",
  "context": { "received": 120, "failed": 30, "quality_score": 75 }
}
```

Olay adları (sabit küme):

| Olay | Severity | Anlamı |
|---|---|---|
| `import_started` | info | Import isteği doğrulandı, işleme başladı |
| `import_completed` | info | Batch işlendi (validated; elle onay bekliyor) |
| `import_published` | info | Batch işlendi ve otomatik yayınlandı |
| `import_quarantined` | warning | Kalite eşiği aşıldı; admin incelemesi gerekli |
| `import_failed` | error | Tüm kayıtlar başarısız |
| `import_rolled_back` | warning | Admin rollback çalıştırdı (data_sync_logs'ta da iz var) |
| `source_unreachable` | error | Kaynak API'ye ulaşılamıyor |
| `source_stale` | warning | Kaynak beklenen güncellemeyi geçirmedi |
| `report_rate_limited` | info | Rapor rate limit tetiklendi |
| `high_user_report_volume` | warning | Belirli eczane/bölge için rapor yoğunluğu |
| `rpc_error` | error | RPC çağrısı beklenmeyen hata verdi |
| `edge_function_error` | error | Edge Function yakalanmamış hata |

`context` içine ASLA konmayacaklar: service role key, JWT, kullanıcı kesin
konumu, kullanıcı telefonu, keystore bilgileri, DB parolası.

## 2. Günlük kontroller (kaynak bağlıyken)

1. Son import özeti: Supabase Studio > `data_sync_logs` son 24 saat.
   Beklenen: `status='success'`, makul `inserted/updated`.
2. Karantina kuyruğu: `import_batches where status='quarantined'` —
   varsa `data_quality_issues` üzerinden nedene bakın; karar verin:
   - Veri gerçekten bozuk → `reject_import_batch(batch_id, 'neden')`.
   - Yanlış alarm (ör. bilinçli kapsam küçülmesi) →
     `approve_import_batch` + `publish_import_batch`.
3. Kalite eğilimi: `data_quality_runs` son 7 gün — `error_ratio`,
   `duplicate_ratio`, `drop_ratio` grafiği/sorgusu.
4. Kullanıcı raporları: `pharmacy_reports where status='new'` — yoğunlaşma
   varsa `incident_response.md` bölüm 1.

## 3. Batch yönetim komutları (yalnızca admin oturumu)

Studio SQL veya REST `rpc/` uçlarıyla:

```sql
-- Karantinadaki batch'i incele
select b.*, array(
  select code || ': ' || message
  from data_quality_issues i
  join data_quality_runs r on r.id = i.run_id
  where r.batch_id = b.id
) as issues
from import_batches b where b.status = 'quarantined';

-- Onay + yayın
select approve_import_batch('<batch-id>');
select publish_import_batch('<batch-id>');

-- Reddet
select reject_import_batch('<batch-id>', 'kaynak şeması bozuk');

-- Yayından güvenli geri dönüş (favorilere/eczane ana kayıtlarına dokunmaz)
select rollback_import_batch('<hatali-batch-id>', '<geri-donulecek-batch-id>');
```

Kurallar (fonksiyonlar tarafından zorlanır):

- Yalnızca admin çağırabilir; geçersiz durum geçişleri `P0409` ile reddedilir.
- Rollback kullanıcı favorilerini silmez, pharmacy ana kayıtlarını silmez;
  yalnızca nöbet görünürlüğünü batch bazında değiştirir ve log düşer.
- Mobil uygulama rollback'i teknik ayrıntıyla göstermez; kullanıcı yalnızca
  güncellik bilgisinin değiştiğini görür.

## 4. Haftalık kontroller

- [ ] `verify_local_backend.ps1` yeşil (şema/testler bozulmamış).
- [ ] Kaynak gecikme ölçümü pilot eşiklerinin içinde
      (`docs/data_source_pilot_plan.md`).
- [ ] Yedekler: `docs/backup_and_restore.md` düzeni işledi mi?
- [ ] Keystore yedeklerinin erişilebilirliği (çeyreklik test yeterli).

## 5. Eskalasyon

| Durum | Eylem |
|---|---|
| Yanlış nöbet bilgisi (doğrulanmış) | incident_response.md §1; kaynak sahibine örnekle bildir |
| Kaynak 24 saatten uzun kesinti | incident_response.md §2 |
| Karantina art arda 3 gün | Kaynak sahibiyle şema/kalite görüşmesi; gerekirse `enabled: false` |
| Supabase kesintisi | incident_response.md §4 |
