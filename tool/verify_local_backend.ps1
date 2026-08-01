# Yerel backend doğrulama zinciri (tek komut).
#
# Docker gerektirmez: npm ile kullanıcı alanına kurulan gömülü PostgreSQL 17
# ve Deno üzerinde çalışır. Şunları yapar:
#   1) Ön gereksinim kontrolü (node/npm)
#   2) Gömülü PostgreSQL kurulumú/başlatma (yoksa npm'den indirir)
#   3) Veritabanını SIFIRDAN kurar (drop schema + bootstrap + migrations + seed)
#   4) Test kullanıcıları migration testleri içinde oluşturulur
#   5) RLS/RPC/bütünlük/rate-limit testleri (supabase/tests/run_db_tests.js)
#   6) Edge Function HTTP senaryoları (gerçek Deno + mock supabase-js)
#   7) Import CLI validate + dry-run (örnek dosyalar)
#   8) Özet; ilk hatada non-zero exit
#
# Gerçek credential İSTEMEZ ve üretmez. Docker'lı tam Supabase doğrulaması
# için docs/backend_local_setup.md bölüm B'ye bakın.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$stack = Join-Path $env:TEMP "nobetci-localstack"
$pgPort = 55432
$failures = @()
$startedPg = $false

function Step($name, [scriptblock]$action) {
    Write-Host "==> $name"
    try {
        & $action
        if ($LASTEXITCODE -ne $null -and $LASTEXITCODE -ne 0) {
            throw "exit code $LASTEXITCODE"
        }
        Write-Host "    OK" -ForegroundColor Green
    } catch {
        Write-Host "    HATA: $_" -ForegroundColor Red
        $script:failures += $name
    }
}

# 1) Ön gereksinimler
Step "Ön gereksinim: node/npm" {
    node --version | Out-Null
    npm --version | Out-Null
}
if ($failures.Count -gt 0) { Write-Host "node/npm gerekli"; exit 1 }

# 2) Gömülü PostgreSQL + Deno + pg istemcisi
if (-not (Test-Path (Join-Path $stack "node_modules/@embedded-postgres/windows-x64"))) {
    Step "Gömülü PostgreSQL + Deno kurulumu (npm)" {
        New-Item -ItemType Directory -Force $stack | Out-Null
        Push-Location $stack
        try {
            npm init -y | Out-Null
            npm install --no-fund --no-audit "@embedded-postgres/windows-x64@17.10.0-beta.17" deno pg | Out-Null
        } finally {
            Pop-Location
        }
    }
}
$pgBin = Join-Path $stack "node_modules/@embedded-postgres/windows-x64/native/bin"
$deno = Join-Path $stack "node_modules/deno/deno.exe"
$pgData = Join-Path $stack "pgdata"

$pgDataIsValid = (Test-Path (Join-Path $pgData 'PG_VERSION')) -and
    (Test-Path (Join-Path $pgData 'base')) -and
    (Test-Path (Join-Path $pgData 'global')) -and
    (Test-Path (Join-Path $pgData 'pg_notify'))
