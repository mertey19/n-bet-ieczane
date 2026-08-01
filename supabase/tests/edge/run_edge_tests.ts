// import-duty-pharmacies Edge Function HTTP senaryo testleri.
//
// Fonksiyonun GERÇEK kodu, gerçek Deno çalışma zamanında bir HTTP sunucusu
// olarak çalışır; Supabase bulut istemcisi import map ile bellek içi mock'a
// yönlendirilir (bkz. mock_supabase_js.ts). Böylece kimlik doğrulama akışı,
// yetkilendirme, doğrulama, kısmi hata, limit ve rate limit davranışları
// ağ/credential olmadan uçtan uca doğrulanır.
//
// Çalıştırma:
//   deno run --allow-net --allow-env --allow-read \
//     --import-map supabase/tests/edge/import_map.json \
//     supabase/tests/edge/run_edge_tests.ts
'use strict';

const PORT = 8787;
const SYNC_PORT = 8788;
const SOURCE_PORT = 8790;
const BASE = `http://127.0.0.1:${PORT}`;
const SYNC_BASE = `http://127.0.0.1:${SYNC_PORT}`;

Deno.env.set("SUPABASE_URL", "http://mock.local");
Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "mock-service-key-not-a-real-secret");
Deno.env.set("IMPORT_CALLS_PER_MINUTE", "8");
Deno.env.set("CRON_SECRET", "test-cron-secret-not-real");

// Fonksiyon modülleri import edildiğinde Deno.serve çağırır; her modüle
// sıradaki test portu atanır (1. import fonksiyonu, 2. sync fonksiyonu).
const realServe = Deno.serve;
const portQueue = [PORT, SYNC_PORT];
// deno-lint-ignore no-explicit-any
(Deno as any).serve = (handler: (req: Request) => Response | Promise<Response>) =>
  realServe({ port: portQueue.shift()!, onListen: () => {} }, handler);

await import("../../functions/import-duty-pharmacies/index.ts");
await import("../../functions/sync-duty-schedules/index.ts");
const { __testResetSyncLogs, __testResetTable, __testGetTable } = await import(
  "./mock_supabase_js.ts"
);

// Sahte veri kaynağı sunucusu: sync fonksiyonunun DUTY_SOURCE_URL'i buraya
// işaret eder; her test istenen yanıtı kuyruğa koyar.
// deno-lint-ignore no-explicit-any
let sourceResponse: { status: number; body: any } = { status: 200, body: [] };
realServe({ port: SOURCE_PORT, onListen: () => {} }, () =>
  Response.json(sourceResponse.body, { status: sourceResponse.status }));

// Sunucuların dinlemeye başlaması için kısa bekleme.
await new Promise((resolve) => setTimeout(resolve, 300));

interface Scenario {
  name: string;
  run: () => Promise<{ ok: boolean; why?: string }>;
}

function validRow(id: string, overrides: Record<string, unknown> = {}) {
  const start = new Date(Date.now() + 3600 * 1000);
  const end = new Date(Date.now() + 14 * 3600 * 1000);
  return {
    external_id: id,
    name: `EdgeTest Eczanesi ${id}`,
    city: "Ankara",
    district: "Çankaya",
    address: "EdgeTest Mah. No:1",
    phone: "08505550000",
    latitude: 39.9,
    longitude: 32.8,
    duty_start: start.toISOString(),
    duty_end: end.toISOString(),
    ...overrides,
  };
}

async function post(
  body: string | null,
  token?: string,
): Promise<{ status: number; json: any }> {
  const response = await fetch(BASE, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ?? undefined,
  });
  let json: any = null;
  try {
    json = await response.json();
  } catch (_) {
    // gövde yok
  }
  return { status: response.status, json };
}

function expectStatus(actual: number, expected: number): { ok: boolean; why?: string } {
  return actual === expected
    ? { ok: true }
    : { ok: false, why: `beklenen HTTP ${expected}, gelen ${actual}` };
}

