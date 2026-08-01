-- Yönetici rolleri ve mobil uygulamanın kullandığı okuma fonksiyonu

-- ---------------------------------------------------------------------------
-- Roller: admin işlemleri (eczane/nöbet CRUD, rapor inceleme) bu tabloya göre
-- yetkilendirilir. Rol ataması yalnızca service_role anahtarıyla (Supabase
-- Studio veya güvenli bir yönetim aracı üzerinden) yapılır.
-- ---------------------------------------------------------------------------
create table public.user_roles (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  role       text not null check (role in ('admin', 'editor')),
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles
    where user_id = auth.uid() and role = 'admin'
  );
$$;

-- ---------------------------------------------------------------------------
-- Mobil uygulamanın çağırdığı RPC: verilen an için şehir/ilçe bazında
-- nöbetçi eczaneler. Alan adları uygulamadaki PharmacyDutyModel ile eşleşir.
-- ---------------------------------------------------------------------------
create or replace function public.get_duty_pharmacies(
  p_city     text,
  p_district text default null,
  p_at       timestamptz default now()
)
returns table (
  id          uuid,
  name        text,
  phone       text,
  address     text,
  city        text,
  district    text,
  latitude    double precision,
  longitude   double precision,
  photo_url   text,
  source      text,
  is_verified boolean,
  duty_start  timestamptz,
  duty_end    timestamptz
)
language sql
stable
security invoker
set search_path = public
as $$
  select
    p.id, p.name, p.phone, p.address, p.city, p.district,
    p.latitude, p.longitude, p.photo_url, p.source, p.is_verified,
    d.duty_start, d.duty_end
  from public.pharmacies p
  join public.duty_schedules d on d.pharmacy_id = p.id
  where lower(p.city) = lower(p_city)
    and (p_district is null or lower(p.district) = lower(p_district))
    and d.duty_start <= p_at
    and d.duty_end > p_at
  order by p.name;
$$;
