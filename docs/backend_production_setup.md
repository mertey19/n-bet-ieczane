# Production Backend Kurulumu (Supabase)

> Bu adımlar gerçek bir Supabase projesi ve yetkili bir operatör gerektirir.
> Bu depoda SQL/Edge Function davranışları yerel olarak test edilmiştir;
> aşağıdaki bulut adımları henüz bir production projesinde ÇALIŞTIRILMAMIŞTIR.

## 1. Proje oluşturma

1. https://supabase.com/dashboard → New project (bölge: `eu-central` önerilir).
2. Güçlü veritabanı parolası üretin; parola yalnızca parola yöneticisinde dursun.
3. Project Settings > API'den `URL` ve `publishable (anon)` anahtarını alın.
   **service_role anahtarını asla mobil uygulamaya veya repoya koymayın.**

## 2. Migration deploy

```powershell
npx supabase login
npx supabase link --project-ref <proje-ref>
npx supabase db push          # 7 migration sırayla uygulanır
```

Doğrulama: Studio > Database > Tables altında `pharmacies`,
`duty_schedules`, `user_favorites`, `pharmacy_reports`, `data_sync_logs`,
`user_roles`, `import_batches`, `data_quality_runs`, `data_quality_issues`
görünmeli; hepsinde RLS "enabled" olmalı.

> Alternatif: elle komutlar yerine tek zincir —
> `.\tool\deploy_supabase_production.ps1 -RunMigrations -DeployFunctions -VerifyAfterDeploy`

## 3. Edge Function deploy + secret'lar

```powershell
npx supabase functions deploy import-duty-pharmacies
npx supabase functions deploy sync-duty-schedules
npx supabase secrets set IMPORT_CALLS_PER_MINUTE=6
# sync-duty-schedules kullanılacaksa:
npx supabase secrets set CRON_SECRET=<rastgele-uzun-deger> DUTY_SOURCE_URL=... DUTY_SOURCE_TOKEN=...
```

## 4. Admin kullanıcı

1. Studio > Authentication > Add user (gerçek e-posta).
2. SQL editöründe:
   ```sql
   insert into public.user_roles (user_id, role) values ('<uid>', 'admin');
   ```
3. Doğrulama: normal kullanıcı JWT'siyle `import-duty-pharmacies` çağrısı
   403 dönmelidir (bkz. supabase/tests/edge senaryo 3).

## 5. RLS son kontrol

Studio > Authentication > Policies: 6 tabloda politika sayıları
migration'lardaki ile eşleşmeli. Hızlı duman testi:

```sql
-- anon rolüyle (SQL editörü "impersonate anon"):
select count(*) from public.user_favorites;  -- 0 olmalı
select count(*) from public.get_duty_pharmacies('Ankara');  -- çalışmalı
```

## 6. İlk import

```powershell
dart run tool/import_duty_pharmacies.dart validate --file veriler.json
dart run tool/import_duty_pharmacies.dart import --file veriler.json `
  --endpoint https://<ref>.functions.supabase.co/import-duty-pharmacies `
  --token <admin-jwt>
```

Sonuç `data_sync_logs` tablosuna yazılır; `failed_count` alanını inceleyin.

## 7. Günlük otomatik senkron

`sync-duty-schedules`, izinli kaynaktan (DUTY_SOURCE_URL) veriyi çekip elle
import ile **aynı batch/karantina hattından** geçirir:

- Kayıtlar önce batch'e bağlanır; kalite eşikleri (`QUALITY_MAX_ERROR_RATIO`,
  `QUALITY_MAX_DROP_RATIO`) aşılırsa batch **karantinaya** düşer ve admin
  onayına kadar kullanıcıya görünmez (yönetim: docs/operations_runbook.md §3).
- Tekrar çalıştırma çoğaltmaz; boş/ulaşılamayan kaynakta **mevcut veri
  korunur** ve `source_stale` / `source_unreachable` olayı loglanır.
- Sınırlar: `SYNC_MAX_RECORDS` (varsayılan 5000),
  `SYNC_FETCH_TIMEOUT_MS` (varsayılan 30000).
- Yalnızca `CRON_SECRET` bilen çağırabilir; secret tanımsızsa fonksiyon
  kapalıdır.

Gerekli secret'lar:

```powershell
npx supabase secrets set CRON_SECRET=<rastgele-64-karakter> DUTY_SOURCE_URL=<izinli-uc> DUTY_SOURCE_TOKEN=<varsa>
```

Zamanlama — Studio > Database > Cron (pg_cron), örn. her gün 18:05:

```sql
select cron.schedule('sync-duty', '5 18 * * *', $$
  select net.http_post(
    'https://<ref>.functions.supabase.co/sync-duty-schedules',
    headers => jsonb_build_object('Authorization', 'Bearer ' || '<CRON_SECRET>')
  );
$$);
```

İlk kurulumda cron'u beklemeden elle tetikleyip doğrulayın:

```powershell
curl -X POST "https://<ref>.functions.supabase.co/sync-duty-schedules" -H "Authorization: Bearer <CRON_SECRET>"
```

## 8. Log ve izleme

- Edge Functions > Logs: 4xx/5xx oranı + `import_*`/`source_*` yapısal olayları
- `data_sync_logs`: son koşuların `status/failed_count`'u; art arda `failed`
  → incident_response.md §2
- `import_batches where status='quarantined'`: günlük karantina kuyruğu
- `pharmacy_reports`: `status='new'` kuyruğu düzenli incelenmeli

## 9. Rollback

- **Uygulama:** Play Console > Releases > önceki sürüme staged rollback.
- **Fonksiyon:** önceki sürümü `npx supabase functions deploy` ile yeniden yayınlayın
  (fonksiyon kodu repoda sürümlüdür).
- **Şema:** migration'lar geri alınamaz varsayılır; düzeltme İLERİ migration
  ile yapılır. Veri kaybı riski olan işlemler öncesi yedek: bkz.
  docs/backup_and_restore.md.
