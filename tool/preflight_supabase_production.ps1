# Supabase production on kontrolu (tek komut).
#
# Kullanim:
#   .\tool\preflight_supabase_production.ps1
#   .\tool\preflight_supabase_production.ps1 -JsonPath build\reports\preflight.json
#
# Cikti siniflari: PASS / WARNING / BLOCKER / SKIPPED
# Exit code: BLOCKER varsa 1, yoksa 0.
# Credential eksikligi ozel olarak "SKIPPED_CREDENTIAL_REQUIRED" ile isaretlenir.
# Secret DEGERLERI hicbir zaman gosterilmez; yalnizca mevcut/yok raporlanir.
[CmdletBinding()]
param(
    [string]$JsonPath
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$results = New-Object System.Collections.Generic.List[object]

function Add-Check {
    param(
        [string]$Name,
        [ValidateSet('PASS', 'WARNING', 'BLOCKER', 'SKIPPED')] [string]$Status,
        [string]$Detail = ''
    )
    $results.Add([pscustomobject]@{ name = $Name; status = $Status; detail = $Detail })
    $color = switch ($Status) {
        'PASS' { 'Green' } 'WARNING' { 'Yellow' } 'BLOCKER' { 'Red' } 'SKIPPED' { 'DarkGray' }
    }
    Write-Host ("[{0,-8}] {1}" -f $Status, $Name) -ForegroundColor $color
    if ($Detail) { Write-Host ("           {0}" -f $Detail) -ForegroundColor DarkGray }
}

function Get-EnvValue([string]$name) {
    $v = [Environment]::GetEnvironmentVariable($name, 'Process')
    if (-not $v) { $v = [Environment]::GetEnvironmentVariable($name, 'User') }
    return $v
}

Write-Host "== Supabase Production Preflight ==" -ForegroundColor Cyan

# --- 1) Supabase CLI -------------------------------------------------------
# Global kurulum ve proje-yerel npm kurulumu desteklenir. npx mevcut olsa bile
# paket kurulu degilse preflight sirasinda otomatik indirme yapilmaz.
$supabaseCliAvailable = $false
$supabaseCliMode = $null
$supabaseCliVersion = $null
$supabaseCliExecutable = $null

$globalSupabase = Get-Command supabase -ErrorAction SilentlyContinue
$localSupabaseCandidates = @(
    (Join-Path $root "node_modules\.bin\supabase.cmd"),
    (Join-Path $root "node_modules\.bin\supabase")
)
$localSupabase = $localSupabaseCandidates |
    Where-Object { Test-Path $_ } |
    Select-Object -First 1

try {
    if ($globalSupabase) {
        $supabaseCliExecutable = $globalSupabase.Source
        $supabaseCliVersion = & $supabaseCliExecutable --version 2>$null
        $supabaseCliAvailable = $LASTEXITCODE -eq 0
        $supabaseCliMode = "global"
    }
    elseif ($localSupabase) {
        $supabaseCliExecutable = $localSupabase
        $supabaseCliVersion = & $supabaseCliExecutable --version 2>$null
        $supabaseCliAvailable = $LASTEXITCODE -eq 0
        $supabaseCliMode = "npm-local"
    }
    elseif (Get-Command npx -ErrorAction SilentlyContinue) {
        # --no-install, eksik paketin agdan otomatik indirilmesini engeller.
        $supabaseCliVersion = & npx --no-install supabase --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            $supabaseCliAvailable = $true
            $supabaseCliMode = "npx"
        }
    }
}
catch {
    $supabaseCliAvailable = $false
}

if ($supabaseCliAvailable) {
    $supabaseCliVersionText = (($supabaseCliVersion | Select-Object -First 1) -as [string]).Trim()
    Add-Check "Supabase CLI erisilebilir" PASS "$supabaseCliMode, surum $supabaseCliVersionText"
}
else {
    Add-Check "Supabase CLI erisilebilir" WARNING "CLI kurulu degil; proje dizininde 'npm install --save-dev supabase' calistirin"
}

