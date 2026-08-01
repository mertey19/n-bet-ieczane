// Güvenli nöbet verisi içe aktarma ucu.
//
// Güvenlik modeli:
//  * Çağıran kullanıcının JWT'si Supabase Auth ile DOĞRULANIR; istemciden
//    gelen "ben adminim" parametresine güvenilmez.
//  * Rol kontrolü sunucu tarafında `user_roles` tablosundan yapılır.
//  * Service role anahtarı yalnızca bu fonksiyonun ortamında yaşar; mobil
//    uygulamaya asla konmaz.
//  * Toplu silme yapılmaz; yalnızca ekleme/güncelleme (upsert) uygulanır.
//  * Tek bozuk kayıt aktarımı durdurmaz; satır bazlı hata raporlanır.
//  * İstek boyutu sınırlıdır; dakikalık import rate limit uygulanır.
//
// İçe aktarma çekirdeği (_shared/duty_import.ts) zamanlanmış senkron
// fonksiyonuyla PAYLAŞILIR: doğrulama, batch/karantina ve kalite ölçümü
// her iki yolda da aynıdır.
//
// Deploy:
//   supabase functions deploy import-duty-pharmacies
// Çağrı (admin kullanıcı JWT'si ile):
//   POST https://<proje>.functions.supabase.co/import-duty-pharmacies
//   Authorization: Bearer <admin-user-jwt>
//   { "records": [ { ...duty_pharmacies.example.json biçimi... } ] }

import { createClient } from "npm:@supabase/supabase-js@2";

import { logOpsEvent } from "../_shared/ops_events.ts";
import { runDutyImport } from "../_shared/duty_import.ts";

const MAX_RECORDS_PER_REQUEST = 2000;
// İstek gövdesi üst sınırı (bayt). Çok büyük payload'lar işlenmeden reddedilir.
const MAX_BODY_BYTES = 2 * 1024 * 1024;
// Dakika başına izin verilen import çağrısı (admin başına değil, toplam;
// veri kaynağı sayısı arttığında env ile yükseltilebilir).
const IMPORT_CALLS_PER_MINUTE = Number(
  Deno.env.get("IMPORT_CALLS_PER_MINUTE") ?? "6",
);

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  // 1) JWT doğrulama: kullanıcı kimliği token'dan çözülür.
  const authHeader = request.headers.get("Authorization") ?? "";
  const jwt = authHeader.replace(/^Bearer\s+/i, "");
  if (!jwt) {
    return Response.json({ error: "Kimlik doğrulama gerekli" }, { status: 401 });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });
  const { data: userData, error: userError } = await admin.auth.getUser(jwt);
  if (userError || !userData?.user) {
    return Response.json({ error: "Geçersiz oturum" }, { status: 401 });
  }

  // 2) Rol kontrolü: yalnızca user_roles tablosunda admin olanlar.
  const { data: role } = await admin
    .from("user_roles")
    .select("role")
    .eq("user_id", userData.user.id)
    .eq("role", "admin")
    .maybeSingle();
  if (!role) {
    return Response.json({ error: "Yetkisiz: admin rolü gerekli" }, {
      status: 403,
    });
  }

  // 3) Import rate limit: dakikalık pencerede data_sync_logs üzerinden
  // sayılır. Non-idempotent toplu yazma işleminin kontrolsüz tekrarını
  // engeller; istemci cooldown'una güvenilmez.
  const windowStartIso = new Date(Date.now() - 60_000).toISOString();
  const { data: recentRuns } = await admin
    .from("data_sync_logs")
    .select("id")
    .eq("source", "import-duty-pharmacies")
    .gte("started_at", windowStartIso);
  if ((recentRuns?.length ?? 0) >= IMPORT_CALLS_PER_MINUTE) {
    return Response.json(
      {
        success: false,
        error:
          "Çok sık içe aktarma denemesi. Lütfen bir dakika sonra tekrar deneyin.",
      },
      { status: 429 },
    );
  }

  // 4) Gövde boyutu sınırı ve payload doğrulama.
  const rawBody = await request.text();
  if (rawBody.length > MAX_BODY_BYTES) {
    return Response.json(
      {
        success: false,
        error: `İstek gövdesi ${MAX_BODY_BYTES} baytı aşamaz`,
      },
      { status: 413 },
    );
  }
  let payload: { records?: unknown };
  try {
    payload = JSON.parse(rawBody);
  } catch {
    return Response.json(
      { success: false, error: "Geçersiz JSON gövdesi" },
      { status: 400 },
    );
  }
  const records = payload.records;
  if (!Array.isArray(records) || records.length === 0) {
    return Response.json(
      { success: false, error: "records dizisi zorunlu" },
      { status: 400 },
    );
  }
  if (records.length > MAX_RECORDS_PER_REQUEST) {
    return Response.json(
      {
        success: false,
        error: `Tek istekte en fazla ${MAX_RECORDS_PER_REQUEST} kayıt`,
      },
      { status: 413 },
    );
  }

  const { data: log } = await admin
    .from("data_sync_logs")
    .insert({ source: "import-duty-pharmacies", status: "running" })
    .select("id")
    .single();
  logOpsEvent({
    event: "import_started",
    severity: "info",
    source: "import-duty-pharmacies",
    context: { record_count: records.length },
  });

  // 5) Paylaşılan çekirdek: doğrulama + batch/karantina + kalite ölçümü.
  const result = await runDutyImport(admin, records, {
    source: "import",
    fnSource: "import-duty-pharmacies",
  });

  await admin
    .from("data_sync_logs")
    .update({
      status: result.summary.failed === records.length ? "failed" : "success",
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
    success: result.summary.failed < records.length,
    summary: result.summary,
    batch: result.batch,
    errors: result.errors,
  });
});
