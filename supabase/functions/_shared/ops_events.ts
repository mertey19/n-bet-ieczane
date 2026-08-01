// Saglayicidan bagimsiz operasyon olay modeli.
//
// Harici (ucretli) bir monitoring servisi BAGLANMAZ; olaylar yapisal JSON
// olarak stdout'a yazilir. Supabase, Deno Deploy veya herhangi bir log
// toplayici bu formati oldugu gibi tuketebilir.
//
// GUVENLIK: context'e ASLA su alanlar konmaz:
//   service role key, JWT, kullanici kesin konumu, kullanici telefonu,
//   keystore bilgileri, veritabani parolasi.

/** Desteklenen olay adlari; serbest metin olay adi kullanilmaz. */
export type OpsEventName =
  | "import_started"
  | "import_completed"
  | "import_failed"
  | "import_quarantined"
  | "import_published"
  | "import_rolled_back"
  | "source_unreachable"
  | "source_stale"
  | "report_rate_limited"
  | "high_user_report_volume"
  | "rpc_error"
  | "edge_function_error";

export type OpsSeverity = "info" | "warning" | "error" | "critical";

export interface OpsEvent {
  event: OpsEventName;
  severity: OpsSeverity;
  source: string;
  batch_id?: string | null;
  /** Sayisal ozet ve guvenli tanimlayicilar disinda veri KONMAZ. */
  context?: Record<string, string | number | boolean | null>;
}

/** Olayi tek satirlik yapisal JSON olarak yazar. */
export function logOpsEvent(event: OpsEvent): void {
  const entry = {
    ts: new Date().toISOString(),
    ...event,
  };
  // Tek satir JSON: log toplayicilar satir bazli ayristirir.
  console.log(JSON.stringify(entry));
}