function Invoke-SupabaseCli {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    if (-not $supabaseCliAvailable) {
        throw "Supabase CLI kullanilabilir degil."
    }

    switch ($supabaseCliMode) {
        "global" {
            & $supabaseCliExecutable @Arguments
        }
        "npm-local" {
            & $supabaseCliExecutable @Arguments
        }
        "npx" {
            & npx --no-install supabase @Arguments
        }
        default {
            throw "Bilinmeyen Supabase CLI modu: $supabaseCliMode"
        }
    }
}
# --- 2-3) Credential varligi (deger GOSTERILMEZ) ---------------------------
$projectRef = Get-EnvValue 'SUPABASE_PROJECT_REF'
$accessToken = Get-EnvValue 'SUPABASE_ACCESS_TOKEN'
$dbPassword = Get-EnvValue 'SUPABASE_DB_PASSWORD'

if ($projectRef) { Add-Check "SUPABASE_PROJECT_REF" PASS "mevcut" }
else { Add-Check "SUPABASE_PROJECT_REF" SKIPPED "SKIPPED_CREDENTIAL_REQUIRED: ortam degiskeni yok" }
if ($accessToken) { Add-Check "SUPABASE_ACCESS_TOKEN" PASS "mevcut" }
else { Add-Check "SUPABASE_ACCESS_TOKEN" SKIPPED "SKIPPED_CREDENTIAL_REQUIRED: ortam degiskeni yok" }
if ($dbPassword) { Add-Check "SUPABASE_DB_PASSWORD" PASS "mevcut" }
else { Add-Check "SUPABASE_DB_PASSWORD" SKIPPED "SKIPPED_CREDENTIAL_REQUIRED: ortam degiskeni yok" }

# --- 4) Veritabani/proje baglantisi ---------------------------------------
if ($supabaseCliAvailable -and $accessToken) {
    try {
        $env:SUPABASE_ACCESS_TOKEN = $accessToken
        Invoke-SupabaseCli -Arguments @("projects", "list") *> $null
        if ($LASTEXITCODE -eq 0) {
            Add-Check "Supabase API baglantisi (access token)" PASS
        }
        else {
            Add-Check "Supabase API baglantisi (access token)" BLOCKER "supabase projects list basarisiz (exit $LASTEXITCODE)"
        }
    }
    catch {
        Add-Check "Supabase API baglantisi (access token)" BLOCKER "$($_.Exception.Message)"
    }
}
else {
    Add-Check "Supabase API baglantisi" SKIPPED "SKIPPED_CREDENTIAL_REQUIRED: CLI ve access token gerekli"
}

# --- 5-6) Migration dosya sirasi ve timestamp benzersizligi ----------------
$migrationDir = Join-Path $root "supabase\migrations"
$migrations = @(Get-ChildItem $migrationDir -Filter *.sql | Sort-Object Name)
if ($migrations.Count -eq 0) {
    Add-Check "Migration dosyalari" BLOCKER "supabase/migrations bos"
} else {
    $badNames = @($migrations | Where-Object { $_.Name -notmatch '^\d{14}_[a-z0-9_]+\.sql$' })
    $stamps = @($migrations | ForEach-Object { $_.Name.Substring(0, 14) })
    $dupes = @($stamps | Group-Object | Where-Object { $_.Count -gt 1 })
    if ($badNames.Count -gt 0) {
        Add-Check "Migration adlandirmasi" BLOCKER ("bicim disi: " + (($badNames | ForEach-Object Name) -join ', '))
    } elseif ($dupes.Count -gt 0) {
        Add-Check "Migration timestamp benzersizligi" BLOCKER ("ayni timestamp: " + (($dupes | ForEach-Object Name) -join ', '))
    } else {
        $sortedByStamp = @($stamps | Sort-Object)
        $ordered = $true
        for ($i = 0; $i -lt $stamps.Count; $i++) {
            if ($stamps[$i] -ne $sortedByStamp[$i]) { $ordered = $false }
        }
        if ($ordered) {
            Add-Check "Migration sirasi ve benzersizligi" PASS "$($migrations.Count) dosya, sirali, benzersiz"
        } else {
            Add-Check "Migration sirasi" BLOCKER "dosya adi sirasi timestamp sirasiyla uyusmuyor"
        }
    }
}

