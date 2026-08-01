# Yedekleme ve Geri Yükleme

## Neyi yedekliyoruz?

| Varlık | Yöntem | Sıklık |
|---|---|---|
| PostgreSQL (Supabase) | Supabase otomatik yedekleri (plan dahilinde) + kritik işlem öncesi manuel dump | Günlük + işlem öncesi |
| Migration geçmişi | Git/repo (supabase/migrations) | Sürekli |
| Edge Function kodu | Repo (supabase/functions) | Sürekli |
| Kaynak profilleri | Repo (config/data_sources) | Sürekli |
| Keystore | Repo DIŞI güvenli kasa (parola yöneticisi + çevrimdışı kopya) | Değişiklikte |

Cihaz üzerindeki kullanıcı verileri (favoriler, tercihler) yalnızca cihazda
tutulur; sunucu yedeğinin parçası değildir.

## Manuel veritabanı yedeği

```powershell
# Supabase CLI ile bağlı projeden dump (yalnızca veri):
npx supabase db dump --data-only -f backup-data-$(Get-Date -Format yyyyMMdd).sql
# Şema + veri:
npx supabase db dump -f backup-full-$(Get-Date -Format yyyyMMdd).sql
```

Kritik işlemlerden (toplu düzeltme, riskli migration) önce ZORUNLUDUR.

## Geri yükleme

1. Yeni/temiz projede: `npx supabase db push` (şema) → dump'ı SQL editörü
   veya `psql` ile uygula.
2. Kısmi geri yükleme (önerilen): dump'tan yalnızca etkilenen tabloların
   INSERT'lerini süzerek uygulayın; kör `TRUNCATE+RESTORE` yapmayın.
3. Geri yükleme sonrası doğrulama:
   ```sql
   select count(*) from public.pharmacies;
   select count(*) from public.duty_schedules where duty_end > now();
   select * from public.get_duty_pharmacies('Ankara') limit 5;
   ```
4. Uygulama tarafı ek işlem gerektirmez; istemciler bir sonraki
   yenilemede güncel veriyi alır.

## Yerel geliştirme yedeği

Depo dosya sistemi yedeği (bu oturumda da kullanılan yöntem):

```powershell
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
robocopy "C:\Users\mert\Downloads\eczane" "C:\Users\mert\Downloads\eczane-backup-$timestamp" `
  /E /XD build .dart_tool .idea .gradle
```

## Felaket senaryosu öncelikleri

1. Keystore kaybı → Play "upload key reset" süreci (günler sürer): kasada
   en az iki kopya bulundurun.
2. Veritabanı kaybı → son dump + kaynaktan tam re-import (veri kaynağı
   gerçeğin kaynağı olduğu için tam kurtarma mümkündür).
3. Supabase proje kaybı → yeni proje + `db push` + secrets + dump; uygulama
   yalnızca URL/anahtar dart-define'larıyla yeni projeye yönlendirilir.
