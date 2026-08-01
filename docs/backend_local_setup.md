# Yerel Backend Kurulumu

İki yol vardır. **Yol A** Docker gerektirmez ve bu depoda uçtan uca
doğrulanmıştır; **Yol B** resmî Supabase yerel yığınıdır (Docker gerekir) ve
uygulamayı gerçek Supabase API'siyle çalıştırmak için gereklidir.

## Yol A — Docker'sız doğrulama (gömülü PostgreSQL + Deno)

Tek komut:

```powershell
.\tool\verify_local_backend.ps1
```

Script şunları yapar (gerçek çalıştırma sonuçlarıyla doğrulanmıştır):

1. node/npm kontrolü
2. npm üzerinden kullanıcı alanına gömülü **PostgreSQL 17** ve **Deno** kurar
   (`%TEMP%\nobetci-localstack`; sistem ayarlarına dokunmaz)
3. Veritabanını SIFIRDAN kurar: `supabase/tests/helpers/supabase_compat_bootstrap.sql`
   (auth şeması + anon/authenticated/service_role rolleri + Supabase grant
   modeli) → tüm `supabase/migrations/*.sql` → `supabase/seed.sql`
4. **38 veritabanı davranış testi**: RLS (anonim/kullanıcı/admin), veri
   bütünlüğü, RPC sınırları, `security definer search_path`, timestamptz,
   rapor rate limit (`supabase/tests/run_db_tests.js`)
5. **16 Edge Function HTTP senaryosu**: gerçek Deno çalışma zamanında,
   `@supabase/supabase-js` import-map ile bellek içi mock'a yönlendirilerek
   (`supabase/tests/edge/`) — 401/403/400/413/429, kısmi hata, duplicate
6. Import CLI `validate` + `import --dry-run` (örnek JSON/CSV)

Elle çalıştırmak isterseniz:

```powershell
# Yalnızca DB testleri (PostgreSQL 55432'de çalışırken):
cd supabase\tests; npm install; $env:PGPORT="55432"; node run_db_tests.js

# Yalnızca Edge Function senaryoları:
deno run --allow-net --allow-env --allow-read `
  --import-map supabase/tests/edge/import_map.json `
  supabase/tests/edge/run_edge_tests.ts
```

Sınırlar: Yol A, PostgREST/GoTrue içermez; yani **mobil uygulama** bu yığına
bağlanamaz ve JWT üretimi yoktur (roller SET ROLE ile taklit edilir — RLS
semantiği PostgREST ile birebirdir).

## Yol B — Resmî Supabase yerel yığını (Docker gerekir)

Gereksinimler: Docker Desktop (WSL2) + Supabase CLI.

```powershell
# Supabase CLI (npm ile, global kurulum gerekmez):
npx supabase --version

# Yığını başlat (ilk sefer imaj indirir):
npx supabase start

# Migration + seed'i sıfırdan uygula:
npx supabase db reset

# Edge Function'ı yerel çalıştır:
npx supabase functions serve import-duty-pharmacies --env-file supabase\.env.local
```

`supabase/.env.local` (gitignore'da olmalı) örneği:

```text
IMPORT_CALLS_PER_MINUTE=6
```

`SUPABASE_URL` ve `SUPABASE_SERVICE_ROLE_KEY` değerlerini `supabase start`
çıktısından alın; hiçbir dosyada commit etmeyin.

### Test kullanıcıları

```powershell
# Studio (http://127.0.0.1:54323) > Authentication > Add user ile
#   admin@example.com ve user@example.com oluşturun.
# Admin rolü (SQL editöründe, service_role ile):
#   insert into public.user_roles (user_id, role)
#   values ('<admin-uid>', 'admin');
```

### Uygulamayı yerel Supabase'e bağlama

```powershell
flutter run --dart-define APP_ENV=development `
  --dart-define APP_DATA_SOURCE=supabase `
  --dart-define SUPABASE_URL=http://10.0.2.2:54321 `
  --dart-define SUPABASE_ANON_KEY=<supabase start çıktısındaki anon key>
```

Not: Android emülatöründe ana makine `10.0.2.2`'dir; `127.0.0.1` emülatörün
kendisidir. Production build'ler localhost adreslerini reddeder (bkz.
`lib/core/config/config_validator.dart`); bu yüzden bu akış yalnızca
`APP_ENV=development` ile çalışır.

### İlk import (CLI ile)

```powershell
dart run tool/import_duty_pharmacies.dart import `
  --file docs/import_examples/duty_pharmacies.example.json `
  --endpoint http://127.0.0.1:54321/functions/v1/import-duty-pharmacies `
  --token <admin kullanıcının JWT'si>
```
