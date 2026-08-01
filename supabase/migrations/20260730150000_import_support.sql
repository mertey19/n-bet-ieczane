-- İçe aktarma altyapısı desteği:
--  * Dış kaynak kimliği ile güvenilir eşleştirme
--  * Nöbet kayıtlarının (pharmacy_id, duty_start) ile teklenmesi
--  * Yeni rapor türleri
--  * RPC çıktısına last_verified_at eklenmesi (veri güncelliği göstergesi)

-- ---------------------------------------------------------------------------
-- pharmacies.external_id: kaynak sistemin kimliği. Ad tek başına benzersiz
-- kabul edilmez; dış kimlik varsa (source, external_id) eşleştirmede esastır.
-- ---------------------------------------------------------------------------
alter table public.pharmacies add column if not exists external_id text;

create unique index if not exists pharmacies_source_external_uidx
  on public.pharmacies (source, external_id)
  where external_id is not null;

-- Aynı eczanenin aynı başlangıçlı nöbeti tek kayıt olmalıdır (upsert anahtarı).
create unique index if not exists duty_schedules_pharmacy_start_uidx
  on public.duty_schedules (pharmacy_id, duty_start);

-- ---------------------------------------------------------------------------
-- Yeni rapor türleri: "eczane bu bölgede değil" ve "mükerrer kayıt"
-- ---------------------------------------------------------------------------
alter table public.pharmacy_reports
  drop constraint if exists pharmacy_reports_report_type_check;

alter table public.pharmacy_reports
  add constraint pharmacy_reports_report_type_check check (report_type in
    ('pharmacy_closed', 'wrong_phone', 'wrong_address', 'wrong_location',
     'wrong_duty_info', 'not_in_region', 'duplicate_entry', 'other'));

-- ---------------------------------------------------------------------------
-- RPC güncellemesi: kayıt bazında son doğrulama zamanı da dönsün.
-- Dönüş tipi değiştiği için fonksiyon önce düşürülür.
-- ---------------------------------------------------------------------------
drop function if exists public.get_duty_pharmacies(text, text, timestamptz);

create or replace function public.get_duty_pharmacies(
  p_city     text,
  p_district text default null,
  p_at       timestamptz default now()
)
returns table (
  id               uuid,
  name             text,
  phone            text,
  address          text,
  city             text,
  district         text,
  latitude         double precision,
  longitude        double precision,
  photo_url        text,
  source           text,
  is_verified      boolean,
  duty_start       timestamptz,
  duty_end         timestamptz,
  last_verified_at timestamptz
)
language sql
stable
security invoker
set search_path = public
as $$
  select
    p.id, p.name, p.phone, p.address, p.city, p.district,
    p.latitude, p.longitude, p.photo_url, p.source, p.is_verified,
    d.duty_start, d.duty_end, d.last_verified_at
  from public.pharmacies p
  join public.duty_schedules d on d.pharmacy_id = p.id
  where lower(p.city) = lower(p_city)
    and (p_district is null or lower(p.district) = lower(p_district))
    and d.duty_start <= p_at
    and d.duty_end > p_at
  order by p.name;
$$;
