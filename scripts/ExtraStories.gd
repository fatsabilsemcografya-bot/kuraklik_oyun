extends RefCounted

## Her karakterin ek kişileri, keşif görevi, ikinci ek görevi, iş simülasyonu ve pazar esnafı.
## Yeni içerik eklemek için yalnızca bu dosyayı düzenlemek yeterlidir.
##
## kisi  : [soru, [doğru söz, yanıt, kazanç türü], [orta söz, yanıt], [yanlış söz, yanıt, kaybedilen]]
##         sıra: tüccar (pazar), usta (iş sahası), mahalle büyüğü (ev mahallesi)
## kesif : [ipucu, işaret adı, bitiş başlığı, bitiş metni]   (şehirde 3 işaret bulunur)
## ek2   : [eylem, adet, ipucu, başlık, metin]
## is    : [iş adı, parça türü, [soru, [doğru iş, sonuç], [yanlış iş, sonuç, kaybedilen], [yanlış iş, sonuç, kaybedilen]] x3]
## esnaf : pazardaki 6 tezgâhın sahibi [ad, meslek]

const CharacterStories = preload("res://scripts/CharacterStories.gd")

const PEOPLE_IDS := ["npc_tuccar", "npc_usta", "npc_buyuk"]
const PEOPLE_PLACES := ["pazar yerinde", "çalışma sahasında", "ev mahallesinde"]
const PEOPLE_VILLAGER_INDEX := [1, 2, 5]