# --- 7) Edge Function giris dosyalari --------------------------------------
$functionsRoot = Join-Path $root "supabase\functions"
if (-not (Test-Path $functionsRoot)) {
    Add-Check "Edge Function giris dosyalari" BLOCKER "supabase/functions dizini yok"
}
else {
    # _shared, _tests vb. yardimci klasorler deploy edilebilir Edge Function
    # degildir; bu nedenle index.ts zorunlulugu yalnizca gercek fonksiyonlara
    # uygulanir.
    $functionDirs = @(Get-ChildItem $functionsRoot -Directory |
        Where-Object { $_.Name -notmatch '^_' })
    $missingEntries = @($functionDirs |
        Where-Object { -not (Test-Path (Join-Path $_.FullName "index.ts")) })

    if ($functionDirs.Count -eq 0) {
        Add-Check "Edge Function giris dosyalari" BLOCKER "deploy edilebilir Edge Function klasoru bulunamadi"
    }
    elseif ($missingEntries.Count -eq 0) {
        Add-Check "Edge Function giris dosyalari" PASS (($functionDirs | ForEach-Object Name) -join ', ')
    }
    else {
        Add-Check "Edge Function giris dosyalari" BLOCKER ("index.ts eksik: " + (($missingEntries | ForEach-Object Name) -join ', '))
    }
}

# --- 8) Import fonksiyonu JWT + admin dogrulamasi --------------------------
$importFn = Join-Path $root "supabase\functions\import-duty-pharmacies\index.ts"
if (Test-Path $importFn) {
    $fnContent = [IO.File]::ReadAllText($importFn)
    $hasAuth = $fnContent -match 'Authorization' -and $fnContent -match 'getUser'
    $hasRole = $fnContent -match 'user_roles' -and $fnContent -match '"admin"'
    if ($hasAuth -and $hasRole) {
        Add-Check "Import fonksiyonu JWT + admin rol dogrulamasi" PASS
    } else {
        Add-Check "Import fonksiyonu JWT + admin rol dogrulamasi" BLOCKER "Authorization/getUser/user_roles denetimi bulunamadi"
    }
} else {
    Add-Check "Import fonksiyonu" BLOCKER "index.ts yok"
}

# --- 9) Service role yalnizca backend'de -----------------------------------
# Yorum satirlari ("service_role asla mobile konmaz" gibi uyarilar) haric
# tutulur; yalnizca kod satirindaki gercek referanslar blocker sayilir.
$libLeaks = @()
foreach ($dart in Get-ChildItem (Join-Path $root "lib") -Recurse -Filter *.dart) {
    $hits = Select-String -Path $dart.FullName -Pattern 'SERVICE_ROLE|service_role' |
        Where-Object { $_.Line.TrimStart() -notmatch '^(//|/\*|\*)' }
    if ($hits) { $libLeaks += $dart.Name }
}
if ($libLeaks.Count -eq 0) {
    Add-Check "Service role yalnizca backend'de" PASS "lib/ kodunda service_role referansi yok"
} else {
    Add-Check "Service role yalnizca backend'de" BLOCKER ("service_role referansi: " + ($libLeaks -join ', '))
}

# --- 10) RLS zorunlu tablolarda etkin --------------------------------------
$requiredRls = @('pharmacies', 'duty_schedules', 'user_favorites', 'pharmacy_reports',
    'data_sync_logs', 'user_roles', 'import_batches', 'data_quality_runs', 'data_quality_issues')
