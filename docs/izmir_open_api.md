# İzmir Büyükşehir Belediyesi Açık Veri entegrasyonu

Üretim nöbet listesi aşağıdaki resmî ve anonim endpoint'ten doğrudan okunur:

`GET https://openapi.izmir.bel.tr/api/ibb/nobetcieczaneler`

- Kimlik doğrulama gerektirmez ve JSON dizi döndürür.
- Kapsam yalnızca İzmir'dir; başka şehir istekleri ağa çıkmadan boş döner.
- `LokasyonX` canlı yanıtta enlem, `LokasyonY` boylamdır. Resmî PDF'deki
  eksen açıklamasıyla uyuşmazlık olduğu için istemci iki sıralamayı da İzmir
  koordinat zarfıyla doğrular.
- `Bolge`, idarî ilçe değil eczacı nöbet bölgesidir. İlçe filtresi açık bir
  eşleme tablosuyla uygulanır; modelde özgün belediye bölgesi gösterilir.
- API ayrı nöbet başlangıç/bitiş alanı sunmadığından `Tarih`, belediye
  listesinin 24 saatlik hizmet penceresi olarak ele alınır. Arayüz yola
  çıkmadan önce telefonla doğrulama uyarısını korur.
- Bozuk satırlar atlanır; dolu yanıtın hiçbir satırı okunamıyorsa olası şema
  değişikliği sessizce "sonuç yok" yapılmaz, sunucu hatası üretilir.

Resmî kaynaklar:

- Açık Veri Portalı: https://www.izmir.bel.tr/tr/Projeler/acik-veri-portali/2629/4
- Belediye API kullanım dokümanı:
  https://openfiles.izmir.bel.tr/111324/docs/ibbapi-WebServisKullanimDokumani_1.0.pdf
