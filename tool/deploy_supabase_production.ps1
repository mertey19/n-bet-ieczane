# Supabase production deploy + dogrulama (idempotent, veri silmez).
# SCRIPT_VERSION: 2026-07-31-native-stderr-fix-v3
#
# Kullanim:
#   .\tool\deploy_supabase_production.ps1 `
#     -ProjectRef "<project-ref>" `
#     -RunMigrations `
#     -DeployFunctions `
#     -VerifyAfterDeploy
#
# Gerekli ortam degiskenleri (degerler ASLA yazilmaz/loglanmaz):
#   SUPABASE_ACCESS_TOKEN  : CLI kimligi (zorunlu)
#   SUPABASE_DB_PASSWORD   : db push icin (RunMigrations ile zorunlu)
#   SUPABASE_URL           : VerifyAfterDeploy icin
#   SUPABASE_ANON_KEY      : VerifyAfterDeploy icin
#
# Guvence:
#   * db reset / seed / tablo silme / truncate YAPMAZ.
#   * Ayni migration'i tekrar calistirmak veri kaybina yol acmaz
#     (supabase db push yalnizca uygulanmamis migration'lari uygular).
#   * Import fonksiyonu JWT dogrulamasi ACIK deploy edilir
#     (--no-verify-jwt KULLANILMAZ).
#   * Secret'lar hicbir cikti/rapor dosyasina yazilmaz.
#
# Exit: 0 = tum istenen adimlar basarili; 1 = en az bir adim FAILED;
#       2 = credential eksik (SKIPPED_CREDENTIAL_REQUIRED).
[CmdletBinding()]
param(
    [string]$ProjectRef,
    [switch]$RunMigrations,
    [switch]$DeployFunctions,
    [switch]$VerifyAfterDeploy,
    [string]$ReportDir
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
if (-not $ReportDir) { $ReportDir = Join-Path $root "build\reports" }
New-Item -ItemType Directory -Force $ReportDir | Out-Null

$steps = New-Object System.Collections.Generic.List[object]
function Add-Step {
    param([string]$Name, [string]$Status, [string]$Detail = '')
    $steps.Add([pscustomobject]@{ name = $Name; status = $Status; detail = $Detail })
    $color = switch ($Status) {
        'PASS' { 'Green' } 'FAILED' { 'Red' } default { 'DarkGray' }
    }
    Write-Host ("[{0}] {1}" -f $Status, $Name) -ForegroundColor $color
    if ($Detail) { Write-Host ("        {0}" -f $Detail) -ForegroundColor DarkGray }
}

function Write-Reports {
    $json = Join-Path $ReportDir "supabase_deploy_report.json"
    $txt = Join-Path $ReportDir "supabase_deploy_report.txt"
    @{ generated_at = (Get-Date).ToString('o'); project_ref_present = [bool]$ProjectRef; steps = $steps } |
        ConvertTo-Json -Depth 5 | Out-File -Encoding utf8 $json
    $lines = @("Supabase deploy raporu - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", "")
    foreach ($s in $steps) { $lines += ("[{0}] {1}  {2}" -f $s.status, $s.name, $s.detail) }
    $lines | Out-File -Encoding utf8 $txt
    Write-Host ""
    Write-Host "Raporlar: $json / $txt"
}

function Get-EnvValue([string]$name) {
    $v = [Environment]::GetEnvironmentVariable($name, 'Process')
    if (-not $v) { $v = [Environment]::GetEnvironmentVariable($name, 'User') }
    return $v
}

# --- 1-2) Supabase CLI ve surum -------------------------------------------
# Global kurulum, proje-yerel npm kurulumu ve npx desteklenir.
# Proje-yerel kurulum onerilir:
#   npm install --save-dev supabase
$script:supabaseCliAvailable = $false
$script:supabaseCliMode = $null
$script:supabaseCliExecutable = $null
$script:supabaseCliVersion = $null

$globalSupabase = Get-Command supabase -ErrorAction SilentlyContinue
$localSupabaseCandidates = @(
    (Join-Path $root "node_modules\.bin\supabase.cmd"),
    (Join-Path $root "node_modules\.bin\supabase.exe"),
    (Join-Path $root "node_modules\.bin\supabase")
)
$localSupabase = $localSupabaseCandidates |
    Where-Object { Test-Path $_ } |
    Select-Object -First 1

try {
    if ($globalSupabase) {
        $script:supabaseCliExecutable = $globalSupabase.Source
        $script:supabaseCliVersion = & $script:supabaseCliExecutable --version 2>$null
        $script:supabaseCliAvailable = $LASTEXITCODE -eq 0
        $script:supabaseCliMode = "global"
    }
    elseif ($localSupabase) {
        $script:supabaseCliExecutable = $localSupabase
        $script:supabaseCliVersion = & $script:supabaseCliExecutable --version 2>$null
        $script:supabaseCliAvailable = $LASTEXITCODE -eq 0
        $script:supabaseCliMode = "npm-local"
    }
    elseif (Get-Command npx -ErrorAction SilentlyContinue) {
        # --no-install, eksik paketin otomatik indirilmesini engeller.
        $script:supabaseCliVersion = & npx --no-install supabase --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            $script:supabaseCliAvailable = $true
            $script:supabaseCliMode = "npx"
        }
    }
}
catch {
    $script:supabaseCliAvailable = $false
}

