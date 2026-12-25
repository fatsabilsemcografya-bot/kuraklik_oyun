# Çağlar Boyunca Kuraklıklar (MÖ 1200 – Günümüz)

İlk Çağ'dan Günümüze küresel kuraklıkları, su mühendisliğini ve medeniyetlerin hayatta kalma mücadelesini konu alan **Godot 4 (3D Forward+)** tarihsel strateji ve macera oyunu.

## Özellikler
- **4 Tarihsel Kuraklık Çağı ve 12 Oynanabilir Karakter:**
  - **İlk Çağ (MÖ 1200 – MÖ 700):** İyonyalı Balıkçı Glaukos, Urartulu Taş ve Kanal Ustası Argişti, Hititli Yönetici Туdhaliya
  - **Orta Çağ (MS 800 – 1300):** Selçuklu Su Nazırı Sungur Bey, Maya Gökbilimcisi Itzamna, Endülüslü Su Mühendisi İbn Bassal
  - **Yeni Çağ (1550 – 1900):** Osmanlı Kadısı Mahmud Efendi, Anadolu Tohum Koruyucusu Elif Ana, Buhar ve Su Mühendisi Hasan Bey
  - **Günümüz (2000 – Gelecek):** İklim Kriz Yöneticisi Dr. Deniz, Rejeneratif Tarım Mühendisi Başak, Tuzdan Arındırma Uzmanı Kaan
- **3D Yaşayan Yerleşimler:** Konaklama Mahallesi, Çalışma Sahası, Canlı Pazar ve Pazarlık Meydanı, Toplumsal Meydan ve medeniyete özgü hareketli NPC'ler.
- **Oynanış Mekanikleri:**
  - `WASD` veya `Sol Tık` ile akıcı 3. şahıs hareket ve `SpringArm3D` kamera
  - Fare + Klavye destekli **Balık Tutma** mini-oyunu
  - Kuraklığa dayanıklı **Tarla İşleme & Ürün Seçimi** (ekim, sulama, hasat)
  - **Dinamik Kuraklık Pazarı:** Ürün fiyatlandırma, NPC müşteri teklifleri ve pazarlık
  - **4×5 Grid Envanter & 4×4 Ev Sandığı / Ev Stoğu** (pasif kuraklık koruması)
  - **2 Turlu Stratejik İkili Diyaloglar** ve tarihsel soy zinciri (başarısız olan karakterlerin tarihten silinmesi)
  - **Kişiye özel hikâye:** her karakterin görev sırası, ek görevi, soruları ve sokak konuşmaları farklıdır (`scripts/CharacterStories.gd`)
  - **Risk sayacı:** riskli kararın telafisi yoktur; 3 riskli karar alan karakter tarihten silinir
  - **Serbest Alan:** ana menüden açılan süresiz, görevsiz gezinti modu

## Yaşayan şehirler, pazar, iş simülasyonu ve gece-gündüz

- **12 ayrı mimari:** Her şehrin evleri, anıtı, iş sahası, yolu, ağaçları ve sokak eşyaları kendi dönemine göredir (`scripts/EraArchitecture.gd`).
- **Farklı kişiler:** Görev kişileri şehre dağılmıştır: çiftçi tarlada, muhafız kavşakta, tüccar pazarda, usta iş sahasında, mahalle büyüğü evlerin arasında. Yeni kişiler, sorular, iş adımları ve esnaf `scripts/ExtraStories.gd` dosyasındadır; metin eklemek için yalnız bu dosyayı düzenlemek yeter.
- **İş simülasyonu:** İş sahası, su kaynağı ve üretim tezgâhında işin nasıl yapılacağını oyuncu seçer. Yanlış karar 8 puan su, gıda ya da düzen götürür; görev ödülü doğru karar oranına göre verilir (`scripts/SimWindow.gd`).
- **Pazar:** Altı tezgâhın başında birer satıcı vardır; sohbet, pazarlık ve alışveriş yapılır. Alınan yiyecek ve içecek yeme/içme sahnesinde tüketilir.
- **Gece-gündüz:** Bir gün 5 dakikadır (`scripts/DayNight.gd`, `DAY_SECONDS`). Gündüz su daha hızlı tükenir; gece fenerler ve pencereler yanar, köylülerin bir kısmı evine çekilir.
- **Yol bulma:** Tıklayınca karakter engellerin çevresinden dolaşır (`scripts/CityPaths.gd`).

### Mimari kaynaklar

- Hitit: https://worldhistory.org/image/10313 , https://world-archaeology.com/features/bogazkoy-hattusa
- Urartu: https://www.worldhistory.org/urartu/
- Maya: https://www.penn.museum/sites/expedition?p=5191 , https://en.wikipedia.org/wiki/Roof_comb
- Selçuklu: https://muslimheritage.com/seljuk-mausoleum/ , https://archnet.org/sites/2044
- Endülüs: https://www.wikipedia.org/wiki/Moorish_architecture
- Osmanlı evi: https://ktb.gov.tr/EN-117798/turkish-houses.html
- Anadolu kerpiç evi: https://www.mdpi.com/2073-445X/14/7/1463
- Anadolu istasyonları: https://dergipark.org.tr/en/download/article-file/619385
- Sünger şehir ve yeşil çatı: https://www.voanews.com/a/sponges-urban-forests-air-corridors-nature-cools-cities/4045548.html
- Deniz suyu arıtma tesisi: https://pmc.ncbi.nlm.nih.gov/articles/PMC7920052

## Çalıştırma
- **Godot Engine 4.x (4.7+ önerilir)** ile `project.godot` dosyasını açarak veya Windows üzerinde `OYUNU_BASLAT.bat` betiğini çalıştırarak doğrudan başlatabilirsiniz.
- Ayrıntılı tasarım dokümanı için: [OYUN_TASARIM_BELGESI.md](OYUN_TASARIM_BELGESI.md)

## Test Ekranı (oyuna ekleme yapma)
`TEST_EKRANI.bat` dosyasını çalıştırın (veya Godot'da `scenes/TestEkrani.tscn` sahnesini açıp `F6`).
- **Sol panel:** ağaç, bina, eşya, insan ve yapı seçin; adını, sözünü, yönünü ve boyutunu değiştirin.
- **Sağ taraf:** değişiklikler oyunun canlı 3D önizlemesinde anında görünür. Haritaya tıklayarak ekleyin, sürükleyerek taşıyın.
- **Oyunda Dene:** seçili karakterle gerçek oyunu, eklemelerinizle birlikte sağ tarafta başlatır.
- **Yenile (F5):** `scripts/` veya `scenes/` içindeki bir dosya değişince düğme uyarı verir; basınca yeni kod yüklenir.
- Eklemeler her karakterin şehrine ayrı ayrı `data/ozel_eklemeler.json` dosyasına otomatik kaydedilir ve asıl oyunda da görünür. Oyunu dışa aktarırken (export) kaynak filtresine `data/*.json` ekleyin.

## Tarayıcı sürümü
`tools/web_yayin.sh`, oyunun tarayıcıda çalışan küçültülmüş kopyasını (~20 MB) derler; proje dosyalarını değiştirmez.
```bash
GODOT=<godot 4.7.2 yolu> SABLON=<web_nothreads_release.zip> tools/web_yayin.sh <çıktı klasörü>
```
Online oda kurma ve Test Ekranı yalnızca bilgisayar sürümünde vardır. Koda yeni bir emoji eklenirse `assets/fonts` altındaki yazı tiplerine de eklenmelidir.
