# Android imza durumu dogrulama araci.
#
# Kullanim:
#   .\tool\verify_android_signing.ps1
#   .\tool\verify_android_signing.ps1 -JsonPath build\reports\signing.json
#
# Siniflandirma (APK ve AAB icin ayri ayri):
#   UNSIGNED            : imza yok (magazaya yuklenemez)
#   DEBUG_SIGNED        : Android debug sertifikasi (magazaya yuklenemez)
#   UPLOAD_SIGNED       : debug olmayan gecerli sertifika
#   UNKNOWN_CERTIFICATE : imza var ancak sertifika cozumlenemedi
#
# Sifreler ASLA terminale yazilmaz ve rapora konmaz; keytool erisimi
# -storepass:env ile yapilir (arguman listesinde bile acik gecmez).
[CmdletBinding()]
param(
    [string]$JsonPath
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$findings = New-Object System.Collections.Generic.List[object]

function Add-Finding {
    param([string]$Name, [string]$Value, [string]$Detail = '')
    $findings.Add([pscustomobject]@{ name = $Name; value = $Value; detail = $Detail })
    Write-Host ("{0,-42} : {1}" -f $Name, $Value)
    if ($Detail) { Write-Host ("{0,-42}   {1}" -f '', $Detail) -ForegroundColor DarkGray }
}

# --- Arac kesfi ------------------------------------------------------------
$buildTools = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Directory -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending | Select-Object -First 1
$apksigner = if ($buildTools) { Join-Path $buildTools.FullName 'apksigner.bat' } else { $null }

$keytool = $null
foreach ($candidate in @(
        (Join-Path $env:JAVA_HOME 'bin\keytool.exe' -ErrorAction SilentlyContinue),
        'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe',
        'keytool.exe')) {
    if ($candidate -and (Get-Command $candidate -ErrorAction SilentlyContinue)) { $keytool = $candidate; break }
}
$jarsigner = $null
if ($keytool -and $keytool -ne 'keytool.exe') {
    $cand = Join-Path (Split-Path -Parent $keytool) 'jarsigner.exe'
    if (Test-Path $cand) { $jarsigner = $cand }
} elseif (Get-Command jarsigner.exe -ErrorAction SilentlyContinue) {
    $jarsigner = 'jarsigner.exe'
}

Add-Finding "apksigner" $(if ($apksigner -and (Test-Path $apksigner)) { "mevcut ($($buildTools.Name))" } else { "YOK" })
Add-Finding "keytool" $(if ($keytool) { "mevcut" } else { "YOK" })
Add-Finding "jarsigner" $(if ($jarsigner) { "mevcut" } else { "YOK (AAB icerik dogrulamasi sinirli)" })

# --- 1) key.properties / ortam degiskenleri --------------------------------
$keyPropsPath = Join-Path $root "android\key.properties"
$hasKeyProps = Test-Path $keyPropsPath
Add-Finding "android/key.properties" $(if ($hasKeyProps) { "MEVCUT" } else { "YOK" })

$envVars = @('KEYSTORE_PATH', 'KEYSTORE_PASSWORD', 'KEY_ALIAS', 'KEY_PASSWORD')
$envPresent = @($envVars | Where-Object { [Environment]::GetEnvironmentVariable($_, 'Process') -or [Environment]::GetEnvironmentVariable($_, 'User') })
Add-Finding "KEYSTORE_* ortam degiskenleri" $(if ($envPresent.Count -eq 4) { "TAMAM (4/4)" } elseif ($envPresent.Count -gt 0) { "EKSIK ($($envPresent.Count)/4: yalnizca adlar: $($envPresent -join ', '))" } else { "YOK" })

# --- 2) Keystore dosyasi ve alias ------------------------------------------
$storeFile = $null; $storePass = $null; $keyAlias = $null
if ($envPresent.Count -eq 4) {
    $storeFile = [Environment]::GetEnvironmentVariable('KEYSTORE_PATH', 'Process')
    if (-not $storeFile) { $storeFile = [Environment]::GetEnvironmentVariable('KEYSTORE_PATH', 'User') }
    $keyAlias = [Environment]::GetEnvironmentVariable('KEY_ALIAS', 'Process')
    if (-not $keyAlias) { $keyAlias = [Environment]::GetEnvironmentVariable('KEY_ALIAS', 'User') }
} elseif ($hasKeyProps) {
    $props = @{}
    Get-Content $keyPropsPath | Where-Object { $_ -match '=' } | ForEach-Object {
        $pair = $_ -split '=', 2; $props[$pair[0].Trim()] = $pair[1].Trim()
    }
    $storeFile = $props['storeFile']
    $keyAlias = $props['keyAlias']
    if ($props['storePassword']) {
        # Sifre yalnizca process ortamina alinir; asla yazilmaz.
        $env:RC_VERIFY_STOREPASS = $props['storePassword']
        $storePass = 'env'
    }
    if ($storeFile -and -not [IO.Path]::IsPathRooted($storeFile)) {
        $storeFile = Join-Path (Join-Path $root "android\app") $storeFile
    }
}

if ($storeFile) {
    $storeExists = Test-Path $storeFile
    Add-Finding "Keystore dosyasi" $(if ($storeExists) { "MEVCUT" } else { "TANIMLI AMA DOSYA YOK" }) $storeFile
    if ($storeExists -and $keytool -and ($storePass -or ($envPresent -contains 'KEYSTORE_PASSWORD'))) {
        if (-not $storePass) {
            $pw = [Environment]::GetEnvironmentVariable('KEYSTORE_PASSWORD', 'Process')
            if (-not $pw) { $pw = [Environment]::GetEnvironmentVariable('KEYSTORE_PASSWORD', 'User') }
            $env:RC_VERIFY_STOREPASS = $pw
        }
        try {
            $listOut = cmd /c "`"$keytool`" -list -keystore `"$storeFile`" -storepass:env RC_VERIFY_STOREPASS 2>&1" | Out-String
            if ($LASTEXITCODE -eq 0) {
                Add-Finding "Keystore erisimi (sifre yazilmadan)" "BASARILI"
                if ($keyAlias -and $listOut -match [regex]::Escape($keyAlias)) {
                    Add-Finding "Alias keystore icinde" "MEVCUT" $keyAlias
                } elseif ($keyAlias) {
                    Add-Finding "Alias keystore icinde" "BULUNAMADI" $keyAlias
                }
            } else {
                Add-Finding "Keystore erisimi" "BASARISIZ" "sifre yanlis olabilir (deger gosterilmez)"
            }
        } finally {
            Remove-Item Env:\RC_VERIFY_STOREPASS -ErrorAction SilentlyContinue
        }
    }
} else {
    Add-Finding "Keystore dosyasi" "TANIMSIZ" "release build IMZASIZ uretilir (docs/release_signing.md)"
}

# --- 3) Artefakt imza analizi ----------------------------------------------
function Get-ApkSigningState([string]$path) {
    if (-not (Test-Path $path)) { return @{ state = 'YOK'; detail = 'dosya yok' } }
    if (-not ($apksigner -and (Test-Path $apksigner))) { return @{ state = 'BILINMIYOR'; detail = 'apksigner yok' } }
    # cmd /c: PS 5.1'de native stderr yonlendirmesi NativeCommandError uretir.
    $out = cmd /c "`"$apksigner`" verify --print-certs `"$path`" 2>&1" | Out-String
    if ($LASTEXITCODE -ne 0) {
        if ($out -match 'DOES NOT VERIFY|Missing META-INF') { return @{ state = 'UNSIGNED'; detail = 'imza yok' } }
        return @{ state = 'UNKNOWN_CERTIFICATE'; detail = ($out.Trim() -split "`n")[0] }
    }
    $dn = ''
    if ($out -match '(?m)^Signer #1 certificate DN:\s*(.+)$') { $dn = $Matches[1].Trim() }
    $sha256 = ''
    if ($out -match '(?m)^Signer #1 certificate SHA-256 digest:\s*([0-9a-f]+)') { $sha256 = $Matches[1] }
    $sha1 = ''
    if ($out -match '(?m)^Signer #1 certificate SHA-1 digest:\s*([0-9a-f]+)') { $sha1 = $Matches[1] }
    $isDebug = $dn -match 'Android Debug|CN=Android Debug'
    return @{
        state = $(if ($isDebug) { 'DEBUG_SIGNED' } elseif ($dn) { 'UPLOAD_SIGNED' } else { 'UNKNOWN_CERTIFICATE' })
        detail = "DN: $dn"
        sha1 = $sha1
        sha256 = $sha256
    }
}

function Get-AabSigningState([string]$path) {
    if (-not (Test-Path $path)) { return @{ state = 'YOK'; detail = 'dosya yok' } }
    # AAB, jar imzasi tasir; META-INF/*.RSA|DSA|EC varligi + jarsigner ile kontrol.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($path)
    try {
        $sigEntries = @($zip.Entries | Where-Object { $_.FullName -match '^META-INF/.+\.(RSA|DSA|EC)$' })
    } finally { $zip.Dispose() }
    if ($sigEntries.Count -eq 0) { return @{ state = 'UNSIGNED'; detail = 'META-INF imza girdisi yok' } }
    if (-not $jarsigner) { return @{ state = 'UNKNOWN_CERTIFICATE'; detail = 'imza girdisi var; jarsigner yok, sertifika cozumlenemedi' } }
    $out = cmd /c "`"$jarsigner`" -verify -verbose -certs `"$path`" 2>&1" | Out-String
    $isDebug = $out -match 'CN=Android Debug'
    $verified = $out -match 'jar verified'
    if (-not $verified) { return @{ state = 'UNKNOWN_CERTIFICATE'; detail = 'jarsigner dogrulayamadi' } }
    return @{
        state = $(if ($isDebug) { 'DEBUG_SIGNED' } else { 'UPLOAD_SIGNED' })
        detail = $(if ($isDebug) { 'CN=Android Debug' } else { 'debug olmayan sertifika' })
    }
}

$apkPath = Join-Path $root "build\app\outputs\flutter-apk\app-release.apk"
$aabPath = Join-Path $root "build\app\outputs\bundle\release\app-release.aab"

$apkState = Get-ApkSigningState $apkPath
Add-Finding "Release APK imza durumu" $apkState.state $apkState.detail
if ($apkState.sha1) { Add-Finding "Release APK SHA-1" $apkState.sha1 }
if ($apkState.sha256) { Add-Finding "Release APK SHA-256" $apkState.sha256 }

$aabState = Get-AabSigningState $aabPath
Add-Finding "Release AAB imza durumu" $aabState.state $aabState.detail

# Sertifika gecerlilik tarihi (yalnizca imzali APK icin, keytool ile).
if ($keytool -and $apkState.state -in @('UPLOAD_SIGNED', 'DEBUG_SIGNED') -and (Test-Path $apkPath)) {
    $printOut = cmd /c "`"$keytool`" -printcert -jarfile `"$apkPath`" 2>&1" | Out-String
    if ($printOut -match '(?m)Valid from:\s*(.+)$') {
        Add-Finding "Sertifika gecerlilik" ($Matches[1].Trim())
    }
}

# --- 4) Degerlendirme ------------------------------------------------------
Write-Host ""
$storeReady = $aabState.state -eq 'UPLOAD_SIGNED'
if ($aabState.state -eq 'DEBUG_SIGNED') {
    Write-Host "SONUC: AAB debug imzali; UPLOAD_SIGNED SAYILMAZ ve magazaya yuklenemez." -ForegroundColor Red
} elseif ($aabState.state -eq 'UNSIGNED') {
    Write-Host "SONUC: AAB imzasiz; upload keystore kurulumu icin docs/release_signing.md." -ForegroundColor Yellow
} elseif ($storeReady) {
    Write-Host "SONUC: AAB upload anahtariyla imzali gorunuyor. Play App Signing kaydiyla eslestigini dogrulayin." -ForegroundColor Green
} else {
    Write-Host "SONUC: imza durumu belirsiz ($($aabState.state))." -ForegroundColor Yellow
}
Write-Host "Not: Upload key ile Google Play App Signing anahtari ayrimi docs/release_signing.md'de aciklanmistir." -ForegroundColor DarkGray

if ($JsonPath) {
    $dir = Split-Path -Parent $JsonPath
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    @{
        generated_at = (Get-Date).ToString('o')
        apk_state = $apkState.state
        aab_state = $aabState.state
        findings = $findings
    } | ConvertTo-Json -Depth 5 | Out-File -Encoding utf8 $JsonPath
    Write-Host "JSON rapor: $JsonPath"
}

# Exit: UPLOAD_SIGNED ise 0; degilse 1 (RC zinciri bunu blocker sayar).
if ($storeReady) { exit 0 } else { exit 1 }