function Invoke-SupabaseCliCapture {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    if (-not $script:supabaseCliAvailable) {
        throw "Supabase CLI kullanilabilir degil."
    }

    # Windows PowerShell 5.1, native uygulamalar stderr'e normal ilerleme
    # mesaji yazdiginda bunu ErrorRecord'a cevirebilir. Global ayar Stop iken
    # "Connecting to remote database..." gibi basarili mesajlar catch'e duser.
    # Bu nedenle native komut yalnizca bu blokta Continue ile calistirilir ve
    # basari karari SADECE gercek process exit code'una gore verilir.
    $previousErrorActionPreference = $ErrorActionPreference
    $rawOutput = @()
    $exitCode = 1

    try {
        $ErrorActionPreference = "Continue"

        switch ($script:supabaseCliMode) {
            "global" {
                $rawOutput = @(& $script:supabaseCliExecutable @Arguments 2>&1)
            }
            "npm-local" {
                $rawOutput = @(& $script:supabaseCliExecutable @Arguments 2>&1)
            }
            "npx" {
                $rawOutput = @(& npx --no-install supabase @Arguments 2>&1)
            }
            default {
                throw "Bilinmeyen Supabase CLI modu: $($script:supabaseCliMode)"
            }
        }

        $exitCode = $LASTEXITCODE
        if ($null -eq $exitCode) { $exitCode = 1 }
    }
    catch {
        $rawOutput += $_
        if ($null -eq $LASTEXITCODE) { $exitCode = 1 }
        else { $exitCode = $LASTEXITCODE }
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }

    $lines = @(
        $rawOutput | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) {
                $_.Exception.Message
            }
            else {
                [string]$_
            }
        }
    )

    return [pscustomobject]@{
        ExitCode = [int]$exitCode
        Lines    = $lines
        Text     = ($lines -join [Environment]::NewLine)
    }
}

function Get-CliFailureDetail {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Result
    )

    $meaningful = @(
        $Result.Lines |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_) -and
                $_ -notmatch '^Connecting to remote database\.\.\.$'
            }
    )

    if ($meaningful.Count -eq 0) {
        return "Supabase CLI exit $($Result.ExitCode)"
    }

    return (($meaningful | Select-Object -Last 6) -join ' | ')
}

function Write-CliProgress {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Result
    )

    foreach ($line in $Result.Lines) {
        if (-not [string]::IsNullOrWhiteSpace($line)) {
            Write-Host "    $line"
        }
    }
}

if (-not $script:supabaseCliAvailable) {
    Add-Step "Supabase CLI" FAILED "CLI bulunamadi. Proje dizininde: npm install --save-dev supabase"
    Write-Reports
    exit 1
}

$cliVersionText = (($script:supabaseCliVersion | Select-Object -First 1) -as [string])
if ($cliVersionText) { $cliVersionText = $cliVersionText.Trim() }
Add-Step "Supabase CLI" PASS "$($script:supabaseCliMode)"
Add-Step "CLI surumu" PASS "$cliVersionText"

# --- 3) Credential varligi (yalnizca mevcut/yok) ---------------------------
if (-not $ProjectRef) { $ProjectRef = Get-EnvValue 'SUPABASE_PROJECT_REF' }
$accessToken = Get-EnvValue 'SUPABASE_ACCESS_TOKEN'
$dbPassword = Get-EnvValue 'SUPABASE_DB_PASSWORD'

$credMissing = @()
if (-not $ProjectRef) { $credMissing += 'SUPABASE_PROJECT_REF (veya -ProjectRef)' }
if (-not $accessToken) { $credMissing += 'SUPABASE_ACCESS_TOKEN' }
if ($RunMigrations -and -not $dbPassword) { $credMissing += 'SUPABASE_DB_PASSWORD' }

if ($credMissing.Count -gt 0) {
    Add-Step "Credential kontrolu" SKIPPED_CREDENTIAL_REQUIRED ("eksik: " + ($credMissing -join ', '))
    foreach ($n in @('Proje linkleme', 'Migration durumu', 'Migration uygulama', 'Function deploy', 'Secret kontrolu', 'Deploy sonrasi dogrulama')) {
        Add-Step $n SKIPPED_CREDENTIAL_REQUIRED
    }
    Write-Reports; exit 2
}
Add-Step "Credential kontrolu" PASS "project ref: mevcut, access token: mevcut, db password: $(if ($dbPassword) { 'mevcut' } else { 'yok (yalnizca function deploy icin gerekmez)' })"

