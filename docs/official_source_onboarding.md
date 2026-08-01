# Resmî Veri Kaynağı Bağlama Rehberi

Yeni bir nöbetçi eczane veri kaynağını canlıya almanın adım adım süreci.
Teknik sözleşme için: [data_source_contract.md](data_source_contract.md).

## 1. İzin ve hukuk

- [ ] Kaynak sahibi belirlendi (eczacı odası / il sağlık müdürlüğü / belediye / özel sağlayıcı)
- [ ] **Yazılı izin veya API sözleşmesi** alındı ve dosyalandı
- [ ] Kullanım koşulları (atıf, oran sınırı, ticari kullanım) netleştirildi
- [ ] İletişim: teknik yetkili + veri sorumlusu kaydedildi
- [ ] Kesinti/değişiklik bildirim kanalı anlaşıldı (e-posta/webhook)

İzin olmadan hiçbir kaynak (scraping dahil) bağlanmaz.

## 2. Teknik keşif

- [ ] Veri biçimi: JSON / CSV / REST (sözleşmedeki biçimlerden biri mi?)
- [ ] Güncelleme sıklığı ve saati (nöbet devri saati kritik)
- [ ] `external_id` var mı, kalıcı mı?
- [ ] Zaman alanları offset içeriyor mu?
- [ ] İl/ilçe adlandırması (81 il listesiyle uyum)
- [ ] Örnek veri dosyası alındı

## 3. Profil oluşturma

```powershell
copy config\data_sources\example_official_source.yaml config\data_sources\<kaynak_id>.yaml
# field_mapping'i gerçek şemaya göre doldurun; enabled: false BIRAKIN.
```

Doğrulama:

```powershell
dart run tool/import_duty_pharmacies.dart status
$env:DUTY_IMPORT_API_URL="<ornek dosya yolu veya test ucu>"
dart run tool/import_duty_pharmacies.dart import --source <kaynak_id> --dry-run
```

Eşleme hataları satır satır raporlanır; `field_mapping` düzeltilerek
tekrarlanır.

## 4. Pilot şehir testi

- [ ] Tek bir il ile sınırlı içe aktarma: `--city <İl> --dry-run`
- [ ] Kayıt sayısı, ilçe dağılımı ve koordinat kalitesi elle örneklenerek
      kaynakla karşılaştırıldı (en az 10 kayıt telefonla/harita ile doğrulandı)
- [ ] Staging Supabase projesine gerçek import yapıldı
- [ ] Uygulama staging yapılandırmasıyla pilot ilde test edildi
- [ ] `duplicate` ve `update` davranışı ikinci import ile doğrulandı

## 5. Canlıya alma

- [ ] Profil `enabled: true`
- [ ] Production ortam değişkenleri tanımlandı (URL/token)
- [ ] İlk tam import + `data_sync_logs` incelemesi
- [ ] Zamanlanmış senkron kuruldu (bkz. backend_production_setup.md §7)
- [ ] "Veri Durumu" ekranında kaynak ve tazelik doğru görünüyor

## 6. Hatalı veri yönetimi

- Satır hataları `data_sync_logs.error_message` + CLI çıktısında;
  kaynak sahibine örnekleriyle raporlanır.
- Kullanıcı raporları (`pharmacy_reports`) haftalık gözden geçirilir;
  sistematik hata varsa kaynak sahibiyle paylaşılır.
- Tek kayıt düzeltmesi Studio üzerinden yapılabilir; kalıcı çözüm her zaman
  kaynakta düzeltmedir.

## 7. Kesinti planı

- Kaynak kesintisinde mevcut veri SİLİNMEZ; uygulama "eski olabilir"
  uyarısıyla son doğrulanmış veriyi göstermeye devam eder.
- 24 saati aşan kesintide: uygulama içi duyuru metni + kaynak sahibiyle
  iletişim. Ayrıntı: [incident_response.md](incident_response.md).
