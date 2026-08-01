# Gercek Supabase projesine karsi backend smoke testleri.
#
# Kullanim:
#   $env:SUPABASE_URL      = "https://<ref>.supabase.co"
#   $env:SUPABASE_ANON_KEY = "<anon-key>"
#   # opsiyonel:
#   $env:RC_TEST_USER_JWT   = "<normal kullanici jwt>"
#   $env:RC_TEST_USER2_JWT  = "<ikinci kullanici jwt>"
#   $env:RC_TEST_ADMIN_JWT  = "<admin kullanici jwt>"
#   .\tool\verify_remote_supabase.ps1
#
# Kurallar:
#   * PRODUCTION'daki gercek kayitlar DEGISTIRILMEZ ve SILINMEZ.
#   * Tum test verisi "RC_TEST_" onekiyle ve kurgusal "RC Test Ili" sehrinde
#     olusturulur; gercek sehir sorgularinda ASLA gorunmez.
#   * Gercek eczaneye rapor GONDERILMEZ; rapor testleri yalnizca RC_TEST_
#     eczanesine yapilir (tohum yoksa SKIPPED).
#   * Temizlik: admin JWT varsa RC_TEST_ eczaneleri silinir (cascade ile nobet
#     ve rapor kayitlari da gider) ve olusturulan batch'ler rollback edilir.
#   * Secret degerleri asla yazilmaz.
#
# Exit: 0 = FAILED yok; 1 = en az bir FAILED; 2 = SUPABASE_URL/ANON_KEY yok.
[CmdletBinding()]
param(
    [string]$ReportDir
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not $ReportDir) { $ReportDir = Join-Path $root "build\reports" }
New-Item -ItemType Directory -Force $ReportDir | Out-Null

$results = New-Object System.Collections.Generic.List[object]
function Add-Result {
    param([string]$Name, [string]$Status, [string]$Detail = '')
    $results.Add([pscustomobject]@{ name = $Name; status = $Status; detail = $Detail })
    $color = switch ($Status) {
        'PASS' { 'Green' } 'FAILED' { 'Red' } default { 'DarkGray' }
    }
    Write-Host ("[{0}] {1}" -f $Status, $Name) -ForegroundColor $color
    if ($Detail) { Write-Host ("        {0}" -f $Detail) -ForegroundColor DarkGray }
}

function Get-EnvValue([string]$name) {
    $v = [Environment]::GetEnvironmentVariable($name, 'Process')
    if (-not $v) { $v = [Environment]::GetEnvironmentVariable($name, 'User') }
    return $v
}

$supabaseUrl = Get-EnvValue 'SUPABASE_URL'
$anonKey = Get-EnvValue 'SUPABASE_ANON_KEY'
$userJwt = Get-EnvValue 'RC_TEST_USER_JWT'
$user2Jwt = Get-EnvValue 'RC_TEST_USER2_JWT'
$adminJwt = Get-EnvValue 'RC_TEST_ADMIN_JWT'

$testCity = 'RC Test Ili'
$testPrefix = 'RC_TEST_'

if (-not $supabaseUrl -or -not $anonKey) {
    Write-Host "SKIPPED_CREDENTIAL_REQUIRED: SUPABASE_URL ve SUPABASE_ANON_KEY gerekli." -ForegroundColor Yellow
    exit 2
}

function Invoke-Api {
    param(
        [string]$Method, [string]$Path, [string]$Jwt, $Body,
        [hashtable]$ExtraHeaders = @{}
    )
    $headers = @{ apikey = $anonKey; 'Content-Type' = 'application/json' }
    if ($Jwt) { $headers.Authorization = "Bearer $Jwt" } else { $headers.Authorization = "Bearer $anonKey" }
    foreach ($k in $ExtraHeaders.Keys) { $headers[$k] = $ExtraHeaders[$k] }
    $params = @{ Method = $Method; Uri = "$supabaseUrl$Path"; Headers = $headers; TimeoutSec = 30 }
    if ($null -ne $Body) { $params.Body = ($Body | ConvertTo-Json -Depth 8) }
    try {
        $resp = Invoke-RestMethod @params
        return @{ ok = $true; status = 200; data = $resp }
    } catch {
        $status = 0
        $errBody = ''
        if ($_.Exception.Response) {
            $status = [int]$_.Exception.Response.StatusCode
            try {
                $reader = New-Object IO.StreamReader($_.Exception.Response.GetResponseStream())
                $errBody = $reader.ReadToEnd()
            } catch {}
        }
        return @{ ok = $false; status = $status; data = $errBody }
    }
}

