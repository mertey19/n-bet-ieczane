// Nobet verisi ice aktarma cekirdegi (paylasimli).
//
// import-duty-pharmacies (elle/CLI import) ve sync-duty-schedules (cron)
// AYNI hatti kullanir: dogrulama -> eczane eslestirme -> nobet upsert ->
// kalite olcumu -> karantina karari. Boylece zamanlanan senkron da elle
// import ile ayni guvencelere sahiptir:
//   * Kayitlar once batch'e baglanir; batch 'published' olana dek
//     get_duty_pharmacies uzerinden KULLANICILARA GORUNMEZ.
//   * Kalite esikleri asilirsa batch karantinaya alinir; mevcut yayin
//     verisi hicbir kosulda silinmez.
//   * Ayni kaydin tekrari coGALMAZ (duty upsert: pharmacy_id + duty_start).

import { logOpsEvent } from "./ops_events.ts";

export interface ImportRow {
  external_id?: string | null;
  name?: string;
  city?: string;
  district?: string;
  address?: string;
  phone?: string | null;
  latitude?: number | null;
  longitude?: number | null;
  duty_start?: string;
  duty_end?: string;
}

export interface RowIssue {
  row: number;
  message: string;
}

export const MAX_DUTY_WINDOW_HOURS = 48;

export function validateRow(row: ImportRow, index: number): RowIssue | null {
  const required: Array<keyof ImportRow> = [
    "name",
    "city",
    "district",
    "address",
    "duty_start",
    "duty_end",
  ];
  for (const field of required) {
    const value = row[field];
    if (typeof value !== "string" || value.trim().length === 0) {
      return { row: index + 1, message: `Zorunlu alan eksik: ${field}` };
    }
  }
  const start = Date.parse(row.duty_start!);
  const end = Date.parse(row.duty_end!);
  if (Number.isNaN(start) || Number.isNaN(end)) {
    return { row: index + 1, message: "Nöbet tarihleri ISO 8601 olmalı" };
  }
  if (end <= start) {
    return { row: index + 1, message: "Nöbet bitişi başlangıçtan sonra olmalı" };
  }
  if (end - start > MAX_DUTY_WINDOW_HOURS * 3600 * 1000) {
    return {
      row: index + 1,
      message: `Nöbet penceresi ${MAX_DUTY_WINDOW_HOURS} saati aşamaz`,
    };
  }
  return null;
}

export function isValidCoordinate(
  lat?: number | null,
  lng?: number | null,
): boolean {
  if (typeof lat !== "number" || typeof lng !== "number") return false;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
  if (lat === 0 && lng === 0) return false;
  return true;
}

export interface DutyImportOptions {
  /** pharmacies/duty_schedules/import_batches icin kaynak etiketi. */
  source: string;
  /** Ops olaylarinda gorunen fonksiyon adi. */
  fnSource: string;
}

export interface DutyImportResult {
  summary: {
    received: number;
    valid: number;
    inserted: number;
    updated: number;
    skipped: number;
    failed: number;
  };
  batch: {
    id: string | null;
    status: string;
    quality_score: number;
  };
  errors: RowIssue[];
}