const DATA := {
	"ionian_fisherman": {
		"kisi": [
			["Mısır gemisi buğday getirmiş ama kaptan yalnız amfora karşılığı veriyor. Amforalar boşalırsa suyu neyle taşırız?", ["Yarısını verelim, kalan amforalarla suyu iki seferde taşıyalım.", "Hem buğday geldi hem su kesilmedi!", "gida"], ["Bekleyelim, belki kaptan fiyat düşürür.", "Biraz düştü ama buğdayın bir kısmı başkasına gitti."], ["Bütün amforaları ver, buğday her şeyden önemli.", "Buğday var ama su taşıyacak kap kalmadı.", "water"]],
			["İskelenin ayakları çürümüş, ama ağlar bugün atılmalı. Önce hangisi?", ["Çürük ayakları bugün değiştirelim, ağları akşam atalım.", "İskele sağlam; akşam ağları güvenle attık.", "duzen"], ["İskeleye az kişi çıkalım, idare eder.", "Dayandı ama av yarım kaldı."], ["Boş ver iskeleyi, herkes yüklensin.", "İskele çöktü, günün avı denize döküldü!", "food"]],
			["Torunlarım deniz suyunu kaynatıp içmek istiyor evladım. Olur mu?", ["Buharını soğuk kapakta toplayın; damlayan su tatlıdır.", "Kapaktan tatlı su damladı, çocuklar şaştı kaldı!", "su"], ["Şimdilik bizim testiden alın.", "Bugünü kurtardık, yarın yine isteriz."], ["Kaynayan su temizdir, içsinler.", "Tuz daha da koyulaştı, çocuklar hastalandı.", "order"]]],
		"kesif": ["Kıyıdaki tatlı su sızıntılarını ara: şehirde 3 işareti bul.", "Tatlı su sızıntısı", "Üç Sızıntı Bulundu", "Kaya diplerindeki sızıntıları işaretledin; kadınlar artık testileri şafakta orada dolduruyor."],
		"ek2": ["uretim", 1, "Yakaladığın balık bozulmasın: Üretim Tezgâhı'nda 1 kez balık tuzla.", "Balıklar Tuza Yattı", "Tuzlanan balık haftalarca dayanacak; Miletos'un kışlık azığı hazır."],
		"is": ["Ağ ve İskele İşi", "ahsap",
			["Ağı hangi derinliğe indireceksin? Kıyıdaki su çok ısındı.", ["Serin, derin suya", "Balıklar serin suya çekilmişti; ağ ağırlaştı."], ["Kıyıdaki sığ suya", "Sıcak suda balık yok. Ağ boş çıktı, azık harcandı.", "food"], ["Rastgele bir yere at", "Ağ kayalara takılıp yırtıldı.", "food"]],
			["Ağda küçük yavru balıklar da var. Ne yapacaksın?", ["Yavruları denize geri bırak", "Gelecek ayın balığını kurtardın."], ["Hepsini al", "Bugün çok, yarın hiç. Koy boşalıyor.", "food"], ["Ağı olduğu gibi bırak", "Balıklar güneşte bozuldu.", "food"]],
			["Kaynak suyunu amforaya dolduruyorsun. Ağzını nasıl kapatacaksın?", ["Kil ve reçineyle mühürle", "Bir damla bile buharlaşmadı."], ["Açık bırak, zaten kısa yol", "Güneş suyun üçte birini içti.", "water"], ["Balık koyduğun bezle kapat", "Su koktu, dökmek zorunda kaldın.", "water"]]],
		"esnaf": [["Balıkçı Myron", "balik"], ["Değirmenci Phaidra", "tahil"], ["Saka Leukon", "su"], ["Tohumcu Melissa", "tohum"], ["Duvarcı Eupalinos", "yapi"], ["Demirci Kallias", "alet"]]
	},
	"urartian_craftsman": {
		"kisi": [
			["Asur tüccarı bakırımıza iki kat veriyor. Ama kanal keskileri için de bakır lazım.", ["Önce keskilere yetecek bakırı ayır, artanı sat.", "Keskiler döküldü, kasaya da para girdi.", "para"], ["Hiç satmayalım, ambarda dursun.", "Bakır duruyor ama tahıl alacak para yok."], ["Hepsini sat, fırsat bu.", "Taşçılar keskisiz kaldı, kanal durdu.", "water"]],
			["Ocaktan kopan blok yamuk çıktı usta. Kanala koyalım mı?", ["Yüzünü yeniden yontup düzelt.", "Taş yerine öyle oturdu ki araya bıçak girmez.", "su"], ["Onu duvarın üst sırasında kullan.", "İdare eder, ama göze batıyor."], ["Koy gitsin, harç kapatır.", "Yamuk taş kaydı, kanal o gece su kaçırdı.", "water"]],
			["Kanal bizim mahalleyi atlıyor oğlum. Yaşlılar göle kadar yürüyor.", ["Ana kanaldan mahalleye ince bir kol açarım.", "Kapımızın önünde su sesi! Haldi seni korusun.", "duzen"], ["Gençler sırayla su taşısın.", "Taşıyorlar ama yoruldular."], ["Kanalın yolu bellidir, değişmez.", "Mahalle küstü, işçiler şantiyeye gelmedi.", "order"]]],
		"kesif": ["Menua Kanalı'ndaki kaçakları bul: şehirde 3 işareti kontrol et.", "Kanal kaçağı", "Üç Kaçak İşaretlendi", "Islak toprağı izleyip kaçakları buldun. Kireç harcı nereye gidecek, artık belli."],
		"ek2": ["satis", 1, "Taş ocağının tahılı bitti: Pazar Tezgâhında 1 ürün satıp işçilere azık parası bul.", "Azık Parası Hazır", "Sattığın malın parasıyla taşçılara üç günlük ekmek alındı."],
		"is": ["Menua Kanalı Taş İşçiliği", "tas",
			["Kayadan blok koparacaksın. Nasıl?", ["Kuru ahşap kamaları çatlağa çak, ıslatıp şişir", "Şişen ahşap kayayı dümdüz ayırdı."], ["Balyozla rastgele vur", "Kaya parçalandı, işçiler boşa yoruldu.", "food"], ["Kayayı ateşle iyice kızdırıp bırak", "Taş çatladı, kullanılmaz hale geldi.", "order"]],
			["Kanalın eğimini ne kadar vereceksin?", ["Çok hafif, sürekli bir eğim", "Su ne taştı ne durdu, yürür gibi aktı."], ["Dik bir eğim, hızlı gelsin", "Hızlı su yatağı oydu, kanal yarıldı.", "water"], ["Dümdüz olsun", "Su durdu ve yosun tuttu.", "water"]],
			["Taşların arasını neyle dolduracaksın?", ["Kireç harcı ve ince çakıl", "Derzler taş gibi dondu."], ["Kuru toprakla", "İlk su toprağı alıp götürdü.", "water"], ["Boş kalsın, taş taşa yeter", "Su aralardan sızdı.", "water"]]],
		"esnaf": [["Gölcü Artasari", "balik"], ["Arpacı Şarduri", "tahil"], ["Saka Nunuli", "su"], ["Fidancı Zabaha", "tohum"], ["Taşçı Aramu", "yapi"], ["Tunççu Menua", "alet"]]
	},
	"hittite_ruler": {
		"kisi": [
			["Kralım, Ugarit'ten tahıl gelebilir ama karşılığında gümüş istiyorlar. Hazine azalıyor.", ["Gümüşün yarısını peşin, yarısını teslimde ver.", "Kervan sapasağlam geldi; hile yapamadılar.", "gida"], ["Gümüş yerine kumaş teklif et.", "Biraz tahıl aldık, fazlasını vermediler."], ["Hepsini peşin ver, acele etsinler.", "Kervan yolda 'kayboldu'. Ne gümüş var ne tahıl.", "food"]],
			["Silonun üstünü kapatıyoruz. Toprak mı serelim, açık mı bırakalım efendim?", ["Samanla ört, üstüne kalın toprak bas, hava girmesin.", "Havasız kalan arpa yıllarca bozulmaz.", "gida"], ["Yalnız hasır örtün.", "Bir kısmı nem aldı ama çoğu sağlam."], ["Açık bırakın, tahıl nefes alsın.", "Kuşlar ve fareler bayram etti.", "food"]],
			["Oğlum, saray sofrasında üç çeşit yemek varken mahallede çocuk ağlıyor.", ["Bugünden sonra saray mutfağı mahalleye de pişirecek.", "Kazanlar meydana indi. Halk sana yine kral dedi.", "duzen"], ["Artanları gönderirim.", "Artan az geldi ama hiç yoktan iyi."], ["Saray sofrası devletin şanıdır.", "Söz bütün şehre yayıldı, kapıda homurtu var.", "order"]]],
		"kesif": ["Gizli tahıl çukurlarını denetle: şehirde 3 işareti bul.", "Mühürlü tahıl çukuru", "Üç Çukur Sayıldı", "Mühürleri kontrol ettin. Tabletteki sayı ile çukurdaki tahıl birbirini tutuyor."],
		"ek2": ["hasat", 1, "Kral da saban tutar: Tarla Sahası'nda bir ürün ek, sula ve hasat et.", "Kralın Hasadı", "Halk, kralın ilk başağı kendi eliyle biçtiğini gördü."],
		"is": ["Yeraltı Silosu", "tas",
			["Silo çukurunun duvarını neyle kaplatacaksın?", ["Taş döşeyip kille sıva", "Çukur kupkuru kaldı."], ["Olduğu gibi toprak kalsın", "Toprağın nemi tahılı küflendirdi.", "food"], ["Taze ahşapla kapla", "Ahşap kurtlandı, tahıla geçti.", "food"]],
			["Yeni gelen arpa hâlâ nemli. Ne emredersin?", ["Damlara serip kuruyana dek bekletin", "Kuru arpa, uzun ömür."], ["Hemen siloya doldurun", "Nemli arpa kızıştı ve bozuldu.", "food"], ["Üstüne su serpip temizleyin", "Hem su gitti hem arpa çimlendi.", "water"]],
			["Dağıtım başlıyor. Kime nasıl verilecek?", ["Hane nüfusuna göre, tablete yazarak", "Kimse hakkından fazlasını alamadı."], ["İlk gelen alsın", "Güçlüler öne geçti, kavga çıktı.", "order"], ["Önce saray akrabaları", "Öfkeli bir kalabalık kapıya dayandı.", "order"]]],
		"esnaf": [["Balıkçı Zuwa", "balik"], ["Ambarcı Hapati", "tahil"], ["Saka Annitti", "su"], ["Ekinci Kupapa", "tohum"], ["Kerpiççi Zidanta", "yapi"], ["Mühürcü Tudhal", "alet"]]
	},
	"seljuk_warden": {
		"kisi": [
			["Kervanım yüz deve, hanın suyu elli deveye yeter Beyim. Ne buyurursun?", ["İki kafile halinde gelin; biri içerken öbürü dinlensin.", "Develer sıraya girdi, kimse susuz kalmadı.", "duzen"], ["Yarısı bir sonraki hana yürüsün.", "Yorgun gittiler ama vardılar."], ["Hepsini birden sula, müşteridir.", "Sarnıç bir gecede boşaldı.", "water"]],
			["Tünelin dibinde hava ağırlaştı, kandil sönüyor. Kazmaya devam mı?", ["Dur! Önce yeni bir havalandırma bacası açalım.", "Baca açıldı, kandil yeniden yandı. Can kurtuldu.", "su"], ["Kısa kısa inip çıkalım.", "Yavaş ama kazasız ilerliyoruz."], ["Suya az kaldı, devam!", "İki usta bayıldı, tünel kapandı.", "order"]],
			["Bacılar halı dokuyup satıyor. Kazançla ne yapsak hayırlı olur?", ["Kuyusu kuruyan köylere tulum alın.", "Yüz tulum su yola çıktı bile.", "su"], ["Biriktirin, kış uzun.", "Sandıkta duruyor, bakalım."], ["Hanın kapısını süslesinler.", "Kapı güzel oldu ama çocuklar susuz.", "water"]]],
		"kesif": ["Kehriz bacalarını dinle: şehirde 3 işareti kontrol et.", "Kehriz bacası", "Üç Baca Temizlendi", "Bacalardan taş atıp sesi dinledin. Tıkanan yer bulundu, su yeniden yürüdü."],
		"ek2": ["satis", 1, "Vakfa akçe lazım: Pazar Tezgâhında 1 ürün sat.", "Vakıf Kesesi Doldu", "Satışın geliri kehriz işçilerinin yevmiyesine yazıldı."],
		"is": ["Kehriz Kazısı", "kuyu",
			["İlk kuyuyu nereye açacaksın?", ["Dağ eteğine, yeşil otların bittiği yere", "Otların kökü suyu gösterdi; kuyu suya değdi."], ["Hanın hemen önüne", "Otuz arşın kazıldı, kuru çıktı.", "food"], ["En yüksek tepeye", "Kayaya denk geldiniz, kazmalar kırıldı.", "food"]],
			["Tünel tavanı ufalanıyor. Ne yaparsın?", ["Pişmiş toprak halkalarla destekle", "Halkalar tavanı omuzladı."], ["Daha hızlı kaz, çökmeden bitsin", "Göçük oldu, su yolu kapandı.", "water"], ["Tavanı suyla ıslat", "Islanan toprak çamur olup aktı.", "water"]],
			["Su göründü! Hana nasıl varacak?", ["Kapalı tünelden, güneş görmeden", "Buz gibi su eksilmeden vardı."], ["Açık arkla yüzeyden", "Yarısı yolda buhar oldu.", "water"], ["Develerle tulum tulum", "Develer yoruldu, azık tükendi.", "food"]]],
		"esnaf": [["Balıkçı Balaban", "balik"], ["Zahireci Alâeddin", "tahil"], ["Saka İsfendiyar", "su"], ["Aktar Terken Bacı", "tohum"], ["Neccar Yusuf", "yapi"], ["Bakırcı Ahî Evran", "alet"]]
	},
	"maya_astronomer": {
		"kisi": [
			["Yeşim karşılığında kıyıdan tuz ve balık alabilirim. Ama yeşim tapınağın.", ["Tapınağa danış, yalnız törende kullanılmayanı ver.", "Rahipler razı oldu; tuz ve balık geldi.", "gida"], ["Yeşim yerine kakao teklif et.", "Biraz balık aldık."], ["Gizlice al, kimse fark etmez.", "Fark ettiler! Tapınak pazarı kapattı.", "order"]],
			["Sarnıcın sıvası çatladı. Kireç yakmak için ağaç kesmem gerek, orman azaldı.", ["Kurumuş dalları topla, yaşayan ağaca dokunma.", "Az ama yeter; çatlak kapandı, orman kaldı.", "su"], ["Çamurla kapat.", "Bir süre tutar."], ["En yakın ağaçları kes.", "Çıplak yamaçtan akan toprak sarnıcı doldurdu.", "water"]],
			["Büyükannem yağmurdan önce karıncalar yukarı taşınır derdi. Yıldızlar ne diyor?", ["İkisini birlikte deftere yazalım, hangisi tutarsa öğreniriz.", "Karıncalar da yıldızlar da haklı çıktı!", "duzen"], ["Güzel bir söz, nine.", "Gülümsedi ama kırıldı biraz."], ["Karınca ne bilir, ben gökbilimciyim.", "Köylüler sana artık bir şey anlatmıyor.", "order"]]],
		"kesif": ["Unutulmuş chultun sarnıçlarını ara: şehirde 3 işareti bul.", "Eski chultun", "Üç Chultun Açıldı", "Kapakları otlar örtmüştü. Temizlenince her biri bir köyü bir ay idare edecek kadar büyük çıktı."],
		"ek2": ["uretim", 1, "Bilgini kayda geçir: Üretim Tezgâhı'nda 1 kez su çizelgesi hazırla.", "Çizelge Tamam", "Yağmur günlerini gösteren çizelge bütün teraslara dağıtıldı."],
		"is": ["Chultun Sarnıcı", "kuyu",
			["Kayaya oyduğun haznenin biçimi nasıl olsun?", ["Dar ağızlı, geniş karınlı şişe gibi", "Dar ağızdan az buhar, geniş karında çok su."], ["Geniş ağızlı düz bir havuz", "Güneş suyu bir haftada içti.", "water"], ["İnce uzun bir yarık", "Çok az su tuttu, emek boşa gitti.", "food"]],
			["Duvarın su sızdırmaması için ne yapacaksın?", ["Kireç sıvasını kat kat sür, her katı kurut", "Hazne taş gibi parladı."], ["Yaş sıvanın üstüne hemen su doldur", "Sıva suya karıştı.", "water"], ["Yaprakla kapla", "Yapraklar çürüdü, su koktu.", "water"]],
			["Yağmur suyu hazneye nasıl gelecek?", ["Eğimli sıvalı avludan, süzgeç taşından geçerek", "Temiz su, ilk çisentide aktı."], ["Doğrudan tarladan", "Çamur hazneyi doldurdu.", "water"], ["Elle taşıyarak", "Köylüler tarlayı bıraktı, hasat gecikti.", "food"]]],
		"esnaf": [["Balıkçı Kaan-Ha", "balik"], ["Mısırcı Ixmucane", "tahil"], ["Saka Yum Chac", "su"], ["Tohumcu Ix Kan", "tohum"], ["Kireççi Hun Batz", "yapi"], ["Obsidyen Ustası Kinich", "alet"]]
	},
	"andalusian_engineer": {
		"kisi": [
			["Şehre buz satan bir tüccar geldi; dağdan indirmiş. Pahalı ama suyu temiz. Alalım mı?", ["Yalnız hastane için alalım.", "Hastalar serinledi, kese boşalmadı.", "duzen"], ["Fiyat düşsün diye bekleyelim.", "Düştü... çünkü yarısı eridi."], ["Hepsini alıp havuza dökelim.", "Güzel göründü, akşama eridi gitti. Para da.", "water"]],
			["Çarkın kovaları ağır, mil gıcırdıyor. Zeytinyağı mı süreyim, kova mı eksilteyim?", ["Mili yağla, kovaları da eşit aralıkla yeniden diz.", "Çark tüy gibi döndü, su iki katına çıktı.", "su"], ["Yalnız yağla.", "Ses kesildi, su aynı."], ["Daha büyük kova tak.", "Mil kırıldı, çark durdu!", "water"]],
			["Avlumdaki kuyu acılaştı mühendis evladım. Çiçeklerim küstü.", ["Kuyuyu bir hafta dinlendir, yağmur suyunu avludan ona akıtalım.", "Kuyu tatlandı, yaseminler açtı!", "su"], ["Çeşmeden taşı biraz.", "Taşıyorum ama belim tutuldu."], ["Daha derine in, su çoğalır.", "Derinden tuzlu su geldi, kuyu gitti.", "water"]]],
		"kesif": ["Su nöbeti saatlerini denetle: şehirde 3 işareti bul.", "Su saati", "Üç Saat Ayarlandı", "Tas saatleri aynı anda dolup boşalıyor. Nöbet kavgası bitti."],
		"ek2": ["ekim", 1, "Bahçıvana örnek ol: Tarla Sahası'na az su isteyen bir ürün ek.", "Deneme Bahçesi Kuruldu", "Ektiğin parsel, İbn Bassal'ın tarım kitabında bir sayfa oldu."],
		"is": ["Noria Su Dolabı", "ahsap",
			["Çarkı nehrin neresine kuracaksın?", ["Akıntının dar ve hızlı yerine", "Nehir çarkı kendi kendine döndürdü."], ["Durgun kıyıya", "Çark kıpırdamadı, işçilik boşa gitti.", "food"], ["Nehrin tam ortasına", "Sel önce çarkı aldı.", "water"]],
			["Kovaları ne yöne eğeceksin?", ["Yukarıda boşalacak şekilde hafif eğik", "Su tam oluğa döküldü."], ["Düz tak", "Su nehre geri döküldü.", "water"], ["Aşağı bakacak şekilde", "Kovalar hiç dolmadı.", "water"]],
			["Tarlaya giden oluk yolda su kaybediyor. Ne yaparsın?", ["İçini zift ve kireçle sıva, üstünü ört", "Tek damla kaçmadı."], ["Oluğu genişlet", "Geniş yüzeyden daha çok buhar oldu.", "water"], ["Suyu geceye kadar kapat", "Fidanlar öğle sıcağında yandı.", "food"]]],
		"esnaf": [["Balıkçı Safvan", "balik"], ["Fırıncı Leyla", "tahil"], ["Saka Hişam", "su"], ["Fidancı İbn Bassal'ın Kızı Nur", "tohum"], ["Alçı Ustası Harun", "yapi"], ["Usturlapçı Meryem", "alet"]]
	},
	"ottoman_kadi": {
		"kisi": [
			["Kadı Efendi, un pahalı çünkü değirmenci pahalı. Bana kızma!", ["Değirmenciyle seni birlikte dinleyip ortak bir narh koyayım.", "İki taraf da makul fiyatta anlaştı.", "gida"], ["Bu ay fiyatı artırma yeter.", "Artırmadı ama düşürmedi de."], ["Dükkânını kapatın!", "Çarşıda un kalmadı, kuyruk uzadı.", "food"]],
			["Künkler patlamış, su sokağa akıyor. Bütün mahallenin suyunu kesmem lazım.", ["Bir gün önceden tellal çıkar, herkes testisini doldursun, sonra kes.", "Mahalle hazırdı, tamir yarım günde bitti.", "su"], ["Gece kesip gündüz aç.", "İki gece sürdü ama oldu."], ["Kesme, akarken tamir et.", "Çamurda künk oturmadı, su üç gün daha aktı.", "water"]],
			["Kadı oğlum, komşum aç ama utancından söylemiyor. Ne yapmalı?", ["Zimem defterini gizlice kapatalım; kimin ödediği bilinmesin.", "Bakkal borcu sildi, komşunun yüzü güldü.", "duzen"], ["Kapısına bir tas çorba bırak.", "Çorbayı aldı, sessizce ağladı."], ["Mahkemeye gelip yardım istesin.", "Utandı, mahalleyi terk etti.", "order"]]],
		"kesif": ["İstifçilerin gizli mahzenlerini bul: şehirde 3 işareti ara.", "Gizli mahzen", "Üç Mahzen Mühürlendi", "Un çuvalları deftere geçirildi ve narh fiyatından halka satıldı."],
		"ek2": ["sandik", 2, "Vakıf stoğuna örnek ol: Ev Sandığı'na çantandan 2 ürün koy.", "Vakıf Stoğu Büyüdü", "Kadının sandığa koyduğunu gören ahali de elindekini getirdi."],
		"is": ["Avarız Ambarı ve Terazi", "ahsap",
			["Ambara gelen çuvalları nasıl kabul edeceksin?", ["Her çuvalı tartıp ağzını açtırarak", "İki çuvalın dibinden kum çıktı; hile yakalandı."], ["Sayıp geçerek", "Kumlu çuvallar içeri girdi.", "food"], ["Yalnız tanıdık esnaftan alarak", "Öbür esnaf küstü, un gelmedi.", "order"]],
			["Çuvallar nereye dizilecek?", ["Duvardan uzak, ahşap ızgara üstüne", "Altından hava geçti, nem tutmadı."], ["Doğrudan taş zemine", "Alt sıra küflendi.", "food"], ["Kapının önüne, kolay olsun", "Gece hırsızlar kolayca götürdü.", "food"]],
			["İmaret kazanı kurulacak. Suyu nereden alacaksın?", ["Vakıf çeşmesinden, sırayla", "Hem kazan doldu hem mahalle suyunu aldı."], ["Hastanenin kuyusundan", "Hastalar susuz kaldı.", "water"], ["Caminin sarnıcını boşaltarak", "Cemaat ayağa kalktı.", "order"]]],
		"esnaf": [["Balıkçı Hristo", "balik"], ["Uncu Ali Ağa", "tahil"], ["Saka Bekir", "su"], ["Tohumcu Zeliha Kadın", "tohum"], ["Neccar Agop Usta", "yapi"], ["Kazancı Mehmed", "alet"]]
	},
	"anatolian_seedkeeper": {
		"kisi": [
			["Heybemde basma, iğne, kahve var. Sizde para yok bilirim. Neyle ödersiniz?", ["Kuru kayısı ve bulgurla takas edelim.", "Çerçi memnun, köy de. Yarın yine gelecek.", "para"], ["Yalnız iğne alalım.", "Yırtıklar dikildi."], ["Tohumlukla ödeyelim.", "Tohum gitti, ekim zamanı eller boş.", "food"]],
			["Harmandaki buğday yaş, bulut da görünüyor ana. Savuralım mı?", ["Üstünü örtelim, rüzgâr kuru esince savururuz.", "Yağmur geçti, buğday kupkuru kaldı.", "gida"], ["Yarısını savur.", "Yarısı kurtuldu."], ["Hemen hepsini savur.", "Yaş saman tohumla karıştı, yağmur da bastırdı.", "food"]],
			["Kız Elif, benim ambarda elli yıllık bir çömlek tohum var. Tutar mı ki?", ["On tanesini ıslak beze saralım, kaçı filizlenir görelim.", "Yedisi filizlendi! Nenemin tohumu yaşıyor.", "gida"], ["Hatıra diye sakla.", "Rafta durur yine."], ["Hepsini tarlaya saç gitsin.", "Kuru toprakta hepsi yandı. Hatıra da gitti.", "food"]]],
		"kesif": ["Yabani ata buğdayını ara: şehirde 3 işareti bul.", "Yabani başak", "Üç Yabani Başak Bulundu", "Taş diplerinde kendi kendine yetişen başaklar, kuraklığa en dayanıklı tohumu verdi."],
		"ek2": ["sandik", 2, "Tohum kuyusunu yedekle: Ev Sandığı'na çantandan 2 ürün koy.", "Tohum Emniyette", "Tohumun bir kısmı artık iki ayrı yerde; birine zarar gelse öbürü kalır."],
		"is": ["Tohum Ayıklama ve Harman", "fide",
			["Gelecek yıla hangi başakları ayıracaksın?", ["Kurakta bile dolgun kalanları", "Dayanıklı ana başaklar seçildi."], ["En uzun boyluları", "Uzun saplar rüzgârda yattı.", "food"], ["Rastgele bir avuç", "Yarısı hastalıklı çıktı.", "food"]],
			["Tohumu nasıl saklayacaksın?", ["Odun külüne karıştırıp çömlekte, serinde", "Böcek yaklaşamadı."], ["Islak beze sıkıca sarıp", "Tohum çürüdü.", "food"], ["Güneşin altında, damda", "Sıcak, tohumun canını aldı.", "food"]],
			["Kuru toprağa nasıl ekeceksin?", ["Derin çiziye, üstünü bastırıp gölgeleyerek", "Kök, alttaki nemi buldu."], ["Yüzeye serpip bolca sulayarak", "Kuyunun suyu bitti, tohumu kuş yedi.", "water"], ["Çok sık, dip dibe", "Fideler birbirinin suyunu çaldı.", "water"]]],
		"esnaf": [["Dereci Halil", "balik"], ["Bulgurcu Gülsüm", "tahil"], ["Pınarcı Dede", "su"], ["Fideci Döndü", "tohum"], ["Kerpiççi Memiş", "yapi"], ["Nalbant Rıza", "alet"]]
	},
	"hydro_rail_engineer": {
		"kisi": [
			["Mühendis Bey, vagonla gelen unu ben satayım, kârını paylaşalım, ha?", ["Yardım unu satılmaz. Sen dağıtımı yaz, yevmiyeni al.", "Defteri tertemiz tuttu; tek çuval kaybolmadı.", "duzen"], ["Yalnız çuvallarını sat.", "Birkaç kuruş kaldı."], ["Olur, kimse duymasın.", "Gazete yazdı! Halk istasyonu bastı.", "order"]],
			["Kazanın basıncı kırmızıya dayandı beyim! Suyu mu çoğaltayım, ateşi mi keseyim?", ["Ateşi kes, buharı valften yavaşça bırak.", "İbre indi. Kazan da biz de kurtulduk.", "su"], ["Biraz bekle, düşer.", "Düştü ama yüreğimiz ağzımıza geldi."], ["Üstüne soğuk su dök.", "Kızgın kazan çatladı, tulumba durdu!", "water"]],
			["Trenle gelen göçmenlere yer yok diyorlar evladım. Kapıda bebekler var.", ["Boş vagonları yan hatta çekip barınak yapalım.", "Sobalar yandı, bebekler ısındı.", "duzen"], ["Bir gece bekleme salonunda kalsınlar.", "Bir gece rahat ettiler."], ["Bir sonraki trene bindirin.", "Yolda hastalananlar oldu.", "order"]]],
		"kesif": ["Sondaj noktalarını belirle: şehirde 3 işareti incele.", "Nemli toprak", "Üç Sondaj Noktası Seçildi", "Çatallı çubukla değil, toprak örneğiyle karar verdin. Üçünde de su var."],
		"ek2": ["satis", 1, "Kömür parası bitti: Pazar Tezgâhında 1 ürün sat.", "Kömür Vagonu Dolu", "Satışın geliriyle tulumba bir hafta daha çalışacak."],
		"is": ["Buharlı Sondaj", "boru",
			["Kazanı yakmadan önce ne yapacaksın?", ["Su seviyesine ve emniyet valfine bak", "Her şey yerinde; kazan güvenle ısındı."], ["Hemen ateşi körükle", "Kazan susuz kızdı, sac eğildi.", "water"], ["Valfi sıkıca bağla, buhar kaçmasın", "Basınç valfi patlattı!", "order"]],
			["Matkap sert kayaya geldi. Karar?", ["Yavaşlat, suyla soğutarak del", "Uç kırılmadan kayayı geçti."], ["Tüm buharla yüklen", "Matkap ucu kırıldı, yedeğine azık parası gitti.", "food"], ["Deliği bırak, yan tarafı del", "Üç günlük emek boşa gitti.", "food"]],
			["Su fışkırdı ama bulanık. Ne yaparsın?", ["Durulana dek akıt, kum ve çakılla süz", "Berrak su depoya doldu."], ["Hemen halka dağıt", "Yarın herkes karın ağrısıyla geldi.", "order"], ["Kuyuyu kapat, kirli", "Bulduğun suyu geri gömdün.", "water"]]],
		"esnaf": [["Balıkçı Yani", "balik"], ["Ekmekçi Artin", "tahil"], ["Şerbetçi Nuri", "su"], ["Tohumcu Hacer Hanım", "tohum"], ["Keresteci Salih", "yapi"], ["Hırdavatçı Moiz", "alet"]]
	},
	"climate_director": {
		"kisi": [
			["Şişe su satışım üç katına çıktı. Zam yapsam ayıp mı olur müdürüm?", ["Fiyatı sabit tut, yanına doldurma istasyonu kuralım.", "Müşteri arttı, plastik azaldı.", "duzen"], ["Az bir zam yap.", "Homurdandılar ama aldılar."], ["Piyasa bu, yap gitsin.", "Sosyal medyada boykot başladı.", "order"]],
			["Sensör ağında kırmızı alarm: 7. mahallede basınç düşüyor.", ["Vanayı uzaktan kıs, kaçak ekibini hemen gönder.", "Patlak yirmi dakikada bulundu!", "su"], ["Yarın sabah bakarız.", "Gece boyu biraz su kaçtı."], ["Sensör bozuktur, kapat.", "Sabaha sokak göle döndü.", "water"]],
			["Mahalle meclisi parktaki çimleri kaldırmak istemiyor, çocuklar oynuyor.", ["Çim yerine gölgeli ağaç ve su istemeyen zemin yapalım, çocuklar tasarlasın.", "Çocukların çizdiği park, yarı suyla yaşıyor.", "su"], ["Haftada bir sulayalım.", "Çim sarardı ama duruyor."], ["Meclisi dinlemeden sökün.", "Mahalle nöbet tuttu, proje durdu.", "order"]]],
		"kesif": ["Şebeke kaçaklarını tespit et: şehirde 3 işareti kontrol et.", "Şebeke kaçağı", "Üç Kaçak Kapatıldı", "Dinleme cihazıyla bulduğun kaçaklar, günde on bin kişinin suyuna denkti."],
		"ek2": ["uretim", 1, "Akıllı sayaç eksik: Üretim Tezgâhı'nda 1 kez sensör üret.", "Sayaç Ağı Tamam", "Yeni sensörle her mahallenin tüketimi anlık görülüyor."],
		"is": ["Baraj Kontrol Odası", "boru",
			["Baraj yüzde 12'de. Kapakları nasıl ayarlayacaksın?", ["İçme suyunu garantiye al, dere için can suyu bırak", "Hem şehir hem dere yaşıyor."], ["Hepsini kapat", "Aşağıdaki dere kurudu, balıklar öldü.", "food"], ["Tam aç, şikâyet gelmesin", "Baraj yüzde sekize indi.", "water"]],
			["Gri su hattını nereye bağlayacaksın?", ["Tuvalet rezervuarı ve park sulamasına", "İçme suyunun üçte biri tasarruf edildi."], ["İçme suyu şebekesine", "Sağlık Bakanlığı hattı mühürledi!", "order"], ["Doğrudan denize", "Kullanılabilecek su boşa aktı.", "water"]],
			["Gece tüketimi düşük. Pompa basıncını ne yaparsın?", ["Gece basıncı düşür", "Kaçaklar yarıya indi."], ["Hep en yüksekte tut", "Eski bir boru patladı.", "water"], ["Pompaları tamamen durdur", "Üst katlar ve hastane susuz kaldı.", "order"]]],
		"esnaf": [["Balıkçı Ceren", "balik"], ["Glutensiz Fırın Onur", "tahil"], ["Su İstasyonu Görevlisi Efe", "su"], ["Yerel Tohumcu Nazlı", "tohum"], ["Yapı Market Uğur", "yapi"], ["Elektronikçi Tolga", "alet"]]
	},
	"agro_engineer": {
		"kisi": [
			["Müşteri kusursuz elma istiyor. Lekeli ürünleri atıyorum, içim acıyor.", ["Lekelilerden pekmez ve cips yapıp ayrı rafta satalım.", "'Çirkin Ama Lezzetli' rafı bir günde bitti!", "gida"], ["Yarı fiyatına sat.", "Bir kısmı gitti."], ["At, imajımız bozulmasın.", "Kasalarca gıda çöpe gitti.", "food"]],
			["Drone, tarlanın kuzeyinde sarı leke gösteriyor. İlaç mı atayım?", ["Önce toprağa bak: damla hortumu tıkanmış olabilir.", "Tıkanıklık açıldı, leke yeşile döndü.", "su"], ["Bir hafta daha izle.", "Leke büyümedi, şanslıydık."], ["Hemen tüm tarlayı ilaçla.", "Arılar gitti, leke kaldı.", "food"]],
			["Çocuklar toprağa dokunmuyor artık Başak Hanım. Okul bahçesi beton.", ["Betonun yarısını söküp sınıf sınıf bostan yapalım.", "İlk domatesi birinci sınıflar topladı!", "duzen"], ["Saksı koyalım.", "Pencerede fesleğen kokuyor."], ["Beton temizdir, kalsın.", "Yağmur betondan aktı, bodrumu su bastı.", "order"]]],
		"kesif": ["Toprak nemini ölç: şehirde 3 işareti kontrol et.", "Ölçüm noktası", "Nem Haritası Hazır", "Üç noktadan aldığın örnekle hangi tarlanın gerçekten susadığı ortaya çıktı."],
		"ek2": ["hasat", 1, "Kooperatife ilk ürün: Tarla Sahası'nda bir ürün ek, sula ve hasat et.", "Kooperatif Sofrası", "İlk hasat, okulun yemekhanesine gitti."],
		"is": ["Damla Sulama Serası", "fide",
			["Toprağı ekime nasıl hazırlayacaksın?", ["Sürmeden, kompost ve malç sererek", "Toprak nemini korudu, solucanlar çoğaldı."], ["Derin pullukla ters yüz ederek", "Toprak kurudu, rüzgâr aldı götürdü.", "water"], ["Bol kimyasal gübreyle", "Fidelerin kökü yandı.", "food"]],
			["Damla hortumunu nereye döşeyeceksin?", ["Malçın altına, kök hizasına", "Su doğrudan köke gitti."], ["Yaprakların üstüne", "Su buharlaştı, yaprak yandı.", "water"], ["Sıraların arasına", "Yabani ot suyu içti.", "water"]],
			["Serada yaprak biti çıktı!", ["Uğur böceği sal", "Bir haftada bit kalmadı."], ["Ağır ilaç sık", "Arılar öldü, çiçek meyve tutmadı.", "food"], ["Bütün fideleri sök", "Emek ve ürün gitti.", "food"]]],
		"esnaf": [["Alabalıkçı Serkan", "balik"], ["Siyez Ekmekçisi Hatun", "tahil"], ["Yağmur Suyu Gönüllüsü Can", "su"], ["Tohum Takasçısı Zehra", "tohum"], ["Kerpiç Mimar Barış", "yapi"], ["Sensörcü İlayda", "alet"]]
	},
	"desalination_specialist": {
		"kisi": [
			["Balıkçılar tesisin deniz suyunu ısıttığını söylüyor. Müşterim kaçıyor.", ["Atık suyu birlikte ölçelim, sonucu tezgâhına asalım.", "Rakamlar temiz çıktı, müşteri döndü.", "duzen"], ["Bir açıklama yayınlayalım.", "Yarısı inandı."], ["Balıkçılar anlamaz bu işten.", "Limanda eylem başladı.", "order"]],
			["Panellerin üstü toz ve tuz oldu, verim düştü. Yıkayayım mı?", ["Kuru fırça robotuyla gece temizleyelim.", "Bir damla su harcamadan verim yükseldi!", "su"], ["Yağmuru bekle.", "Haftaya çiseledi, biraz açıldı."], ["Hortumla bolca içme suyu tut.", "Ürettiğimiz suyun onda biri panele gitti.", "water"]],
			["Kızım tesiste çalışmak istiyor ama 'erkek işi' diyorlar Kaan Bey.", ["Yarın gelsin, stajyer alımımız herkese açık.", "Kızım ilk hafta pompadaki arızayı buldu!", "duzen"], ["Başvursun, bakarız.", "Form doldurdu, bekliyor."], ["Zor iş, vazgeçsin.", "Mahallede adın çıktı.", "order"]]],
		"kesif": ["Kıyıdan su örneği topla: şehirde 3 işareti bul.", "Su örneği", "Üç Örnek Laboratuvarda", "Tuz ve sıcaklık ölçüldü. Atık suyu nereye bırakmamak gerektiği artık belli."],
		"ek2": ["sandik", 2, "Fırtına uyarısı var: Ev Sandığı'na çantandan 2 ürün koy.", "Fırtınaya Hazır", "Elektrik kesilse bile üç gün yetecek stok hazır."],
		"is": ["Ters Osmoz Hattı", "boru",
			["Deniz suyunu nereden alacaksın?", ["Açıktan, dipten ve yavaşça", "Balık ve yosun girmedi, su temiz."], ["Limanın içinden", "Mazot filtreyi tıkadı.", "water"], ["Kumsaldan, en hızlı pompayla", "Kum pompayı parçaladı.", "water"]],
			["Zarlara vermeden önce suyu ne yapacaksın?", ["Kum filtresi ve ince süzgeçten geçir", "Zarlar uzun ömürlü çalışacak."], ["Doğrudan bas", "Zarlar bir günde tıkandı.", "water"], ["Bolca klor kat", "Klor zarları eritti.", "water"]],
			["Geriye kalan çok tuzlu suyu ne yapacaksın?", ["Seyrelterek, birçok ağızdan açığa yay", "Deniz çayırları zarar görmedi."], ["Koya tek borudan dök", "Koydaki balıklar kaçtı.", "food"], ["Tarla sulamasına ver", "Toprak tuzlandı, ürün yandı.", "food"]]],
		"esnaf": [["Balıkçı Poyraz", "balik"], ["Fırıncı Defne", "tahil"], ["Arıtma Suyu Bayii Koray", "su"], ["Dikey Tarımcı Elçin", "tohum"], ["Yapı Malzemecisi Hakan", "yapi"], ["Robotikçi Derin", "alet"]]
	}
}

