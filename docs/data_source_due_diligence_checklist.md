# Veri Kaynağı Due Diligence Kontrol Listesi

Bir kaynak "bağlanabilir" sayılmadan önce bu listenin tamamı yanıtlanır ve
sonuç `config/data_sources/<kaynak>.yaml` profil dosyasının başına not düşülür.
Tek bir "Hayır/Bilinmiyor" yanıtı kaynağı otomatik elemez; ancak **1-3. maddeler
"Evet" olmadan production'a bağlanamaz.**

## A. Yasal ve kurumsal

| # | Soru | Evet/Hayır | Kanıt/Not |
|---|---|---|---|
| 1 | Kaynak resmî mi? (belediye, eczacı odası, kamu kurumu veya yetkili sağlayıcı) | | |
| 2 | Yazılı kullanım/yeniden yayınlama izni alındı mı? | | izin belgesinin tarihi ve saklandığı yer |
| 3 | Lisans/koşullar açık ve uygulamanın kullanımıyla uyumlu mu? | | |
| 4 | Kaynak attribution (kaynak gösterme) istiyor mu? İstenen metin ne? | | |
| 5 | Kullanım sınırı (istek/gün, kayıt sayısı, önbellekleme kısıtı) var mı? | | |
| 6 | Ticari kullanım şartı/ücret var mı? | | |

## B. Veri içeriği

| # | Soru | Evet/Hayır | Not |
|---|---|---|---|
| 7 | Kişisel veri içeriyor mu? (içeriyorsa hangi alanlar; KVKK değerlendirmesi şart) | | |
| 8 | Nöbet başlangıç/bitiş zamanları timezone bilgisi içeriyor mu? | | |
| 9 | Eczane için kalıcı kimlik (ID) var mı? | | |
| 10 | İl ve ilçe alanları standart mı? (bilinmeyen bölge oranı ölçülmeli) | | |
| 11 | Telefon/koordinat doluluk oranı kabul edilebilir mi? (ölçüm: kalite raporu) | | |

## C. Operasyon

| # | Soru | Evet/Hayır | Not |
|---|---|---|---|
| 12 | Güncelleme sıklığı belirtilmiş ve gecikme ölçülebilir mi? | | |
| 13 | Geçmişe dönük düzeltme mekanizması var mı? (yanlış nöbet düzeltilirse nasıl yansır) | | |
| 14 | Veri kesintileri bildiriliyor mu? (kanal ve SLA) | | |
| 15 | Hata bildirim kanalı tanımlı mı? (e-posta/telefon + beklenen yanıt süresi) | | |
| 16 | Şema değişiklikleri önceden duyuruluyor mu? | | |

## D. Teknik doğrulama (kaynak bağlanmadan önce zorunlu)

- [ ] Örnek veri `dart run tool/import_duty_pharmacies.dart validate` ile
      hatasız geçti.
- [ ] `--dry-run` importta kayıt/duplicate/hata sayıları beklenen aralıkta.
- [ ] Alan eşlemesi `docs/data_source_mapping_template.yaml` üzerinden
      dolduruldu ve profile aktarıldı.
- [ ] Pilot plan hazırlandı: `docs/data_source_pilot_plan.md`.

## Karar

```text
Kaynak adı        :
Değerlendiren     :
Tarih             :
Karar             : UYGUN / KOŞULLU UYGUN / UYGUN DEĞİL
Koşullar/notlar   :
```