$failed = $false
$createdBatchIds = New-Object System.Collections.Generic.List[string]
$importCallCount = 0

function New-TestRecord([int]$i, [string]$suffix = '') {
    $today = (Get-Date).ToString('yyyy-MM-dd')
    $tomorrow = (Get-Date).AddDays(1).ToString('yyyy-MM-dd')
    return @{
        external_id = "$testPrefix$i$suffix"
        name = "${testPrefix}Eczanesi_$i"
        city = $testCity
        district = 'RC Test Ilcesi'
        address = 'RC Test Mah. Dogrulama Sok. No: 1'
        phone = '08505550100'
        latitude = 39.0
        longitude = 32.0
        duty_start = "${today}T00:00:00+03:00"
        duty_end = "${tomorrow}T00:00:00+03:00"
    }
}

Write-Host "== Remote Supabase smoke testleri ==" -ForegroundColor Cyan
Write-Host "Test verisi oneki: $testPrefix / sehir: $testCity (kurgusal)" -ForegroundColor DarkGray

# ===========================================================================
# ANONIM ISTEMCI
# ===========================================================================

# 1) Duty pharmacy RPC cagrilabiliyor
$r = Invoke-Api -Method Post -Path '/rest/v1/rpc/get_duty_pharmacies' -Body @{ p_city = 'Ankara' }
if ($r.ok) { Add-Result "Anon: duty RPC cagrilabiliyor" PASS "kayit: $(@($r.data).Count)" }
else { Add-Result "Anon: duty RPC cagrilabiliyor" FAILED "HTTP $($r.status)"; $failed = $true }

# 2) Hassas tablolar dogrudan okunamiyor
foreach ($tbl in @('user_roles', 'user_favorites', 'data_sync_logs', 'import_batches', 'data_quality_runs')) {
    $r = Invoke-Api -Method Get -Path "/rest/v1/$tbl`?select=*&limit=5"
    if ($r.ok -and @($r.data).Count -gt 0) {
        Add-Result "Anon: '$tbl' okunamiyor" FAILED "anon $(@($r.data).Count) satir okudu!"
        $failed = $true
    } else {
        Add-Result "Anon: '$tbl' okunamiyor" PASS $(if ($r.ok) { 'RLS bos sonuc' } else { "HTTP $($r.status)" })
    }
}

# 3) Import fonksiyonuna anon erisemiyor
$r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Body @{ records = @() } -Jwt ''
if (-not $r.ok -and ($r.status -eq 401 -or $r.status -eq 403)) {
    Add-Result "Anon: import fonksiyonuna erisemiyor" PASS "HTTP $($r.status)"
} else {
    Add-Result "Anon: import fonksiyonuna erisemiyor" FAILED "beklenen 401/403, gelen: $($r.status)"
    $failed = $true
}

