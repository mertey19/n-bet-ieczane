# Upload keystore olusturma yardimcisi (INTERAKTIF).
#
# Bu script'i GELISTIRICI kendisi calistirir; parolalar gizli girilir
# (Read-Host -AsSecureString), ekrana/loga YAZILMAZ ve bu depoda saklanmaz.
#
# Kullanim:
#   .\tool\create_upload_keystore.ps1
#   .\tool\create_upload_keystore.ps1 -KeystoreDir "D:\guvenli\keys" -Alias upload
#
# Yaptiklari:
#   1) keytool'u bulur (JAVA_HOME veya Android Studio JBR)
#   2) Proje DISINDA bir dizinde upload-keystore.jks uretir (varsa dokunmaz)
#   3) android/key.properties dosyasini yazar (gitignore'dadir)
#   4) Alias ve imza yapilandirmasini dogrular
#   5) Yedekleme talimatlarini hatirlatir
#
# Sonrasi:
#   flutter build appbundle --release
#   .\tool\verify_android_signing.ps1   # beklenen: UPLOAD_SIGNED
[CmdletBinding()]
param(
    [string]$KeystoreDir = (Join-Path $env:USERPROFILE "NobetciEczanemKeys"),
    [string]$Alias = "upload",
    [string]$CommonName = "Mert Erdogan Yildirim"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

# --- keytool kesfi ----------------------------------------------------------
$keytool = $null
$candidates = @()
if ($env:JAVA_HOME) { $candidates += (Join-Path $env:JAVA_HOME "bin\keytool.exe") }
$candidates += "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
foreach ($candidate in $candidates) {
    if (Test-Path $candidate) { $keytool = $candidate; break }
}
if (-not $keytool) {
    $cmd = Get-Command keytool.exe -ErrorAction SilentlyContinue
    if ($cmd) { $keytool = $cmd.Source }
}
if (-not $keytool) {
    Write-Host "HATA: keytool bulunamadi (JAVA_HOME veya Android Studio JBR gerekli)." -ForegroundColor Red
    exit 1
}
Write-Host "keytool: $keytool"

# --- Guvenlik on kontrolleri ------------------------------------------------
$resolvedDir = [IO.Path]::GetFullPath($KeystoreDir)
if ($resolvedDir.StartsWith([IO.Path]::GetFullPath($root), [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host "HATA: Keystore PROJE ICINE konamaz ($resolvedDir). Proje disinda bir dizin secin." -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Force $resolvedDir | Out-Null
$keystorePath = Join-Path $resolvedDir "upload-keystore.jks"
if (Test-Path $keystorePath) {
    Write-Host "HATA: $keystorePath zaten var; UZERINE YAZILMAZ." -ForegroundColor Red
    Write-Host "Mevcut keystore'u kullanmak icin android/key.properties dosyasini elle olusturun (android/key.properties.example)."
    exit 1
}

Write-Host ""
Write-Host "Upload keystore olusturulacak: $keystorePath" -ForegroundColor Cyan
Write-Host "Parolayi PAROLA YONETICINIZDE uretin/saklayin; burada yalnizca girin." -ForegroundColor Yellow
Write-Host ""

function Read-Password([string]$prompt) {
    while ($true) {
        $first = Read-Host -Prompt $prompt -AsSecureString
        $second = Read-Host -Prompt "$prompt (tekrar)" -AsSecureString
        $b1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($first)
        $b2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($second)
        try {
            $p1 = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b1)
            $p2 = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b2)
            if ($p1 -ne $p2) { Write-Host "Parolalar eslesmedi; tekrar deneyin." -ForegroundColor Yellow; continue }
            if ($p1.Length -lt 8) { Write-Host "En az 8 karakter gerekli." -ForegroundColor Yellow; continue }
            return $p1
        } finally {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b1)
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b2)
        }
    }
}

$storePass = Read-Password "Keystore parolasi"
Write-Host "Anahtar parolasi icin Enter = keystore parolasiyla ayni." -ForegroundColor DarkGray
$keyPassFirst = Read-Host -Prompt "Anahtar parolasi (Enter = ayni)" -AsSecureString
$keyBstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($keyPassFirst)
try { $keyPass = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($keyBstr) }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($keyBstr) }
if (-not $keyPass) { $keyPass = $storePass }

