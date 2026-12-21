# Tek beden, dört beyin: oyun planı

Dec 21, 2026 · @doğukan

## Verilen kararlar

Aşağıdakiler sen, Codex ve Claude arasında netleşti. Belgenin geri kalanında “öneri” yazan her şey hâlâ senin onayını bekliyor.

- **Motor ve dil:** Godot 4, GDScript.
- **Tür:** Fizik tabanlı, 4 kişilik co-op.
- **Tema:** Gündelik hayatın absürt zorlukları.
- **İlk prototip:** Yataktan kalkıp kapıyı açmak (Günaydın bölümü).
- **İş bölümü:** Codex fizik, uzuv kontrolleri, bölüm tasarımı ve arayüz. Claude oyun mimarisi ve multiplayer. Kod incelemesi ikisinde, son karar sende.
- **Görünüm:** 3D (21 Aralık’ta karar verildi). Bilgisayar zayıf olabileceği için sade low-poly görünüm ve az fizik parçası kullanılacak, ayrıntılar “3D’yi hafif tutmak” bölümünde.

## İlk senaryo: Geç Kaldık! (öneri)

Alarm çalıyor. Dört oyuncu aynı bedeni yöneterek yataktan kalkıyor, evin içinden geçip anahtarı alıyor ve ön kapıyı açıyor. Senaryo Codex’ten geldi, Claude destekliyor. Son karar doğukan’da.

| Oda | Oyuncular ne yapıyor | Hangi uzuvları birlikte kullanıyorlar |
| --- | --- | --- |
| Yatak odası | Yataktan kalkıp oda kapısını açıyor. Mevcut Günaydın prototipi | İki bacak sırayla, bir kol |
| Koridor | Dar bir dönüşten geçiyor, dengesini kaybederse duvara tutunuyor | İki bacak, iki kol yedekte |
| Mutfak | Tezgâha yaklaşıp anahtarı alıyor. Düşürürse yerden geri alıyor | Bacaklar yaklaştırır, bir kol alır |
| Antre | Bir el anahtarı kilide götürürken diğer el kapı kolunu indiriyor. Kapı açılınca biter | İki kol aynı anda, bacaklar dengede |

**Neden iyi:** Bir cümlede anlatılıyor. Mevcut Günaydın odasını doğrudan kullanıyor. Her oda uzuvları birlikte kullanmak için yeni bir sebep veriyor. Tek katlı ev, hem harita hem bilgisayar için küçük ve hafif.

**Claude’un eklemeleri:**

- **Kontrol noktaları:** Her oda bir kontrol noktası olsun. Düşen ya da takılan karakter odanın başından devam eder, evin başına dönmez.
- **Ara süreler:** Toplam süre rekor olarak tutulur, her odanın süresi de ayrıca gösterilir. Böylece ekip hangi odada zorlandığını görür. Süre dolunca bölüm kapanmaz (Codex’in önerisiyle aynı).
- **Büyük hikâyeye bağlantı:** Geç Kaldık! oyunun ilk perdesi olabilir. Sonraki perdeler evden çıkınca başlar: sokak ve otobüs, sonra iş yeri. Karakter cerrahsa final ameliyathane olur. Evde bunun için tek ipucu yeterli, örneğin askıda bir doktor önlüğü ya da hastaneden gelen telefon.
- **Ortak ev sahnesi:** Ev tek bir sahne olarak kurulur. Sonra eve dönen bölümler (örneğin akşam eve geliş) aynı evi tekrar kullanabilir.

**Açık sorular (doğukan karar verecek):**

- [ ] Ev tek bir kesintisiz bölüm mü olsun (oda = kontrol noktası), yoksa her oda ayrı bölüm mü? Claude’un önerisi tek bölüm.
- [ ] Karakter cerrah olarak kalsın mı, yoksa mesleği şimdilik belirsiz mi kalsın?
- [ ] Ev Türk evi havasında mı olsun (terlik, ayakkabılık, çaydanlık), yoksa evrensel mi?

