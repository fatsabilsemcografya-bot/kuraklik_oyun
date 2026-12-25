extends RefCounted

## 12 karakterin kendine özgü görev sırası, ek görevi, 2. tur soruları ve sokak konuşmaları.
## Yeni içerik eklemek için yalnızca bu dosyayı düzenlemek yeterlidir.
##
## order  : ana görevlerin sırası. 0 çiftçi, 1 çalışma sahası, 2 alim/rahip, 3 muhafız, 4 su sarnıcı, "ek" karakterin ek görevi
## ek     : balik / hasat / uretim / sandik / satis / ekim eylemlerinden biri (bkz. ACTIVITY_TARGETS)
## npc    : soru = 2. tur sorusu; sikke / esya = 1. turdaki para ve eşya seçenekleri; secim = [etiket, söz, yanıt, kazanç türü]

const ACTIVITY_TARGETS := {
	"balik": "fishing_spot", "hasat": "farm_plot_station", "ekim": "farm_plot_station",
	"uretim": "production_bench", "sandik": "home_chest", "satis": "player_market_stall"
}

const REWARDS := {
	"su": {"water": 11, "food": 2, "order": 3, "coins": 0, "reward_item": "waterskin"},
	"gida": {"water": 2, "food": 11, "order": 3, "coins": 0, "reward_item": "barley_ration"},
	"duzen": {"water": 3, "food": 3, "order": 11, "coins": 0, "reward_item": "water_amphora"},
	"para": {"water": 2, "food": 3, "order": 3, "coins": 35, "reward_item": ""}
}

