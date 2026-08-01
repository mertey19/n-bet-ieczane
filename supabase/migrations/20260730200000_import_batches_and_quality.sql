-- İçe aktarma karantinası, veri kalitesi ölçümü ve rollback altyapısı.
--
-- Akış: kaynak -> normalize -> doğrula -> tekilleştir -> kalite kontrolleri
--       -> batch (received/validated) -> otomatik yayın VEYA karantina
--       -> admin onayı -> published -> gerekirse rolled_back
--
-- Görünürlük kuralı: get_duty_pharmacies yalnızca
--   * batch'e bağlı olmayan (eski/elle girilmiş) VE
--   * status='published' batch'lere bağlı
-- nöbet kayıtlarını döndürür; is_test_data işaretli satırlar asla dönmez.
-- Karantina, canlı kullanıcılara bozuk veri yayınlamadan inceleme sağlar.

-- ---------------------------------------------------------------------------
-- Batch tablosu
-- ---------------------------------------------------------------------------
create table if not exists public.import_batches (
  id            uuid primary key default gen_random_uuid(),
  source        text not null,
  status        text not null default 'received' check (status in
    ('received', 'validated', 'quarantined', 'approved', 'published',
     'rejected', 'rolled_back')),
  started_at    timestamptz not null default now(),
  finished_at   timestamptz,
  record_count  integer not null default 0,
  error_count   integer not null default 0,
  quality_score numeric(5, 2),
  approved_by   uuid references auth.users (id),
  published_at  timestamptz,
  rollback_of   uuid references public.import_batches (id),
  notes         text
);

create index if not exists import_batches_status_idx
  on public.import_batches (status, started_at desc);
create index if not exists import_batches_source_idx
  on public.import_batches (source, published_at desc);

-- ---------------------------------------------------------------------------
-- Mevcut tablolara batch ve test verisi alanları
-- ---------------------------------------------------------------------------
alter table public.duty_schedules
  add column if not exists batch_id uuid references public.import_batches (id),
  add column if not exists is_test_data boolean not null default false;

alter table public.pharmacies
  add column if not exists is_test_data boolean not null default false;

create index if not exists duty_schedules_batch_idx
  on public.duty_schedules (batch_id);

-- ---------------------------------------------------------------------------
-- Veri kalitesi ölçüm tabloları
-- ---------------------------------------------------------------------------
create table if not exists public.data_quality_runs (
  id                   uuid primary key default gen_random_uuid(),
  batch_id             uuid references public.import_batches (id) on delete cascade,
  source               text not null,
  created_at           timestamptz not null default now(),
  total_records        integer not null default 0,
  missing_phone_ratio  numeric(5, 4),
  missing_coord_ratio  numeric(5, 4),
  duplicate_ratio      numeric(5, 4),
  invalid_window_count integer not null default 0,
  unknown_region_count integer not null default 0,
  drop_ratio           numeric(6, 4),
  spike_ratio          numeric(6, 4),
  stale_record_count   integer not null default 0,
  user_report_count    integer not null default 0,
  error_ratio          numeric(5, 4)
);