## Son görev: su kaynağının açılması (çağa göre)
const BASIN_WORK := {
	"era_1_antiquity": ["Sarnıç ve Taş Savak", "tas",
		["Savak taşını kaldıracaksın. Nasıl?", ["Kaldıraç ve makara ile, yavaşça", "Koca taş tüy gibi kalktı."], ["Herkes birden asılsın", "İp koptu, yaralananlar oldu.", "order"], ["Taşı kır", "Savak bir daha kapanmadı, su boşa aktı.", "water"]],
		["Su akmaya başladı. Kapağı ne kadar açacaksın?", ["Üçte bir, arklar dolana dek", "Arklar sessizce doldu."], ["Sonuna kadar", "Arklar taştı, fideler yerinden söküldü.", "food"], ["Parmak kalınlığında", "Su tarlaya varamadan kurudu.", "water"]],
		["Önce nereye su gidecek?", ["İçme çeşmelerine, sonra tarlalara", "Önce insanlar kana kana içti."], ["Önce zenginlerin bahçesine", "Meydanda yumruklar konuştu.", "order"], ["Hepsi tek tarlaya", "Bir tarla göl oldu, öbürleri çöl.", "food"]]],
	"era_2_medieval": ["Kapaklı Dağıtım Havuzu", "tas",
		["Havuzun dibinde çamur var. Ne yaparsın?", ["Suyu yan havuza alıp dibini temizle", "Su berraklaştı."], ["Karıştırıp olduğu gibi aç", "Çamur bütün arkları tıkadı.", "water"], ["Bütün suyu dök, baştan doldur", "Kurak günde bir havuz su gitti.", "water"]],
		["Su paylarını nasıl ayıracaksın?", ["Eş delikli paylaştırma taşıyla", "Her mahalle tam payını aldı."], ["Göz kararıyla", "Aşağı mahalle susuz kaldı.", "order"], ["Parası çok olana çok", "Fakir mahalle havuzu kuşattı.", "order"]],
		["Kapağı günün hangi vaktinde açacaksın?", ["Gün batımında", "Toprak suyu gece boyu içti."], ["Öğle sıcağında", "Suyun yarısı buhar oldu.", "water"], ["Kimse görmeden gece yarısı", "Çiftçiler hazır değildi, su boşa aktı.", "food"]]],
	"era_3_early_modern": ["Vana ve Künk Hattı", "boru",
		["Hattı açmadan önce ne yapacaksın?", ["Baştan sona yürüyüp ek yerlerine bakacağım", "İki çatlak bulundu, kapatıldı."], ["Açıp nereden sızdığını göreceğim", "Üç sokak çamura battı.", "water"], ["Hemen törenle açacağım", "Törende boru patladı, rezil olduk.", "order"]],
		["Vanayı nasıl çevireceksin?", ["Yavaş yavaş, havasını alarak", "Borular tek ses çıkarmadan doldu."], ["Bir hamlede", "Su darbesi künkleri kırdı.", "water"], ["Çekiçle vurarak", "Vana kolu kırıldı.", "food"]],
		["Tarlalara ne kadar süre su vereceksin?", ["Sırayla, saat tutarak", "Her tarla ölçülü su aldı."], ["Bütün gün, hepsine", "Depo akşama boşaldı.", "water"], ["Yalnız tanıdıklara", "Şikâyet telgrafları yağdı.", "order"]]],
	"era_4_modern": ["Akıllı Rezervuar", "boru",
		["Sistem 'su kalitesi sınırda' diyor. Karar?", ["Arıtmayı bir tur daha çalıştır, yeniden ölç", "Değerler yeşile döndü."], ["Uyarıyı kapat, aç", "Bin kişi hastaneye başvurdu.", "order"], ["Bütün depoyu boşalt", "Milyonlarca litre gitti.", "water"]],
		["Hangi bölgeye önce su verilecek?", ["Sensörde en kuru çıkan ve hastanenin olduğu bölgeye", "Veri konuştu, kimse itiraz etmedi."], ["En çok beğeni alan mahalleye", "Hastane jeneratörle su pompaladı.", "order"], ["Golf sahasına", "Haber bülteninde ilk sıradayız.", "order"]],
		["Tarlalar için hangi yöntem?", ["Toprak nemine göre gece damlatma", "Yarı suyla tam verim."], ["Gündüz yağmurlama", "Rüzgâr ve güneş suyu aldı.", "water"], ["Salma sulama", "Tarla göle döndü, kökler çürüdü.", "food"]]]
}