$allSql = ($migrations | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n"
$missingRls = @($requiredRls | Where-Object {
    $allSql -notmatch ('public\.' + $_ + '\s+enable row level security')
})
if ($missingRls.Count -eq 0) {
    Add-Check "RLS zorunlu tablolarda etkin" PASS ($requiredRls -join ', ')
} else {
    Add-Check "RLS zorunlu tablolarda etkin" BLOCKER ("RLS eksik: " + ($missingRls -join ', '))
}

# --- 11) security definer fonksiyonlarda sabit search_path -----------------
# SQL yorum satirlari (--) sayima katilmaz.
$codeSql = (($allSql -split "`n") | Where-Object { $_.TrimStart() -notmatch '^--' }) -join "`n"
$definerCount = ([regex]::Matches($codeSql, '(?i)security\s+definer')).Count
$searchPathCount = ([regex]::Matches($codeSql, '(?i)set\s+search_path')).Count
if ($definerCount -le $searchPathCount) {
    Add-Check "security definer -> sabit search_path" PASS "definer=$definerCount, search_path=$searchPathCount"
} else {
    Add-Check "security definer -> sabit search_path" BLOCKER "definer=$definerCount ancak search_path=$searchPathCount (eksik sabitleme)"
}

# --- 12-13) Production ortam dosyasi kontrolleri ---------------------------
$prodEnvPath = Join-Path $root ".env.production"
if (Test-Path $prodEnvPath) {
    $prodEnv = @{}
    # Türkçe Windows kültüründe [A-Z], `I` içeren env anahtarlarını dışlayabilir.
    Get-Content $prodEnvPath | Where-Object { $_ -match '^\s*[^#\s=]+=' } | ForEach-Object {
        $pair = $_ -split '=', 2
        $prodEnv[$pair[0].Trim()] = $pair[1].Trim()
    }
    $localhostHit = @('SUPABASE_URL', 'REMOTE_API_BASE_URL', 'MAP_TILE_URL') | Where-Object {
        $prodEnv[$_] -match 'localhost|127\.0\.0\.1|10\.0\.2\.2'
    }
    if ($localhostHit) {
        Add-Check "Production URL localhost icermiyor" BLOCKER ("localhost adresi: " + ($localhostHit -join ', '))
    } else {
        Add-Check "Production URL localhost icermiyor" PASS
    }
    if ($prodEnv['APP_DATA_SOURCE'] -eq 'mock') {
        if ($prodEnv['ALLOW_DEMO_DATA'] -eq 'true') {
            Add-Check "Production mock fallback" WARNING "ALLOW_DEMO_DATA=true: demo veri BILEREK acik; magaza yayini icin kapatilmali"
        } else {
            Add-Check "Production mock fallback" BLOCKER "APP_DATA_SOURCE=mock; production sessiz demo veriye dusemez"
        }
    } else {
        Add-Check "Production mock fallback kapali" PASS "APP_DATA_SOURCE=$($prodEnv['APP_DATA_SOURCE'])"
    }
} else {
    Add-Check "Production ortam dosyasi (.env.production)" SKIPPED "dosya yok; uygulama tarafi korumalar config_validator.dart ile derleme zamani zorlanir"
}

# --- 14) Demo seed production deploy zincirine bagli mi? -------------------
# Yorum satirlari ("seed YAPMAZ" garantisi gibi) haric; yalnizca komut
# satirlarinda seed.sql/db reset gecmesi blocker sayilir.
$deployScript = Join-Path $root "tool\deploy_supabase_production.ps1"
if (Test-Path $deployScript) {
    $dangerLines = Select-String -Path $deployScript -Pattern 'seed\.sql|db\s+reset' |
        Where-Object { $_.Line.TrimStart() -notmatch '^#' }
    if ($dangerLines) {
        Add-Check "Deploy zinciri seed/reset icermiyor" BLOCKER ("satir: " + (($dangerLines | ForEach-Object LineNumber) -join ', '))
    } else {
        Add-Check "Deploy zinciri seed/reset icermiyor" PASS
    }
} else {
    Add-Check "Deploy zinciri seed kontrolu" SKIPPED "deploy scripti henuz yok"
}

# --- 15) Android signing hazirligi -----------------------------------------
$keyProps = Test-Path (Join-Path $root "android\key.properties")
$envKeystore = [bool](Get-EnvValue 'KEYSTORE_PATH')
if ($keyProps -or $envKeystore) {
    Add-Check "Android release imza yapilandirmasi" PASS ($(if ($keyProps) { "android/key.properties" } else { "KEYSTORE_* ortam degiskenleri" }))
} else {
    Add-Check "Android release imza yapilandirmasi" WARNING "keystore tanimli degil; release IMZASIZ olur (docs/release_signing.md)"
}

# --- 16) Application ID placeholder mi? ------------------------------------
$gradlePath = Join-Path $root "android\app\build.gradle.kts"
$gradleContent = [IO.File]::ReadAllText($gradlePath)
$appId = ''
if ($gradleContent -match 'applicationId\s*=\s*"([^"]+)"') { $appId = $Matches[1] }
$placeholderIds = @('com.nobetcieczanem.nobetci_eczanem', 'com.example.nobetci_eczanem')
if ($placeholderIds -contains $appId -or $appId -match 'example') {
    Add-Check "Application ID" WARNING "placeholder: $appId (nihai kimlik icin tool/set_application_identity.ps1)"
} elseif ($appId) {
    Add-Check "Application ID" PASS $appId
} else {
    Add-Check "Application ID" BLOCKER "build.gradle.kts icinde applicationId bulunamadi"
}

# --- 17) Gizlilik politikasi URL'si ----------------------------------------
$privacyUrl = Get-EnvValue 'PRIVACY_POLICY_URL'
if (-not $privacyUrl -and (Test-Path $prodEnvPath)) {
    $line = Get-Content $prodEnvPath | Where-Object { $_ -match '^PRIVACY_POLICY_URL=' } | Select-Object -First 1
    if ($line) { $privacyUrl = ($line -split '=', 2)[1].Trim() }
}
$privacyDoc = Join-Path $root "docs\store\privacy_policy_draft_tr.md"
if ($privacyUrl -and $privacyUrl -match '^https://') {
    Add-Check "Gizlilik politikasi URL'si" PASS "tanimli"
} elseif (Test-Path $privacyDoc) {
    Add-Check "Gizlilik politikasi URL'si" WARNING "metin hazir (docs/store/privacy_policy_tr.html) ancak yayimlanmis URL tanimsiz; siteye yukleyip PRIVACY_POLICY_URL girin"
} else {
    Add-Check "Gizlilik politikasi URL'si" BLOCKER "ne PRIVACY_POLICY_URL ne de politika metni mevcut"
}

# --- Ozet ------------------------------------------------------------------
$blockers = @($results | Where-Object { $_.status -eq 'BLOCKER' })
$warnings = @($results | Where-Object { $_.status -eq 'WARNING' })
$skipped = @($results | Where-Object { $_.status -eq 'SKIPPED' })

Write-Host ""
Write-Host ("Ozet: {0} PASS, {1} WARNING, {2} BLOCKER, {3} SKIPPED" -f `
    @($results | Where-Object { $_.status -eq 'PASS' }).Count,
    $warnings.Count, $blockers.Count, $skipped.Count) -ForegroundColor Cyan
if ($skipped | Where-Object { $_.detail -match 'SKIPPED_CREDENTIAL_REQUIRED' }) {
    Write-Host "Not: Credential gerektiren kontroller SKIPPED_CREDENTIAL_REQUIRED olarak atlandi." -ForegroundColor DarkGray
}

if ($JsonPath) {
    $dir = Split-Path -Parent $JsonPath
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    @{ generated_at = (Get-Date).ToString('o'); checks = $results } |
        ConvertTo-Json -Depth 5 | Out-File -Encoding utf8 $JsonPath
    Write-Host "JSON rapor: $JsonPath"
}

if ($blockers.Count -gt 0) { exit 1 } else { exit 0 }
