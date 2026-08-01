-- Row Level Security politikaları
--
-- İlkeler:
--  * Eczane ve nöbet verisi herkese açık OKUNUR; yazma yalnızca admin.
--  * Kullanıcılar YALNIZCA kendi favorilerini yönetir.
--  * Rapor herkes tarafından oluşturulabilir; kullanıcılar başkalarının
--    raporlarını okuyamaz, inceleme yalnızca admin.
--  * Senkronizasyon logları yalnızca admin tarafından okunur; yazan taraf
--    service_role anahtarıdır (RLS'e tabi değildir).

alter table public.pharmacies       enable row level security;
alter table public.duty_schedules   enable row level security;
alter table public.user_favorites   enable row level security;
alter table public.pharmacy_reports enable row level security;
alter table public.data_sync_logs   enable row level security;
alter table public.user_roles       enable row level security;

-- ---------------------------------------------------------------------------
-- pharmacies
-- ---------------------------------------------------------------------------
create policy "pharmacies herkese okunur"
  on public.pharmacies for select
  using (true);

create policy "pharmacies admin ekler"
  on public.pharmacies for insert
  to authenticated
  with check (public.is_admin());

create policy "pharmacies admin gunceller"
  on public.pharmacies for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "pharmacies admin siler"
  on public.pharmacies for delete
  to authenticated
  using (public.is_admin());

-- ---------------------------------------------------------------------------
-- duty_schedules
-- ---------------------------------------------------------------------------
create policy "duty_schedules herkese okunur"
  on public.duty_schedules for select
  using (true);

create policy "duty_schedules admin ekler"
  on public.duty_schedules for insert
  to authenticated
  with check (public.is_admin());

create policy "duty_schedules admin gunceller"
  on public.duty_schedules for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "duty_schedules admin siler"
  on public.duty_schedules for delete
  to authenticated
  using (public.is_admin());

-- ---------------------------------------------------------------------------
-- user_favorites: kullanıcı yalnızca kendi kayıtları
-- ---------------------------------------------------------------------------
create policy "favoriler sahibine okunur"
  on public.user_favorites for select
  to authenticated
  using (auth.uid() = user_id);

create policy "favoriler sahibince eklenir"
  on public.user_favorites for insert
  to authenticated
  with check (auth.uid() = user_id);

create policy "favoriler sahibince silinir"
  on public.user_favorites for delete
  to authenticated
  using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- pharmacy_reports: anonim dahil herkes oluşturabilir; okumak yalnızca admin
-- ---------------------------------------------------------------------------
create policy "rapor herkes olusturur"
  on public.pharmacy_reports for insert
  to anon, authenticated
  with check (user_id is null or user_id = auth.uid());

create policy "raporlari admin okur"
  on public.pharmacy_reports for select
  to authenticated
  using (public.is_admin());

create policy "raporlari admin gunceller"
  on public.pharmacy_reports for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- ---------------------------------------------------------------------------
-- data_sync_logs
-- ---------------------------------------------------------------------------
create policy "sync loglarini admin okur"
  on public.data_sync_logs for select
  to authenticated
  using (public.is_admin());

-- ---------------------------------------------------------------------------
-- user_roles: kullanıcı yalnızca kendi rolünü görebilir; atama service_role ile
-- ---------------------------------------------------------------------------
create policy "rol sahibine okunur"
  on public.user_roles for select
  to authenticated
  using (auth.uid() = user_id);
