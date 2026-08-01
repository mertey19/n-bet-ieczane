-- Telefon numarası opsiyonel hale getirilir.
--
-- Kaynak verilerde telefon her zaman bulunmaz; import hattı telefonsuz
-- kayıtları boş string ile yazar. Önceki kısıt (7-20 karakter zorunlu)
-- bu kayıtları reddediyordu. Boş değere izin verilir; doluysa uzunluk
-- denetimi korunur.

alter table public.pharmacies
  drop constraint if exists pharmacies_phone_check;

alter table public.pharmacies
  add constraint pharmacies_phone_check
  check (phone = '' or char_length(phone) between 7 and 20);
