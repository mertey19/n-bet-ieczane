# Uygulama kimligi (application id / bundle id / ad) degistirme araci.
#
# VARSAYILAN DAVRANIS DRY-RUN'DIR: -Apply verilmedikce HICBIR dosya yazilmaz;
# yalnizca degisecek dosyalar ve degerler gosterilir.
#
# Kullanim (once dry-run, sonra apply):
#   .\tool\set_application_identity.ps1 `
#     -AndroidApplicationId "com.ornek.nobetcieczanem" `
#     -AndroidNamespace "com.ornek.nobetcieczanem" `
#     -IosBundleId "com.ornek.nobetcieczanem" `
#     -AppName "Nobetci Eczanem" `
#     -DryRun
#
#   ... ayni komut -Apply ile tekrar calistirilir.
#
# Sonrasi (onerilen):
#   flutter clean; flutter pub get; flutter analyze; flutter test
#
# NOT: Bu arac var olan baska bir uygulamanin kimligini varsaymaz; nihai
# kimlik karari kullanicinindir. Play Store'da id sonradan DEGISTIRILEMEZ.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string]$AndroidApplicationId,
    [string]$AndroidNamespace,
    [string]$IosBundleId,
    [string]$AppName,
    [switch]$DryRun,
    [switch]$Apply
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

# -Apply acikca verilmedikce dry-run modundayiz.
$isDryRun = -not $Apply
if ($isDryRun) {
    Write-Host "MOD: DRY-RUN (dosya yazilmaz; uygulamak icin -Apply ekleyin)" -ForegroundColor Yellow
} else {
    Write-Host "MOD: APPLY (dosyalar guncellenecek)" -ForegroundColor Cyan
}

if (-not $AndroidNamespace) { $AndroidNamespace = $AndroidApplicationId }
if (-not $IosBundleId) { $IosBundleId = $AndroidApplicationId }

# --- Dogrulama -------------------------------------------------------------
$androidPattern = '^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$'
$iosPattern = '^[A-Za-z0-9]([A-Za-z0-9\-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9\-]*[A-Za-z0-9])?)+$'
$reservedWords = @('new', 'class', 'interface', 'package', 'import', 'public', 'private', 'int', 'float', 'double', 'boolean', 'void', 'null', 'true', 'false')

foreach ($pair in @(
        @{ name = 'AndroidApplicationId'; value = $AndroidApplicationId },
        @{ name = 'AndroidNamespace'; value = $AndroidNamespace })) {
    if ($pair.value -notmatch $androidPattern) {
        Write-Host "HATA: $($pair.name) gecersiz: '$($pair.value)' (beklenen: kucuk harf, en az iki segment, ornek: com.ornek.uygulama)" -ForegroundColor Red
        exit 64
    }
    $badSegment = ($pair.value -split '\.') | Where-Object { $reservedWords -contains $_ }
    if ($badSegment) {
        Write-Host "HATA: $($pair.name) Java ayrilmis sozcugu iceriyor: $($badSegment -join ', ')" -ForegroundColor Red
        exit 64
    }
}
if ($IosBundleId -notmatch $iosPattern) {
    Write-Host "HATA: IosBundleId gecersiz: '$IosBundleId'" -ForegroundColor Red
    exit 64
}
if ($AndroidApplicationId -match '(^|\.)example(\.|$)') {
    Write-Host "UYARI: 'example' iceren id magaza yayinina uygun degildir." -ForegroundColor Yellow
}

# --- Mevcut degerleri oku --------------------------------------------------
$gradlePath = Join-Path $root "android\app\build.gradle.kts"
$manifestPath = Join-Path $root "android\app\src\main\AndroidManifest.xml"
$pbxprojPath = Join-Path $root "ios\Runner.xcodeproj\project.pbxproj"
$infoPlistPath = Join-Path $root "ios\Runner\Info.plist"
$appConfigPath = Join-Path $root "lib\core\config\app_config.dart"

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$gradle = [IO.File]::ReadAllText($gradlePath)

$currentAppId = if ($gradle -match 'applicationId\s*=\s*"([^"]+)"') { $Matches[1] } else { $null }
$currentNamespace = if ($gradle -match 'namespace\s*=\s*"([^"]+)"') { $Matches[1] } else { $null }
if (-not $currentAppId -or -not $currentNamespace) {
    Write-Host "HATA: build.gradle.kts icinde applicationId/namespace bulunamadi." -ForegroundColor Red
    exit 1
}