## Üretim tezgâhı: ürüne göre tek karar
const CRAFT := {
	"salted_fish": ["Balığı nasıl saklayacaksın?", ["Temizleyip tuza yatır, gölgede kurut", "Mis gibi tuzlu balık oldu."], ["Tuzsuz güneşe ser", "Balık koktu, attın.", "food"], ["Suda beklet", "Bozuldu, su da gitti.", "water"]],
	"lime_mortar": ["Sönmüş kirece ne katacaksın?", ["Kum ve az su, iyice karıştırarak", "Harç kıvamını buldu."], ["Bol su", "Harç sulandı, su boşa gitti.", "water"], ["Yalnız toprak", "Kuruyunca dağıldı.", "order"]],
	"barley_ration": ["Arpayı nasıl erzak yapacaksın?", ["Kavurup öğüterek", "Aylarca dayanacak kavut hazır."], ["Yaş yaş çuvala doldurarak", "Küflendi, attın.", "food"], ["Kepeğiyle suya basarak", "Ekşidi, su da gitti.", "water"]],
	"water_amphora": ["Testiyi doldurmadan önce?", ["Kille sızıntılarını kapatıp süz", "Dolu dolu, tertemiz."], ["Hemen doldur", "Dibinden sızdı, yarısı gitti.", "water"], ["Çamurlu sudan doldur", "İçen hastalandı.", "order"]],
	"qanat_scroll": ["Çizelgeyi neye göre çıkaracaksın?", ["Yıllardır tutulan gözlem kaydına göre", "Çizelge güvenilir oldu."], ["Aklında kalana göre", "Köy yanlış günde ekti.", "food"], ["Kralın istediği gibi", "Tutmadı, itibarın sarsıldı.", "order"]],
	"royal_seal": ["Mührü kime vereceksin?", ["Tartısı doğru çıkan esnafa", "Çarşıda güven arttı."], ["En çok para verene", "Rüşvet duyuldu.", "order"], ["Herkese", "Mührün değeri kalmadı.", "order"]],
	"siyez_seeds": ["Tohumu nasıl ayıklayacaksın?", ["Suya at, batanları al, gölgede kurut", "Dolu taneler ayrıldı."], ["Yüzenleri al", "Boş taneleri ektin, çıkmadı.", "food"], ["Ayıklamadan torbala", "Taş ve ot karıştı.", "food"]],
	"steam_valve": ["Valf yuvasını nasıl işleyeceksin?", ["Ölçüp zımparalayarak, sızdırmaz oturana dek", "Buhar kaçırmıyor."], ["Göz kararı", "Buhar kaçırdı, su boşa gitti.", "water"], ["Kurşunla doldurup", "Sıcakta eridi.", "order"]],
	"smart_sensor": ["Sensörü çalıştırmadan önce?", ["Kuru ve ıslak toprakta kalibre et", "Okumalar birebir doğru."], ["Kutudan çıkar çıkmaz tak", "Yanlış okudu, tarlayı boğdu.", "water"], ["En yüksek değere ayarla", "Hep 'susuz' dedi, su bitti.", "water"]]
}

