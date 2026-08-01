-- Demo/seed verisi — TAMAMEN KURGUSALDIR.
-- Eczane adları ve telefon numaraları gerçek işletmelere ait değildir
-- ("555" içeren numaralar kurgusal numara aralığıdır).
-- Çalıştırma: supabase db reset (seed otomatik) veya SQL editöründen.

insert into public.pharmacies
  (id, name, phone, address, city, district, latitude, longitude, source, is_verified)
values
  -- Ankara
  ('11111111-1111-4111-8111-111111111101', 'Merkez Demo Eczanesi',  '0850 555 10 40', 'Demo Mah. Eczane Sok. No: 1, Çankaya / Ankara',    'Ankara',   'Çankaya',    39.9368, 32.8649, 'seed', true),
  ('11111111-1111-4111-8111-111111111102', 'Sağlık Demo Eczanesi',  '0850 555 11 41', 'Demo Mah. Eczane Sok. No: 2, Keçiören / Ankara',   'Ankara',   'Keçiören',   39.9273, 32.8625, 'seed', true),
  ('11111111-1111-4111-8111-111111111103', 'Umut Demo Eczanesi',    '0850 555 12 42', 'Demo Mah. Eczane Sok. No: 3, Yenimahalle / Ankara','Ankara',   'Yenimahalle',39.9423, 32.8554, 'seed', false),
  ('11111111-1111-4111-8111-111111111104', 'Şifa Demo Eczanesi',    '0850 555 13 43', 'Demo Mah. Eczane Sok. No: 4, Mamak / Ankara',      'Ankara',   'Mamak',      39.9212, 32.8510, 'seed', true),
  ('11111111-1111-4111-8111-111111111105', 'Deva Demo Eczanesi',    '0850 555 14 44', 'Demo Mah. Eczane Sok. No: 5, Etimesgut / Ankara',  'Ankara',   'Etimesgut',  39.9498, 32.8715, 'seed', false),
  ('11111111-1111-4111-8111-111111111106', 'Hayat Demo Eczanesi',   '0850 555 15 45', 'Demo Mah. Eczane Sok. No: 6, Sincan / Ankara',     'Ankara',   'Sincan',     39.9352, 32.8446, 'seed', true),
  -- İstanbul
  ('11111111-1111-4111-8111-111111111107', 'Güven Demo Eczanesi',   '0850 555 16 46', 'Demo Mah. Eczane Sok. No: 7, Kadıköy / İstanbul',  'İstanbul', 'Kadıköy',    40.9886, 29.0264, 'seed', true),
  ('11111111-1111-4111-8111-111111111108', 'Yıldız Demo Eczanesi',  '0850 555 17 47', 'Demo Mah. Eczane Sok. No: 8, Üsküdar / İstanbul',  'İstanbul', 'Üsküdar',    41.0227, 29.0157, 'seed', false),
  ('11111111-1111-4111-8111-111111111109', 'Pınar Demo Eczanesi',   '0850 555 18 48', 'Demo Mah. Eczane Sok. No: 9, Şişli / İstanbul',    'İstanbul', 'Şişli',      41.0602, 28.9877, 'seed', false),
  ('11111111-1111-4111-8111-111111111110', 'Anadolu Demo Eczanesi', '0850 555 19 49', 'Demo Mah. Eczane Sok. No: 10, Fatih / İstanbul',   'İstanbul', 'Fatih',      41.0166, 28.9399, 'seed', true),
  -- İzmir
  ('11111111-1111-4111-8111-111111111111', 'Lotus Demo Eczanesi',   '0850 555 20 50', 'Demo Mah. Eczane Sok. No: 11, Konak / İzmir',      'İzmir',    'Konak',      38.4189, 27.1287, 'seed', false),
  ('11111111-1111-4111-8111-111111111112', 'Nilüfer Demo Eczanesi', '0850 555 21 51', 'Demo Mah. Eczane Sok. No: 12, Karşıyaka / İzmir',  'İzmir',    'Karşıyaka',  38.4610, 27.1147, 'seed', true),
  ('11111111-1111-4111-8111-111111111113', 'Çınar Demo Eczanesi',   '0850 555 22 52', 'Demo Mah. Eczane Sok. No: 13, Bornova / İzmir',    'İzmir',    'Bornova',    38.4696, 27.2161, 'seed', false),
  ('11111111-1111-4111-8111-111111111114', 'Papatya Demo Eczanesi', '0850 555 23 53', 'Demo Mah. Eczane Sok. No: 14, Buca / İzmir',       'İzmir',    'Buca',       38.3854, 27.1747, 'seed', true);

-- Bugün için nöbet kayıtları: yarısı tam gün, yarısı akşam 18:00 - ertesi sabah 08:30
insert into public.duty_schedules (pharmacy_id, duty_start, duty_end, source, source_reference, last_verified_at)
select
  p.id,
  case when row_number() over (order by p.id) % 2 = 0
       then current_date::timestamptz + interval '18 hours'
       else current_date::timestamptz
  end,
  case when row_number() over (order by p.id) % 2 = 0
       then current_date::timestamptz + interval '1 day 8 hours 30 minutes'
       else current_date::timestamptz + interval '1 day'
  end,
  'seed',
  'demo-seed',
  now()
from public.pharmacies p
where p.source = 'seed';

-- Örnek senkronizasyon logu
insert into public.data_sync_logs (source, status, inserted_count, updated_count, failed_count, started_at, finished_at)
values ('seed', 'success', 14, 0, 0, now(), now());
