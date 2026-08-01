-- Yerel PostgreSQL üzerinde Supabase uyumluluk katmanı.
--
-- Docker'sız ortamda migration + RLS + RPC doğrulaması için Supabase'in
-- sağladığı asgari altyapıyı (auth şeması, auth.uid(), anon/authenticated/
-- service_role rolleri ve varsayılan grant modeli) birebir taklit eder.
-- GERÇEK Supabase projesinde bu dosya ÇALIŞTIRILMAZ; yalnızca yerel test
-- kümesinde kullanılır.

do $$
begin
  if not exists (select from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
  if not exists (select from pg_roles where rolname = 'service_role') then
    -- Supabase'te service_role RLS'i atlar.
    create role service_role nologin bypassrls;
  end if;
end
$$;

create schema if not exists auth;

create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  email text unique,
  created_at timestamptz not null default now()
);

-- Supabase'in auth.uid() tanımıyla eşdeğer: JWT claim'lerinden sub okunur.
create or replace function auth.uid()
returns uuid
language sql
stable
as $$
  select coalesce(
    nullif(current_setting('request.jwt.claim.sub', true), ''),
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'
  )::uuid
$$;

grant usage on schema auth to anon, authenticated, service_role;
grant select on auth.users to service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;

-- Supabase varsayılanı: public şemadaki nesnelere roller erişebilir,
-- satır güvenliği RLS ile sağlanır.
grant usage on schema public to anon, authenticated, service_role;
alter default privileges in schema public
  grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public
  grant all on sequences to anon, authenticated, service_role;
alter default privileges in schema public
  grant execute on functions to anon, authenticated, service_role;