const TRADES := {
	"balik": {"mal": ["salted_fish", "fishing_net"], "unvan": "Balık Tezgâhı",
		"soz": ["Bu sabah çıktı, gözü hâlâ parlak!", "Su çekildikçe balık da azaldı, kıymetini bil."],
		"haber": "Balık Tutma İskelesi'nde sabırlı ol: balık kaçınca asılma, bırak yorulsun."},
	"tahil": {"mal": ["barley_ration", "siyez_seeds"], "unvan": "Tahıl ve Ekmek Tezgâhı",
		"soz": ["Çuvalın dibini görüyoruz artık.", "Ekmek ucuzsa düzen vardır, pahalıysa kavga."],
		"haber": "Gıda azaldıkça tahılın fiyatı artar. Bolken alıp ev sandığına koyan kazanır."},
	"su": {"mal": ["water_amphora", "waterskin"], "unvan": "Su Tezgâhı",
		"soz": ["Bir tas su ikram edeyim, yorulmuşsun.", "Uzaktan taşıyorum, sırtım çıktı vallahi."],
		"haber": "Kanal savağı açılınca tarlalar yeşerir. Son adımda acele etme, kapağı azar azar aç."},
	"tohum": {"mal": ["siyez_seeds", "barley_ration"], "unvan": "Tohum ve Fide Tezgâhı",
		"soz": ["Bu tohum üç kurak yaz gördü, hâlâ ayakta.", "Toprağa değil, tohuma sor kuraklığı."],
		"haber": "Tarla Sahası'nda ektiğini sulamayı unutma; sulanan ürün çok daha çabuk yetişir."},
	"yapi": {"mal": ["lime_mortar", "bronze_chisel"], "unvan": "Yapı Malzemesi Tezgâhı",
		"soz": ["Sağlam duvar, sağlam şehir demektir.", "Sarnıç çatladı mı herkes kapımı çalar."],
		"haber": "İş sahasında aceleci seçenekler hep pahalıya patlar. Önce ölç, sonra yap."},
	"alet": {"mal": ["bronze_chisel", "fishing_net"], "unvan": "Alet Tezgâhı",
		"soz": ["El emeği, göz nuru. Bozulursa getir, bakarım.", "İyi alet işin yarısıdır."],
		"haber": "Meydandakiler riskli kararları unutmaz. Üçüncüsünde adını siler atarlar."}
}