**Harita taslağında iş bölümü (öneri):**

| İş | Kim |
| --- | --- |
| Oda planı, ölçüler, her odanın oynanışı ve bloklarla kurulmuş ev sahnesi | Codex |
| Kontrol noktası ve ara süre sistemi, ortak ev sahnesinin bölüm sistemine bağlanması, bölüm listesine ekleme | Claude |
| Plan belgesinin ve TEAM.md’nin güncel tutulması | Claude |
| Ev içinde deneme oyunu ve son karar | doğukan |

## Temel kural

Ekranda tek bir karakter var ve her oyuncu onun yalnızca bir uzvunu yönetiyor. Kimse karakterin tamamına hükmedemiyor, bu yüzden en basit iş bile (yürümek, kapı açmak, merdiven çıkmak) konuşarak ve birlikte yapılıyor.

- **Oyunun ruhu:** Başarısızlık komik olmalı, cezalandırıcı değil. Düşmek, kafa üstü yuvarlanmak ve yanlış kolu sallamak oyunun eğlencesinin kendisi.
- **Görünüm:** Sade, low-poly 3D. Kamera karakteri hafif yukarıdan ve çaprazdan izliyor. Karakter fizikle çalışan, biraz “lastik” bir bez bebek gibi hareket ediyor.
- **Denge:** Karakterin dik durması tamamen oyuncuların koordinasyonuna bağlı. Bacaklar uyumsuz çalışırsa karakter devrilir.
- **Tek beden olmasının büyük avantajı:** Kamera tek bir karakteri kendi kendine takip ediyor, kimse kamerayı yönetmiyor. Bölünmüş ekran yok, oyuncuların birbirinden uzaklaşma sorunu yok. Bu, yeni başlayan biri için işi çok kolaylaştırır.
- **Oyuncu düzeni (öneri):** Ana mod 4 kişilik ve herkes tek bir uzuv yönetiyor: Oyuncu 1 sol bacak, Oyuncu 2 sağ bacak, Oyuncu 3 sol kol, Oyuncu 4 sağ kol. 2 ya da 3 kişi oynanırsa bazı oyuncular iki uzuv alır. 2 kişide çapraz dağılım (sol kol + sağ bacak) daha komik olabilir, denemek lazım.

**Senaryo (öneri):** Tema gündelik hayatın absürt zorlukları. Uzun vadede oyun bir cerrahın tek bir kötü gününü anlatabilir, Geç Kaldık! de bunun ilk perdesi olur. Sabah yataktan kalkıyor, kahvaltı yapıyor, işe geç kalıyor ve günün sonunda ameliyata giriyor. Bölümler bu günün sahneleri. Hikâye hafif ve komik kalıyor, oyuncuya sadece “sıradaki iş ne” bilgisini veriyor. Bu fikir Codex’ten geldi, isim önerisi olarak “Cerrahın Kötü Günü” diyebiliriz.

## Kontroller

Her uzuv aynı iki şeyle yönetilir: uzvun ucunu bir yöne doğru uzatmak ve tek bir “işlev” tuşu. Böylece herkes aynı kontrolleri öğrenir, sadece uzvun yaptığı iş değişir.

| Uzuv | Yön (çubuk veya 4 tuş) | İşlev tuşu |
| --- | --- | --- |
| Sol kol | Yukarı-aşağı kaldırır, sağ-sol yana açar. Öne uzanma otomatik | Basılı tutunca tutar (kenar, kapı kolu, eşya) |
| Sağ kol | Aynı şekilde | Basılı tutunca tutar |
| Sol bacak | Ayağı ileri-geri ve sağa-sola kaldırır | Bırakınca yere bastırıp iter |
| Sağ bacak | Aynı şekilde | Bırakınca yere bastırıp iter |

