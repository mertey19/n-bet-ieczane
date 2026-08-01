// Edge Function'ı GERÇEK Deno çalışma zamanında, Supabase bulut hizmetine
// bağlanmadan test etmek için @supabase/supabase-js yerine geçen mock.
//
// Import map ile devreye girer (bkz. import_map.json). Fonksiyonun kullandığı
// çağrı yüzeyini (auth.getUser, from().select/insert/update/upsert zinciri)
// bellek içi bir veri deposuyla taklit eder. HTTP katmanı, doğrulama,
// yetkilendirme ve sayaç mantığı fonksiyonun GERÇEK kodu üzerinden çalışır.

type Row = Record<string, unknown>;

const store: Record<string, Row[]> = {
  user_roles: [
    { user_id: "admin-user-id", role: "admin" },
  ],
  data_sync_logs: [],
  pharmacies: [],
  duty_schedules: [],
};

let idCounter = 0;
function nextId(prefix: string): string {
  idCounter++;
  return `${prefix}-${idCounter}`;
}

class QueryBuilder {
  private filters: Array<(row: Row) => boolean> = [];
  private pendingInsert: Row | null = null;
  private pendingUpdate: Row | null = null;
  private pendingUpsert: { row: Row; onConflict: string } | null = null;
  private sortColumn: string | null = null;
  private sortAscending = true;
  private limitCount: number | null = null;

  constructor(private table: string) {}

  select(_columns?: string) {
    return this;
  }

  insert(row: Row) {
    this.pendingInsert = { ...row };
    return this;
  }

  update(row: Row) {
    this.pendingUpdate = { ...row };
    return this;
  }

  upsert(row: Row, options: { onConflict: string }) {
    this.pendingUpsert = { row: { ...row }, onConflict: options.onConflict };
    return this;
  }

  eq(column: string, value: unknown) {
    this.filters.push((row) => row[column] === value);
    return this;
  }

  gte(column: string, value: string) {
    this.filters.push((row) => String(row[column] ?? "") >= value);
    return this;
  }

  order(column: string, options?: { ascending?: boolean }) {
    this.sortColumn = column;
    this.sortAscending = options?.ascending ?? true;
    return this;
  }

  limit(count: number) {
    this.limitCount = count;
    return this;
  }

  private matches(): Row[] {
    let rows = store[this.table].filter((row) =>
      this.filters.every((filter) => filter(row))
    );
    if (this.sortColumn !== null) {
      const column = this.sortColumn;
      const direction = this.sortAscending ? 1 : -1;
      rows = [...rows].sort((a, b) => {
        const left = String(a[column] ?? "");
        const right = String(b[column] ?? "");
        return left < right ? -direction : left > right ? direction : 0;
      });
    }
    if (this.limitCount !== null) rows = rows.slice(0, this.limitCount);
    return rows;
  }

  private execute(): { data: Row[] | Row | null; error: null } {
    if (this.pendingInsert) {
      // created_at ve updated_at AYNI andan gelmeli; iki ayri new Date()
      // milisaniye sinirinda farkli deger uretip insert'i "update" gibi
      // gosterebilir (gercek Postgres'te default now() tek deger uretir).
      const nowIso = new Date().toISOString();
      const row = {
        id: nextId(this.table),
        created_at: nowIso,
        updated_at: nowIso,
        started_at: nowIso,
        ...this.pendingInsert,
      };
      store[this.table].push(row);
      return { data: [row], error: null };
    }
    if (this.pendingUpdate) {
      const rows = this.matches();
      for (const row of rows) {
        Object.assign(row, this.pendingUpdate, {
          updated_at: new Date(Date.now() + 1).toISOString(),
        });
      }
      return { data: rows, error: null };
    }
    if (this.pendingUpsert) {
      const keys = this.pendingUpsert.onConflict.split(",");
      const incoming = this.pendingUpsert.row;
      const existing = store[this.table].find((row) =>
        keys.every((key) => row[key] === incoming[key])
      );
      if (existing) {
        Object.assign(existing, incoming, {
          updated_at: new Date(Date.now() + 1).toISOString(),
        });
        return { data: [existing], error: null };
      }
      const upsertNowIso = new Date().toISOString();
      const row = {
        id: nextId(this.table),
        created_at: upsertNowIso,
        updated_at: upsertNowIso,
        ...incoming,
      };
      store[this.table].push(row);
      return { data: [row], error: null };
    }
    return { data: this.matches(), error: null };
  }

  single() {
    const { data } = this.execute();
    const rows = Array.isArray(data) ? data : data ? [data] : [];
    return Promise.resolve({ data: rows[0] ?? null, error: null });
  }

  maybeSingle() {
    return this.single();
  }

  // await'lenebilir sorgu: sonuç listesi döner.
  then(
    resolve: (value: { data: Row[]; error: null }) => unknown,
    reject?: (reason: unknown) => unknown,
  ) {
    try {
      const { data } = this.execute();
      return Promise.resolve(
        resolve({ data: (data as Row[]) ?? [], error: null }),
      );
    } catch (e) {
      if (reject) return Promise.resolve(reject(e));
      return Promise.reject(e);
    }
  }
}

/// Test yardımcıları: rate limit penceresini sıfırlamak için log tablosunu
/// temizler. Yalnızca test sürecinde kullanılır.
export function __testResetSyncLogs() {
  store.data_sync_logs.length = 0;
}

/// Belirtilen tabloyu boşaltır (ör. drop-ratio senaryolarını izole etmek
/// için import_batches). Yalnızca test sürecinde kullanılır.
export function __testResetTable(name: string) {
  if (name in store) store[name].length = 0;
}

/// Tablonun mevcut satırlarını okur (kalite kaydı doğrulamaları için).
export function __testGetTable(name: string): Row[] {
  return store[name] ?? [];
}

export function createClient(_url: string, _key: string, _options?: unknown) {
  return {
    auth: {
      getUser(jwt: string) {
        if (jwt === "admin-jwt") {
          return Promise.resolve({
            data: { user: { id: "admin-user-id" } },
            error: null,
          });
        }
        if (jwt === "user-jwt") {
          return Promise.resolve({
            data: { user: { id: "normal-user-id" } },
            error: null,
          });
        }
        return Promise.resolve({
          data: { user: null },
          error: { message: "invalid token" },
        });
      },
    },
    from(table: string) {
      if (!(table in store)) store[table] = [];
      return new QueryBuilder(table);
    },
  };
}