const STORIES := {
	"ionian_fisherman": {
		"order": ["ek", 0, 2, 1, 3, 4],
		"ek": {"eylem": "balik", "adet": 1, "ipucu": "Önce ağını konuştur: Balık Tutma İskelesi'ne git ve Miletos için 1 kez balık yakala.",
			"baslik": "Günün İlk Ağı Doldu!", "metin": "Çekilen koya rağmen yakaladığın balık, agorada takas edecek bir şeyin olduğu anlamına geliyor."},
		"sokak": ["Deniz çekildi, teknelerin yarısı çamura oturdu.", "Glaukos'un balığı olmasa bu ay aç kalırdık.", "Tuzlu balık altından değerli oldu agorada.", "Kuzey rüzgârı bu yıl bulut getirmedi."],
		"npc": {
			"npc_farmer": {"soru": "Tuz kıyı tarlalarımı yaktı balıkçı. Bu yıl arpayı nereye ekelim?", "sikke": "Yamaçta tuzsuz bir tarla kiralamak için %s veriyorum.", "esya": ["salted_fish", "Ekim bitene dek ailen bu balıkla geçinsin."],
				"secim": [["Yamaç Tarlası", "Denizden uzak yamaçlara taş set çekip arpayı oraya ekelim.", "Setler toprağı tuttu; tuz artık köklere ulaşamıyor.", "gida"], ["Zeytine Dön", "Tuza dayanan zeytin dikelim, yağını gemicilere satalım.", "İlk fidanların parasını tüccarlar peşin ödedi!", "para"], ["Tuzu Yıka", "Kış yağmurunu tarlada tutup toprağın tuzunu yıkayalım.", "Göllenen yağmur hem tuzu aldı hem kuyuyu doldurdu.", "su"]]},
			"npc_priest": {"soru": "Denizciler Apollon'a adak için son koçları kesmek istiyor. Ne diyeyim onlara?", "sikke": "Adak yerine aşevi kazanı için %s bağışlıyorum.", "esya": ["water_amphora", "Tanrıya şarap değil, halka bu amforadaki suyu sunalım."],
				"secim": [["Adak Yerine Aş", "Koçları kesip tapınak avlusunda herkese paylaştıralım.", "Duman tanrılara, et halka gitti. Kimse aç uyumadı.", "gida"], ["Halk Yemini", "Agorada herkes suyu adil paylaşacağına yemin etsin.", "Yemin taşa kazındı; kavgalar kesildi.", "duzen"], ["Kutsal Pınar", "Tapınağın altındaki eski pınarı birlikte temizleyelim.", "Üç gün kazdık ve tatlı su yeniden sızdı!", "su"]]},
			"npc_warrior": {"soru": "Ufukta yabancı yelkenler var; aç mı geldiler, yağmaya mı, bilmiyoruz. Limanı nasıl karşılayalım?", "sikke": "Gözcü kulesine nöbetçi tutmak için %s ayırdım.", "esya": ["salted_fish", "Onlara mızrak değil, önce bu balığı uzatalım."],
				"secim": [["Takas Teklifi", "Gemileri karşılayıp balığa karşılık tahıl takas edelim.", "Mısır tahılı taşıyorlarmış! Ambar şenlendi.", "gida"], ["Fener Nöbeti", "Balıkçılar geceleri fenerde sırayla nöbet tutsun.", "Işığı gören yağmacılar yaklaşamadı.", "duzen"], ["Liman Vergisi", "Demirlemelerine izin verip liman harcı alalım.", "Kaptanlar harcı seve seve ödedi.", "para"]]}
		}
	},
	"urartian_craftsman": {
		"order": [1, "ek", 0, 3, 2, 4],
		"ek": {"eylem": "uretim", "adet": 1, "ipucu": "Kanalın derzleri çatlak: Üretim Tezgâhı'nda 1 kez kireç harcı üret.",
			"baslik": "Harç Tuttu!", "metin": "Karıştırdığın kireç harcı Menua Kanalı'nın çatlak derzlerini taş gibi kapattı."},
		"sokak": ["Argişti Usta'nın taşı bin yıl oynamaz derler.", "Kanaldan gelen suyun sesini özledim.", "Van Gölü bile kıyıdan üç adım çekildi.", "Dağdaki kar bu yıl erken eridi."],
		"npc": {
			"npc_farmer": {"soru": "Kanal suyu ovaya inerken yarısı yolda kayboluyor usta. Kaybı nerede keselim?", "sikke": "Sızan yerlere kil taşıtmak için %s ödüyorum.", "esya": ["barley_ration", "Taş taşıyan köylüye bu arpa benden azık olsun."],
				"secim": [["Kil Astar", "Kanal yatağını dövülmüş kille astarlayalım.", "Sızıntı durdu; su ovaya eksilmeden indi.", "su"], ["Dar Arklar", "Tarla arklarını daraltıp sırayla sulayalım.", "Az suyla daha çok sıra sulandı.", "gida"], ["Gece Akıtma", "Suyu yalnız gece verip güneşten kaçıralım.", "Sabah toprak nemliydi, buhar olup uçmadı.", "su"]]},
			"npc_priest": {"soru": "Kral, kitabeye kendi adını yazdırmak istiyor; halk ise emeğinin anılmasını. Taşa ne kazıyacaksın?", "sikke": "İkinci bir yazıt taşı için kesemden %s veriyorum.", "esya": ["water_amphora", "Taşı bu amforadaki ilk kanal suyuyla kutsayalım."],
				"secim": [["Emeğin Adı", "Kanalı kazan köylerin adlarını tek tek yazalım.", "Köyler taşta adını görünce onarıma koştu.", "duzen"], ["Su Yasası", "Ad yerine, kimin ne zaman su alacağını yazalım.", "Yasa taşta; artık kimse sırayı bozamıyor.", "su"], ["Kralın Hediyesi", "Kralın adını yazıp karşılığında tahıl isteyelim.", "Saray ambarından üç araba arpa geldi.", "gida"]]},
			"npc_warrior": {"soru": "Asur öncüleri bendi yıkmak için gece dağdan iniyor. Taş ustası olarak ne önerirsin?", "sikke": "Bende sürgülü taş kapı yaptırmak için %s veriyorum.", "esya": ["barley_ration", "Nöbetçilerin karnı tok olsun; bu erzak onların."],
				"secim": [["Gizli Savak", "Bendin altına yalnız bizim bildiğimiz bir savak açalım.", "Bent yıkılsa bile su yolunu bulacak.", "su"], ["Taş Tuzak", "Dar geçide yuvarlanmaya hazır kayalar dizelim.", "Öncüler gürültüyü duyunca kaçtı. Kimse ölmedi.", "duzen"], ["Esir Değişimi", "Yakaladığımız casusları tahıl karşılığı geri verelim.", "Sınırdan arpa çuvalları geldi!", "gida"]]}
		}
	},
	"hittite_ruler": {
		"order": [2, 0, "ek", 1, 3, 4],
		"ek": {"eylem": "sandik", "adet": 2, "ipucu": "Saray örnek olsun: Ev Sandığı'na çantandan 2 ürün koyarak kıtlık stoğu yap.",
			"baslik": "Kraliyet Stoğu Mühürlendi", "metin": "Sandığa koyduğun erzak kil mühürle kapatıldı. Halk, sarayın da tasarruf ettiğini gördü."},
		"sokak": ["Büyük Kral ambarı açtı diyorlar, doğru mu?", "Mısır'dan tahıl gemisi bekleniyormuş.", "Hattuşa'nın havuzları hiç bu kadar boş olmamıştı.", "Fırtına Tanrısı bize küstü galiba."],
		"npc": {
			"npc_farmer": {"soru": "Kralım, köylüler tarlayı bırakıp göç etmeyi konuşuyor. Onları nasıl tutacağız?", "sikke": "Kalan her haneye saray hazinesinden %s dağıtılsın.", "esya": ["barley_ration", "Bu arpayı en kalabalık haneye kendi elimle vereceğim."],
				"secim": [["Vergi Affı", "Üç yıl boyunca kalan çiftçiden vergi alınmayacak.", "Arabalar geri çözüldü, köyler kaldı.", "duzen"], ["Saray Tohumu", "Kraliyet silosundaki tohumu ödünç verelim.", "Tarlalar yeniden sürülüyor!", "gida"], ["Yeni Havuzlar", "Göç edecek eller şehirde su havuzu kazsın, karşılığını alsın.", "Hem iş hem su bulundu.", "su"]]},
			"npc_priest": {"soru": "Rahipler, kuraklığın sebebi kralın günahı diyor. Halkın önünde ne yapacaksın?", "sikke": "Tapınaktaki yoksul sofrası için %s bırakıyorum.", "esya": ["water_amphora", "Bu suyu tahtımın önünde susuz kalanlara vereceğim."],
				"secim": [["Açık Hesap", "Ambar tabletlerini meydanda herkesin önünde okutacağım.", "Gizli bir şey olmadığını gören halk sustu.", "duzen"], ["Kralın Orucu", "Saray da halkla aynı tayını yesin.", "Saraydan artan erzak yetimlere gitti.", "gida"], ["Yağmur Töreni", "Töreni, sarnıçları temizleme seferberliğine çevirelim.", "Dua edenler kürek de salladı; sarnıçlar hazır.", "su"]]},
			"npc_warrior": {"soru": "Kaska kabileleri kuzey köylerimizi zorluyor; onlar da aç. Ordum ne yapsın?", "sikke": "Kabile reislerine barış hediyesi olarak %s gönderin.", "esya": ["barley_ration", "Reise bu erzakı götürün; aç adam laf dinlemez."],
				"secim": [["Sınır Pazarı", "Savaş yerine sınırda ortak pazar kuralım.", "Hayvanlarını tahılımızla takas ettiler.", "para"], ["Antlaşma Tableti", "Suyu ve otlağı paylaşan bir antlaşma yapalım.", "Tablet iki dilde yazıldı, sınır sustu.", "duzen"], ["Asker Tarlada", "Orduyu ikiye böl: yarısı nöbette, yarısı hasatta.", "Askerler orak tutunca ambar doldu.", "gida"]]}
		}
	},
	"seljuk_warden": {
		"order": [3, 1, 0, "ek", 2, 4],
		"ek": {"eylem": "ekim", "adet": 1, "ipucu": "Kehriz suyunu dene: Tarla Sahası'nda dayanıklı bir ürün ek.",
			"baslik": "Bozkıra Tohum Düştü", "metin": "Kehrizden gelen serin suyla ektiğin tohum, kervan yolundaki ilk yeşil parsel oldu."},
		"sokak": ["Kervanlar artık suyu altınla soruyor.", "Sungur Bey kehrizi açtı, dua ettik.", "Konya yolunda üç kuyu kurumuş.", "Hanın şadırvanı akarsa kervan durur, kervan durursa ekmek olur."],
		"npc": {
			"npc_farmer": {"soru": "Kehriz suyu köyümüze sırayla geliyor ama son köye damla kalmıyor. Sıra nasıl işlesin?", "sikke": "Son köye tulumla su taşıtmak için %s veriyorum.", "esya": ["siyez_seeds", "Son köy az su isteyen bu siyezi eksin."],
				"secim": [["Sondan Başa", "Suyu önce en uzaktaki köye verelim.", "Son köy ilk kez hasat yapacak.", "gida"], ["Yan Kuyu", "Son köyün önüne yeni bir kehriz bacası açalım.", "Baca suya değdi!", "su"], ["Mirab Seçimi", "Köyler kendi su başını, mirabını seçsin.", "Seçtikleri adama itiraz eden olmadı.", "duzen"]]},
			"npc_priest": {"soru": "Vakfın parası yalnız birine yeter: medrese mi, çeşme mi? Hangisini açalım?", "sikke": "Eksik kalanı ben tamamlarım: %s.", "esya": ["water_amphora", "Talebeler bu suyla idare etsin, çeşme önce halka aksın."],
				"secim": [["Önce Çeşme", "Çeşmeyi açalım; ders çeşme başında verilsin.", "Hem su aktı hem ilim.", "su"], ["Su İlmi", "Medresede kehriz ustası yetiştirelim.", "Yirmi genç tünel ilmini öğrendi.", "duzen"], ["Vakıf Hanı", "Hanın gelirini ikisine birden bağlayalım.", "Kervancılar kirayı peşin verdi.", "para"]]},
			"npc_warrior": {"soru": "Moğol önünden kaçan bir oymak kervansaraya sığındı. Suyumuz sınırlı. Kapıyı açalım mı?", "sikke": "Misafirlerin üç günlük masrafı benden: %s.", "esya": ["barley_ration", "Çocuklara bu erzakı dağıtın, sonra konuşuruz."],
				"secim": [["Kapı Açık", "Alalım; elleri kehriz temizliğine yardım etsin.", "Oymak iki bacayı üç günde temizledi.", "su"], ["Sürü Payı", "Yer verelim, sürülerinden süt ve et paylaşsınlar.", "Hanın sofrası bereketlendi.", "gida"], ["Yol Muhafızı", "Atlılarını kervan yoluna muhafız yazalım.", "Yol güvene kavuştu.", "duzen"]]}
		}
	},
	"maya_astronomer": {
		"order": [2, 1, "ek", 3, 0, 4],
		"ek": {"eylem": "hasat", "adet": 1, "ipucu": "Takvim ekim vaktini gösteriyor: Tarla Sahası'nda bir ürün ek, sula ve hasat et.",
			"baslik": "Takvim Yanılmadı", "metin": "Venüs'ün doğuşuna göre ektiğin teras, komşu tarlalar kururken ürün verdi."},
		"sokak": ["Itzamna yıldızlara bakıp yağmuru bilirmiş.", "Cenote'nin suyu yedi basamak indi.", "Orman kesildikçe hava daha da ısındı.", "Chaac'ın maskesine her sabah bakıyorum, bulut yok."],
		"npc": {
			"npc_farmer": {"soru": "Yıldızlar yağmuru iki ay geç gösteriyor. Tohumu şimdi mi atalım, bekleyelim mi?", "sikke": "Beklerken aç kalmayın diye %s bırakıyorum.", "esya": ["siyez_seeds", "Bu dayanıklı tohumu deneme terasına ek."],
				"secim": [["Yarı Yarıya", "Yarısını şimdi, yarısını iki ay sonra ekelim.", "Biri tutmasa öbürü tutacak. Akıllıca!", "gida"], ["Üç Kız Kardeş", "Mısır, fasulye ve kabağı bir arada ekip toprağı gölgeleyelim.", "Toprak nemini korudu.", "su"], ["Göğe Uy", "Halka takvimi anlatıp hep birlikte bekleyelim.", "Köyler aynı gün ekime başladı.", "duzen"]]},
			"npc_priest": {"soru": "Kral benden yağmur günü istiyor; yanlış söylersem başım gider. Hesabın ne diyor?", "sikke": "Gözlem için yeni taş aletlere %s ayırıyorum.", "esya": ["water_amphora", "Bekleyen halka bu suyu dağıt, sabırları artsın."],
				"secim": [["Doğruyu Söyle", "Krala kesin gün değil, bir aralık verelim.", "Kral dürüstlüğe saygı duydu; panik olmadı.", "duzen"], ["Haznelere Bak", "Gün saymak yerine chultunları yalıtalım.", "İlk çiseleme bile hazneyi doldurdu.", "su"], ["Tutulma Şöleni", "Yaklaşan tutulmada ambarı ortak şölene açalım.", "Halk birlikte yedi, istifçilik bitti.", "gida"]]},
			"npc_warrior": {"soru": "Komşu şehir cenotemize el koymak istiyor. Jaguar savaşçılarım hazır. Emrin?", "sikke": "Elçilere yol hediyesi olarak %s verin.", "esya": ["barley_ration", "Elçiyi aç göndermeyin; bu erzak onun."],
				"secim": [["Top Oyunu", "Hakkı savaşla değil top oyunuyla belirleyelim.", "Kazandık! Kimsenin kanı akmadı.", "duzen"], ["Ortak Kuyu", "Sabah onlar, akşam biz su alalım.", "İki şehir birlikte kuyuyu derinleştirdi.", "su"], ["Kakao Barışı", "Suya karşılık kakao ve mısır isteyelim.", "Kervan dolusu kakao geldi.", "para"]]}
		}
	},
	"andalusian_engineer": {
		"order": [1, 2, 0, 3, "ek", 4],
		"ek": {"eylem": "uretim", "adet": 1, "ipucu": "Noria'nın yedeği yok: Üretim Tezgâhı'nda 1 kez üretim yap.",
			"baslik": "Yedek Parça Hazır", "metin": "Ürettiğin parça sayesinde su dolabı bir gün bile durmadan dönecek."},
		"sokak": ["Noria'nın gıcırtısı Kurtuba'nın ninnisidir.", "Portakal çiçekleri bu yıl erken döküldü.", "İbn Bassal toprağı koklayıp suyunu bilirmiş.", "Nehir taş köprünün ayağından aşağı indi."],
		"npc": {
			"npc_farmer": {"soru": "Portakalım mı, buğdayım mı yaşasın? İkisine birden su yok üstadım.", "sikke": "Ağaçlara elle su taşıtmak için %s veriyorum.", "esya": ["siyez_seeds", "Buğdayın yerine az su isteyen bu tohumu ek."],
				"secim": [["Gölge Tarımı", "Buğdayı portakalın gölgesine ekip suyu iki kez kullanalım.", "Tek suyla iki ürün!", "gida"], ["Gömülü Testi", "Köklerin yanına sızdıran testiler gömelim.", "Su yüzeye çıkmadan köke ulaştı.", "su"], ["Çiçek Suyu", "Dökülen çiçekten esans yapıp satalım.", "Saray bütün şişeleri aldı.", "para"]]},
			"npc_priest": {"soru": "Su Mahkemesi'nde zengin bir bey, nöbet saatini satın almak istiyor. Hükmüm ne olsun?", "sikke": "Fakir bahçıvanların mahkeme harcı benden: %s.", "esya": ["water_amphora", "Davayı bekleyenlere bu suyu ikram edelim."],
				"secim": [["Su Satılmaz", "Saat kişinin değil, tarlanındır; satılamaz.", "Hüküm alkışlandı; mahkemeye güven arttı.", "duzen"], ["Bey Ark Yapsın", "Saat isterse önce ortak arkı onarsın.", "Bey arkı onarttı, kayıp yarıya indi.", "su"], ["Ceza Fonu", "Rüşvet teklifine ceza keselim, fona yazalım.", "Fon doldu, kimse yeniden denemedi.", "para"]]},
			"npc_warrior": {"soru": "Nehrin yukarısındaki kale suyu kesmekle tehdit ediyor. Köprüyü mü tutalım, elçi mi gönderelim?", "sikke": "Elçinin yol masrafı benden: %s.", "esya": ["barley_ration", "Kaleye bu erzakla gidelim; kuşatma onları da aç bıraktı."],
				"secim": [["Bilgi Takası", "Onlara da su dolabı kurmayı öğreteyim.", "Kale kapıyı açtı, su kesilmedi.", "su"], ["Köprü Nöbeti", "Köprüde silahsız ama kalabalık duralım.", "Kararlılığımızı görüp vazgeçtiler.", "duzen"], ["Meyve Kervanı", "Kuru incir ve badem karşılığı anlaşalım.", "Karşılığında un gönderdiler.", "gida"]]}
		}
	},
	"ottoman_kadi": {
		"order": [0, 3, "ek", 2, 1, 4],
		"ek": {"eylem": "satis", "adet": 1, "ipucu": "Narh fiyatını sen göster: Pazar Tezgâhına ürün koy ve bir müşteriye adil fiyata sat.",
			"baslik": "Narh Defterine İlk Satır", "metin": "Kadının kendisi adil fiyata satış yapınca esnaf da terazisini düzeltti."},
		"sokak": ["Kadı Efendi tefeciyi divana çekmiş!", "Bir okka un üç akçe oldu, olur şey değil.", "İmaretten çorba dağıtılıyor, sıra uzun.", "Dedem böyle kuraklığı Celali zamanında görmüş."],
		"npc": {
			"npc_farmer": {"soru": "Kadı Efendi, komşum suyumun yönünü değiştirdi, ben de arkını yıktım. İkimiz de haksız mıyız?", "sikke": "İki arkın onarımı için %s benden.", "esya": ["siyez_seeds", "İkiniz de bu tohumu ekin, hasadı paylaşın."],
				"secim": [["Sulh Hükmü", "İkiniz birlikte tek bir büyük ark kazacaksınız.", "Yan yana kazarken barıştılar.", "duzen"], ["Ark Sicili", "Her arkın yerini sicile yazdıralım.", "Kayıt olunca su çalınmaz oldu.", "su"], ["Ortak Harman", "Ceza olarak hasadın bir kısmı imarete verilsin.", "İmaret kazanı doldu.", "gida"]]},
			"npc_priest": {"soru": "Vakıf malını kıtlıkta satmak günah mı, satmamak mı? Halk cevap bekliyor.", "sikke": "Vakfa dokunmadan önce benim kesemden %s çıksın.", "esya": ["water_amphora", "Sebile bu suyu koyalım, gerisini düşünürüz."],
				"secim": [["Kiraya Ver", "Satmayalım, dükkânları kiraya verip un alalım.", "Kiralar peşin geldi.", "para"], ["İmaret Önce", "Can, maldan önce gelir; kazan için harcayalım.", "İki bin kişi doydu.", "gida"], ["Künk Tamiri", "Parayı su yoluna yatıralım, kalıcı hayır olsun.", "Künklerden yine su sesi geliyor.", "su"]]},
			"npc_warrior": {"soru": "Bir çocuğu un çalarken yakaladım. Kanun belli, ama çocuk aç. Ne yapayım?", "sikke": "Çalınan unun bedelini ben ödüyorum: %s.", "esya": ["barley_ration", "Bu erzakı ailesine götür, çocuğu da bırak."],
				"secim": [["Çırak Olsun", "Çocuğu fırına çırak verelim.", "Artık ekmek çalmıyor, pişiriyor.", "gida"], ["İstifçiyi Bul", "Asıl suçlu unu saklayan; mahzenini basalım.", "Mahzenden kırk çuval çıktı!", "para"], ["Mahalle Kefaleti", "Mahalle ona kefil olsun, af çıkaralım.", "Mahalle birbirine sahip çıktı.", "duzen"]]}
		}
	},
	"anatolian_seedkeeper": {
		"order": ["ek", 2, 0, 1, 3, 4],
		"ek": {"eylem": "hasat", "adet": 1, "ipucu": "Ata tohumunu dene: Tarla Sahası'nda bir ürün ek, sula ve ilk hasadını al.",
			"baslik": "Ata Tohumu Tuttu!", "metin": "Kurak toprakta başak veren tohum bütün köye umut oldu; komşular avuç avuç istiyor."},
		"sokak": ["Elif Ana'nın tohumu taşta bile biter.", "Nenem tohumu küle sarar saklardı.", "Bu yıl yağmur duasına üç kez çıktık.", "Değirmen dönmüyor, dere kurudu."],
		"npc": {
			"npc_farmer": {"soru": "Elif Ana, tüccar yeni bir tohum satıyor, bir ekip on alırmışız. Alayım mı?", "sikke": "Önce küçük bir çuval deneyelim, parası benden: %s.", "esya": ["siyez_seeds", "Al sana denenmiş ata tohumu; yanına ek de gör."],
				"secim": [["Yan Yana Dene", "İkisini yan yana ek, yazın sonunda toprak söylesin.", "Yeni tohum yandı, seninki ayakta kaldı!", "gida"], ["Tohum Takası", "Para verme; köyler arası tohum takası kuralım.", "Sekiz köy tohum getirdi.", "duzen"], ["Kuru Tarım", "Toprağı erken sürüp nemi içine hapsedelim.", "Kazmayı vurunca nemli toprak çıktı.", "su"]]},
			"npc_priest": {"soru": "Köyün gençleri şehre gitmek istiyor. Onlara burada kalmaları için ne söyleyeyim?", "sikke": "Gençlere çift öküz almak için %s veriyorum.", "esya": ["water_amphora", "Tarladaki gençlere bu suyu götür, konuşmaya sonra başla."],
				"secim": [["Tohum Mirası", "Her gence saklaması için bir tohum torbası emanet edelim.", "Emaneti alan genç köyde kaldı.", "duzen"], ["İmece Kuyusu", "Birlikte yeni bir kuyu kazalım, adını onlar koysun.", "'Umut Kuyusu' suya kavuştu.", "su"], ["Kilim Pazarı", "Kışın kilim dokuyup şehirde satalım.", "İlk kilimler iyi para etti.", "para"]]},
			"npc_warrior": {"soru": "Eşkıya, tohum ambarının yerini öğrenmiş. Yarın gece gelecekler.", "sikke": "Ambara demir kilit yaptırın: %s.", "esya": ["barley_ration", "Dağdaki aç adama bu erzakı bırakın; belki dönüp gider."],
				"secim": [["Dağıt Sakla", "Tohumu tek ambarda tutmayıp evlere dağıtalım.", "Ambarı boş bulup gittiler.", "gida"], ["Köpek ve Davul", "Köy nöbeti kurup davulla haberleşelim.", "Davul sesini duyunca kaçtılar.", "duzen"], ["Kuyuyu Ört", "Kuyuların ağzını örtüp suyu gizleyelim.", "Susuz kalınca dağa çekildiler.", "su"]]}
		}
	},
	"hydro_rail_engineer": {
		"order": [0, 1, "ek", 3, 2, 4],
		"ek": {"eylem": "uretim", "adet": 1, "ipucu": "Tulumbanın valfi eksik: Üretim Tezgâhı'nda 1 kez buhar valfi üret.",
			"baslik": "Basınç Yerinde!", "metin": "Yeni valf takıldı; tulumba kırk metre derinden su çekmeye başladı."},
		"sokak": ["Tren düdüğünü duyunca çocuklar una koşuyor.", "Hasan Bey yerin altındaki suyu buharla çekiyor.", "Ankara'dan telgraf var: orada da yağmur yok.", "Sürülerin yarısını bu kış kaybettik."],
		"npc": {
			"npc_farmer": {"soru": "Şu buharlı makine kuyumun suyunu kurutur mu mühendis bey? Köylü korkuyor.", "sikke": "Kuyun azalırsa zararını öderim, al %s kapora.", "esya": ["siyez_seeds", "Sondaj sürerken tarlana bu tohumu ek."],
				"secim": [["Ölçü Çubuğu", "Kuyuna ölçü çubuğu koyalım, her gün birlikte bakalım.", "Rakamları gören köylünün korkusu geçti.", "duzen"], ["Köy Hattı", "Tulumbadan köye bir boru hattı çekelim.", "İlk musluk köy meydanında aktı.", "su"], ["Buharlı Harman", "Makineyi boş zamanında harmanda kullanalım.", "On günlük iş iki güne indi.", "gida"]]},
			"npc_priest": {"soru": "Tek bir telgraf hakkımız kaldı. Un mu isteyelim, doktor mu, mühendis mi?", "sikke": "İkinci telgrafın ücreti benden: %s.", "esya": ["water_amphora", "Cevap gelene dek bekleyenlere bu suyu verelim."],
				"secim": [["Un Treni", "Önce un! Aç insan beklemez.", "Üç gün sonra on vagon un geldi.", "gida"], ["Sondaj Ekibi", "Mühendis isteyelim, su kalıcı olsun.", "İkinci sondaj ekibi yola çıktı.", "su"], ["Doktor", "Salgın başlamadan doktor isteyelim.", "Doktor yetişti, salgın çıkmadı.", "duzen"]]},
			"npc_warrior": {"soru": "Aç kalabalık un trenini durdurmak istiyor. Ateş emri vermek istemiyorum. Ne yapalım?", "sikke": "İlk vagonun parasını ben ödeyeyim: %s.", "esya": ["barley_ration", "Öndeki çocuklara bu erzakı verin, kalabalık yumuşar."],
				"secim": [["Yerinde Dağıt", "Treni burada durdurup unu liste ile dağıtalım.", "Herkes payını aldı, kimse itişmedi.", "gida"], ["Halktan Muhafız", "Kalabalıktan gönüllü muhafız seçelim.", "Kendi unlarını kendileri korudu.", "duzen"], ["Vagon İşi", "Yük boşaltana gündelik verelim.", "Meydanda pazar bile kuruldu.", "para"]]}
		}
	},
	"climate_director": {
		"order": [2, 3, 1, "ek", 0, 4],
		"ek": {"eylem": "sandik", "adet": 2, "ipucu": "Afet çantası kampanyasını başlat: Ev Sandığı'na çantandan 2 ürün koy.",
			"baslik": "72 Saatlik Stok Hazır", "metin": "Evindeki afet stoğunu paylaştın; binlerce hane aynı çantayı hazırladı."},
		"sokak": ["Baraj yüzde on ikiye düşmüş, haberde söylediler.", "Bizim sitede artık gri su kullanıyoruz.", "Dr. Deniz musluk başına ölçüm istiyor.", "Kırk iki derece! Nisan ayındayız."],
		"npc": {
			"npc_farmer": {"soru": "Damla sulamaya geçtim ama sensörden anlamıyorum. Yanlış yaparsam ürün gider.", "sikke": "Köye bir teknik eleman tutalım: %s.", "esya": ["smart_sensor", "Bu sensörü birlikte kuralım, ilk hafta beraber izleyelim."],
				"secim": [["Çiftçi Okulu", "Tarla başında uygulamalı kurs açalım.", "Kursu bitiren çiftçi komşusuna öğretti.", "duzen"], ["Gece Programı", "Sistemi gece sulayacak şekilde ayarlayalım.", "Tüketim yüzde kırk düştü.", "su"], ["Uydu Takibi", "Tarlaları uydudan izleyip tek tek uyaralım.", "Hastalık erken yakalandı, ürün kurtuldu.", "gida"]]},
			"npc_priest": {"soru": "Sosyal medyada 'su bitmeyecek, abartıyorlar' yayılıyor. Kamuoyuna nasıl sesleneceksin?", "sikke": "Bağımsız bir ölçüm raporu için %s ayırıyorum.", "esya": ["water_amphora", "Basına bu şişeyi göstereyim: kişi başına düşen günlük su bu."],
				"secim": [["Canlı Sayaç", "Baraj seviyesini her meydanda canlı gösterelim.", "Rakamı gören musluğu kapattı.", "su"], ["Açık Oturum", "Eleştirenleri de çağırıp yayında tartışalım.", "Şeffaflık güveni geri getirdi.", "duzen"], ["Tasarruf Ödülü", "Az kullanana fatura indirimi verelim.", "Tasarruf yarışa dönüştü, bütçe rahatladı.", "para"]]},
			"npc_warrior": {"soru": "Sıfır Günü gelirse tanker nerede duracak? Hastane, okul, mahalle; hepsi arıyor.", "sikke": "İki ek tanker kiralayalım: %s.", "esya": ["barley_ration", "Dağıtım gönüllülerine bu kumanya benden."],
				"secim": [["Hastane Önce", "Öncelik sırası: hastane, okul, sonra mahalle.", "Tek bir ameliyat bile aksamadı.", "duzen"], ["Mahalle Deposu", "Her mahalleye şimdiden depo koyalım.", "Depolar doldu, kuyruk oluşmadı.", "su"], ["Gıda Kolisi", "Tankerlerle birlikte gıda kolisi de gönderelim.", "Yaşlılar evinden çıkmadan doydu.", "gida"]]}
		}
	},
	"agro_engineer": {
		"order": [1, "ek", 0, 2, 3, 4],
		"ek": {"eylem": "ekim", "adet": 1, "ipucu": "Örtü bitkisi denemesi: Tarla Sahası'na kurakçıl bir ürün ek.",
			"baslik": "Toprak Yeniden Canlı", "metin": "Ektiğin deneme parselinde solucanlar geri döndü. Toprak artık suyu tutuyor."},
		"sokak": ["Karapınar'da yeni bir obruk açılmış.", "Başak Hanım toprağı kürekle değil, burnuyla tanıyor.", "Mısır ekmeyi bıraktık, nohut daha iyi.", "Kompost kokuyor ama işe yarıyor!"],
		"npc": {
			"npc_farmer": {"soru": "Banka traktörü istiyor, ben pancardan vazgeçemiyorum. Nohutla borç ödenir mi?", "sikke": "İlk taksitin için kooperatiften %s verelim.", "esya": ["siyez_seeds", "Bu siyez tohumunu dene, fırıncılar kapış kapış alıyor."],
				"secim": [["Sözleşmeli Alım", "Fabrikayla ekim öncesi alım sözleşmesi yapalım.", "Avans geldi, traktör kaldı.", "para"], ["Karışık Ekim", "Yarısı nohut, yarısı siyez olsun; risk bölünsün.", "İki üründen biri mutlaka tutuyor.", "gida"], ["Örtü Bitkisi", "Boş tarlaya fiğ ekelim, toprak suyu tutsun.", "Sulama sayısı dörtten ikiye indi.", "su"]]},
			"npc_priest": {"soru": "Tohum kütüphanemize bir şirket talip oldu; patentini istiyor. Öğrencilerim bölündü.", "sikke": "Avukat masrafı için %s bağışlıyorum.", "esya": ["water_amphora", "Seradaki nadir fideleri bu suyla yaşatalım."],
				"secim": [["Açık Kaynak", "Tohumları açık lisansla herkese verelim.", "Üç yüz çiftçi kopya aldı; artık kaybolmaz.", "duzen"], ["Ortak Ar-Ge", "Patentsiz, yalnız araştırma ortaklığı yapalım.", "Şirket laboratuvar parasını ödedi.", "para"], ["Köy Bankası", "Her köye bir tohum dolabı kuralım.", "Dolaplar doldu, ekim başladı.", "gida"]]},
			"npc_warrior": {"soru": "Obruk, köy okuluna yüz metre kala açıldı. Taşınalım mı, önlem mi alalım?", "sikke": "Zemin etüdü için %s ayırıyorum.", "esya": ["barley_ration", "Çadırda kalan ailelere bu erzak gitsin."],
				"secim": [["Okulu Taşı", "Önce çocuklar: okulu hemen taşıyalım.", "Bir hafta sonra bahçe çöktü. İyi ki taşımışız.", "duzen"], ["Kuyuları Dinlendir", "Çevredeki kuyuları bir yıl kapatalım.", "Yeraltı suyu ilk kez yükseldi.", "su"], ["Göçene Tarla", "Taşınan ailelere güvenli tarla verelim.", "Yeni tarlalar ekildi bile.", "gida"]]}
		}
	},
	"desalination_specialist": {
		"order": [3, 1, 2, "ek", 0, 4],
		"ek": {"eylem": "balik", "adet": 1, "ipucu": "Deniz sağlıklı mı? Balık Tutma İskelesi'nde 1 kez balık yakalayıp örnek al.",
			"baslik": "Deniz Örneği Temiz", "metin": "Yakaladığın balık sağlıklı çıktı: tesisin tuzlu atığı koya zarar vermiyor."},
		"sokak": ["Musluktan akan artık deniz suyuymuş, tadı güzel.", "Paneller tozlanınca su kesiliyor.", "Kaan Bey denizi içilir yaptı!", "Balıkçılar tuzlu atıktan endişeli."],
		"npc": {
			"npc_farmer": {"soru": "Arıtılmış su pahalı. Domatesim bu suyu kaldırır ama cebim kaldırmaz.", "sikke": "İlk ayın su faturası benden: %s.", "esya": ["smart_sensor", "Bu sensörle yalnız gerektiği kadar sula."],
				"secim": [["Topraksız Sera", "Suyu döndüren topraksız seraya geçelim.", "Onda bir suyla aynı ürün!", "gida"], ["Karışım Suyu", "Arıtılmış suyu yağmur suyuyla karıştıralım.", "Maliyet yarıya, mineral dengeye geldi.", "su"], ["Gündüz Tarifesi", "Güneş varken üretilen suyu ucuza satalım.", "Çiftçi kazandı, tesis de.", "para"]]},
			"npc_priest": {"soru": "Tesis kapasitesini ikiye katlarsak kıyıdaki kaplumbağa kumsalı gidecek. Etik kurul ne desin?", "sikke": "Kumsal araştırması için %s ayırıyorum.", "esya": ["water_amphora", "Genişlemeden önce bu suyun bir damlasını bile boşa harcamayalım."],
				"secim": [["Kumsal Kalsın", "Genişlemeyelim, şebeke kaçaklarını onaralım.", "Kaçaklar kapanınca genişlemeye gerek kalmadı.", "su"], ["Yüzer Ünite", "Yeni üniteyi açıkta yüzer platforma kuralım.", "Kumsal da su da kurtuldu.", "duzen"], ["Tuz Geri Kazanımı", "Atıktaki tuzu ve magnezyumu satalım.", "Atık gelir kapısı oldu.", "para"]]},
			"npc_warrior": {"soru": "Fırtına geliyor, tesis dört saat elektriksiz kalabilir. Neyi açık tutalım?", "sikke": "Yedek batarya kiralayalım: %s.", "esya": ["barley_ration", "Gece vardiyasına bu kumanyayı götür."],
				"secim": [["Depoları Doldur", "Fırtınadan önce bütün depoları dolduralım.", "Dört saat kimse fark etmedi bile.", "su"], ["Hastane Hattı", "Yalnız hastane ve bakımevi hattı açık kalsın.", "Kritik hat bir an bile durmadı.", "duzen"], ["Soğuk Zincir", "Gıda depolarının soğutmasını koruyalım.", "Tonlarca gıda bozulmaktan kurtuldu.", "gida"]]}
		}
	}
}


