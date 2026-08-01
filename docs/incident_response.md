# Olay Müdahale Rehberi (Incident Response)

Sağlık bağlamı nedeniyle esas ilke: **yanlış bilgi göstermektense hiçbir şey
göstermemek ve kullanıcıyı telefonla doğrulamaya yönlendirmek.**

Olay sinyalleri, sağlayıcıdan bağımsız yapısal log modeliyle üretilir
(`import_quarantined`, `source_stale`, `edge_function_error` vb.); alan
tanımları ve günlük kontroller için `docs/operations_runbook.md`.

## 1. Yanlış nöbet bilgisi bildirimi

Belirti: kullanıcı raporları (`pharmacy_reports`, tip `wrong_duty_info`) veya
kaynak sahibi bildirimi.

1. Raporu doğrula (eczaneyi telefonla ara).
2. Yanlışsa: Studio'da ilgili `duty_schedules` kaydını düzelt veya sil;
   `last_verified_at`'ı güncelle.
3. Kaynak kaynaklıysa kaynak sahibine örnekle bildir; düzeltilmiş veri
   gelince yeniden import et.
4. Aynı eczane için tekrar eden raporlar: kaydı `is_verified=false` yap
   ("Doğrulanmış" filtresinden düşer).

## 2. Kaynak kesintisi

Belirti: `data_sync_logs.status='failed'` art arda; Veri Durumu ekranında
tazelik "eski"ye döner.

1. İçe aktarma HATTINI durdurmayın; sistem son geçerli veriyi korur
   (tasarım gereği toplu silme yoktur).
2. Kaynak sahibiyle iletişime geçin; tahmini süre alın.
3. 24 saati aşarsa: mağaza açıklaması değil, uygulama içi bilgi
   (freshness uyarıları zaten otomatik belirginleşir).
4. Dönüşte ilk import'u `--dry-run` ile doğrulayıp tam import yapın.

## 3. Import bozulması (hatalı toplu veri)

Belirti: import özetinde yüksek `failed`, `import_quarantined` olayı veya
yanlış veri yayına girmiş.

**Önce karantina/rollback altyapısını kullanın; elle SQL son çaredir.**

1. Yeni import'ları durdurun.
2. Batch henüz yayınlanmadıysa (quarantined/validated): inceleyin ve
   `reject_import_batch('<batch-id>', 'neden')` ile reddedin — kayıtlar
   kullanıcılara hiç görünmemiştir.
3. Batch yayınlandıysa: `rollback_import_batch('<hatali-batch-id>',
   '<onceki-saglam-batch-id>')` — hatalı batch görünmez olur, önceki batch
   yeniden yayınlanır; favoriler ve eczane ana kayıtları korunur, işlem
   `data_sync_logs`'a loglanır (komutlar: docs/operations_runbook.md §3).
4. Batch'siz eski/elle girilmiş kayıt bozuksa: hedefli SQL ile düzeltin
   (toplu değil, WHERE'li).
5. Kök neden: profil eşleme hatası mı, kaynak şema değişimi mi? Profili
   düzeltin; `validate` yeşil olmadan yeni import etmeyin.
6. Gerekirse yedekten geri dönün: docs/backup_and_restore.md.

## 4. Supabase erişim sorunu

Belirti: uygulamada ağ hatası artışı; status.supabase.com.

- Uygulama tasarım gereği çökmez: önbelleğe düşer, önbellek yoksa açık hata
  gösterir. Ek eylem çoğunlukla gerekmez.
- Uzarsa: kullanıcı iletişim kanallarında bilgilendirme; veri girişlerini
  (import) erteleyin.

## 5. Kullanıcı rapor yoğunluğu (spam)

- Sunucu tarafı rate limit devrededir (kimlik/anahtar başına 10 dk, anonim
  patlama sınırı). Yine de yoğunluk varsa `pharmacy_reports` üzerinde
  `client_key` bazlı desenlere bakın.
- Gerekirse Edge Function'a IP bazlı ek sınır eklenebilir (kalıcı parmak izi
  toplamadan, kısa pencereli).

## 6. Uygulama sürümünü geri çekme

1. Play Console > Production > Releases > "Halt rollout" (staged ise).
2. Önceki AAB'yi yeni sürüm koduyla yeniden yayınlayın (Play eski sürüme
   doğrudan dönüşe izin vermez; version code artırılmalıdır).
3. Sorun veri kaynaklıysa uygulama geri çekmek yerine backend'de düzeltin —
   istemci sürümleri veriyi değil davranışı taşır.

## 7. Demo moda geçiş ne zaman meşru?

- **Development/staging:** her zaman serbest.
- **Production:** YALNIZCA bilinçli karar + `ALLOW_DEMO_DATA=true` build'i
  ile (ör. mağaza incelemesi için içerik zorunluysa) ve mağaza metninde demo
  uyarısı korunarak. Production build gizlice demo veriye DÜŞEMEZ; bu durum
  yapılandırma hatası ekranı üretir (doğrulanmış davranış).
