# Gizlilik Politikası — Nöbetçi Eczanem

Yürürlük tarihi: 1 Ağustos 2026

**Yayıncı:** Mert Erdoğan Yıldırım (bağımsız geliştirici)
**İletişim:** tolbiyy@gmail.com

Bu politika, Nöbetçi Eczanem mobil uygulamasının bugünkü davranışını
yansıtır; toplanmayan hiçbir veri toplanıyormuş gibi yazılmamıştır.

## Hangi verileri işleriz?

**Konum (isteğe bağlı).** Konum izni verirseniz konumunuz, yalnızca
cihazınız üzerinde en yakın eczaneleri sıralamak ve mesafeleri hesaplamak
için kullanılır. Konumunuz:
- Sunucularımıza gönderilmez,
- Kalıcı olarak saklanmaz,
- Üçüncü taraflarla paylaşılmaz.

Tek istisna: bir eczane için "bilgi hatası bildir" formunda **siz açıkça
işaretlerseniz**, o anki yaklaşık konumunuz bildirimle birlikte sunucuya
gönderilir ve yalnızca bildirimin yerinde doğrulanması için kullanılır.
Konum izni vermeseniz de uygulama şehir seçerek tam işlevle çalışır.

**Bölge tercihi ve favoriler.** Seçtiğiniz il/ilçe, favori eczaneleriniz,
tema ve bildirim tercihleri yalnızca cihazınızda saklanır; hesabınıza veya
kimliğinize bağlanmaz.

**Bilgi hatası bildirimleri.** Bildirim türü, isteğe bağlı serbest metin
açıklamanız ve bildirim zamanı, veri kalitesini iyileştirmek amacıyla
sunucuya iletilir. Açıklama alanına ad, telefon gibi kişisel veriler
yazmamanızı rica ederiz; yazılan içerik yalnızca bildirimin incelenmesi
için kullanılır.

**Anonim istemci anahtarı.** Bildirim gönderirken, kötüye kullanımı (aynı
kaynaktan çok sayıda bildirim) engellemek için cihazınızda rastgele üretilen
ve **her gün yenilenen** kısa ömürlü bir anahtar bildirime eklenir. Bu
anahtar kimliğinizle ilişkilendirilemez, kalıcı bir cihaz parmak izi
değildir ve yalnızca bildirim sıklığı sınırlaması için kullanılır.

**Hesap verisi.** Uygulama zorunlu hesap/üyelik istemez. (İleride isteğe
bağlı hesap özelliği eklenirse bu politika güncellenir.)

## Neleri TOPLAMAYIZ?
- Ad, soyad, telefon numarası, e-posta (hesap olmadan)
- Rehber, SMS, arama geçmişi
- Reklam kimliği; uygulamada reklam ve üçüncü taraf izleyici yoktur
- Kesin konum geçmişi
- Sağlık verisi: uygulama sizden hiçbir sağlık bilgisi istemez ve toplamaz

Toplanan hiçbir veri **reklam veya pazarlama amacıyla kullanılmaz** ve
satılmaz.

## Sunucu tarafında neler loglanır?

- **Loglanır:** veri içe aktarma özetleri (kayıt sayıları, hata sayıları,
  işlem zamanları) ve bildirim sıklığı sınırlaması için yukarıda açıklanan
  günlük anahtar.
- **Loglanmaz:** kesin konumunuz, telefon numaranız, cihaz kimliğiniz,
  favorileriniz ve gezinme davranışınız.

## Üçüncü taraf servisler
- **İzmir Büyükşehir Belediyesi Açık Veri API'si:** İzmir nöbetçi eczane
  adları, adresleri, telefonları, nöbet bölgeleri ve koordinatları belediyenin
  anonim erişilebilen resmî Açık Veri API'sinden alınır. İstek herhangi bir
  kullanıcı konumu veya hesap bilgisi içermez; ancak IP adresi ve standart
  bağlantı bilgileri teknik olarak belediye sunucusuna iletilebilir.
  https://www.izmir.bel.tr/tr/Projeler/acik-veri-portali/2629/4
- **Harita karoları:** Harita görüntüleri OpenStreetMap tabanlı bir karo
  sunucusundan yüklenir; bu sırada IP adresiniz ve istenen harita bölgesi
  teknik zorunluluk olarak karo sağlayıcısına iletilir. Ayrıntı için
  OpenStreetMap Vakfı gizlilik politikasına bakabilirsiniz:
  https://osmfoundation.org/wiki/Privacy_Policy
- **Backend (Supabase):** Kullanıcı açıkça "bilgi hatası bildir" işlemini
  gönderirse bildirim Supabase üzerinde barındırılan backend'e iletilir.
  Nöbetçi eczane listesi Supabase'den alınmaz; sunucu erişimi satır düzeyi
  güvenlik (RLS) politikalarıyla sınırlandırılmıştır.
  Supabase gizlilik politikası: https://supabase.com/privacy

## Veri güvenliği
Tüm ağ trafiği HTTPS ile şifrelenir. Sunucu erişimi satır düzeyi güvenlik
(RLS) politikalarıyla sınırlandırılmıştır; yönetici işlemleri kimlik
doğrulama ve rol denetiminden geçer.

## Çocukların gizliliği
Uygulama özel olarak çocuklara yönelik değildir ve çocuklardan bilerek veri
toplamaz.

## Sağlık uyarısı
Uygulama bir sağlık hizmeti veya acil servis DEĞİLDİR; nöbet bilgileri
değişebilir. Yola çıkmadan önce eczaneyi telefonla doğrulayın. Acil
durumlarda 112'yi arayın.

## Verilerinizin silinmesi
Gönderdiğiniz bildirimlerin silinmesini talep etmek için
**tolbiyy@gmail.com** adresine, bildirimi gönderdiğiniz yaklaşık
tarih ve eczane adıyla birlikte e-posta gönderin. Talebiniz en geç 30 gün
içinde sonuçlandırılır. (Bildirimler kimliğinizle ilişkilendirilmediği için
eşleştirme bu bilgilerle yapılır.)

## Değişiklikler
Bu politika değiştiğinde güncel sürüm aynı adreste yayımlanır ve yürürlük
tarihi güncellenir.

## İletişim
Gizlilikle ilgili tüm sorular için: **tolbiyy@gmail.com**