# --- Uretim -----------------------------------------------------------------
# Parolalar yalnizca bu process'in ortamina konur (:env okuma) ve hemen silinir;
# komut satirinda acik parola GECMEZ.
#
# Windows PowerShell 5.1, keytool'un basarili bilgilendirme mesajlarini stderr'e
# yazmasini NativeCommandError'a donusturebilir. Script genelinde
# ErrorActionPreference=Stop oldugu icin bu mesaj gercek hata gibi catch'e
# dusuyordu. Bu yardimci yalnizca native komut calisirken davranisi Continue
# yapar; gercek sonuc her zaman keytool exit code'u ile belirlenir.
function Invoke-Keytool([string[]]$Arguments) {
    $previousErrorAction = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $nativeOutput = @(& $keytool @Arguments 2>&1)
        $nativeExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousErrorAction
    }
    return @{ ExitCode = $nativeExitCode; Output = $nativeOutput }
}

$env:RC_KS_STOREPASS = $storePass
$env:RC_KS_KEYPASS = $keyPass
try {
    $generate = Invoke-Keytool @(
        '-genkeypair', '-v',
        '-keystore', $keystorePath,
        '-alias', $Alias,
        '-keyalg', 'RSA', '-keysize', '2048', '-validity', '10000',
        '-storepass:env', 'RC_KS_STOREPASS',
        '-keypass:env', 'RC_KS_KEYPASS',
        '-dname', "CN=$CommonName, OU=NobetciEczanem, O=NobetciEczanem, L=Ankara, C=TR"
    )
    $generate.Output | Where-Object { $_ -notmatch 'RC_KS' } | ForEach-Object { Write-Host "  $_" }
    if ($generate.ExitCode -ne 0) { throw "keytool exit $($generate.ExitCode)" }

    # Dogrulama: alias mevcut mu?
    $verifyAlias = Invoke-Keytool @(
        '-list', '-keystore', $keystorePath, '-alias', $Alias,
        '-storepass:env', 'RC_KS_STOREPASS'
    )
    if ($verifyAlias.ExitCode -ne 0) { throw "alias dogrulanamadi" }
    Write-Host ""
    Write-Host "OK keystore uretildi ve alias dogrulandi: $Alias" -ForegroundColor Green
} catch {
    Write-Host "HATA: $_" -ForegroundColor Red
    exit 1
} finally {
    Remove-Item Env:\RC_KS_STOREPASS -ErrorAction SilentlyContinue
    Remove-Item Env:\RC_KS_KEYPASS -ErrorAction SilentlyContinue
}

# --- key.properties ---------------------------------------------------------
# Gradle Properties formatinda ters bolu kacisi sorun cikarir; / kullanilir.
$storeFileForGradle = $keystorePath -replace '\\', '/'
$keyPropsPath = Join-Path $root "android\key.properties"
@(
    "storeFile=$storeFileForGradle",
    "storePassword=$storePass",
    "keyAlias=$Alias",
    "keyPassword=$keyPass"
) | Out-File -Encoding ascii $keyPropsPath
Write-Host "OK android/key.properties yazildi (gitignore'dadir; repoya girmez)."

$storePass = $null
$keyPass = $null

Write-Host ""
Write-Host "=== SIMDI YAPIN ===" -ForegroundColor Cyan
Write-Host "1) Parolalari parola yoneticinize kaydedin (bu pencereyi kapatinca baska kopya YOK)."
Write-Host "2) $keystorePath dosyasinin EN AZ IKI sifreli yedegini alin"
Write-Host "   (or. sifreli harici disk + guvenilir bulut kasasi). Kayip = upload key reset sureci."
Write-Host "3) Imzali AAB uretin ve dogrulayin:"
Write-Host "   flutter build appbundle --release --dart-define-from-file=.env.production"
Write-Host "   .\tool\verify_android_signing.ps1    # beklenen: UPLOAD_SIGNED"
exit 0