$oldKotlinDirRel = "android\app\src\main\kotlin\" + ($currentNamespace -replace '\.', '\')
$newKotlinDirRel = "android\app\src\main\kotlin\" + ($AndroidNamespace -replace '\.', '\')
$oldKotlinDir = Join-Path $root $oldKotlinDirRel
$newKotlinDir = Join-Path $root $newKotlinDirRel
$mainActivityOld = Join-Path $oldKotlinDir "MainActivity.kt"

Write-Host ""
Write-Host "Mevcut -> Yeni:" -ForegroundColor Cyan
Write-Host "  Android applicationId : $currentAppId -> $AndroidApplicationId"
Write-Host "  Android namespace     : $currentNamespace -> $AndroidNamespace"
$currentIosBundle = 'bilinmiyor'
if (Test-Path $pbxprojPath) {
    $pbx = [IO.File]::ReadAllText($pbxprojPath)
    if ($pbx -match 'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+?);') { $currentIosBundle = $Matches[1].Trim() }
    # RunnerTests id'leri ana id'den turetilir; ana id'yi bul.
    $mainIos = ([regex]::Matches($pbx, 'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+?);') |
        ForEach-Object { $_.Groups[1].Value.Trim() } |
        Where-Object { $_ -notmatch '\.RunnerTests$' } | Select-Object -First 1)
    if ($mainIos) { $currentIosBundle = $mainIos }
}
Write-Host "  iOS bundle id         : $currentIosBundle -> $IosBundleId"
if ($AppName) { Write-Host "  Uygulama adi          : -> $AppName" }

# --- Degisecek dosyalar ----------------------------------------------------
$changes = New-Object System.Collections.Generic.List[string]
$changes.Add("android\app\build.gradle.kts (namespace, applicationId$(if ($AppName) { ', appLabel' }))")
if (Test-Path $mainActivityOld) {
    if ($AndroidNamespace -ne $currentNamespace) {
        $changes.Add("$oldKotlinDirRel\MainActivity.kt -> $newKotlinDirRel\MainActivity.kt (package satiri + klasor tasima)")
    } else {
        $changes.Add("MainActivity.kt (degisiklik yok; namespace ayni)")
    }
} else {
    Write-Host "UYARI: MainActivity.kt beklenen yerde degil: $mainActivityOld" -ForegroundColor Yellow
}
if (Test-Path $pbxprojPath) { $changes.Add("ios\Runner.xcodeproj\project.pbxproj (PRODUCT_BUNDLE_IDENTIFIER x tum yapilandirmalar)") }
if ($AppName -and (Test-Path $infoPlistPath)) { $changes.Add("ios\Runner\Info.plist (CFBundleDisplayName)") }
if ($AppName -and (Test-Path $appConfigPath)) { $changes.Add("lib\core\config\app_config.dart (AppConfig.appName)") }

Write-Host ""
Write-Host "Degisecek dosyalar:" -ForegroundColor Cyan
$changes | ForEach-Object { Write-Host "  * $_" }

if ($isDryRun) {
    Write-Host ""
    Write-Host "DRY-RUN tamam. Uygulamak icin ayni komuta -Apply ekleyin." -ForegroundColor Yellow
    exit 0
}

# --- Uygula ----------------------------------------------------------------
# 1) Gradle: namespace + applicationId (+ appLabel varsayilan adi)
$gradle = $gradle -replace ('namespace = "' + [regex]::Escape($currentNamespace) + '"'), ('namespace = "' + $AndroidNamespace + '"')
$gradle = $gradle -replace ('applicationId = "' + [regex]::Escape($currentAppId) + '"'), ('applicationId = "' + $AndroidApplicationId + '"')
if ($AppName) {
    $gradle = $gradle -replace '(\?\: if \(appIdSuffix\.isEmpty\(\)\) ")[^"]+(" else ")[^"]+( \(Staging\)")', ('${1}' + $AppName + '${2}' + $AppName + '${3}')
}
[IO.File]::WriteAllText($gradlePath, $gradle, $utf8NoBom)
Write-Host "OK build.gradle.kts guncellendi"

# 2) Kotlin paketi: package satiri + klasor tasima
if ((Test-Path $mainActivityOld) -and $AndroidNamespace -ne $currentNamespace) {
    $mainActivity = [IO.File]::ReadAllText($mainActivityOld)
    $mainActivity = $mainActivity -replace ('package\s+' + [regex]::Escape($currentNamespace)), ('package ' + $AndroidNamespace)
    New-Item -ItemType Directory -Force $newKotlinDir | Out-Null
    [IO.File]::WriteAllText((Join-Path $newKotlinDir "MainActivity.kt"), $mainActivity, $utf8NoBom)
    Remove-Item $mainActivityOld -Force
    # Eski klasor zinciri bosaldiysa temizle (kotlin kokune kadar).
    $cursor = $oldKotlinDir
    $kotlinRoot = Join-Path $root "android\app\src\main\kotlin"
    while ($cursor -ne $kotlinRoot -and (Test-Path $cursor) -and -not (Get-ChildItem $cursor)) {
        Remove-Item $cursor -Force
        $cursor = Split-Path -Parent $cursor
    }
    Write-Host "OK MainActivity.kt tasindi ve package satiri guncellendi"
}