/// Kayit listesini batch/karantina hattindan gecirir.
///
/// `admin`: service role Supabase istemcisi (yalnizca sunucu tarafinda).
// deno-lint-ignore no-explicit-any
export async function runDutyImport(
  // deno-lint-ignore no-explicit-any
  admin: any,
  records: ImportRow[],
  options: DutyImportOptions,
): Promise<DutyImportResult> {
  const { source, fnSource } = options;

  const { data: batch } = await admin
    .from("import_batches")
    .insert({
      source,
      status: "received",
      record_count: records.length,
    })
    .select("id")
    .single();
  const batchId = batch?.id as string | undefined;

  let inserted = 0;
  let updated = 0;
  let failed = 0;
  let missingPhone = 0;
  let missingCoordinate = 0;
  const issues: RowIssue[] = [];
  const nowIso = new Date().toISOString();

  for (let index = 0; index < records.length; index++) {
    const row = records[index] as ImportRow;
    const issue = validateRow(row, index);
    if (issue) {
      failed++;
      issues.push(issue);
      continue;
    }
    try {
      const externalId =
        typeof row.external_id === "string" && row.external_id.trim().length > 0
          ? row.external_id.trim()
          : null;
      const hasCoordinate = isValidCoordinate(row.latitude, row.longitude);
      if (!hasCoordinate) missingCoordinate++;
      if (!(row.phone ?? "").toString().trim()) missingPhone++;

      // Eczane eslestirme: once (source, external_id), yoksa (name, city, district).
      let pharmacyQuery = admin.from("pharmacies").select("id");
      pharmacyQuery = externalId
        ? pharmacyQuery.eq("source", source).eq("external_id", externalId)
        : pharmacyQuery
          .eq("name", row.name!.trim())
          .eq("city", row.city!.trim())
          .eq("district", row.district!.trim());
      const { data: existing, error: findError } = await pharmacyQuery
        .maybeSingle();
      if (findError) throw findError;

      const pharmacyValues: Record<string, unknown> = {
        name: row.name!.trim(),
        phone: (row.phone ?? "").toString().trim(),
        address: row.address!.trim(),
        city: row.city!.trim(),
        district: row.district!.trim(),
        source,
        is_verified: true,
        external_id: externalId,
        // Koordinatsiz guncelleme mevcut koordinati ezmesin.
        ...(hasCoordinate
          ? { latitude: row.latitude, longitude: row.longitude }
          : {}),
      };

      let pharmacyId: string;
      if (existing) {
        pharmacyId = existing.id as string;
        const { error } = await admin
          .from("pharmacies")
          .update(pharmacyValues)
          .eq("id", pharmacyId);
        if (error) throw error;
      } else {
        const { data: created, error } = await admin
          .from("pharmacies")
          .insert({
            ...pharmacyValues,
            latitude: hasCoordinate ? row.latitude : 0,
            longitude: hasCoordinate ? row.longitude : 0,
          })
          .select("id")
          .single();
        if (error) throw error;
        pharmacyId = created.id as string;
      }

      // Nobet kaydi: (pharmacy_id, duty_start) benzersiz; batch'e baglanir.
      const dutyStartIso = new Date(row.duty_start!).toISOString();
      const { error: dutyError, data: dutyRow } = await admin
        .from("duty_schedules")
        .upsert(
          {
            pharmacy_id: pharmacyId,
            duty_start: dutyStartIso,
            duty_end: new Date(row.duty_end!).toISOString(),
            source,
            source_reference: externalId,
            last_verified_at: nowIso,
            batch_id: batchId ?? null,
          },
          { onConflict: "pharmacy_id,duty_start" },
        )
        .select("created_at,updated_at")
        .single();
      if (dutyError) throw dutyError;

      if (dutyRow && dutyRow.created_at === dutyRow.updated_at) {
        inserted++;
      } else {
        updated++;
      }
    } catch (error) {
      failed++;
      issues.push({ row: index + 1, message: String(error) });
    }
  }

  // Kalite olcumu ve karantina karari. Esikler env ile yonetilir; asilirsa
  // batch KARANTINAYA alinir: kayitlar yazilmistir ama admin onaylayana dek
  // kullanicilara gorunmez. Mevcut yayinlanmis veri hicbir kosulda silinmez.
  const maxErrorRatio = Number(
    Deno.env.get("QUALITY_MAX_ERROR_RATIO") ?? "0.2",
  );
  const maxDropRatio = Number(Deno.env.get("QUALITY_MAX_DROP_RATIO") ?? "0.5");
  const autoPublish = (Deno.env.get("AUTO_PUBLISH") ?? "true") !== "false";

  const received = records.length;
  const valid = received - failed;
  const errorRatio = received === 0 ? 0 : failed / received;
  const duplicateRatio = received === 0 ? 0 : updated / received;

  // Ayni kaynagin onceki yayinlanmis batch'ine gore olagan disi dusus kontrolu.
  let dropRatio: number | null = null;
  const { data: previousPublished } = await admin
    .from("import_batches")
    .select("id,record_count")
    .eq("source", source)
    .eq("status", "published")
    .order("published_at", { ascending: false })
    .limit(1);
  const previousCount = previousPublished?.[0]?.record_count as
    | number
    | undefined;
  if (previousCount && previousCount > 0) {
    dropRatio = (previousCount - valid) / previousCount;
  }

  const quarantineReasons: string[] = [];
  if (errorRatio > maxErrorRatio) {
    quarantineReasons.push(
      `hata orani ${errorRatio.toFixed(2)} > ${maxErrorRatio}`,
    );
  }
  if (dropRatio !== null && dropRatio > maxDropRatio) {
    quarantineReasons.push(
      `kayit dususu ${dropRatio.toFixed(2)} > ${maxDropRatio}`,
    );
  }

  const qualityScore = Math.max(0, Math.round(100 * (1 - errorRatio)));
  let batchStatus: string;
  if (quarantineReasons.length > 0) {
    batchStatus = "quarantined";
  } else if (autoPublish) {
    batchStatus = "published";
  } else {
    batchStatus = "validated";
  }

  if (batchId) {
    await admin
      .from("import_batches")
      .update({
        status: batchStatus,
        finished_at: new Date().toISOString(),
        record_count: valid,
        error_count: failed,
        quality_score: qualityScore,
        published_at: batchStatus === "published"
          ? new Date().toISOString()
          : null,
        notes: quarantineReasons.length > 0
          ? quarantineReasons.join("; ")
          : null,
      })
      .eq("id", batchId);

    const { data: qualityRun } = await admin
      .from("data_quality_runs")
      .insert({
        batch_id: batchId,
        source,
        total_records: received,
        missing_phone_ratio: valid === 0 ? 0 : missingPhone / valid,
        missing_coord_ratio: valid === 0 ? 0 : missingCoordinate / valid,
        duplicate_ratio: duplicateRatio,
        invalid_window_count: failed,
        unknown_region_count: 0,
        drop_ratio: dropRatio,
        error_ratio: errorRatio,
      })
      .select("id")
      .single();
    for (const reason of quarantineReasons) {
      await admin.from("data_quality_issues").insert({
        run_id: qualityRun?.id,
        severity: "critical",
        code: "quarantine_threshold",
        message: reason,
      });
    }
  }

  const completionEvent = failed === records.length
    ? "import_failed"
    : batchStatus === "quarantined"
    ? "import_quarantined"
    : batchStatus === "published"
    ? "import_published"
    : "import_completed";
  logOpsEvent({
    event: completionEvent,
    severity: completionEvent === "import_failed"
      ? "error"
      : completionEvent === "import_quarantined"
      ? "warning"
      : "info",
    source: fnSource,
    batch_id: batchId ?? null,
    context: {
      received,
      valid,
      inserted,
      updated,
      failed,
      quality_score: qualityScore,
      batch_status: batchStatus,
    },
  });

  return {
    summary: { received, valid, inserted, updated, skipped: 0, failed },
    batch: {
      id: batchId ?? null,
      status: batchStatus,
      quality_score: qualityScore,
    },
    errors: issues,
  };
}
