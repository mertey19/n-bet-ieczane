// Zamanlanmış nöbet verisi senkronizasyonu.
//
// Resmî/izinli bir kaynaktan (DUTY_SOURCE_URL) nöbet verisini çeker ve elle
// import ile AYNI batch/karantina hattından geçirir (_shared/duty_import.ts):
//  * Kayıtlar batch'e bağlanır; 'published' olana dek kullanıcı görmez.
//  * Kalite eşikleri aşılırsa batch karantinaya düşer; yayın verisi silinmez.
//  * Tekrar çalıştırma çoğaltmaz (duty upsert: pharmacy_id + duty_start).
//
// Güvenlik:
//  * Yalnızca CRON_SECRET bilen çağırabilir (Authorization: Bearer <secret>).
//  * Service role yalnızca fonksiyon ortamında yaşar.
//  * İzinsiz web scraping yapılmaz; DUTY_SOURCE_URL yalnızca kullanım hakkı
//    bulunan bir uca işaret etmelidir (docs/data_source_due_diligence_checklist.md).
//
// Kurulum:
//   supabase functions deploy sync-duty-schedules
//   supabase secrets set DUTY_SOURCE_URL=... DUTY_SOURCE_TOKEN=... CRON_SECRET=...
// Zamanlama (Supabase Dashboard > Integrations > Cron veya SQL; örn. her gün 18:05):
//   select cron.schedule('sync-duty', '5 18 * * *',
//     $$select net.http_post('https://<proje>.functions.supabase.co/sync-duty-schedules',
//       headers => '{"Authorization": "Bearer <CRON_SECRET>"}'::jsonb)$$);
// Ayrıntı: docs/backend_production_setup.md ve docs/operations_runbook.md.

import { createClient } from "npm:@supabase/supabase-js@2";

import { logOpsEvent } from "../_shared/ops_events.ts";
import { runDutyImport } from "../_shared/duty_import.ts";
import type { ImportRow } from "../_shared/duty_import.ts";

// Tek senkronda kabul edilen kayıt üst sınırı (bozuk kaynak koruması).
const MAX_RECORDS_PER_SYNC = Number(
  Deno.env.get("SYNC_MAX_RECORDS") ?? "5000",
);
const FETCH_TIMEOUT_MS = Number(
  Deno.env.get("SYNC_FETCH_TIMEOUT_MS") ?? "30000",
);

/// Kaynak satırını normalize şemaya eşler; bilinmeyen alanlar düşürülür.
// deno-lint-ignore no-explicit-any
function toImportRow(item: any): ImportRow {
  return {
    external_id: typeof item?.external_id === "string"
      ? item.external_id
      : (typeof item?.id === "string" ? item.id : null),
    name: item?.name,
    city: item?.city,
    district: item?.district,
    address: item?.address,
    phone: item?.phone ?? null,
    latitude: typeof item?.latitude === "number" ? item.latitude : null,
    longitude: typeof item?.longitude === "number" ? item.longitude : null,
    duty_start: item?.duty_start,
    duty_end: item?.duty_end,
  };
}

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  // Yalnızca cron gizli anahtarı ile çağrılabilir; anahtar yapılandırılmamışsa
  // fonksiyon KAPALIDIR (sessizce herkese açılmaz).
  const authHeader = request.headers.get("Authorization") ?? "";
  const cronSecret = Deno.env.get("CRON_SECRET");
  if (!cronSecret || authHeader !== `Bearer ${cronSecret}`) {
    return new Response("Unauthorized", { status: 401 });
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    // Service role yalnızca sunucu tarafında kullanılır; mobil uygulamaya konmaz.
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const { data: log } = await admin
    .from("data_sync_logs")
    .insert({ source: "sync-duty-schedules", status: "running" })
    .select("id")
    .single();

  async function markFailed(message: string): Promise<void> {
    await admin
      .from("data_sync_logs")
      .update({
        status: "failed",
        error_message: message,
        finished_at: new Date().toISOString(),
      })
      .eq("id", log?.id);
  }

  // 1) Kaynak yapılandırması.
  const sourceUrl = Deno.env.get("DUTY_SOURCE_URL");
  if (!sourceUrl) {
    await markFailed(
      "DUTY_SOURCE_URL tanımlı değil; izinli bir veri kaynağı yapılandırın.",
    );
    return Response.json(
      { success: false, error: "DUTY_SOURCE_URL tanımlı değil" },
      { status: 500 },
    );
  }

  // 2) Kaynaktan veri çek (zaman aşımı korumalı).
  // deno-lint-ignore no-explicit-any
  let items: any[];
  try {
    const sourceToken = Deno.env.get("DUTY_SOURCE_TOKEN");
    const response = await fetch(sourceUrl, {
      headers: sourceToken ? { Authorization: `Bearer ${sourceToken}` } : {},
      signal: AbortSignal.timeout(FETCH_TIMEOUT_MS),
    });
    if (!response.ok) {
      throw new Error(`Kaynak yanıtı: HTTP ${response.status}`);
    }
    const body = await response.json();
    // Kök dizi veya {records:[...]} / {data:[...]} zarfları desteklenir.
    items = Array.isArray(body)
      ? body
      : Array.isArray(body?.records)
      ? body.records
      : Array.isArray(body?.data)
      ? body.data
      : [];
  } catch (error) {
    logOpsEvent({
      event: "source_unreachable",
      severity: "error",
      source: "sync-duty-schedules",
      context: { error: String(error).slice(0, 200) },
    });
    await markFailed(`Kaynağa ulaşılamadı: ${error}`);
    return Response.json(
      { success: false, error: "Kaynağa ulaşılamadı" },
      { status: 502 },
    );
  }

  if (items.length === 0) {
    // Boş yanıt: mevcut veri SİLİNMEZ; durum stale olarak işaretlenir.
    logOpsEvent({
      event: "source_stale",
      severity: "warning",
      source: "sync-duty-schedules",
      context: { reason: "kaynak bos liste dondurdu" },
    });
    await markFailed("Kaynak boş liste döndürdü; mevcut veri korunuyor.");
    return Response.json(
      { success: false, error: "Kaynak boş liste döndürdü" },
      { status: 502 },
    );
  }
  if (items.length > MAX_RECORDS_PER_SYNC) {
    await markFailed(
      `Kayıt sayısı sınırı aşıyor: ${items.length} > ${MAX_RECORDS_PER_SYNC}`,
    );
    return Response.json(
      { success: false, error: "Kayıt sayısı sınırı aşıldı" },
      { status: 413 },
    );
  }

  logOpsEvent({
    event: "import_started",
    severity: "info",
    source: "sync-duty-schedules",
    context: { record_count: items.length },
  });

  // 3) Paylaşılan çekirdek: doğrulama + batch/karantina + kalite ölçümü.
  const result = await runDutyImport(admin, items.map(toImportRow), {
    source: "sync",
    fnSource: "sync-duty-schedules",
  });

  await admin
    .from("data_sync_logs")
    .update({
      status: result.summary.failed === items.length ? "failed" : "success",
      inserted_count: result.summary.inserted,
      updated_count: result.summary.updated,
      failed_count: result.summary.failed,
      error_message: result.errors.length > 0
        ? result.errors.slice(0, 20).map((issue) =>
          `Satır ${issue.row}: ${issue.message}`
        ).join("; ")
        : null,
      finished_at: new Date().toISOString(),
    })
    .eq("id", log?.id);

  return Response.json({
    success: result.summary.failed < items.length,
    summary: result.summary,
    batch: result.batch,
    errors: result.errors.slice(0, 50),
  });
});
