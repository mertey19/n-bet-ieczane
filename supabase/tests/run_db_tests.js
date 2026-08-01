// Veritabanı davranış testleri: RLS, RPC, veri bütünlüğü ve rate limit.
//
// Gerçek bir PostgreSQL örneğine bağlanır (yerel Supabase veya
// supabase_compat_bootstrap.sql uygulanmış düz PostgreSQL) ve SQL dosyası
// varlığını değil GERÇEK yetki/veri davranışını doğrular.
//
// Kullanım:
//   node run_db_tests.js                (PGPORT=54322 varsayılan, Supabase CLI)
//   PGPORT=55432 node run_db_tests.js   (gömülü yerel PostgreSQL)
//
// Superuser bağlantısı gerekir; roller SET ROLE ile taklit edilir
// (Supabase'in PostgREST'i ile aynı model).
'use strict';

const { Client } = require('pg');

const config = {
  host: process.env.PGHOST || '127.0.0.1',
  port: Number(process.env.PGPORT || 54322),
  user: process.env.PGUSER || 'postgres',
  password: process.env.PGPASSWORD || 'postgres',
  database: process.env.PGDATABASE || 'postgres',
};

const results = [];
let client;

async function q(sql, params = []) {
  return client.query(sql, params);
}

/// Rolü ve JWT claim'lerini ayarlayıp fn'i çalıştırır; ardından sıfırlar.
async function asRole(role, sub, fn) {
  await q(`select set_config('request.jwt.claims', $1, false)`, [
    sub ? JSON.stringify({ sub, role }) : '',
  ]);
  await q(`set role ${role}`);
  try {
    return await fn();
  } finally {
    await q('reset role');
    await q(`select set_config('request.jwt.claims', '', false)`);
  }
}

async function expectError(promise, { code, contains } = {}) {
  try {
    await promise;
    return { ok: false, why: 'hata bekleniyordu, sorgu başarılı oldu' };
  } catch (e) {
    if (code && e.code !== code) {
      return { ok: false, why: `beklenen kod ${code}, gelen ${e.code}: ${e.message}` };
    }
    if (contains && !String(e.message).includes(contains)) {
      return { ok: false, why: `mesaj '${contains}' içermiyor: ${e.message}` };
    }
    return { ok: true };
  }
}

async function test(name, fn) {
  try {
    const outcome = await fn();
    if (outcome && outcome.ok === false) {
      results.push({ name, pass: false, why: outcome.why });
      console.log(`FAIL  ${name} -> ${outcome.why}`);
    } else {
      results.push({ name, pass: true });
      console.log(`PASS  ${name}`);
    }
  } catch (e) {
    // Rol içindeyken hata alınırsa bağlantı durumunu toparla.
    try { await q('reset role'); } catch (_) { /* yoksay */ }
    results.push({ name, pass: false, why: e.message });
    console.log(`FAIL  ${name} -> ${e.message}`);
  }
}

function assert(cond, why) {
  return cond ? { ok: true } : { ok: false, why };
}