$env:SUPABASE_ACCESS_TOKEN = $accessToken
if ($dbPassword) { $env:SUPABASE_DB_PASSWORD = $dbPassword }
$failed = $false

# --- 4) Proje linkleme -----------------------------------------------------
try {
    $linkResult = Invoke-SupabaseCliCapture -Arguments @("link", "--project-ref", $ProjectRef)
    if ($linkResult.ExitCode -ne 0) {
        throw (Get-CliFailureDetail -Result $linkResult)
    }
    Add-Step "Proje linkleme" PASS "ref dogrulandi"
}
catch {
    Add-Step "Proje linkleme" FAILED "$($_.Exception.Message)"
    Write-Reports; exit 1
}

# --- 5) Migration diff/durum -----------------------------------------------
try {
    $migrationResult = Invoke-SupabaseCliCapture -Arguments @("migration", "list")
    if ($migrationResult.ExitCode -ne 0) {
        throw (Get-CliFailureDetail -Result $migrationResult)
    }

    $localMigrationCount = @(Get-ChildItem (Join-Path $root "supabase\migrations") -Filter *.sql -ErrorAction SilentlyContinue).Count
    Add-Step "Migration durumu" PASS "remote baglanti basarili; local migration: $localMigrationCount"
}
catch {
    Add-Step "Migration durumu" FAILED "$($_.Exception.Message)"
    $failed = $true
}

# --- 6) Migration uygulama -------------------------------------------------
if ($RunMigrations -and -not $failed) {
    try {
        # db push: yalnizca uygulanmamis migration'lar; reset/seed YOK.
        $pushResult = Invoke-SupabaseCliCapture -Arguments @("db", "push", "--include-all")
        Write-CliProgress -Result $pushResult
        if ($pushResult.ExitCode -ne 0) {
            throw (Get-CliFailureDetail -Result $pushResult)
        }
        Add-Step "Migration uygulama (db push)" PASS "idempotent; remote veritabani guncel"
    }
    catch {
        Add-Step "Migration uygulama (db push)" FAILED "$($_.Exception.Message)"
        $failed = $true
    }
} elseif (-not $RunMigrations) {
    Add-Step "Migration uygulama" SKIPPED "-RunMigrations verilmedi"
}

# --- 7) Edge Function deploy ----------------------------------------------
if ($DeployFunctions -and -not $failed) {
    $functionsRoot = Join-Path $root "supabase\functions"
    $functionDirs = @()

    if (Test-Path $functionsRoot) {
        $functionDirs = @(
            Get-ChildItem $functionsRoot -Directory |
                Where-Object {
                    $_.Name -notmatch '^_' -and
                    (Test-Path (Join-Path $_.FullName "index.ts"))
                }
        )
    }

    if ($functionDirs.Count -eq 0) {
        Add-Step "Function deploy" FAILED "Deploy edilebilir Edge Function bulunamadi (index.ts gerekli; _shared haric)."
        $failed = $true
    }
    else {
        foreach ($fnDir in $functionDirs) {
            $fn = $fnDir.Name
            try {
                # JWT dogrulamasi ACIK kalir: --no-verify-jwt KULLANILMAZ.
                $functionResult = Invoke-SupabaseCliCapture -Arguments @(
                    "functions", "deploy", $fn,
                    "--project-ref", $ProjectRef
                )
                if ($functionResult.ExitCode -ne 0) {
                    throw (Get-CliFailureDetail -Result $functionResult)
                }
                Add-Step "Function deploy: $fn" PASS "verify_jwt acik"
            }
            catch {
                Add-Step "Function deploy: $fn" FAILED "$($_.Exception.Message)"
                $failed = $true
            }
        }
    }
}
elseif (-not $DeployFunctions) {
    Add-Step "Function deploy" SKIPPED "-DeployFunctions verilmedi"
}