create table if not exists public.data_quality_issues (
  id         uuid primary key default gen_random_uuid(),
  run_id     uuid not null references public.data_quality_runs (id) on delete cascade,
  severity   text not null check (severity in ('info', 'warning', 'critical')),
  code       text not null,
  message    text not null,
  record_ref text,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- RLS: yeni tablolar yalnızca admin tarafından okunur; yazma service_role
-- (Edge Function) veya security definer fonksiyonlar üzerindendir.
-- ---------------------------------------------------------------------------
alter table public.import_batches     enable row level security;
alter table public.data_quality_runs  enable row level security;
alter table public.data_quality_issues enable row level security;

drop policy if exists "batch admin okur" on public.import_batches;
create policy "batch admin okur"
  on public.import_batches for select
  to authenticated
  using (public.is_admin());

drop policy if exists "kalite admin okur" on public.data_quality_runs;
create policy "kalite admin okur"
  on public.data_quality_runs for select
  to authenticated
  using (public.is_admin());

drop policy if exists "kalite sorunlari admin okur" on public.data_quality_issues;
create policy "kalite sorunlari admin okur"
  on public.data_quality_issues for select
  to authenticated
  using (public.is_admin());

-- ---------------------------------------------------------------------------
-- RPC güncellemesi: test verisi ve yayınlanmamış batch'ler gizlenir.
-- Dönüş tipi değişmediği için create or replace yeterlidir.
--
-- NOT: Fonksiyon SECURITY DEFINER'dır çünkü görünürlük kuralı, anon'un RLS
-- gereği OKUYAMADIĞI import_batches tablosuna bakmak zorundadır. Fonksiyon
-- halka açık okuma yüzeyinin tamamıdır; yalnızca güvenli sütunları döndürür
-- ve search_path sabitlenmiştir.
-- ---------------------------------------------------------------------------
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
security definer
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
    and p.is_test_data = false
    and d.is_test_data = false
    and (
      d.batch_id is null
      or exists (
        select 1 from public.import_batches b
        where b.id = d.batch_id and b.status = 'published'
      )
    )
  order by p.name;
$$;

grant execute on function public.get_duty_pharmacies(text, text, timestamptz)
  to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Batch durum geçiş fonksiyonları (yalnızca admin; security definer).
-- Geçiş kuralları fonksiyon içinde zorlanır; keyfi update yolu yoktur.
-- ---------------------------------------------------------------------------
create or replace function public._assert_admin()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'forbidden: admin role required' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.approve_import_batch(p_batch uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare current_status text;
begin
  perform public._assert_admin();
  select status into current_status from public.import_batches where id = p_batch;
  if current_status is null then
    raise exception 'batch not found' using errcode = 'P0404';
  end if;
  if current_status <> 'quarantined' then
    raise exception 'invalid_transition: % -> approved', current_status
      using errcode = 'P0409';
  end if;
  update public.import_batches
  set status = 'approved', approved_by = auth.uid()
  where id = p_batch;
end;
$$;

create or replace function public.publish_import_batch(p_batch uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare current_status text;
begin
  perform public._assert_admin();
  select status into current_status from public.import_batches where id = p_batch;
  if current_status is null then
    raise exception 'batch not found' using errcode = 'P0404';
  end if;
  if current_status not in ('validated', 'approved') then
    raise exception 'invalid_transition: % -> published', current_status
      using errcode = 'P0409';
  end if;
  update public.import_batches
  set status = 'published', published_at = now()
  where id = p_batch;
end;
$$;

create or replace function public.reject_import_batch(p_batch uuid, p_note text default null)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare current_status text;
begin
  perform public._assert_admin();
  select status into current_status from public.import_batches where id = p_batch;
  if current_status is null then
    raise exception 'batch not found' using errcode = 'P0404';
  end if;
  if current_status not in ('received', 'validated', 'quarantined', 'approved') then
    raise exception 'invalid_transition: % -> rejected', current_status
      using errcode = 'P0409';
  end if;
  update public.import_batches
  set status = 'rejected', notes = coalesce(p_note, notes)
  where id = p_batch;
end;
$$;

-- Rollback: yayınlanmış hatalı batch'i görünmez yapar; istenirse önceki bir
-- batch yeniden yayınlanır. Eczane ana kayıtlarına ve kullanıcı favorilerine
-- DOKUNMAZ; yalnızca nöbet görünürlüğü batch durumu üzerinden değişir.
create or replace function public.rollback_import_batch(
  p_batch  uuid,
  p_target uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  current_status text;
  target_status  text;
begin
  perform public._assert_admin();

  select status into current_status from public.import_batches where id = p_batch;
  if current_status is null then
    raise exception 'batch not found' using errcode = 'P0404';
  end if;
  if current_status <> 'published' then
    raise exception 'invalid_transition: % -> rolled_back', current_status
      using errcode = 'P0409';
  end if;

  update public.import_batches
  set status = 'rolled_back',
      notes = coalesce(notes, '') || ' [rollback by admin at ' || now()::text || ']'
  where id = p_batch;

  if p_target is not null then
    select status into target_status from public.import_batches where id = p_target;
    if target_status is null then
      raise exception 'target batch not found' using errcode = 'P0404';
    end if;
    if target_status not in ('rolled_back', 'published', 'approved') then
      raise exception 'invalid_transition: target % -> published', target_status
        using errcode = 'P0409';
    end if;
    update public.import_batches
    set status = 'published',
        published_at = now(),
        rollback_of = p_batch
    where id = p_target;
  end if;

  insert into public.data_sync_logs
    (source, status, inserted_count, updated_count, failed_count,
     error_message, started_at, finished_at)
  values
    ('rollback_import_batch', 'success', 0, 0, 0,
     'batch ' || p_batch || ' rolled back' ||
       case when p_target is null then '' else ', republished ' || p_target end,
     now(), now());

  return jsonb_build_object(
    'rolled_back', p_batch,
    'republished', p_target
  );
end;
$$;

-- Fonksiyon erişimi: anon asla; authenticated çağırabilir ama fonksiyon
-- içindeki admin denetimi zorunludur.
revoke execute on function public._assert_admin() from public, anon;
revoke execute on function public.approve_import_batch(uuid) from public, anon;
revoke execute on function public.publish_import_batch(uuid) from public, anon;
revoke execute on function public.reject_import_batch(uuid, text) from public, anon;
revoke execute on function public.rollback_import_batch(uuid, uuid) from public, anon;
grant execute on function public.approve_import_batch(uuid) to authenticated;
grant execute on function public.publish_import_batch(uuid) to authenticated;
grant execute on function public.reject_import_batch(uuid, text) to authenticated;
grant execute on function public.rollback_import_batch(uuid, uuid) to authenticated;