# 3) iOS bundle id (ana + RunnerTests turevi)
if (Test-Path $pbxprojPath) {
    $pbx = [IO.File]::ReadAllText($pbxprojPath)
    $pbx = $pbx -replace ('PRODUCT_BUNDLE_IDENTIFIER = ' + [regex]::Escape($currentIosBundle) + '\.RunnerTests;'), ('PRODUCT_BUNDLE_IDENTIFIER = ' + $IosBundleId + '.RunnerTests;')
    $pbx = $pbx -replace ('PRODUCT_BUNDLE_IDENTIFIER = ' + [regex]::Escape($currentIosBundle) + ';'), ('PRODUCT_BUNDLE_IDENTIFIER = ' + $IosBundleId + ';')
    [IO.File]::WriteAllText($pbxprojPath, $pbx, $utf8NoBom)
    Write-Host "OK project.pbxproj guncellendi"
}

# 4) Harita User-Agent kimligi (AppConfig.mapUserAgentPackage)
if (Test-Path $appConfigPath) {
    $appConfig = [IO.File]::ReadAllText($appConfigPath)
    $updated = $appConfig -replace "(mapUserAgentPackage = ')[^']*(';)", ('${1}' + $AndroidApplicationId + '${2}')
    if ($updated -ne $appConfig) {
        [IO.File]::WriteAllText($appConfigPath, $updated, $utf8NoBom)
        Write-Host "OK mapUserAgentPackage guncellendi"
    }
}

# 5) Uygulama adi
if ($AppName) {
    if (Test-Path $infoPlistPath) {
        $plist = [IO.File]::ReadAllText($infoPlistPath)
        $plist = $plist -replace '(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)', ('${1}' + $AppName + '${2}')
        [IO.File]::WriteAllText($infoPlistPath, $plist, $utf8NoBom)
        Write-Host "OK Info.plist guncellendi"
    }
    if (Test-Path $appConfigPath) {
        $appConfig = [IO.File]::ReadAllText($appConfigPath)
        $appConfig = $appConfig -replace "(static const String appName = ')[^']*(';)", ('${1}' + $AppName + '${2}')
        [IO.File]::WriteAllText($appConfigPath, $appConfig, $utf8NoBom)
        Write-Host "OK app_config.dart guncellendi"
    }
}

# --- Kalinti taramasi ------------------------------------------------------
Write-Host ""
Write-Host "Eski kimlik kalintilari taraniyor..." -ForegroundColor Cyan
$leftovers = @()
$scanDirs = @("android", "ios", "lib", "integration_test", "test") | ForEach-Object { Join-Path $root $_ }
foreach ($dir in $scanDirs) {
    $hits = Get-ChildItem $dir -Recurse -File -Include *.kt, *.kts, *.xml, *.dart, *.pbxproj, *.plist -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\build\\' } |
        Select-String -Pattern ([regex]::Escape($currentAppId)) -List
    foreach ($h in $hits) { $leftovers += $h.Path.Replace("$root\", '') }
}
if ($currentNamespace -ne $currentAppId) {
    foreach ($dir in $scanDirs) {
        $hits = Get-ChildItem $dir -Recurse -File -Include *.kt, *.kts, *.xml -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '\\build\\' } |
            Select-String -Pattern ([regex]::Escape($currentNamespace)) -List
        foreach ($h in $hits) { $leftovers += $h.Path.Replace("$root\", '') }
    }
}
$leftovers = $leftovers | Select-Object -Unique
if ($leftovers) {
    Write-Host "UYARI: eski kimlik su dosyalarda hala geciyor (elle inceleyin):" -ForegroundColor Yellow
    $leftovers | ForEach-Object { Write-Host "  ! $_" }
} else {
    Write-Host "OK eski kimlik kalintisi yok"
}

Write-Host ""
Write-Host "Simdi calistirin:" -ForegroundColor Cyan
Write-Host "  flutter clean; flutter pub get; flutter analyze; flutter test"
Write-Host "  flutter build apk --debug   # kurulum dogrulamasi icin"
exit 0