async function main() {
  client = new Client(config);
  await client.connect();
  console.log(`Bağlandı: ${config.host}:${config.port}`);

  // ---- Test verisi hazırlığı (superuser) --------------------------------
  const userA = '11111111-aaaa-4aaa-8aaa-111111111111';
  const userB = '22222222-bbbb-4bbb-8bbb-222222222222';
  const adminU = '33333333-cccc-4ccc-8ccc-333333333333';
  await q(`insert into auth.users (id, email) values
    ($1,'dbtest-a@example.com'), ($2,'dbtest-b@example.com'), ($3,'dbtest-admin@example.com')
    on conflict (id) do nothing`, [userA, userB, adminU]);
  await q(`insert into public.user_roles (user_id, role) values ($1,'admin')
    on conflict (user_id) do update set role='admin'`, [adminU]);

  const ph = await q(`insert into public.pharmacies
    (name, phone, address, city, district, latitude, longitude, source, is_verified)
    values ('DBTest Demo Eczanesi', '0850 555 00 01', 'DBTest Mah. No:1', 'Ankara', 'Çankaya', 39.9, 32.8, 'dbtest', true)
    returning id`);
  const pharmacyId = ph.rows[0].id;
  const now = new Date();
  const hourMs = 3600 * 1000;
  const dutyStart = new Date(now.getTime() - 2 * hourMs);
  const dutyEnd = new Date(now.getTime() + 10 * hourMs);
  await q(`insert into public.duty_schedules (pharmacy_id, duty_start, duty_end, source, last_verified_at)
    values ($1, $2, $3, 'dbtest', now())`, [pharmacyId, dutyStart, dutyEnd]);

  const phB = await q(`insert into public.pharmacies
    (name, phone, address, city, district, latitude, longitude, source)
    values ('DBTest Ikinci Eczanesi', '0850 555 00 02', 'DBTest Mah. No:2', 'İzmir', 'Konak', 38.42, 27.13, 'dbtest')
    returning id`);
  const pharmacyB = phB.rows[0].id;
  await q(`insert into public.duty_schedules (pharmacy_id, duty_start, duty_end, source)
    values ($1, $2, $3, 'dbtest')`, [pharmacyB, dutyStart, dutyEnd]);

  // ======================= ANONİM KULLANICI ==============================
  await test('anon: RPC üzerinden nöbetçi listesi okunur', () =>
    asRole('anon', null, async () => {
      const r = await q(`select * from public.get_duty_pharmacies('Ankara')`);
      return assert(r.rows.some((x) => x.id === pharmacyId),
        'dbtest eczanesi RPC sonucunda yok');
    }));

  await test('anon: RPC ilçe filtresi çalışır', () =>
    asRole('anon', null, async () => {
      const hit = await q(`select count(*)::int c from public.get_duty_pharmacies('Ankara', 'Çankaya')`);
      const miss = await q(`select count(*)::int c from public.get_duty_pharmacies('Ankara', 'Polatlı')`);
      return assert(hit.rows[0].c >= 1 && miss.rows[0].c === 0,
        `çankaya=${hit.rows[0].c} polatlı=${miss.rows[0].c}`);
    }));

  await test('anon: RPC şehir filtresi büyük/küçük harf bağımsız', () =>
    asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.get_duty_pharmacies('ankara')`);
      return assert(r.rows[0].c >= 1, 'küçük harfle şehir eşleşmedi');
    }));

  await test('anon: user_favorites satırları görünmez', () =>
    asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.user_favorites`);
      return assert(r.rows[0].c === 0, `favori satırı sızdı: ${r.rows[0].c}`);
    }));

  await test('anon: data_sync_logs görünmez', () =>
    asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.data_sync_logs`);
      return assert(r.rows[0].c === 0, 'log satırı sızdı');
    }));

  await test('anon: user_roles görünmez', () =>
    asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.user_roles`);
      return assert(r.rows[0].c === 0, 'rol satırı sızdı');
    }));

  await test('anon: rapor gönderebilir', () =>
    asRole('anon', null, async () => {
      await q(`insert into public.pharmacy_reports (pharmacy_id, report_type, description)
        values ($1, 'wrong_phone', 'dbtest anon raporu')`, [pharmacyId]);
      return { ok: true };
    }));

  await test('anon: kendi gönderdiği dahil hiçbir raporu okuyamaz', () =>
    asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.pharmacy_reports`);
      return assert(r.rows[0].c === 0, `rapor satırı sızdı: ${r.rows[0].c}`);
    }));

  await test('anon: başkası adına favori ekleyemez', () =>
    asRole('anon', null, () =>
      expectError(
        q(`insert into public.user_favorites (user_id, pharmacy_id) values ($1,$2)`,
          [userA, pharmacyId]),
        { code: '42501' },
      )));

  await test('anon: admin rolü oluşturamaz', () =>
    asRole('anon', null, () =>
      expectError(
        q(`insert into public.user_roles (user_id, role) values ($1,'admin')`, [userA]),
        { code: '42501' },
      )));

  await test('anon: eczane tablosuna yazamaz', () =>
    asRole('anon', null, () =>
      expectError(
        q(`insert into public.pharmacies (name, phone, address, city, district, latitude, longitude)
           values ('Sizinti', '0850 555 99 99', 'X Mah.', 'Ankara', 'Çankaya', 39.1, 32.1)`),
        { code: '42501' },
      )));

  // ======================= NORMAL KULLANICI ==============================
  await test('kullanıcı: kendi favorisini ekler ve okur', () =>
    asRole('authenticated', userA, async () => {
      await q(`insert into public.user_favorites (user_id, pharmacy_id) values ($1,$2)`,
        [userA, pharmacyId]);
      const r = await q(`select count(*)::int c from public.user_favorites`);
      return assert(r.rows[0].c === 1, `beklenen 1 favori, gelen ${r.rows[0].c}`);
    }));

  await test('kullanıcı: başkasının favorisini göremez', () =>
    asRole('authenticated', userB, async () => {
      const r = await q(`select count(*)::int c from public.user_favorites`);
      return assert(r.rows[0].c === 0, 'başkasının favorisi görünüyor');
    }));

  await test('kullanıcı: başkası adına favori ekleyemez', () =>
    asRole('authenticated', userB, () =>
      expectError(
        q(`insert into public.user_favorites (user_id, pharmacy_id) values ($1,$2)`,
          [userA, pharmacyB]),
        { code: '42501' },
      )));

  await test('kullanıcı: başkasının favorisini silemez (0 satır etkilenir)', () =>
    asRole('authenticated', userB, async () => {
      const r = await q(`delete from public.user_favorites where user_id = $1`, [userA]);
      return assert(r.rowCount === 0, `silinen satır: ${r.rowCount}`);
    }));

  await test('kullanıcı: kendi favorisini silebilir', () =>
    asRole('authenticated', userA, async () => {
      const r = await q(`delete from public.user_favorites where user_id = $1 and pharmacy_id = $2`,
        [userA, pharmacyId]);
      return assert(r.rowCount === 1, `silinen satır: ${r.rowCount}`);
    }));

  await test('kullanıcı: admin olmadan eczane yazamaz (import yetkisi yok)', () =>
    asRole('authenticated', userA, () =>
      expectError(
        q(`insert into public.pharmacies (name, phone, address, city, district, latitude, longitude)
           values ('Yetkisiz', '0850 555 88 88', 'Y Mah.', 'Ankara', 'Çankaya', 39.2, 32.2)`),
        { code: '42501' },
      )));

  await test('kullanıcı: sync loglarını göremez', () =>
    asRole('authenticated', userA, async () => {
      const r = await q(`select count(*)::int c from public.data_sync_logs`);
      return assert(r.rows[0].c === 0, 'log sızdı');
    }));

  // ======================= ADMİN KULLANICI ===============================
  await test('admin: is_admin() true döner', () =>
    asRole('authenticated', adminU, async () => {
      const r = await q(`select public.is_admin() as ok`);
      return assert(r.rows[0].ok === true, 'is_admin false döndü');
    }));

  let adminPharmacyId;
  await test('admin: eczane ve nöbet kaydı yazabilir', () =>
    asRole('authenticated', adminU, async () => {
      const r = await q(`insert into public.pharmacies
        (name, phone, address, city, district, latitude, longitude, source)
        values ('DBTest Admin Eczanesi', '0850 555 00 03', 'DBTest Mah. No:3', 'Ankara', 'Keçiören', 39.95, 32.85, 'dbtest')
        returning id`);
      adminPharmacyId = r.rows[0].id;
      await q(`insert into public.duty_schedules (pharmacy_id, duty_start, duty_end, source)
        values ($1, now(), now() + interval '8 hours', 'dbtest')`, [adminPharmacyId]);
      return { ok: true };
    }));

  await test('admin: raporları inceleyebilir ve durum güncelleyebilir', () =>
    asRole('authenticated', adminU, async () => {
      const r = await q(`select id from public.pharmacy_reports where description = 'dbtest anon raporu'`);
      if (r.rows.length === 0) return { ok: false, why: 'anon raporu admin tarafından görünmüyor' };
      const upd = await q(`update public.pharmacy_reports set status='in_review', reviewed_at=now()
        where id = $1`, [r.rows[0].id]);
      return assert(upd.rowCount === 1, 'rapor güncellenemedi');
    }));

  await test('admin: sync loglarını görebilir', () =>
    asRole('authenticated', adminU, async () => {
      const r = await q(`select count(*)::int c from public.data_sync_logs`);
      return assert(r.rows[0].c >= 1, 'seed log kaydı görünmüyor');
    }));

  await test('admin yetkisi user_roles tablosundan gelir (JWT iddiası yetmez)', () =>
    asRole('authenticated', userB, async () => {
      // userB'nin JWT'si var ama user_roles kaydı yok; is_admin false olmalı.
      const r = await q(`select public.is_admin() as ok`);
      return assert(r.rows[0].ok === false, 'rolü olmayan kullanıcı admin sayıldı');
    }));

  // ======================= VERİ BÜTÜNLÜĞÜ ================================
  await test('bütünlük: aynı eczane + aynı nöbet başlangıcı çoğalmaz', () =>
    expectError(
      q(`insert into public.duty_schedules (pharmacy_id, duty_start, duty_end, source)
         values ($1, $2, $3, 'dbtest')`, [pharmacyId, dutyStart, dutyEnd]),
      { code: '23505' },
    ));

  await test('bütünlük: aynı ad farklı ilçede ayrı kayıt olarak yaşar', async () => {
    await q(`insert into public.pharmacies (name, phone, address, city, district, latitude, longitude, source)
      values ('DBTest Demo Eczanesi', '0850 555 00 04', 'Başka Mah. No:9', 'Ankara', 'Mamak', 39.91, 32.9, 'dbtest')`);
    const r = await q(`select count(*)::int c from public.pharmacies where name='DBTest Demo Eczanesi'`);
    return assert(r.rows[0].c === 2, `beklenen 2, gelen ${r.rows[0].c}`);
  });

  await test('bütünlük: aynı ad + il + ilçe çoğalamaz (doğal anahtar)', () =>
    expectError(
      q(`insert into public.pharmacies (name, phone, address, city, district, latitude, longitude, source)
         values ('DBTest Demo Eczanesi', '0850 555 00 05', 'DBTest Mah. No:1', 'Ankara', 'Çankaya', 39.9, 32.8, 'dbtest')`),
      { code: '23505' },
    ));

  await test('bütünlük: nöbet bitişi başlangıçtan önce olamaz', () =>
    expectError(
      q(`insert into public.duty_schedules (pharmacy_id, duty_start, duty_end)
         values ($1, now(), now() - interval '1 hour')`, [pharmacyId]),
      { code: '23514' },
    ));

  await test('bütünlük: aralık dışı koordinat reddedilir', () =>
    expectError(
      q(`insert into public.pharmacies (name, phone, address, city, district, latitude, longitude)
         values ('Kotu Koordinat', '0850 555 00 06', 'Z Mah.', 'Ankara', 'Çankaya', 123, 32.8)`),
      { code: '23514' },
    ));

  await test('bütünlük: telefonsuz (boş) kayıt güvenle çalışır', async () => {
    const r = await q(`insert into public.pharmacies
      (name, phone, address, city, district, latitude, longitude, source)
      values ('DBTest Telefonsuz Eczanesi', '', 'T Mah. No:1', 'Ankara', 'Çankaya', 39.93, 32.82, 'dbtest')
      returning id`);
    return assert(r.rows.length === 1, 'telefonsuz kayıt eklenemedi');
  });

  await test('bütünlük: eczane silinince nöbet ve favoriler kaskad silinir', async () => {
    await q(`insert into public.user_favorites (user_id, pharmacy_id) values ($1,$2)`,
      [userA, pharmacyB]);
    await q(`delete from public.pharmacies where id = $1`, [pharmacyB]);
    const duties = await q(`select count(*)::int c from public.duty_schedules where pharmacy_id = $1`, [pharmacyB]);
    const favs = await q(`select count(*)::int c from public.user_favorites where pharmacy_id = $1`, [pharmacyB]);
    return assert(duties.rows[0].c === 0 && favs.rows[0].c === 0,
      `artık kayıtlar: duty=${duties.rows[0].c} fav=${favs.rows[0].c}`);
  });

  await test('bütünlük: RPC sınırları (başlangıç dahil, bitiş hariç)', async () => {
    const exact = await q(
      `select count(*)::int c from public.get_duty_pharmacies('Ankara', null, $1)
       where name = 'DBTest Demo Eczanesi'`, [dutyStart]);
    const atEnd = await q(
      `select count(*)::int c from public.get_duty_pharmacies('Ankara', null, $1)
       where name = 'DBTest Demo Eczanesi'`, [dutyEnd]);
    return assert(exact.rows[0].c === 1 && atEnd.rows[0].c === 0,
      `başlangıçta=${exact.rows[0].c} bitişte=${atEnd.rows[0].c}`);
  });

  await test('güvenlik: security definer fonksiyonlarda search_path sabit', async () => {
    const r = await q(`select proname, proconfig from pg_proc
      where proname in ('is_admin', 'enforce_report_rate_limit')
        and pronamespace = 'public'::regnamespace`);
    const bad = r.rows.filter((row) =>
      !(row.proconfig || []).some((c) => c.startsWith('search_path=')));
    return assert(r.rows.length === 2 && bad.length === 0,
      `eksik search_path: ${bad.map((b) => b.proname).join(',') || 'fonksiyon bulunamadı'}`);
  });

  await test('güvenlik: zaman sütunları timezone içeriyor (timestamptz)', async () => {
    const r = await q(`select table_name, column_name from information_schema.columns
      where table_schema='public'
        and column_name in ('duty_start','duty_end','created_at','last_verified_at')
        and data_type <> 'timestamp with time zone'`);
    return assert(r.rows.length === 0,
      'timestamptz olmayan: ' + r.rows.map((x) => `${x.table_name}.${x.column_name}`).join(','));
  });

  // ======================= RATE LIMIT ====================================
  await test('rate limit: aynı kullanıcı aynı eczane+tip kısa sürede tekrar edemez', () =>
    asRole('authenticated', userA, async () => {
      await q(`insert into public.pharmacy_reports (pharmacy_id, report_type, user_id, description)
        values ($1, 'wrong_address', $2, 'dbtest u1')`, [pharmacyId, userA]);
      return expectError(
        q(`insert into public.pharmacy_reports (pharmacy_id, report_type, user_id, description)
           values ($1, 'wrong_address', $2, 'dbtest u2')`, [pharmacyId, userA]),
        { code: 'P0429' },
      );
    }));

  await test('rate limit: farklı rapor tipi engellenmez', () =>
    asRole('authenticated', userA, async () => {
      await q(`insert into public.pharmacy_reports (pharmacy_id, report_type, user_id, description)
        values ($1, 'pharmacy_closed', $2, 'dbtest u3')`, [pharmacyId, userA]);
      return { ok: true };
    }));

  await test('rate limit: aynı client_key kısa sürede tekrar edemez', () =>
    asRole('anon', null, async () => {
      await q(`insert into public.pharmacy_reports (pharmacy_id, report_type, description, client_key)
        values ($1, 'wrong_location', 'dbtest ck1', 'dbtest-key-0001')`, [pharmacyId]);
      return expectError(
        q(`insert into public.pharmacy_reports (pharmacy_id, report_type, description, client_key)
           values ($1, 'wrong_location', 'dbtest ck2', 'dbtest-key-0001')`, [pharmacyId]),
        { code: 'P0429' },
      );
    }));

  await test('rate limit: farklı client_key engellenmez', () =>
    asRole('anon', null, async () => {
      await q(`insert into public.pharmacy_reports (pharmacy_id, report_type, description, client_key)
        values ($1, 'wrong_location', 'dbtest ck3', 'dbtest-key-0002')`, [pharmacyId]);
      return { ok: true };
    }));

  await test('rate limit: kimliksiz gönderimde dakikalık patlama sınırı', () =>
    asRole('anon', null, async () => {
      for (let i = 0; i < 3; i++) {
        await q(`insert into public.pharmacy_reports (pharmacy_id, report_type, description)
          values ($1, 'duplicate_entry', 'dbtest burst ${'' + i}')`, [pharmacyId]);
      }
      return expectError(
        q(`insert into public.pharmacy_reports (pharmacy_id, report_type, description)
           values ($1, 'duplicate_entry', 'dbtest burst 4')`, [pharmacyId]),
        { code: 'P0429' },
      );
    }));

  // ======================= BATCH / KALİTE / ROLLBACK ======================
  const bph = await q(`insert into public.pharmacies
    (name, phone, address, city, district, latitude, longitude, source)
    values ('DBTest Batch Eczanesi', '0850 555 00 07', 'Batch Mah. No:1', 'Ankara', 'Çankaya', 39.94, 32.83, 'dbtest')
    returning id`);
  const batchPharmacy = bph.rows[0].id;

  async function createBatch(status) {
    const r = await q(
      `insert into public.import_batches (source, status, record_count)
       values ('dbtest', $1, 1) returning id`, [status]);
    return r.rows[0].id;
  }
  // Her nöbet kaydı benzersiz duty_start alır (doğal anahtar: pharmacy_id +
  // duty_start); hepsi "şu an" aktif kalacak şekilde dakika kaydırılır.
  let dutySeq = 0;
  async function addDuty(batchId, isTest = false) {
    dutySeq++;
    const s = new Date(now.getTime() - hourMs + dutySeq * 60000);
    const e = new Date(now.getTime() + 9 * hourMs);
    await q(`insert into public.duty_schedules
      (pharmacy_id, duty_start, duty_end, source, batch_id, is_test_data)
      values ($1, $2, $3, 'dbtest', $4, $5)`,
      [batchPharmacy, s, e, batchId, isTest]);
  }
  async function visibleBatchDutyCount() {
    return asRole('anon', null, async () => {
      const r = await q(
        `select count(*)::int c from public.get_duty_pharmacies('Ankara')
         where name = 'DBTest Batch Eczanesi'`);
      return r.rows[0].c;
    });
  }

  await test('batch: anon import_batches satırlarını göremez', async () => {
    await createBatch('received');
    return asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.import_batches`);
      return assert(r.rows[0].c === 0, `batch sızdı: ${r.rows[0].c}`);
    });
  });

  await test('batch: anon kalite ölçümlerini göremez', () =>
    asRole('anon', null, async () => {
      const r = await q(`select count(*)::int c from public.data_quality_runs`);
      return assert(r.rows[0].c === 0, 'kalite satırı sızdı');
    }));

  await test('batch: admin olmayan kullanıcı publish edemez', async () => {
    const b = await createBatch('validated');
    return asRole('authenticated', userB, () =>
      expectError(q(`select public.publish_import_batch($1)`, [b]), {
        code: '42501',
      }));
  });

  await test('batch: yayınlanmamış batch kayıtları RPC\'de görünmez', async () => {
    const b = await createBatch('validated');
    await addDuty(b);
    const before = await visibleBatchDutyCount();
    return assert(before === 0, `yayın öncesi görünür: ${before}`);
  });

  let publishedA;
  await test('batch: admin validated batch\'i yayınlar ve kayıtlar görünür', async () => {
    publishedA = await createBatch('validated');
    await addDuty(publishedA);
    await asRole('authenticated', adminU, () =>
      q(`select public.publish_import_batch($1)`, [publishedA]));
    const after = await visibleBatchDutyCount();
    return assert(after === 1, `yayın sonrası görünür sayı: ${after}`);
  });

  await test('batch: karantina -> onay -> yayın akışı çalışır', async () => {
    const b = await createBatch('quarantined');
    await addDuty(b);
    // Karantinada görünmez (publishedA'nın 1 kaydı hariç).
    const during = await visibleBatchDutyCount();
    if (during !== 1) return { ok: false, why: `karantinada görünür: ${during}` };
    await asRole('authenticated', adminU, async () => {
      await q(`select public.approve_import_batch($1)`, [b]);
      await q(`select public.publish_import_batch($1)`, [b]);
    });
    const after = await visibleBatchDutyCount();
    // Temizlik: bu batch'i geri al ki sonraki sayımlar sade kalsın.
    await asRole('authenticated', adminU, () =>
      q(`select public.rollback_import_batch($1)`, [b]));
    return assert(after === 2, `onay+yayın sonrası görünür: ${after}`);
  });

  await test('batch: geçersiz durum geçişi reddedilir (received -> published)',
    async () => {
      const b = await createBatch('received');
      return asRole('authenticated', adminU, () =>
        expectError(q(`select public.publish_import_batch($1)`, [b]), {
          code: 'P0409',
        }));
    });

  await test('batch: rollback yayını görünmez yapar ve loglanır', async () => {
    const bad = await createBatch('validated');
    await addDuty(bad);
    await asRole('authenticated', adminU, async () => {
      await q(`select public.publish_import_batch($1)`, [bad]);
    });
    const before = await visibleBatchDutyCount();
    await asRole('authenticated', adminU, () =>
      q(`select public.rollback_import_batch($1)`, [bad]));
    const after = await visibleBatchDutyCount();
    const log = await asRole('authenticated', adminU, async () => {
      const r = await q(`select count(*)::int c from public.data_sync_logs
        where source = 'rollback_import_batch'`);
      return r.rows[0].c;
    });
    return assert(before === 2 && after === 1 && log >= 1,
      `önce=${before} sonra=${after} log=${log}`);
  });

  await test('batch: rollback hedef batch\'i yeniden yayınlayabilir', async () => {
    const old = await createBatch('validated');
    await addDuty(old);
    await asRole('authenticated', adminU, async () => {
      await q(`select public.publish_import_batch($1)`, [old]);
      await q(`select public.rollback_import_batch($1)`, [old]); // eski durumda
    });
    const bad = await createBatch('validated');
    await addDuty(bad);
    await asRole('authenticated', adminU, async () => {
      await q(`select public.publish_import_batch($1)`, [bad]);
      await q(`select public.rollback_import_batch($1, $2)`, [bad, old]);
    });
    const statuses = await q(`select id, status from public.import_batches
      where id in ($1, $2)`, [old, bad]);
    const oldStatus = statuses.rows.find((r) => r.id === old)?.status;
    const badStatus = statuses.rows.find((r) => r.id === bad)?.status;
    const visible = await visibleBatchDutyCount();
    // publishedA(1) + old(1) görünür; bad görünmez.
    await asRole('authenticated', adminU, () =>
      q(`select public.rollback_import_batch($1)`, [old]));
    return assert(
      oldStatus === 'published' && badStatus === 'rolled_back' && visible === 2,
      `old=${oldStatus} bad=${badStatus} görünür=${visible}`);
  });

  await test('batch: yetkisiz rollback reddedilir', async () => {
    const anonTry = await asRole('anon', null, () =>
      expectError(q(`select public.rollback_import_batch($1)`, [publishedA]), {
        code: '42501',
      }));
    if (!anonTry.ok) return anonTry;
    return asRole('authenticated', userB, () =>
      expectError(q(`select public.rollback_import_batch($1)`, [publishedA]), {
        code: '42501',
      }));
  });

  await test('batch: rollback kullanıcı favorilerini silmez', async () => {
    await q(`insert into public.user_favorites (user_id, pharmacy_id) values ($1,$2)`,
      [userA, batchPharmacy]);
    await asRole('authenticated', adminU, () =>
      q(`select public.rollback_import_batch($1)`, [publishedA]));
    const fav = await q(`select count(*)::int c from public.user_favorites
      where user_id = $1 and pharmacy_id = $2`, [userA, batchPharmacy]);
    const ph = await q(`select count(*)::int c from public.pharmacies where id = $1`,
      [batchPharmacy]);
    return assert(fav.rows[0].c === 1 && ph.rows[0].c === 1,
      `favori=${fav.rows[0].c} eczane=${ph.rows[0].c}`);
  });

  await test('test verisi: is_test_data kayıtları RPC\'de asla görünmez', async () => {
    const b = await createBatch('validated');
    await addDuty(b, true); // is_test_data = true
    await asRole('authenticated', adminU, () =>
      q(`select public.publish_import_batch($1)`, [b]));
    const visible = await visibleBatchDutyCount();
    // publishedA rollback edildi; tek aday test verisiydi -> 0 beklenir.
    return assert(visible === 0, `test verisi göründü: ${visible}`);
  });

  await test('legacy: batch\'siz (elle girilmiş) kayıtlar görünmeye devam eder',
    async () => {
      await q(`insert into public.duty_schedules
        (pharmacy_id, duty_start, duty_end, source)
        values ($1, $2, $3, 'dbtest')`,
        [batchPharmacy, new Date(now.getTime() - hourMs),
         new Date(now.getTime() + 8 * hourMs)]);
      const visible = await visibleBatchDutyCount();
      return assert(visible === 1, `legacy görünür sayı: ${visible}`);
    });

  await test('kalite: run+issue admin tarafından okunur, kullanıcı okuyamaz',
    async () => {
      const run = await q(`insert into public.data_quality_runs
        (source, total_records, error_ratio) values ('dbtest', 10, 0.1)
        returning id`);
      await q(`insert into public.data_quality_issues (run_id, severity, code, message)
        values ($1, 'warning', 'dbtest_code', 'dbtest kalite notu')`,
        [run.rows[0].id]);
      const adminSees = await asRole('authenticated', adminU, async () => {
        const r = await q(`select count(*)::int c from public.data_quality_issues
          where code = 'dbtest_code'`);
        return r.rows[0].c;
      });
      const userSees = await asRole('authenticated', userA, async () => {
        const r = await q(`select count(*)::int c from public.data_quality_issues`);
        return r.rows[0].c;
      });
      return assert(adminSees === 1 && userSees === 0,
        `admin=${adminSees} user=${userSees}`);
    });

  // ---- Temizlik ----------------------------------------------------------
  await q(`delete from public.pharmacy_reports where description like 'dbtest%'`);
  await q(`delete from public.data_quality_issues where code = 'dbtest_code'`);
  await q(`delete from public.data_quality_runs where source = 'dbtest'`);
  await q(`delete from public.pharmacies where source = 'dbtest'`);
  await q(`delete from public.import_batches where source = 'dbtest'`);
  await q(`delete from public.data_sync_logs where source = 'rollback_import_batch'`);
  await q(`delete from public.user_roles where user_id = $1`, [adminU]);
  await q(`delete from auth.users where email like 'dbtest-%@example.com'`);

  const failed = results.filter((r) => !r.pass);
  console.log(`\nToplam: ${results.length}  Başarılı: ${results.length - failed.length}  Başarısız: ${failed.length}`);
  await client.end();
  process.exit(failed.length === 0 ? 0 : 1);
}

main().catch(async (e) => {
  console.error('Çalıştırma hatası: ' + e.message);
  try { if (client) await client.end(); } catch (_) { /* yoksay */ }
  process.exit(2);
});