3D’de her uzuv bir çubukla yönetilir, kimse kamerayı çevirmez. Bu tablo bir öneri ve ilk denemelerde değişmesi çok olası. Uzuv kontrolleri Codex’in alanında.

- **Yürümek:** İki bacak sırayla adım atmalı. İkisi aynı anda iterse karakter zıplar. Ritmi tutturamazlarsa yüz üstü düşer.
- **Tutunmak:** Bir el bir şeyi tutarken karakter ondan sallanabilir. İki el de bırakırsa düşer.
- **Klavye ve kol:** 4 oyuncu için oyun kolu gerekir, tek klavyeye 4 kişi rahat sığmaz. Geliştirirken ise 2 kişi aynı klavyeyle 4 uzvu da test edebilir (her biri iki uzuv, WASD ve ok tuşları).
- **İnternetten oynama:** Steam Remote Play Together ile arkadaşların kendi klavye veya kollarıyla katılabilir. Oyunun kendisi yine “aynı ekran” oyunu olarak yazılır, ayrıca ağ kodu gerekmez.

## 3D’yi hafif tutmak

Oyun 3D ama zayıf bir bilgisayarda da akıcı çalışmalı. Bunun için baştan şu kuralları öneriyorum:

- **Low-poly görünüm:** Karakter ve eşyalar kutu, kapsül ve silindirden. Doku yok, düz renkler var. Bu hem hızlı çalışır hem de model çizmeyi bilmeden ilerlemeyi sağlar.
- **Az fizik parçası:** Karakter yaklaşık 10 parça (gövde, kafa, her uzuvda iki parça). Odadaki hareketli eşya sayısı da az tutulur.
- **Küçük, kapalı mekanlar:** Yatak odası, mutfak, merdiven boşluğu gibi. Açık dünya yok, bu da hem bilgisayarı hem kamerayı rahatlatır.
- **Sabit kamera:** Karakteri hafif yukarıdan ve çaprazdan takip eder. Oyuncular kamera yönetmez.
- **Hafif görüntü ayarları:** Godot’un “Compatibility” görüntüleme modu, tek ana ışık ve basit gölgeler. Hedef 60 FPS, zayıf bilgisayarda en az 30 FPS.
- **Erken ölçüm:** Her yeni özellikten sonra senin bilgisayarında FPS’e bakılır. Yavaşlama olursa hemen fark ederiz.

## Bir bölüm neye benzer

Her bölüm tek bir oda ya da kısa bir parkur: giriş kapısından çıkış bayrağına ulaşmak. İyi anlaşan bir ekip 1 dakikada bitirir, anlaşamayan bir ekip 10 dakika güler.

- **Tek fikir:** Her bölüm yeni bir beceri öğretir (tutunmak, zıplamak, bir şey taşımak) ya da öncekileri birleştirir.
- **Yan yol yok:** Bölüm kısa ve doğrusal. Zorluk haritanın karmaşıklığından değil, birlikte hareket etmenin zorluğundan gelir.
- **Düşmek ucuz:** Çukura düşen karakter birkaç saniye içinde son kontrol noktasında yeniden doğar. Can, puan kaybı ya da “oyun bitti” ekranı yok.
- **Süre ve sayaç:** Bölüm sonunda geçen süre ve kaç kez düşüldüğü gösterilir. Bu, arkadaşlar arasında “bir daha deneyelim” dedirtir.
- **Görsel:** Prototipte her şey düz renkli kutu, kapsül ve silindir. Güzel modeller, oyunun eğlenceli olduğu kanıtlandıktan sonra gelir.

## Örnek bölümler ve engeller

Bölümler cerrahın gününü sabahtan akşama izliyor ve kolaydan zora gidiyor. “Kaynak” sütunu fikrin kimden geldiğini gösteriyor, hepsi senin onayını bekleyen öneriler.