static func get_story(char_id: String) -> Dictionary:
	return STORIES.get(char_id, {})


## Karakterin görevlerini kendi sırasına dizer ve ek görevini araya ekler.
static func arrange_quests(char_id: String, base: Array) -> Array:
	var story := get_story(char_id)
	if story.is_empty():
		return base
	var out: Array = []
	for o in story["order"]:
		if o is int:
			if o < base.size():
				out.append(base[o])
		else:
			var ek: Dictionary = story["ek"]
			out.append({
				"type": "activity", "event": ek["eylem"], "count": ek["adet"],
				"target": ACTIVITY_TARGETS[ek["eylem"]], "hud_hint": ek["ipucu"],
				"action_title": ek["baslik"], "action_desc": ek["metin"],
				"water": 9, "food": 9, "order": 9
			})
	return out


static func get_npc_story(char_id: String, npc_id: String) -> Dictionary:
	return get_story(char_id).get("npc", {}).get(npc_id, {})


## 2. tur: soruyu ve şıkları karakterin senaryosundan üretir.
static func build_turn2(char_id: String, npc_id: String, npc_name: String) -> Dictionary:
	var s := get_npc_story(char_id, npc_id)
	var choices: Array = []
	for c in s["secim"]:
		var opt: Dictionary = REWARDS[c[3]].duplicate()
		opt["tag"] = c[0]
		opt["text"] = c[1]
		opt["reply"] = c[2]
		choices.append(opt)
	return {"question": "%s: '%s'" % [npc_name, s["soru"]], "choices": choices}