static func get_data(char_id: String) -> Dictionary:
	return DATA.get(char_id, {})


## Ana görevlerin arasına yeni kişileri, keşfi ve ikinci ek görevi yerleştirir (su görevi hep sonda kalır).
static func weave(char_id: String, main: Array, people: Array) -> Array:
	var d := get_data(char_id)
	if d.is_empty() or main.size() < 2:
		return main
	var extra: Array = []
	for i in range(3):
		var who: Dictionary = people[i]
		extra.append({"type": "talk", "target": PEOPLE_IDS[i], "talk": d["kisi"][i],
			"hud_hint": "%s seni %s bekliyor; gidip derdini dinle." % [who["name"], PEOPLE_PLACES[i]]})
	extra.insert(1, {"type": "collect", "target": "kesif", "label": d["kesif"][1], "count": 3, "hud_hint": d["kesif"][0],
		"action_title": d["kesif"][2], "action_desc": d["kesif"][3], "water": 7, "food": 5, "order": 5})
	var e: Array = d["ek2"]
	extra.insert(3, {"type": "activity", "event": e[0], "target": CharacterStories.ACTIVITY_TARGETS[e[0]], "count": e[1], "hud_hint": e[2],
		"action_title": e[3], "action_desc": e[4], "water": 6, "food": 6, "order": 6})
	# Karakterler arasında sıra da değişsin
	var shift := DATA.keys().find(char_id) % extra.size()
	extra = extra.slice(shift) + extra.slice(0, shift)
	var out: Array = []
	for i in range(main.size() - 1):
		out.append(main[i])
		if i < extra.size():
			out.append(extra[i])
	out.append(main[main.size() - 1])
	return out


## Satıcının sattığı mallar; alet tezgâhı çağın teknolojisini satar.
static func goods_for(trade: String, era_index: int) -> Array:
	var goods: Array = (TRADES[trade]["mal"] as Array).duplicate()
	if trade == "alet":
		goods[1] = ["fishing_net", "qanat_scroll", "steam_valve", "smart_sensor"][era_index]
	return goods


static func get_work(char_id: String, era_id: String, object_id: String) -> Array:
	return get_data(char_id).get("is", []) if object_id == "work_site" else BASIN_WORK.get(era_id, [])