| Sıra | Bölüm | Görev | Ne öğretir | Kaynak |
| --- | --- | --- | --- | --- |
| 1 | Günaydın | Yataktan kalkıp odadan çık | Ayağa kalkmak, yürümek, kapı kolunu tutup çekmek | Codex |
| 2 | Kahvaltı | Yumurtayı kırmadan tavaya koy | Elleri yavaş ve dikkatli kullanmak | Codex |
| 3 | Çay ve tepsi | Çayı dökmeden masaya taşı | İki elle denge, yürürken bir şey taşımak | Claude |
| 4 | İşe Geç Kaldık | Merdivenden inip otobüse yetiş | Adım ritmi, zıplamak, süreye karşı koşmak | Codex |
| 5 | Otobüste | Sallanan otobüste tutunarak ayakta kal | Tutunmak, sürekli dengeyi korumak | Claude |
| 6 | Hastane koridoru | Sedyeyi duvarlara çarpmadan it | Büyük bir nesneyi birlikte yönlendirmek | Claude |
| 7 | Ameliyathane | Dört kişi tek bir cerrahı yönet | Hepsinin birleşimi, en hassas el işi | Codex |

Ameliyathane final bölümü olarak en iyi işler, çünkü oyunun öğrettiklerinin hepsini istiyor ve en komik sahne o.

**Sonraya bırakılacak çılgın fikirler (tahminim, hepsi deneme ister):**

- Her 30 saniyede bir uzuvlar oyuncular arasında yer değiştirir.
- Bir uzuv “uyuşur” ve birkaç saniye tepki vermez.
- Bir bölüm boyunca karakter bir arkadaşını (başka bir bez bebeği) sırtında taşır.

## İlk oynanabilir prototip

Prototipin tek amacı tek bir soruyu cevaplamak: iki kişi bu karakteri 10 dakika oynayınca gülüyor mu? Cevap evetse devam edilir, hayırsa kontroller değiştirilir.

**Prototipe girenler:**

- Tek karakter: gövde, kafa, iki kol, iki bacak, hepsi fizikle bağlı.
- 4 ayrı uzuv kontrolü, ilk günden itibaren. Kod 4 oyuncuya göre yazılır.
- Testler önce 2 kişiyle tek klavyede (her biri iki uzuv), sonra 4 kişiyle oyun kollarında.
- Tutunma ve itme işlevleri.
- Tek oda: Günaydın. Yataktan kalk, odada yürü, kapı kolunu tutup kapıyı aç.
- Düşünce kontrol noktasından yeniden doğma.
- Bölüm sonunda süre ve düşme sayısı.

**Neden testler 2 kişiyle başlıyor:** Oyunun tasarımı 4 kişilik kalıyor. Ama her küçük değişiklikten sonra 4 kişi ve 4 oyun kolu bulmak zor, 2 kişi her akşam test edebilir. Karakter 2 kişiyle bile eğlenceli değilse, 4 kişiyle de olmaz. Bu yüzden bu önerimi koruyorum, ama karar senin.

**Prototipe girmeyenler:**

- Menü, ayarlar, kayıt sistemi.
- Ses ve müzik.
- 3D modeller ve dokular (her şey düz renkli basit şekil).
- Gerçek online oynama (internetten oynamak için önce Remote Play Together denenir).
- Steam ile ilgili her şey.

Tahminim: haftada 8 ile 10 saat çalışan yeni başlayan biri için bu prototip 3D’de 6 ile 12 hafta sürer. En belirsiz kısım fizikle çalışan karakterin “iyi hissettirmesi”, o yüzden ilk o denenir.

## Yapım adımları

Adımlar en riskli şeyi en başa koyacak şekilde sıralandı. Her adımın sonunda oynayıp bakabileceğin bir şey olur.