# --- 8) Function secret adlari (deger OKUNMAZ/YAZILMAZ) --------------------
if ($DeployFunctions -and -not $failed) {
    try {
        $secretsResult = Invoke-SupabaseCliCapture -Arguments @("secrets", "list", "--project-ref", $ProjectRef)
        if ($secretsResult.ExitCode -ne 0) {
            throw (Get-CliFailureDetail -Result $secretsResult)
        }
        $secretNames = @([regex]::Matches($secretsResult.Text, '(?m)^\s*([A-Z0-9_]+)\s*\|') | ForEach-Object { $_.Groups[1].Value })
        $optional = @('QUALITY_MAX_ERROR_RATIO', 'QUALITY_MAX_DROP_RATIO', 'AUTO_PUBLISH', 'IMPORT_CALLS_PER_MINUTE')
        $missingOptional = @($optional | Where-Object { $secretNames -notcontains $_ })
        $detail = "tanimli secret adedi: $($secretNames.Count)"
        if ($missingOptional.Count -gt 0) {
            $detail += "; varsayilanla calisacak opsiyoneller: " + ($missingOptional -join ', ')
        }
        Add-Step "Function secret kontrolu (yalnizca adlar)" PASS $detail
    }
    catch {
        Add-Step "Function secret kontrolu" FAILED "$($_.Exception.Message)"
        $failed = $true
    }
}

# --- 9-11) Deploy sonrasi dogrulama ---------------------------------------
if ($VerifyAfterDeploy -and -not $failed) {
    $supabaseUrl = Get-EnvValue 'SUPABASE_URL'
    $anonKey = Get-EnvValue 'SUPABASE_ANON_KEY'
    if (-not $supabaseUrl -or -not $anonKey) {
        Add-Step "Deploy sonrasi dogrulama" SKIPPED_CREDENTIAL_REQUIRED "SUPABASE_URL / SUPABASE_ANON_KEY gerekli"
    } else {
        $anonHeaders = @{ apikey = $anonKey; Authorization = "Bearer $anonKey"; 'Content-Type' = 'application/json' }

        # 9) RPC health check
        try {
            $body = @{ p_city = 'Ankara' } | ConvertTo-Json
            $resp = Invoke-RestMethod -Method Post -Uri "$supabaseUrl/rest/v1/rpc/get_duty_pharmacies" `
                -Headers $anonHeaders -Body $body -TimeoutSec 30
            Add-Step "RPC health check (get_duty_pharmacies)" PASS "yanit alindi; kayit: $(@($resp).Count)"
        } catch {
            Add-Step "RPC health check (get_duty_pharmacies)" FAILED "$($_.Exception.Message)"
            $failed = $true
        }

        # 10) Anon ile hassas tablo dogrudan okunamamali (RLS bos sonuc dondurur)
        foreach ($tbl in @('user_roles', 'user_favorites', 'data_sync_logs', 'import_batches')) {
            try {
                $rows = Invoke-RestMethod -Method Get -Uri "$supabaseUrl/rest/v1/$tbl`?select=*&limit=5" `
                    -Headers $anonHeaders -TimeoutSec 30
                if (@($rows).Count -eq 0) {
                    Add-Step "Anon '$tbl' okuyamiyor" PASS "RLS bos sonuc"
                } else {
                    Add-Step "Anon '$tbl' okuyamiyor" FAILED "anon istemci $(@($rows).Count) satir okudu!"
                    $failed = $true
                }
            } catch {
                # 401/403/404 de kabul: erisim tamamen kapali.
                Add-Step "Anon '$tbl' okuyamiyor" PASS "erisim reddedildi"
            }
        }

        # 11) Yetkisiz import istegi reddedilmeli
        try {
            $null = Invoke-RestMethod -Method Post -Uri "$supabaseUrl/functions/v1/import-duty-pharmacies" `
                -Headers @{ 'Content-Type' = 'application/json' } -Body '{"records":[]}' -TimeoutSec 30
            Add-Step "Yetkisiz import reddi" FAILED "kimliksiz istek 2xx dondu!"
            $failed = $true
        } catch {
            $status = $null
            if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
            if ($status -eq 401 -or $status -eq 403) {
                Add-Step "Yetkisiz import reddi" PASS "HTTP $status"
            } else {
                Add-Step "Yetkisiz import reddi" FAILED "beklenmeyen durum: $status $($_.Exception.Message)"
                $failed = $true
            }
        }
    }
} elseif (-not $VerifyAfterDeploy) {
    Add-Step "Deploy sonrasi dogrulama" SKIPPED "-VerifyAfterDeploy verilmedi"
}

# --- 12-15) Rapor ve cikis -------------------------------------------------
Write-Reports
$failedSteps = @($steps | Where-Object { $_.status -eq 'FAILED' })
if ($failedSteps.Count -gt 0) {
    $completed = @($steps | Where-Object { $_.status -eq 'PASS' } | ForEach-Object name)
    Write-Host "KISMI DEPLOY: tamamlanan adimlar: $($completed -join ', ')" -ForegroundColor Yellow
    Write-Host "BASARISIZ: $(($failedSteps | ForEach-Object name) -join ', ')" -ForegroundColor Red
    exit 1
}
Write-Host "DEPLOY ZINCIRI BASARILI" -ForegroundColor Green
exit 0