if ((Test-Path $pgData) -and -not $pgDataIsValid) {
    # Yalnizca bu scriptin TEMP altindaki test kumesi silinebilir. Yanlis veya
    # genis bir hedefin recursive silinmesini mutlak yol esitligi engeller.
    $resolvedPgData = [IO.Path]::GetFullPath($pgData).TrimEnd('\')
    $expectedPgData = [IO.Path]::GetFullPath(
        (Join-Path $env:TEMP 'nobetci-localstack\pgdata')
    ).TrimEnd('\')
    if (-not $resolvedPgData.Equals($expectedPgData, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Guvenlik denetimi: beklenmeyen pgdata yolu silinmeyecek: $resolvedPgData"
    }
    Write-Host "    Bozuk/gecersiz gecici PostgreSQL kumesi yeniden kuruluyor." -ForegroundColor Yellow
    Remove-Item -LiteralPath $resolvedPgData -Recurse -Force
}

if (-not (Test-Path $pgData)) {
    Step "initdb (yeni küme)" {
        & (Join-Path $pgBin "initdb.exe") -D $pgData -U postgres -A trust -E UTF8 --locale=C | Out-Null
    }
}

# SQL çalıştırıcı (pg üzerinden) — başlangıç yoklaması da kullandığı için
# sunucu başlatılmadan ÖNCE tanımlanır.
$sqlRunner = Join-Path $stack "sqlrun.js"
@'
const fs = require("fs");
const { Client } = require("pg");
(async () => {
  const isInline = process.argv[2] === "-e";
  const sql = isInline ? process.argv[3] : fs.readFileSync(process.argv[2], "utf8");
  const c = new Client({ host: "127.0.0.1", port: 55432, user: "postgres", database: "postgres" });
  await c.connect();
  try { await c.query(sql); }
  catch (e) { console.error("SQL HATA: " + e.message); process.exitCode = 1; }
  finally { await c.end(); }
})();
'@ | Set-Content -Encoding utf8 $sqlRunner

$pgRunning = $false
try {
    & (Join-Path $pgBin "pg_ctl.exe") -D $pgData status | Out-Null
    if ($LASTEXITCODE -eq 0) { $pgRunning = $true }
} catch {}
if (-not $pgRunning) {
    Step "PostgreSQL başlat (port $pgPort)" {
        # NOT: pg_ctl -w, iç içe yönlendirilmiş PowerShell altında Windows'ta
        # konsol tanıtıcısı devralımı nedeniyle askıda kalabiliyor; bu yüzden
        # postgres.exe ayrık başlatılır ve hazır olana dek bağlantı yoklanır.
        Remove-Item (Join-Path $pgData "postmaster.pid") -ErrorAction SilentlyContinue
        Start-Process -FilePath (Join-Path $pgBin "postgres.exe") `
            -ArgumentList "-D", $pgData, "-p", "$pgPort", "-c", "listen_addresses=127.0.0.1" `
            -WindowStyle Hidden `
            -RedirectStandardOutput (Join-Path $stack "pg.out.log") `
            -RedirectStandardError (Join-Path $stack "pg.err.log")
        $script:startedPg = $true
        $ready = $false
        for ($i = 0; $i -lt 30; $i++) {
            Start-Sleep -Seconds 2
            Push-Location $stack
            try {
                node $sqlRunner -e "select 1" 2>$null | Out-Null
                $probe = $LASTEXITCODE
            } finally {
                Pop-Location
            }
            if ($probe -eq 0) { $ready = $true; break }
        }
        if (-not $ready) { throw "PostgreSQL $pgPort portunda hazir olmadi" }
    }
}

function RunSql($fileOrInline, $inline) {
    Push-Location $stack
    try {
        if ($inline) { node $sqlRunner -e $fileOrInline } else { node $sqlRunner $fileOrInline }
        $code = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($code -ne 0) { throw "SQL basarisiz: $fileOrInline" }
}

# 3) Sıfırdan kurulum (yerel db reset eşdeğeri)
Step "Veritabanı sıfırlama + bootstrap + migrations + seed" {
    RunSql "drop schema if exists public cascade; create schema public; drop schema if exists auth cascade;" $true
    RunSql (Join-Path $root "supabase/tests/helpers/supabase_compat_bootstrap.sql") $false
    Get-ChildItem (Join-Path $root "supabase/migrations") -Filter *.sql | Sort-Object Name | ForEach-Object {
        RunSql $_.FullName $false
    }
    RunSql (Join-Path $root "supabase/seed.sql") $false
}

# 5) Veritabanı davranış testleri
Step "RLS / RPC / bütünlük / rate limit testleri (52)" {
    Push-Location (Join-Path $root "supabase/tests")
    try {
        $env:NODE_PATH = (Join-Path $stack "node_modules")
        $env:PGPORT = "$pgPort"
        node run_db_tests.js
        $code = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($code -ne 0) { throw "db testleri basarisiz" }
}

# 6) Edge Function HTTP senaryoları
Step "Edge Function HTTP senaryoları (26)" {
    & $deno run --allow-net --allow-env --allow-read `
        --import-map (Join-Path $root "supabase/tests/edge/import_map.json") `
        (Join-Path $root "supabase/tests/edge/run_edge_tests.ts")
    if ($LASTEXITCODE -ne 0) { throw "edge testleri basarisiz" }
}

# 7) Import CLI doğrulamaları
Step "Import CLI: validate (JSON örneği)" {
    dart run (Join-Path $root 'tool/import_duty_pharmacies.dart') validate `
        --file (Join-Path $root 'docs/import_examples/duty_pharmacies.example.json') `
        --date 2026-07-30 --quiet
    if ($LASTEXITCODE -ne 0) { throw "validate basarisiz" }
}
Step "Import CLI: dry-run (CSV örneği)" {
    dart run (Join-Path $root 'tool/import_duty_pharmacies.dart') import `
        --file (Join-Path $root 'docs/import_examples/duty_pharmacies.example.csv') `
        --date 2026-07-30 --dry-run --quiet
    if ($LASTEXITCODE -ne 0) { throw "dry-run basarisiz" }
}

# Temizlik: bu script başlattıysa PostgreSQL'i durdur.
if ($startedPg) {
    Step "PostgreSQL durdur" {
        & (Join-Path $pgBin "pg_ctl.exe") -D $pgData -w stop | Out-Null
    }
}

Write-Host ""
if ($failures.Count -eq 0) {
    Write-Host "TÜM BACKEND DOĞRULAMALARI BAŞARILI" -ForegroundColor Green
    exit 0
} else {
    Write-Host ("BAŞARISIZ ADIMLAR: " + ($failures -join ", ")) -ForegroundColor Red
    exit 1
}