const scenarios: Scenario[] = [
  {
    name: "1. Authorization header yok -> 401",
    run: async () => {
      const r = await post(JSON.stringify({ records: [validRow("s1")] }));
      return expectStatus(r.status, 401);
    },
  },
  {
    name: "2. Geçersiz JWT -> 401",
    run: async () => {
      const r = await post(
        JSON.stringify({ records: [validRow("s2")] }),
        "bogus-jwt",
      );
      return expectStatus(r.status, 401);
    },
  },
  {
    name: "3. Normal kullanıcı JWT -> 403",
    run: async () => {
      const r = await post(
        JSON.stringify({ records: [validRow("s3")] }),
        "user-jwt",
      );
      return expectStatus(r.status, 403);
    },
  },
  {
    name: "4. Admin + geçerli kayıt -> 200, inserted=1",
    run: async () => {
      const r = await post(
        JSON.stringify({ records: [validRow("s4")] }),
        "admin-jwt",
      );
      const s = expectStatus(r.status, 200);
      if (!s.ok) return s;
      if (r.json?.summary?.inserted !== 1 || r.json?.success !== true) {
        return { ok: false, why: `beklenmedik özet: ${JSON.stringify(r.json)}` };
      }
      return { ok: true };
    },
  },
  {
    name: "5. Boş payload -> 400",
    run: async () => {
      const r = await post(JSON.stringify({}), "admin-jwt");
      return expectStatus(r.status, 400);
    },
  },
  {
    name: "6. Geçersiz JSON -> 400",
    run: async () => {
      const r = await post("{bozuk json", "admin-jwt");
      return expectStatus(r.status, 400);
    },
  },
  {
    name: "7. Eksik zorunlu alan -> satır hatası raporlanır",
    run: async () => {
      const r = await post(
        JSON.stringify({ records: [validRow("s7", { name: "" })] }),
        "admin-jwt",
      );
      const s = expectStatus(r.status, 200);
      if (!s.ok) return s;
      if (r.json?.summary?.failed !== 1 || r.json?.errors?.length !== 1) {
        return { ok: false, why: `hata raporu eksik: ${JSON.stringify(r.json)}` };
      }
      return { ok: true };
    },
  },
  {
    name: "8. Geçersiz (boş) şehir -> satır hatası",
    run: async () => {
      const r = await post(
        JSON.stringify({ records: [validRow("s8", { city: "  " })] }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      return r.json?.summary?.failed === 1
        ? { ok: true }
        : { ok: false, why: JSON.stringify(r.json) };
    },
  },
  {
    name: "9. Geçersiz koordinat -> kayıt kabul, koordinat düşer",
    run: async () => {
      const r = await post(
        JSON.stringify({
          records: [validRow("s9", { latitude: 250, longitude: 32.8 })],
        }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      return r.json?.summary?.inserted === 1 && r.json?.summary?.failed === 0
        ? { ok: true }
        : { ok: false, why: JSON.stringify(r.json) };
    },
  },
  {
    name: "10. Bitiş <= başlangıç -> satır hatası",
    run: async () => {
      const start = new Date().toISOString();
      const r = await post(
        JSON.stringify({
          records: [validRow("s10", { duty_start: start, duty_end: start })],
        }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      return r.json?.summary?.failed === 1
        ? { ok: true }
        : { ok: false, why: JSON.stringify(r.json) };
    },
  },
  {
    name: "11. Aynı kayıt ikinci kez -> updated=1, çoğalma yok",
    run: async () => {
      const row = validRow("s11");
      const first = await post(JSON.stringify({ records: [row] }), "admin-jwt");
      const second = await post(JSON.stringify({ records: [row] }), "admin-jwt");
      if (first.status !== 200 || second.status !== 200) {
        return { ok: false, why: `HTTP ${first.status}/${second.status}` };
      }
      if (
        first.json?.summary?.inserted !== 1 ||
        second.json?.summary?.updated !== 1 ||
        second.json?.summary?.inserted !== 0
      ) {
        return {
          ok: false,
          why: `1.=${JSON.stringify(first.json?.summary)} 2.=${JSON.stringify(second.json?.summary)}`,
        };
      }
      return { ok: true };
    },
  },
  {
    name: "12. Kısmen hatalı toplu veri -> kısmi başarı açık raporlanır",
    run: async () => {
      const r = await post(
        JSON.stringify({
          records: [
            validRow("s12a"),
            validRow("s12b", { duty_start: "gecersiz" }),
            validRow("s12c"),
          ],
        }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      const s = r.json?.summary;
      if (s?.received !== 3 || s?.inserted !== 2 || s?.failed !== 1) {
        return { ok: false, why: JSON.stringify(s) };
      }
      return r.json?.errors?.length === 1
        ? { ok: true }
        : { ok: false, why: "errors listesi eksik" };
    },
  },
  {
    name: "13. Tamamen geçerli toplu veri -> hepsi işlenir",
    run: async () => {
      __testResetSyncLogs();
      const r = await post(
        JSON.stringify({
          records: [validRow("s13a"), validRow("s13b"), validRow("s13c")],
        }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      const s = r.json?.summary;
      return s?.inserted === 3 && s?.failed === 0 && r.json?.success === true
        ? { ok: true }
        : { ok: false, why: JSON.stringify(s) };
    },
  },
  {
    name: "14a. 2000+ kayıt -> 413",
    run: async () => {
      __testResetSyncLogs();
      const rows = Array.from({ length: 2001 }, (_, i) => validRow(`bulk${i}`));
      const r = await post(JSON.stringify({ records: rows }), "admin-jwt");
      return expectStatus(r.status, 413);
    },
  },
  {
    name: "14b. Çok büyük gövde -> 413",
    run: async () => {
      __testResetSyncLogs();
      const big = validRow("s14", { address: "X".repeat(3 * 1024 * 1024) });
      const r = await post(JSON.stringify({ records: [big] }), "admin-jwt");
      return expectStatus(r.status, 413);
    },
  },
  {
    name: "15. Kısa sürede tekrar -> 429 rate limit",
    run: async () => {
      // Temiz pencerede limit (8/dk) dolana dek çağır; aşınca 429 beklenir.
      __testResetSyncLogs();
      for (let i = 0; i < 10; i++) {
        const r = await post(
          JSON.stringify({ records: [validRow(`rl${i}`)] }),
          "admin-jwt",
        );
        if (r.status === 429) {
          return typeof r.json?.error === "string" && !r.json.error.includes("stack")
            ? { ok: true }
            : { ok: false, why: "429 gövdesi kullanıcı dostu değil" };
        }
      }
      return { ok: false, why: "429 hiç dönmedi" };
    },
  },
  {
    name: "16. Yüksek hata oranı -> batch karantinaya alınır",
    run: async () => {
      __testResetSyncLogs();
      __testResetTable("import_batches");
      // 1 geçerli + 3 bozuk: hata oranı 0.75 > varsayılan eşik 0.2.
      const r = await post(
        JSON.stringify({
          records: [
            validRow("q1"),
            validRow("q2", { name: "" }),
            validRow("q3", { city: "" }),
            validRow("q4", { duty_start: "gecersiz" }),
          ],
        }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      return r.json?.batch?.status === "quarantined"
        ? { ok: true }
        : { ok: false, why: `batch=${JSON.stringify(r.json?.batch)}` };
    },
  },
  {
    name: "17. Olağan dışı kayıt düşüşü -> karantina",
    run: async () => {
      __testResetSyncLogs();
      __testResetTable("import_batches");
      // Önce 8 kayıtlık yayınlanmış batch; sonra 1 kayıt: düşüş 0.875 > 0.5.
      const big = Array.from({ length: 8 }, (_, i) => validRow(`drop${i}`));
      const first = await post(
        JSON.stringify({ records: big }),
        "admin-jwt",
      );
      if (first.json?.batch?.status !== "published") {
        return { ok: false, why: `ilk batch: ${JSON.stringify(first.json?.batch)}` };
      }
      const second = await post(
        JSON.stringify({ records: [validRow("drop0")] }),
        "admin-jwt",
      );
      if (second.status !== 200) return { ok: false, why: `HTTP ${second.status}` };
      return second.json?.batch?.status === "quarantined"
        ? { ok: true }
        : { ok: false, why: `batch=${JSON.stringify(second.json?.batch)}` };
    },
  },
  {
    name: "18. AUTO_PUBLISH=false -> batch validated kalır (elle onay akışı)",
    run: async () => {
      __testResetSyncLogs();
      __testResetTable("import_batches");
      Deno.env.set("AUTO_PUBLISH", "false");
      try {
        const r = await post(
          JSON.stringify({ records: [validRow("manual1")] }),
          "admin-jwt",
        );
        if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
        return r.json?.batch?.status === "validated"
          ? { ok: true }
          : { ok: false, why: `batch=${JSON.stringify(r.json?.batch)}` };
      } finally {
        Deno.env.set("AUTO_PUBLISH", "true");
      }
    },
  },
  {
    name: "19. Kalite ölçüm kaydı (data_quality_runs) oluşur",
    run: async () => {
      __testResetSyncLogs();
      __testResetTable("import_batches");
      __testResetTable("data_quality_runs");
      const r = await post(
        JSON.stringify({
          records: [
            validRow("m1"),
            validRow("m2", { phone: null }),
            validRow("m3", { duty_start: "gecersiz" }),
          ],
        }),
        "admin-jwt",
      );
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      const runs = __testGetTable("data_quality_runs");
      if (runs.length !== 1) {
        return { ok: false, why: `beklenen 1 kalite kaydı, bulunan ${runs.length}` };
      }
      const run = runs[0] as Record<string, unknown>;
      if (run.total_records !== 3) {
        return { ok: false, why: `total_records=${run.total_records}` };
      }
      const errorRatio = run.error_ratio as number;
      if (Math.abs(errorRatio - 1 / 3) > 0.01) {
        return { ok: false, why: `error_ratio=${errorRatio}` };
      }
      return { ok: true };
    },
  },
  // -------------------------------------------------------------------------
  // sync-duty-schedules (zamanlanmış senkron) senaryoları
  // -------------------------------------------------------------------------
  {
    name: "20. Sync: CRON_SECRET olmadan/yanlışken -> 401",
    run: async () => {
      const noAuth = await fetch(SYNC_BASE, { method: "POST" });
      await noAuth.body?.cancel();
      const wrongAuth = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer yanlis-secret" },
      });
      await wrongAuth.body?.cancel();
      if (noAuth.status !== 401 || wrongAuth.status !== 401) {
        return {
          ok: false,
          why: `beklenen 401/401, gelen ${noAuth.status}/${wrongAuth.status}`,
        };
      }
      return { ok: true };
    },
  },
  {
    name: "21. Sync: DUTY_SOURCE_URL tanımsız -> 500 + failed log",
    run: async () => {
      __testResetSyncLogs();
      Deno.env.delete("DUTY_SOURCE_URL");
      const r = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer test-cron-secret-not-real" },
      });
      await r.body?.cancel();
      if (r.status !== 500) return { ok: false, why: `HTTP ${r.status}` };
      const logs = __testGetTable("data_sync_logs") as Array<
        Record<string, unknown>
      >;
      const failedLog = logs.find((row) =>
        row.source === "sync-duty-schedules" && row.status === "failed"
      );
      return failedLog
        ? { ok: true }
        : { ok: false, why: "failed sync logu bulunamadı" };
    },
  },
  {
    name: "22. Sync: kaynağa ulaşılamıyor -> 502, mevcut veri korunur",
    run: async () => {
      __testResetSyncLogs();
      // Kimsenin dinlemediği port: bağlantı hatası.
      Deno.env.set("DUTY_SOURCE_URL", "http://127.0.0.1:8799/duty");
      const before = __testGetTable("duty_schedules").length;
      const r = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer test-cron-secret-not-real" },
      });
      await r.body?.cancel();
      const after = __testGetTable("duty_schedules").length;
      if (r.status !== 502) return { ok: false, why: `HTTP ${r.status}` };
      return after === before
        ? { ok: true }
        : { ok: false, why: "kesintide nöbet kayıtları değişti" };
    },
  },
  {
    name: "23. Sync: geçerli kaynak -> batch published; tekrar -> çoğalma yok",
    run: async () => {
      __testResetSyncLogs();
      __testResetTable("import_batches");
      Deno.env.set("DUTY_SOURCE_URL", `http://127.0.0.1:${SOURCE_PORT}/duty`);
      sourceResponse = {
        status: 200,
        body: [validRow("sync1"), validRow("sync2"), validRow("sync3")],
      };
      const first = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer test-cron-secret-not-real" },
      });
      const firstJson = await first.json();
      if (first.status !== 200) return { ok: false, why: `HTTP ${first.status}` };
      if (
        firstJson?.summary?.inserted !== 3 ||
        firstJson?.batch?.status !== "published"
      ) {
        return { ok: false, why: `ilk senkron: ${JSON.stringify(firstJson)}` };
      }
      const second = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer test-cron-secret-not-real" },
      });
      const secondJson = await second.json();
      if (
        secondJson?.summary?.updated !== 3 ||
        secondJson?.summary?.inserted !== 0
      ) {
        return {
          ok: false,
          why: `tekrar senkron çoğalttı: ${JSON.stringify(secondJson?.summary)}`,
        };
      }
      return { ok: true };
    },
  },
  {
    name: "24. Sync: bozuk kaynak verisi -> batch karantinaya alınır",
    run: async () => {
      __testResetSyncLogs();
      __testResetTable("import_batches");
      Deno.env.set("DUTY_SOURCE_URL", `http://127.0.0.1:${SOURCE_PORT}/duty`);
      sourceResponse = {
        status: 200,
        body: {
          records: [
            validRow("syncq1"),
            validRow("syncq2", { name: "" }),
            validRow("syncq3", { city: "" }),
            validRow("syncq4", { duty_start: "gecersiz" }),
          ],
        },
      };
      const r = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer test-cron-secret-not-real" },
      });
      const json = await r.json();
      if (r.status !== 200) return { ok: false, why: `HTTP ${r.status}` };
      return json?.batch?.status === "quarantined"
        ? { ok: true }
        : { ok: false, why: `batch=${JSON.stringify(json?.batch)}` };
    },
  },
  {
    name: "25. Sync: boş kaynak listesi -> 502 (mevcut veri silinmez)",
    run: async () => {
      __testResetSyncLogs();
      Deno.env.set("DUTY_SOURCE_URL", `http://127.0.0.1:${SOURCE_PORT}/duty`);
      sourceResponse = { status: 200, body: [] };
      const before = __testGetTable("duty_schedules").length;
      const r = await fetch(SYNC_BASE, {
        method: "POST",
        headers: { Authorization: "Bearer test-cron-secret-not-real" },
      });
      await r.body?.cancel();
      const after = __testGetTable("duty_schedules").length;
      if (r.status !== 502) return { ok: false, why: `HTTP ${r.status}` };
      return after === before
        ? { ok: true }
        : { ok: false, why: "boş kaynakta nöbet kayıtları değişti" };
    },
  },
];

let failed = 0;
for (const scenario of scenarios) {
  try {
    const result = await scenario.run();
    if (result.ok) {
      console.log(`PASS  ${scenario.name}`);
    } else {
      failed++;
      console.log(`FAIL  ${scenario.name} -> ${result.why}`);
    }
  } catch (e) {
    failed++;
    console.log(`FAIL  ${scenario.name} -> ${(e as Error).message}`);
  }
}

console.log(
  `\nToplam: ${scenarios.length}  Başarılı: ${scenarios.length - failed}  Başarısız: ${failed}`,
);
Deno.exit(failed === 0 ? 0 : 1);