# ===========================================================================
# ADMIN: tohum verisi (rapor/favori testlerinin on kosulu)
# ===========================================================================
$seedPharmacyId = $null
if ($adminJwt) {
    $importCallCount++
    $r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Jwt $adminJwt `
        -Body @{ records = @((New-TestRecord 1), (New-TestRecord 2)) }
    if ($r.ok -and $r.data.success) {
        if ($r.data.batch -and $r.data.batch.id) { $createdBatchIds.Add($r.data.batch.id) }
        Add-Result "Admin: import erisimi + gecerli kayit" PASS "inserted=$($r.data.summary.inserted) updated=$($r.data.summary.updated) batch=$($r.data.batch.status)"
    } else {
        Add-Result "Admin: import erisimi + gecerli kayit" FAILED "HTTP $($r.status): $($r.data | ConvertTo-Json -Compress -Depth 3)"
        $failed = $true
    }

    # Tohum eczane id'sini RPC uzerinden bul (batch published ise gorunur).
    $r = Invoke-Api -Method Post -Path '/rest/v1/rpc/get_duty_pharmacies' -Body @{ p_city = $testCity }
    if ($r.ok) {
        $seed = @($r.data) | Where-Object { $_.name -like "$testPrefix*" } | Select-Object -First 1
        if ($seed) { $seedPharmacyId = $seed.id }
    }
    if ($seedPharmacyId) {
        Add-Result "Admin: tohum RC_TEST eczanesi RPC'de gorunur" PASS
    } else {
        Add-Result "Admin: tohum RC_TEST eczanesi RPC'de gorunur" SKIPPED "batch karantinada olabilir (AUTO_PUBLISH=false); rapor testleri atlanacak"
    }
} else {
    Add-Result "Admin: tohum verisi" SKIPPED_CREDENTIAL_REQUIRED "RC_TEST_ADMIN_JWT yok"
}

# 4) Anon: rapor olusturma + rate limit (yalnizca RC_TEST eczanesiyle)
if ($seedPharmacyId) {
    $clientKey = -join ((1..24) | ForEach-Object { 'abcdefghijklmnopqrstuvwxyz0123456789'[(Get-Random -Maximum 36)] })
    $reportBody = @{
        pharmacy_id = $seedPharmacyId
        report_type = 'other'
        description = "$testPrefix otomatik dogrulama raporu"
        client_key = $clientKey
    }
    $r = Invoke-Api -Method Post -Path '/rest/v1/pharmacy_reports' -Body $reportBody
    if ($r.ok) { Add-Result "Anon: rapor olusturma (RC_TEST eczanesi)" PASS }
    else { Add-Result "Anon: rapor olusturma (RC_TEST eczanesi)" FAILED "HTTP $($r.status): $($r.data)"; $failed = $true }

    # Rate limit: ayni client_key ile hizli tekrar -> P0429 beklenir.
    $limited = $false
    for ($i = 0; $i -lt 8 -and -not $limited; $i++) {
        $r = Invoke-Api -Method Post -Path '/rest/v1/pharmacy_reports' -Body $reportBody
        if (-not $r.ok -and ($r.data -match 'P0429|rate_limited' -or $r.status -eq 429)) { $limited = $true }
    }
    if ($limited) { Add-Result "Anon: rapor rate limit uygulaniyor" PASS }
    else { Add-Result "Anon: rapor rate limit uygulaniyor" FAILED "8 hizli denemede limit gelmedi"; $failed = $true }
} else {
    Add-Result "Anon: rapor olusturma + rate limit" SKIPPED "RC_TEST tohum eczanesi yok (admin JWT gerekli); gercek eczaneye rapor GONDERILMEZ"
}

# ===========================================================================
# NORMAL KULLANICI
# ===========================================================================
if ($userJwt) {
    $favTarget = $seedPharmacyId
    if (-not $favTarget) {
        Add-Result "Kullanici: favori senaryolari" SKIPPED "RC_TEST tohum eczanesi yok; gercek kayit uzerinde yazma testi yapilmaz"
    } else {
        # user_id NOT NULL + RLS (auth.uid() = user_id): once JWT'nin kimligi alinir.
        $me = Invoke-Api -Method Get -Path '/auth/v1/user' -Jwt $userJwt
        $userId = if ($me.ok) { $me.data.id } else { $null }
        if (-not $userId) {
            Add-Result "Kullanici: kimlik cozumleme" FAILED "auth/v1/user HTTP $($me.status)"
            $failed = $true
        }

        # Kendi favorisini ekleyebiliyor.
        $r = Invoke-Api -Method Post -Path '/rest/v1/user_favorites' -Jwt $userJwt `
            -Body @{ pharmacy_id = $favTarget; user_id = $userId } `
            -ExtraHeaders @{ Prefer = 'return=representation' }
        if ($r.ok) {
            Add-Result "Kullanici: kendi favorisini ekleyebiliyor" PASS
        } else {
            Add-Result "Kullanici: kendi favorisini ekleyebiliyor" FAILED "HTTP $($r.status): $($r.data)"
            $failed = $true
        }

        # Kendi favorisini okuyabiliyor.
        $r = Invoke-Api -Method Get -Path "/rest/v1/user_favorites?select=pharmacy_id&pharmacy_id=eq.$favTarget" -Jwt $userJwt
        if ($r.ok -and @($r.data).Count -ge 1) { Add-Result "Kullanici: kendi favorisini okuyabiliyor" PASS }
        else { Add-Result "Kullanici: kendi favorisini okuyabiliyor" FAILED "HTTP $($r.status), kayit: $(@($r.data).Count)"; $failed = $true }

        # Ikinci kullanici birincinin favorisini goremiyor.
        if ($user2Jwt) {
            $r = Invoke-Api -Method Get -Path "/rest/v1/user_favorites?select=pharmacy_id&pharmacy_id=eq.$favTarget" -Jwt $user2Jwt
            if ($r.ok -and @($r.data).Count -eq 0) { Add-Result "Kullanici: baskasinin favorisini okuyamiyor" PASS }
            else { Add-Result "Kullanici: baskasinin favorisini okuyamiyor" FAILED "ikinci kullanici $(@($r.data).Count) kayit gordu"; $failed = $true }
        } else {
            Add-Result "Kullanici: baskasinin favorisini okuyamiyor" SKIPPED_CREDENTIAL_REQUIRED "RC_TEST_USER2_JWT yok"
        }

        # Kendi favorisini silebiliyor (temizlik dahil).
        $r = Invoke-Api -Method Delete -Path "/rest/v1/user_favorites?pharmacy_id=eq.$favTarget" -Jwt $userJwt
        if ($r.ok) { Add-Result "Kullanici: kendi favorisini silebiliyor" PASS }
        else { Add-Result "Kullanici: kendi favorisini silebiliyor" FAILED "HTTP $($r.status)"; $failed = $true }
    }

    # Normal kullanici import yapamiyor.
    $r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Jwt $userJwt `
        -Body @{ records = @((New-TestRecord 99)) }
    if (-not $r.ok -and $r.status -eq 403) { Add-Result "Kullanici: admin import yapamiyor" PASS "HTTP 403" }
    else { Add-Result "Kullanici: admin import yapamiyor" FAILED "beklenen 403, gelen: $($r.status)"; $failed = $true }
} else {
    Add-Result "Normal kullanici senaryolari" SKIPPED_CREDENTIAL_REQUIRED "RC_TEST_USER_JWT yok"
}