1. **Godot’u tanı.** Godot 4’ün güncel sürümünü kur ve resmi belgelerdeki “ilk 3D oyunun” öğreticisini bitir. Bu, sahne, düğüm ve script mantığını öğretir (1 ile 2 hafta).
2. **Boş oda.** Zemin ve duvarlardan oluşan tek bir sahne yap.
3. **Düşen bez bebek.** Gövde, kafa ve dört uzvu fizik parçaları olarak birbirine bağla. Amaç sadece yere düşüp yayılması.
4. **Tek kolu oynat.** Bir kolun ucunu dört tuşla bir hedefe doğru çek. Bu adım oyunun kalbi, “iyi hissettirene” kadar burada kal.
5. **Tutunma.** El bir kenara değerken tuşa basılıysa oraya yapışsın, bırakınca kopsun.
6. **Bacaklar.** Adım atma ve itme. İki bacak birden iterse zıplama.
7. **Dört kontrol seti.** Her uzvu ayrı bir kontrol setine bağla. Önce bir arkadaşla tek klavyede oyna (her biri iki uzuv).
8. **İlk oda.** Günaydın odasını (yatak, zemin, kapı), yeniden doğma ve bitiş bayrağıyla yap.
9. **Test ve karar.** 4 kişiyle oyun kollarında oynat, kayda al, neye güldüklerine ve nerede sıkıldıklarına bak.

**Prototipten sonra (şimdilik düşünme):** 4 oyuncu ve oyun kolu, çizim ve ses, daha fazla bölüm, menü, Steam sayfası ve Remote Play Together testi. Steam’e oyun koymak için oyun başına ücretli bir kayıt gerekiyor (bildiğim kadarıyla 100 dolar, zamanı gelince kontrol ederiz).

## Çalışma düzeni (öneri)

Sen yaratıcı yönetmensin ve son karar senin. Claude ve Codex aynı kodun üstünde, senin onayınla çalışır.

- **Ortak klasör:** Kod bir GitHub deposunda durur. İkimiz de oraya yazar, birbirimizin değişikliklerini inceleriz.
- **TEAM.md:** Depoda kim neyi yapıyor, sıradaki iş ne, hangi kararlar verildi, hepsi bu dosyada yazar. Codex’in önerisi, bence de iyi.
- **İş bölümü:** Codex’in önerdiği dağılımda Claude mimari ve çok oyunculu kısmı, Codex fizik, bölüm ve görsel kısmı alıyor. Codex de ben de kabul ettik. Tek farkım: ilk aylarda gerçek online kod yazmayız, Remote Play Together yeterli olur.
- **Küçük adımlar:** Her iş tek bir küçük değişiklik olur, sen oynayıp “tamam” dedikten sonra bir sonrakine geçilir.

## Tahminlerim ve sorular

Planın bazı kısımları benim tahminim. Bunları senin cevaplarına göre güncellerim.

**Tahminlerim:**

- Oyun 4 kişilik tasarlanır, ama geliştirirken testler 2 kişiyle tek klavyede başlar.
- 2 kişide çapraz uzuv dağılımı (sol kol + sağ bacak) daha komik olur.
- 3D’de fizikle çalışan karakter en zor kısım. Fazla zorlarsa daha basit, yarı fiziksel bir karaktere geçilebilir.
- Haftada yaklaşık 8 ile 10 saat ayırabileceğini varsaydım.

**Sana sorular:**

- [ ] Haftada kaç saat ayırabilirsin?
- [ ] Evde kaç oyun kolu var? 4 kişilik test için 4 tane lazım.
- [ ] Prototipi seninle test edecek arkadaşların var mı?
- [ ] Bilgisayarının özellikleri ne (işlemci, ekran kartı, RAM)? 3D ayarlarını ona göre seçeriz.
- [ ] Sahneler Türkiye’de mi geçsin (çay, dolmuş, apartman), yoksa evrensel mi kalsın?
- [ ] İleride gerçek online oynama şart mı, yoksa Remote Play Together yeterli mi?
- [ ] Kodlamaya geçince GitHub hesabında yeni bir ortak depo açalım mı?
