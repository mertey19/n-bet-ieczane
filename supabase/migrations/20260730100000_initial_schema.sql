-- Nöbetçi Eczanem: temel şema
-- Çalıştırma: supabase db push  (veya SQL editöründen sırayla)

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Eczaneler
-- ---------------------------------------------------------------------------
create table public.pharmacies (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 2 and 200),
  phone       text not null check (char_length(phone) between 7 and 20),
  address     text not null check (char_length(address) <= 500),
  city        text not null,
  district    text not null,
  latitude    double precision not null check (latitude between -90 and 90),
  longitude   double precision not null check (longitude between -180 and 180),
  photo_url   text,
  source      text not null default 'manual',
  is_verified boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Nöbet çizelgeleri
-- ---------------------------------------------------------------------------
create table public.duty_schedules (
  id               uuid primary key default gen_random_uuid(),
  pharmacy_id      uuid not null references public.pharmacies (id) on delete cascade,
  duty_start       timestamptz not null,
  duty_end         timestamptz not null,
  source           text not null default 'manual',
  source_reference text,
  last_verified_at timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint duty_schedules_valid_window check (duty_end > duty_start)
);

-- ---------------------------------------------------------------------------
-- Kullanıcı favorileri
-- ---------------------------------------------------------------------------
create table public.user_favorites (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  pharmacy_id uuid not null references public.pharmacies (id) on delete cascade,
  created_at  timestamptz not null default now(),
  unique (user_id, pharmacy_id)
);

-- ---------------------------------------------------------------------------
-- Bilgi hatası raporları
-- ---------------------------------------------------------------------------
create table public.pharmacy_reports (
  id          uuid primary key default gen_random_uuid(),
  pharmacy_id uuid not null references public.pharmacies (id) on delete cascade,
  user_id     uuid references auth.users (id) on delete set null,
  report_type text not null check (report_type in
    ('pharmacy_closed', 'wrong_phone', 'wrong_address',
     'wrong_location', 'wrong_duty_info', 'other')),
  description text check (char_length(description) <= 500),
  latitude    double precision check (latitude between -90 and 90),
  longitude   double precision check (longitude between -180 and 180),
  status      text not null default 'new' check (status in
    ('new', 'in_review', 'resolved', 'rejected')),
  created_at  timestamptz not null default now(),
  reviewed_at timestamptz
);

-- ---------------------------------------------------------------------------
-- Veri senkronizasyon günlükleri (zamanlanmış içe aktarma işleri için)
-- ---------------------------------------------------------------------------
create table public.data_sync_logs (
  id             uuid primary key default gen_random_uuid(),
  source         text not null,
  status         text not null check (status in ('running', 'success', 'failed')),
  inserted_count integer not null default 0,
  updated_count  integer not null default 0,
  failed_count   integer not null default 0,
  error_message  text,
  started_at     timestamptz not null default now(),
  finished_at    timestamptz
);

-- ---------------------------------------------------------------------------
-- updated_at tetikleyicisi
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger pharmacies_set_updated_at
  before update on public.pharmacies
  for each row execute function public.set_updated_at();

create trigger duty_schedules_set_updated_at
  before update on public.duty_schedules
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- İndexler
-- ---------------------------------------------------------------------------
-- Senkronizasyon upsert'leri için doğal anahtar
create unique index pharmacies_identity_uidx on public.pharmacies (name, city, district);

create index pharmacies_city_idx          on public.pharmacies (city);
create index pharmacies_city_district_idx on public.pharmacies (city, district);
create index pharmacies_lat_lng_idx       on public.pharmacies (latitude, longitude);
create index duty_schedules_pharmacy_idx  on public.duty_schedules (pharmacy_id);
create index duty_schedules_window_idx    on public.duty_schedules (duty_start, duty_end);
create index user_favorites_user_idx      on public.user_favorites (user_id);
create index user_favorites_pharmacy_idx  on public.user_favorites (pharmacy_id);
create index pharmacy_reports_pharmacy_idx on public.pharmacy_reports (pharmacy_id);
create index pharmacy_reports_status_idx   on public.pharmacy_reports (status);