# ===========================================================================
# ADMIN: davranis senaryolari
# ===========================================================================
if ($adminJwt) {
    # Duplicate kayit update olur.
    $importCallCount++
    $r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Jwt $adminJwt `
        -Body @{ records = @((New-TestRecord 1), (New-TestRecord 2)) }
    if ($r.ok -and $r.data.summary.updated -ge 1 -and $r.data.summary.inserted -eq 0) {
        if ($r.data.batch -and $r.data.batch.id) { $createdBatchIds.Add($r.data.batch.id) }
        Add-Result "Admin: duplicate kayit update oluyor" PASS "updated=$($r.data.summary.updated)"
    } elseif (-not $r.ok -and $r.status -eq 429) {
        Add-Result "Admin: duplicate kayit update oluyor" SKIPPED "rate limit penceresi doldu; bir dakika sonra tekrar deneyin"
    } else {
        Add-Result "Admin: duplicate kayit update oluyor" FAILED "HTTP $($r.status): $($r.data | ConvertTo-Json -Compress -Depth 3)"
        $failed = $true
    }

    # Kismi hatali payload ozet uretir.
    $importCallCount++
    $bad = New-TestRecord 3
    $bad.city = ''
    $r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Jwt $adminJwt `
        -Body @{ records = @((New-TestRecord 4), $bad) }
    if ($r.ok -and $r.data.summary.failed -ge 1 -and $r.data.summary.received -eq 2) {
        if ($r.data.batch -and $r.data.batch.id) { $createdBatchIds.Add($r.data.batch.id) }
        Add-Result "Admin: kismi hatali payload ozet uretiyor" PASS "failed=$($r.data.summary.failed) errors=$(@($r.data.errors).Count)"
    } elseif (-not $r.ok -and $r.status -eq 429) {
        Add-Result "Admin: kismi hatali payload" SKIPPED "rate limit penceresi doldu"
    } else {
        Add-Result "Admin: kismi hatali payload ozet uretiyor" FAILED "HTTP $($r.status)"
        $failed = $true
    }

    # Sync log olusuyor (admin okuyabilir).
    $r = Invoke-Api -Method Get -Path '/rest/v1/data_sync_logs?select=id,source,status&source=eq.import-duty-pharmacies&order=started_at.desc&limit=3' -Jwt $adminJwt
    if ($r.ok -and @($r.data).Count -ge 1) { Add-Result "Admin: sync log olusuyor ve okunabiliyor" PASS "son $(@($r.data).Count) kayit" }
    else { Add-Result "Admin: sync log olusuyor ve okunabiliyor" FAILED "HTTP $($r.status), kayit: $(@($r.data).Count)"; $failed = $true }

    # Maksimum payload korumasi (2001 kayit -> 413). Rate limit'e takilmaz
    # cunku sinir kontrolu log yazilmadan once calisir.
    $bigList = @(); for ($i = 0; $i -lt 2001; $i++) { $bigList += @{ name = 'x' } }
    $r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Jwt $adminJwt -Body @{ records = $bigList }
    if (-not $r.ok -and $r.status -eq 413) { Add-Result "Admin: maksimum payload korumasi" PASS "HTTP 413" }
    else { Add-Result "Admin: maksimum payload korumasi" FAILED "beklenen 413, gelen: $($r.status)"; $failed = $true }

    # Import rate limit: pencere dolana dek tek kayitlik cagri (en fazla 8).
    $limited = $false
    for ($i = 0; $i -lt 8 -and -not $limited; $i++) {
        $importCallCount++
        $r = Invoke-Api -Method Post -Path '/functions/v1/import-duty-pharmacies' -Jwt $adminJwt `
            -Body @{ records = @((New-TestRecord 1 "-rl$i")) }
        if ($r.ok -and $r.data.batch -and $r.data.batch.id) { $createdBatchIds.Add($r.data.batch.id) }
        if (-not $r.ok -and $r.status -eq 429) { $limited = $true }
    }
    if ($limited) { Add-Result "Admin: import rate limit calisiyor" PASS "toplam $importCallCount cagride 429" }
    else { Add-Result "Admin: import rate limit calisiyor" FAILED "429 gozlenmedi"; $failed = $true }

    # ---- TEMIZLIK: yalnizca RC_TEST_ verisi -------------------------------
    # 1) Olusturulan batch'ler: published ise rollback (gorunurluk kapanir).
    $uniqueBatches = $createdBatchIds | Select-Object -Unique
    $rolledBack = 0
    foreach ($batchId in $uniqueBatches) {
        $r = Invoke-Api -Method Post -Path '/rest/v1/rpc/rollback_import_batch' -Jwt $adminJwt -Body @{ p_batch = $batchId }
        if ($r.ok) { $rolledBack++ }
    }
    # 2) RC_TEST eczaneleri: cascade ile nobet/favori/rapor kayitlari da gider.
    $r = Invoke-Api -Method Delete -Path "/rest/v1/pharmacies?name=like.$testPrefix*" -Jwt $adminJwt
    if ($r.ok) {
        Add-Result "Temizlik: RC_TEST verisi kaldirildi" PASS "rollback: $rolledBack batch; RC_TEST eczaneleri silindi (cascade)"
    } else {
        Add-Result "Temizlik: RC_TEST verisi kaldirildi" FAILED "HTTP $($r.status); RC_TEST kayitlari elle temizlenmeli"
        $failed = $true
    }
} else {
    foreach ($n in @('Admin: import erisimi', 'Admin: duplicate update', 'Admin: kismi hatali payload',
            'Admin: sync log', 'Admin: maksimum payload', 'Admin: rate limit')) {
        Add-Result $n SKIPPED_CREDENTIAL_REQUIRED "RC_TEST_ADMIN_JWT yok"
    }
}

# ===========================================================================
# RAPOR
# ===========================================================================
$json = Join-Path $ReportDir "remote_supabase_report.json"
@{ generated_at = (Get-Date).ToString('o'); results = $results } |
    ConvertTo-Json -Depth 5 | Out-File -Encoding utf8 $json

$failCount = @($results | Where-Object { $_.status -eq 'FAILED' }).Count
$passCount = @($results | Where-Object { $_.status -eq 'PASS' }).Count
$skipCount = @($results | Where-Object { $_.status -like 'SKIPPED*' }).Count
Write-Host ""
Write-Host ("Ozet: {0} PASS, {1} FAILED, {2} SKIPPED  (rapor: {3})" -f $passCount, $failCount, $skipCount, $json) -ForegroundColor Cyan
if ($failCount -gt 0) { exit 1 } else { exit 0 }
