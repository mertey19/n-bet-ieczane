# Release Candidate dogrulama zinciri (tek komut).
#
# Kullanim:
#   .\tool\verify_release_candidate.ps1                 # tam zincir
#   .\tool\verify_release_candidate.ps1 -SkipBuilds     # hizli kontrol (build'siz)
#   .\tool\verify_release_candidate.ps1 -DeviceId emulator-5554  # integration dahil
#
# Sonuc dosyalari:
#   build/reports/release_candidate_report.json
#   build/reports/release_candidate_report.md
#
# Nihai karar: PASS / PASS_WITH_WARNINGS / BLOCKED
# Kesin kural: asagidakilerden herhangi biri BLOCKED uretir:
#   analyzer hatasi, test hatasi, eksik/gecersiz production veri kaynagi,
#   resmi/izinli veri kaynagi onayi eksigi, production mock fallback, localhost
#   production URL, placeholder application ID*, imzasiz/debug imzali AAB*,
#   gizlilik politikasi URL'si eksik*, credential verilmisken remote test
#   basarisiz, secret sizintisi.
#   (*) Bu maddeler MAGAZA hazirligi blocker'idir; craft asamasinda script
#   bunlari BLOCKED olarak isaretler ve proje "magazaya hazir" SAYILMAZ.
[CmdletBinding()]
param(
    [switch]$SkipBuilds,
    [switch]$SkipBackend,
    [string]$DeviceId
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$reportDir = Join-Path $root "build\reports"
New-Item -ItemType Directory -Force $reportDir | Out-Null

$checks = New-Object System.Collections.Generic.List[object]
function Add-Check {
    param(
        [string]$Name,
        [ValidateSet('PASS', 'WARNING', 'BLOCKED', 'SKIPPED')] [string]$Status,
        [string]$Detail = ''
    )
    $checks.Add([pscustomobject]@{ name = $Name; status = $Status; detail = $Detail })
    $color = switch ($Status) {
        'PASS' { 'Green' } 'WARNING' { 'Yellow' } 'BLOCKED' { 'Red' } 'SKIPPED' { 'DarkGray' }
    }
    Write-Host ("[{0,-7}] {1}" -f $Status, $Name) -ForegroundColor $color
    if ($Detail) { Write-Host ("          {0}" -f $Detail) -ForegroundColor DarkGray }
}

function Invoke-Native {
    param([string]$File, [string[]]$CmdArgs, [string]$LogName)
    $log = Join-Path $reportDir "$LogName.log"
    # cmd /c: PS 5.1 native stderr yonlendirme tuzagini asar.
    $argLine = ($CmdArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    cmd /c "$File $argLine > `"$log`" 2>&1"
    return @{ code = $LASTEXITCODE; log = $log }
}

Write-Host "== Release Candidate Dogrulama ==" -ForegroundColor Cyan
$startTime = Get-Date

# --- 1) Dosya sistemi yedegi ------------------------------------------------
$backups = @(Get-ChildItem (Split-Path -Parent $root) -Directory -Filter "eczane-backup-*" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending)
if ($backups.Count -gt 0) {
    $age = (Get-Date) - $backups[0].LastWriteTime
    if ($age.TotalDays -le 7) {
        Add-Check "Dosya sistemi yedegi" PASS "$($backups[0].Name) ($([math]::Round($age.TotalHours,1)) saat once)"
    } else {
        Add-Check "Dosya sistemi yedegi" WARNING "en yeni yedek $([math]::Round($age.TotalDays,1)) gun eski: $($backups[0].Name)"
    }
} else {
    Add-Check "Dosya sistemi yedegi" WARNING "eczane-backup-* bulunamadi (git repo da yok)"
}

# --- 2) Flutter surumu ------------------------------------------------------
$flutterVersion = (& flutter --version 2>$null | Select-Object -First 1)
if ($flutterVersion) { Add-Check "Flutter surumu" PASS $flutterVersion }
else { Add-Check "Flutter surumu" BLOCKED "flutter bulunamadi" }

# --- 3) Format --------------------------------------------------------------
$r = Invoke-Native "dart" @("format", "--output=none", "--set-exit-if-changed", ".") "rc_format"
if ($r.code -eq 0) { Add-Check "dart format" PASS }
else { Add-Check "dart format" BLOCKED "bicimlenmemis dosyalar var (log: $($r.log))" }

# --- 4) Analyze -------------------------------------------------------------
# Bu Windows ortaminda `flutter analyze` bazen cikti vermeden Flutter arac
# kilidinde kalabiliyor. Ayni Dart analyzer'i dogrudan uygulama ve test
# kaynaklarinda calistirarak deterministik sonuc alinir.
$r = Invoke-Native "dart" @("analyze", "lib", "test") "rc_analyze"
if ($r.code -eq 0) { Add-Check "dart analyze (lib, test)" PASS "0 sorun" }
else { Add-Check "dart analyze (lib, test)" BLOCKED "analyzer hatasi (log: $($r.log))" }

# --- 5) Unit/widget testleri ------------------------------------------------
$r = Invoke-Native "flutter" @("test", "--reporter", "compact") "rc_test"
$testTail = (Get-Content $r.log -Tail 1)
if ($r.code -eq 0) { Add-Check "flutter test" PASS $testTail }
else { Add-Check "flutter test" BLOCKED "test hatasi: $testTail (log: $($r.log))" }

# --- 5b) Staging yapilandirma testleri (dart-define ile) --------------------
$r = Invoke-Native "flutter" @("test", "--dart-define=APP_ENV=staging",
    "test/features/settings", "test/core/config", "--reporter", "compact") "rc_test_staging"
if ($r.code -eq 0) { Add-Check "flutter test (APP_ENV=staging)" PASS (Get-Content $r.log -Tail 1) }
else { Add-Check "flutter test (APP_ENV=staging)" BLOCKED "staging testleri basarisiz (log: $($r.log))" }

# --- 6) Yerel backend testleri ----------------------------------------------
if (-not $SkipBackend) {
    $r = Invoke-Native "powershell" @("-NoProfile", "-ExecutionPolicy", "Bypass",
        "-File", (Join-Path $root "tool\verify_local_backend.ps1")) "rc_backend"
    if ($r.code -eq 0) { Add-Check "Yerel backend (52 DB + 26 Edge + CLI)" PASS }
    else { Add-Check "Yerel backend (52 DB + 26 Edge + CLI)" BLOCKED "log: $($r.log)" }
} else {
    Add-Check "Yerel backend" SKIPPED "-SkipBackend verildi"
}

# --- 7) Integration testleri ------------------------------------------------
if ($DeviceId) {
    $r = Invoke-Native "flutter" @("test", "integration_test/app_test.dart", "-d", $DeviceId) "rc_integration"
    if ($r.code -eq 0) { Add-Check "Integration testleri ($DeviceId)" PASS }
    else { Add-Check "Integration testleri ($DeviceId)" BLOCKED "log: $($r.log)" }
} else {
    Add-Check "Integration testleri" SKIPPED "-DeviceId verilmedi (emulatorde ayrica calistirin)"
}

# --- 8) Production config dogrulama -----------------------------------------
# Production korumalarinin birim testleri (config_validator_test) 5. adimda
# kosuyor; burada .env.production statik denetimi yapilir.
$prodEnvPath = Join-Path $root ".env.production"
if (Test-Path $prodEnvPath) {
    $prodEnv = @{}
    # [A-Z] aralığı Türkçe Windows kültüründe `I` harfli anahtarları
    # (IZMIR_*, OFFICIAL_*) dışlayabildiği için kültürden bağımsız ayır.
    Get-Content $prodEnvPath | Where-Object { $_ -match '^\s*[^#\s=]+=' } | ForEach-Object {
        $pair = $_ -split '=', 2; $prodEnv[$pair[0].Trim()] = $pair[1].Trim()
    }
    $problems = @()
    if ($prodEnv['APP_ENV'] -ne 'production') {
        $problems += 'APP_ENV=production olmali'
    }
    if ($prodEnv['APP_DATA_SOURCE'] -notin @('supabase', 'izmir_open_api')) {
        $problems += 'APP_DATA_SOURCE supabase veya izmir_open_api olmali'
    }
    if ($prodEnv['APP_DATA_SOURCE'] -eq 'mock' -and $prodEnv['ALLOW_DEMO_DATA'] -ne 'true') {
        $problems += 'mock kaynak ALLOW_DEMO_DATA olmadan'
    }
    if ($prodEnv['ALLOW_DEMO_DATA'] -eq 'true') { $problems += 'production demo verisi ACIK' }
    if ($prodEnv['APP_DATA_SOURCE'] -eq 'supabase') {
        if ($prodEnv['SUPABASE_URL'] -notmatch '^https://[a-z0-9-]+\.supabase\.co/?$') {
            $problems += 'SUPABASE_URL eksik veya gecersiz'
        }
        if (-not $prodEnv['SUPABASE_ANON_KEY'] -or $prodEnv['SUPABASE_ANON_KEY'].Length -lt 20) {
            $problems += 'SUPABASE_ANON_KEY eksik veya gecersiz'
        }
    }
    if ($prodEnv['APP_DATA_SOURCE'] -eq 'izmir_open_api') {
        if ($prodEnv['IZMIR_OPEN_API_URL'] -ne 'https://openapi.izmir.bel.tr/api/ibb/nobetcieczaneler') {
            $problems += 'IZMIR_OPEN_API_URL resmi endpoint ile eslesmiyor'
        }
    }
    foreach ($k in @('SUPABASE_URL', 'REMOTE_API_BASE_URL', 'IZMIR_OPEN_API_URL', 'MAP_TILE_URL')) {
        if ($prodEnv[$k] -match 'localhost|127\.0\.0\.1|10\.0\.2\.2') { $problems += "$k localhost" }
    }
    if ($problems) { Add-Check "Production config (.env.production)" BLOCKED ($problems -join '; ') }
    else { Add-Check "Production config (.env.production)" PASS }
} else {
    Add-Check "Production config (.env.production)" BLOCKED "dosya yok; production derlemesi yapilamaz"
}

# Resmi İzmir endpoint'i seçiliyse canlı yanıtın temel sözleşmesini doğrula.
if ((Test-Path $prodEnvPath) -and $prodEnv['APP_DATA_SOURCE'] -eq 'izmir_open_api') {
    try {
        $izmirResponse = Invoke-RestMethod -Uri $prodEnv['IZMIR_OPEN_API_URL'] -Method Get -TimeoutSec 20
        $izmirItems = @($izmirResponse)
        $firstItem = $izmirItems | Select-Object -First 1
        if ($izmirItems.Count -gt 0 -and $firstItem.Adi -and $firstItem.Adres -and
            $firstItem.Telefon -and $firstItem.Bolge -and $firstItem.Tarih -and
            $firstItem.LokasyonX -and $firstItem.LokasyonY) {
            Add-Check "Izmir Acik Veri canli API" PASS "$($izmirItems.Count) kayit ve beklenen sema"
        } else {
            Add-Check "Izmir Acik Veri canli API" BLOCKED "yanit bos veya beklenen alanlar eksik"
        }
    } catch {
        Add-Check "Izmir Acik Veri canli API" BLOCKED "resmi endpoint erisim testi basarisiz"
    }
}

# Herkese acik magazaya cikis icin resmi/izinli veri kaynagi onayi manuel olarak
# kayda alinmalidir. Internal/kapali testlerde false kalabilir; release karari
# buna ragmen BLOCKED olur.
if ((Test-Path $prodEnvPath) -and $prodEnv['OFFICIAL_DATA_AUTHORIZED'] -eq 'true' -and
    $prodEnv['OFFICIAL_DATA_SOURCE_NAME']) {
    Add-Check "Resmi/izinli veri kaynagi" PASS $prodEnv['OFFICIAL_DATA_SOURCE_NAME']
} else {
    Add-Check "Resmi/izinli veri kaynagi" BLOCKED "izin/onay ve canli kaynak baglantisi tamamlanmadi"
}

# --- 9) Secret taramasi -----------------------------------------------------
$secretHits = @()
$scanFiles = Get-ChildItem $root -Recurse -File -Include *.dart, *.ts, *.js, *.kts, *.kt, *.yaml, *.yml, *.json, *.md, *.ps1, *.xml, *.plist -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\(build|\.dart_tool|\.gradle|\.idea|node_modules)\\' -and $_.Name -ne 'pubspec.lock' }
foreach ($f in $scanFiles) {
    $hits = Select-String -Path $f.FullName -Pattern 'eyJ[A-Za-z0-9_-]{25,}|-----BEGIN (RSA |EC )?PRIVATE KEY-----|sbp_[a-f0-9]{20,}' -List
    if ($hits) { $secretHits += $f.FullName.Replace("$root\", '') }
}
foreach ($sensitive in @('.env', '.env.staging', '.env.production')) {
    $p = Join-Path $root $sensitive
    if (Test-Path $p) {
        # anon/publishable key istemciye gomulmek uzere tasarlanmistir; secret
        # degildir. service_role veya ozel anahtar ise istemci env dosyasinda
        # asla bulunmamalidir.
        if (Select-String -Path $p -Pattern '^(SUPABASE_SERVICE_ROLE_KEY|CRON_SECRET|DUTY_SOURCE_TOKEN)=.+' -Quiet) {
            $secretHits += "$sensitive (sunucu secret'i istemci yapilandirmasinda)"
        }
    }
}
$gitIgnore = Join-Path $root '.gitignore'
foreach ($sensitive in @('.env.production', 'android/key.properties')) {
    $ignored = $false
    if (Test-Path (Join-Path $root '.git')) {
        cmd /c "git check-ignore -q `"$sensitive`"" *> $null
        $ignored = $LASTEXITCODE -eq 0
    } elseif (Test-Path $gitIgnore) {
        $pattern = if ($sensitive -eq '.env.production') { '^\.env\.production\s*$' } else { '^/?android/key\.properties\s*$' }
        $ignored = [bool](Select-String -Path $gitIgnore -Pattern $pattern -Quiet)
    }
    if (-not $ignored) { $secretHits += "$sensitive gitignore kapsaminda degil" }
}
if ($secretHits.Count -eq 0) { Add-Check "Secret taramasi" PASS "JWT/ozel anahtar/token deseni yok" }
else { Add-Check "Secret taramasi" BLOCKED ($secretHits -join '; ') }

# --- 10) Placeholder taramasi ----------------------------------------------
$placeholderNotes = @()
$privacyDoc = Join-Path $root "docs\store\privacy_policy_draft_tr.md"
if ((Test-Path $privacyDoc) -and (Select-String -Path $privacyDoc -Pattern 'PLACEHOLDER' -Quiet)) {
    $placeholderNotes += 'gizlilik politikasinda placeholder iletisim adresi'
}
if ($placeholderNotes) { Add-Check "Placeholder taramasi" WARNING ($placeholderNotes -join '; ') }
else { Add-Check "Placeholder taramasi" PASS }

# --- 11) Application ID -----------------------------------------------------
$gradle = [IO.File]::ReadAllText((Join-Path $root "android\app\build.gradle.kts"))
$appId = if ($gradle -match 'applicationId\s*=\s*"([^"]+)"') { $Matches[1] } else { '' }
$placeholderIds = @('com.nobetcieczanem.nobetci_eczanem', 'com.example.nobetci_eczanem')
if (-not $appId) {
    Add-Check "Application ID" BLOCKED "bulunamadi"
} elseif ($placeholderIds -contains $appId -or $appId -match 'example') {
    Add-Check "Application ID" BLOCKED "placeholder: $appId - nihai kimlik belirlenmeden magazaya hazir SAYILMAZ (tool/set_application_identity.ps1)"
} else {
    Add-Check "Application ID" PASS $appId
}

# --- 12) Version name/code --------------------------------------------------
$pubspec = Get-Content (Join-Path $root "pubspec.yaml")
$versionLine = ($pubspec | Where-Object { $_ -match '^version:' }) -replace 'version:\s*', ''
if ($versionLine -match '^(\d+\.\d+\.\d+)\+(\d+)$') {
    Add-Check "Version name/code" PASS "versionName=$($Matches[1]) versionCode=$($Matches[2])"
} else {
    Add-Check "Version name/code" BLOCKED "pubspec.yaml version bicimi gecersiz: '$versionLine'"
}

# --- 13) Privacy policy URL -------------------------------------------------
# Oncelik: ortam degiskeni; yoksa .env.production icindeki PRIVACY_POLICY_URL.
$privacyUrl = [Environment]::GetEnvironmentVariable('PRIVACY_POLICY_URL', 'Process')
if (-not $privacyUrl) { $privacyUrl = [Environment]::GetEnvironmentVariable('PRIVACY_POLICY_URL', 'User') }
if (-not $privacyUrl -and (Test-Path $prodEnvPath)) {
    $line = Get-Content $prodEnvPath | Where-Object { $_ -match '^PRIVACY_POLICY_URL=' } | Select-Object -First 1
    if ($line) { $privacyUrl = ($line -split '=', 2)[1].Trim() }
}
if ($privacyUrl -and $privacyUrl -match '^https://') {
    try {
        $privacyResponse = Invoke-WebRequest -UseBasicParsing -Uri $privacyUrl -Method Get -TimeoutSec 20
        $privacyBody = [string]$privacyResponse.Content
        if ($privacyResponse.StatusCode -eq 200 -and $privacyBody -match '<title>[^<]*Gizlilik' -and
            $privacyBody -match 'mailto:[^"''>]+@[^"''>]+') {
            Add-Check "Gizlilik politikasi URL'si" PASS "yayinda ve icerik dogrulandi"
        } else {
            Add-Check "Gizlilik politikasi URL'si" BLOCKED "URL erisilebilir ancak beklenen politika icerigi dogrulanamadi"
        }
    } catch {
        Add-Check "Gizlilik politikasi URL'si" BLOCKED "URL yayin kontrolu basarisiz"
    }
} else {
    Add-Check "Gizlilik politikasi URL'si" BLOCKED "yayimlanmis URL yok (yayina hazir metin: docs/store/privacy_policy_tr.html); PRIVACY_POLICY_URL ile bildirin"
}

# --- 14-18) Build'ler ve imza ----------------------------------------------
if (-not $SkipBuilds) {
    $r = Invoke-Native "flutter" @("build", "apk", "--debug") "rc_build_debug"
    if ($r.code -eq 0) { Add-Check "Debug APK build" PASS }
    else { Add-Check "Debug APK build" BLOCKED "log: $($r.log)" }

    $releaseArgs = if (Test-Path $prodEnvPath) { @('--dart-define-from-file=.env.production') } else { @() }
    $r = Invoke-Native "flutter" (@("build", "apk", "--release") + $releaseArgs) "rc_build_release"
    if ($r.code -eq 0) { Add-Check "Release APK build" PASS }
    else { Add-Check "Release APK build" BLOCKED "log: $($r.log)" }

    $r = Invoke-Native "flutter" (@("build", "appbundle", "--release") + $releaseArgs) "rc_build_aab"
    if ($r.code -eq 0) { Add-Check "Release AAB build" PASS }
    else { Add-Check "Release AAB build" BLOCKED "log: $($r.log)" }
} else {
    Add-Check "Build'ler" SKIPPED "-SkipBuilds verildi"
}

$aabPath = Join-Path $root "build\app\outputs\bundle\release\app-release.aab"
if (Test-Path $aabPath) {
    $sizeMb = [math]::Round((Get-Item $aabPath).Length / 1MB, 1)
    if ($sizeMb -lt 150) { Add-Check "AAB boyutu" PASS "$sizeMb MB (< 150 MB Play siniri)" }
    else { Add-Check "AAB boyutu" BLOCKED "$sizeMb MB Play sinirini asiyor" }
} else {
    Add-Check "AAB boyutu" SKIPPED "AAB dosyasi yok"
}

# Imza durumu (verify_android_signing.ps1)
$signingJson = Join-Path $reportDir "signing.json"
$r = Invoke-Native "powershell" @("-NoProfile", "-ExecutionPolicy", "Bypass",
    "-File", (Join-Path $root "tool\verify_android_signing.ps1"),
    "-JsonPath", $signingJson) "rc_signing"
$aabSignState = 'BILINMIYOR'
if (Test-Path $signingJson) {
    $signing = Get-Content $signingJson -Raw | ConvertFrom-Json
    $aabSignState = $signing.aab_state
}
switch ($aabSignState) {
    'UPLOAD_SIGNED' { Add-Check "AAB imzasi" PASS "UPLOAD_SIGNED" }
    'DEBUG_SIGNED' { Add-Check "AAB imzasi" BLOCKED "DEBUG_SIGNED: magazaya yuklenemez" }
    'UNSIGNED' { Add-Check "AAB imzasi" BLOCKED "UNSIGNED: upload keystore gerekli (docs/release_signing.md)" }
    default { Add-Check "AAB imzasi" BLOCKED "durum: $aabSignState" }
}

# --- 19) Remote Supabase (credential varsa) ---------------------------------
# Ortam degiskenleri yoksa gitignore'daki .env.production degerlerini yalnizca
# bu process icin yukle; degerleri terminale veya rapora yazma.
$loadedRemoteFromFile = $false
if (-not [Environment]::GetEnvironmentVariable('SUPABASE_URL', 'Process') -and
    (Test-Path $prodEnvPath) -and $prodEnv['SUPABASE_URL']) {
    $env:SUPABASE_URL = $prodEnv['SUPABASE_URL']
    $loadedRemoteFromFile = $true
}
if (-not [Environment]::GetEnvironmentVariable('SUPABASE_ANON_KEY', 'Process') -and
    (Test-Path $prodEnvPath) -and $prodEnv['SUPABASE_ANON_KEY']) {
    $env:SUPABASE_ANON_KEY = $prodEnv['SUPABASE_ANON_KEY']
    $loadedRemoteFromFile = $true
}
$hasRemoteCreds = [bool]([Environment]::GetEnvironmentVariable('SUPABASE_URL', 'Process')) -and
    [bool]([Environment]::GetEnvironmentVariable('SUPABASE_ANON_KEY', 'Process'))
if ($hasRemoteCreds) {
    $r = Invoke-Native "powershell" @("-NoProfile", "-ExecutionPolicy", "Bypass",
        "-File", (Join-Path $root "tool\verify_remote_supabase.ps1")) "rc_remote"
    if ($r.code -eq 0) { Add-Check "Remote Supabase testleri" PASS }
    else { Add-Check "Remote Supabase testleri" BLOCKED "credential verilmisken remote test basarisiz (log: $($r.log))" }
} elseif ((Test-Path $prodEnvPath) -and $prodEnv['APP_DATA_SOURCE'] -eq 'supabase') {
    Add-Check "Remote Supabase testleri" BLOCKED "SUPABASE_URL/ANON_KEY yok - proje magazaya hazir SAYILMAZ"
} else {
    Add-Check "Remote Supabase testleri" SKIPPED "etkin nobet kaynagi Supabase degil"
}
if ($loadedRemoteFromFile) {
    Remove-Item Env:\SUPABASE_URL -ErrorAction SilentlyContinue
    Remove-Item Env:\SUPABASE_ANON_KEY -ErrorAction SilentlyContinue
}

# --- 20) Magaza belgeleri ---------------------------------------------------
$storeDocs = @('docs\store\privacy_policy_draft_tr.md', 'docs\store\data_safety_notes.md',
    'docs\store\google_play_description_tr.md', 'docs\store\release_checklist.md',
    'docs\release_signing.md')
$missingDocs = @($storeDocs | Where-Object { -not (Test-Path (Join-Path $root $_)) })
if ($missingDocs.Count -eq 0) { Add-Check "Magaza belgeleri" PASS "$($storeDocs.Count) belge mevcut" }
else { Add-Check "Magaza belgeleri" BLOCKED ("eksik: " + ($missingDocs -join ', ')) }

# --- 21) Karar ve rapor -----------------------------------------------------
$blocked = @($checks | Where-Object { $_.status -eq 'BLOCKED' })
$warned = @($checks | Where-Object { $_.status -eq 'WARNING' })
$skipped = @($checks | Where-Object { $_.status -eq 'SKIPPED' })
$decision = if ($blocked.Count -gt 0) { 'BLOCKED' }
elseif ($warned.Count -gt 0 -or $skipped.Count -gt 0) { 'PASS_WITH_WARNINGS' }
else { 'PASS' }

$duration = [math]::Round(((Get-Date) - $startTime).TotalMinutes, 1)
$jsonPath = Join-Path $reportDir "release_candidate_report.json"
$mdPath = Join-Path $reportDir "release_candidate_report.md"

@{
    generated_at = (Get-Date).ToString('o')
    duration_minutes = $duration
    decision = $decision
    application_id = $appId
    version = $versionLine.Trim()
    checks = $checks
} | ConvertTo-Json -Depth 5 | Out-File -Encoding utf8 $jsonPath

$md = @("# Release Candidate Raporu", "",
    "Tarih: $(Get-Date -Format 'yyyy-MM-dd HH:mm') | Sure: $duration dk", "",
    "## Karar: **$decision**", "",
    "| Kontrol | Durum | Ayrinti |", "|---|---|---|")
foreach ($c in $checks) {
    $md += "| $($c.name) | $($c.status) | $($c.detail -replace '\|', '/') |"
}
if ($blocked.Count -gt 0) {
    $md += @("", "## Yayini engelleyenler", "")
    foreach ($b in $blocked) { $md += "* **$($b.name)**: $($b.detail)" }
}
$md | Out-File -Encoding utf8 $mdPath

$passCount = @($checks | Where-Object { $_.status -eq 'PASS' }).Count
$decisionColor = switch ($decision) {
    'PASS' { 'Green' } 'PASS_WITH_WARNINGS' { 'Yellow' } default { 'Red' }
}
Write-Host ""
$summaryLine = "KARAR: $decision  ($passCount PASS, $($warned.Count) WARNING, " +
    "$($blocked.Count) BLOCKED, $($skipped.Count) SKIPPED, $duration dk)"
Write-Host $summaryLine -ForegroundColor $decisionColor
Write-Host "Raporlar: $jsonPath / $mdPath"

if ($decision -eq 'BLOCKED') { exit 1 } else { exit 0 }
