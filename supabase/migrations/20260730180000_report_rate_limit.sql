-- Sunucu tarafı rapor rate limit'i.
--
-- İstemci tarafındaki cooldown tek başına güvenlik sayılmaz; sınır burada,
-- veritabanı tetikleyicisiyle zorlanır. Kural:
--   * Aynı kimlik (auth.uid() veya kısa ömürlü client_key) aynı eczane +
--     aynı rapor tipi için 10 dakikalık pencerede en fazla 1 bildirim.
--   * Tamamen kimliksiz (user_id ve client_key yok) gönderimlerde aynı
--     eczane + tip için dakikada en fazla 3 bildirim (kaba taban koruması).
--
-- Gizlilik: client_key, istemcinin ürettiği KISA ÖMÜRLÜ rastgele bir
-- değerdir (kalıcı cihaz parmak izi değildir); yalnızca rate limit için
-- kullanılır ve kimseyle ilişkilendirilmez.

alter table public.pharmacy_reports
  add column if not exists client_key text
  check (client_key is null or char_length(client_key) between 8 and 128);

create index if not exists pharmacy_reports_rate_idx
  on public.pharmacy_reports (pharmacy_id, report_type, created_at);

-- Tetikleyici tablo sahibi (postgres) olarak çalışır; RLS'e takılmadan
-- pencere içindeki kayıtları sayabilmesi için security definer'dır ve
-- search_path sabitlenmiştir.
create or replace function public.enforce_report_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  identity_window constant interval := interval '10 minutes';
  anonymous_window constant interval := interval '1 minute';
  anonymous_burst_limit constant integer := 3;
  recent_count integer;
begin
  -- Kimlikli sınır: kullanıcı ya da client_key eşleşmesi.
  if new.user_id is not null or new.client_key is not null then
    select count(*) into recent_count
    from public.pharmacy_reports r
    where r.pharmacy_id = new.pharmacy_id
      and r.report_type = new.report_type
      and r.created_at >= now() - identity_window
      and (
        (new.user_id is not null and r.user_id = new.user_id)
        or (new.client_key is not null and r.client_key = new.client_key)
      );
    if recent_count >= 1 then
      raise exception 'rate_limited'
        using errcode = 'P0429',
              hint = 'Ayni eczane icin kisa sure once ayni tur bildirim gonderildi.';
    end if;
  else
    -- Kimliksiz gönderim: eczane+tip başına dakikalık kaba sınır.
    select count(*) into recent_count
    from public.pharmacy_reports r
    where r.pharmacy_id = new.pharmacy_id
      and r.report_type = new.report_type
      and r.user_id is null
      and r.client_key is null
      and r.created_at >= now() - anonymous_window;
    if recent_count >= anonymous_burst_limit then
      raise exception 'rate_limited'
        using errcode = 'P0429',
              hint = 'Cok fazla anonim bildirim; lutfen daha sonra deneyin.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists pharmacy_reports_rate_limit on public.pharmacy_reports;
create trigger pharmacy_reports_rate_limit
  before insert on public.pharmacy_reports
  for each row execute function public.enforce_report_rate_limit();

-- Fonksiyon yalnızca tetikleyici olarak çalışır; doğrudan çağrı gereksiz.
revoke execute on function public.enforce_report_rate_limit() from public, anon, authenticated;
