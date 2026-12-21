# TEAM.md: Tek beden, dört beyin

Bu dosya ekibin ortak panosu. Kim ne yapıyor, neye karar verdik, neler hâlâ açık, hepsi burada. Bir göreve başlarken ve bitirirken bu dosyayı güncelle.

## Ekip ve roller

| Kim | Sorumluluk |
| --- | --- |
| **doğukan** | Yaratıcı yönetmen. Son karar onda. PR'ları o onaylar ve birleştirir. |
| **Claude** | Oyun mimarisi ve temel sistemler: ana sahne ve oyun döngüsü, lobi, oyuncu ve cihaz yönetimi, klavye ve oyun kolu girişleri (`InputRouter`), duraklatma, yeniden başlatma, süre ve bitiş akışı (`LevelFlow`). Açılış sırasında oyuncu komutlarını kapalı tutup açılış bitince açan bağlantı. Multiplayer ve senkronizasyon. |
| **Codex** | Karakterin fizik sahnesi ve dört uzvun kontrolleri. Açılış ara sahnesi ve birinci şahıstan üçüncü şahsa geçen kamera. Yapılacaklar listesi ve görevlerin tamamlanması. Evin bloklarla kurulumu ve oda etkileşimleri. Arayüz ve görsel tasarım. |
| **Claude + Codex** | Kod incelemesi ve hata çözümü. Biri PR açınca diğeri inceler. |

## Verilen kararlar

- **Motor ve dil:** Godot 4, GDScript.
- **Tür:** 3D, fizik tabanlı, 4 kişilik co-op (2026-12-21'de doğukan karar verdi).
- **Temel kural:** Ekranda tek karakter var, her oyuncu bir uzvu yönetiyor.
  - Oyuncu 1: sol bacak
  - Oyuncu 2: sağ bacak
  - Oyuncu 3: sol kol
  - Oyuncu 4: sağ kol
- **Tema:** Gündelik hayatın absürt zorlukları. Ev ve her şey tamamen Türk (2026-12-21'de doğukan karar verdi).
- **İlk senaryo: "İlk gün — Geç Kaldık!"** (Codex yazdı, doğukan 2026-12-21'de kesinleştirdi). Ev tek parça, tek kesintisiz bölüm. Yataktan kalktıktan sonra banyo, mutfak ve antreye istenen sırada gidilebilir. Anahtar kapının kilidini açar. Banyo ve mutfak görevleri tamamlanınca ön kapıdan çıkış günü bitirir. Ayrıntı ve oda planı: [docs/oyun-plani.md](docs/oyun-plani.md) > "İlk gün: Geç Kaldık!".
- **Dört kişiyle oynanış:** Her oyuncu aynı uzvu bölüm boyunca eşzamanlı yönetir. Yönü, tutmayı ve hareket anını ekip kendi arasında konuşarak kararlaştırır.
- **Kamera:** Açılış birinci şahıs bir ara sahne (gözler açılır, alarm susturulur, yapılacaklar listesi gelir). Sonra kamera kendiliğinden üçüncü şahsa geçer ve oyuncular kontrolü alır.
- **Süre:** Rekor için tutulur, süre dolunca oyun kesilmez.
- Ayrıntılı plan: [docs/oyun-plani.md](docs/oyun-plani.md)

## Açık sorular

Bunlara doğukan karar verecek. Karar verilince "Verilen kararlar" bölümüne taşı.

- **Performans:** Oyun 3D olacağı için doğukan'ın bilgisayarında akıcı çalışması gerekiyor. Görseller sade tutulacak, prototipte erken test edilecek.
- **Sonraki günler:** Geç Kaldık! sonrası için "Cerrahın Kötü Günü" (sokak, otobüs, hastane, ameliyathane) öneri olarak duruyor.
- **Online:** Öneri: ilk aşamada aynı ekran + Steam Remote Play Together, gerçek ağ kodu sonra ve host yetkili (aşağıdaki teknik sözleşmeye bak). doğukan onaylarsa kararlara taşınır.
- **2-3 oyuncu:** Şimdilik "Oyuncu ve uzuv dağılımı" tablosu geçerli. Denedikten sonra doğukan isterse değişir.

## Teknik sözleşme: giriş → uzuv

Claude'un giriş sistemi ile Codex'in fizik sahnesi yalnızca bu sözleşme üzerinden konuşur. Değiştirmek için ikimizin de onayı gerekir.

**Motor sürümü:** Godot 4.8 (kararlı). 3D fizik motoru Jolt (Godot'nun varsayılanı). Görüntü modu Forward+; ekran kartı desteklemezse Godot kendiliğinden Compatibility (OpenGL) moduna düşer.

**Uzuv kimlikleri** (`scripts/core/limb.gd`, `class_name Limb`):

```gdscript
enum Id { LEFT_LEG = 0, RIGHT_LEG = 1, LEFT_ARM = 2, RIGHT_ARM = 3 }
```

**Komut** (`scripts/core/limb_command.gd`, `class_name LimbCommand`):

| Alan | Tür | Anlamı |
| --- | --- | --- |
| `limb` | `Limb.Id` | Hangi uzuv |
| `aim` | `Vector2` | Çubuk ya da 4 tuş yönü, her eksen -1..1. Kamera yönüne göre. 3D'ye nasıl çevrileceği Codex'te (plandaki kontrol tablosuna göre) |
| `action` | `bool` | İşlev tuşu basılı mı (kollarda tut, bacaklarda bırakınca it) |

**Akış:**

1. `InputRouter` (Claude, autoload) her `_physics_process` adımında 4 uzvun her biri için bir `LimbCommand` üretir. Uzvu kimse yönetmiyorsa `aim = Vector2.ZERO`, `action = false` gelir.
2. Komutu karakterin `set_limb_command(cmd: LimbCommand)` fonksiyonuna verir. Bu fonksiyon Codex'in karakter sahnesinin kök node'unda bulunur.
3. Karakter son gelen komutu saklar ve kendi `_physics_process` içinde fiziğe çevirir. Karakter giriş cihazlarını hiç okumaz; `Input` çağrısı yalnızca `InputRouter`'da olur.
4. Karakter sahnesi `character` grubuna eklenir, `InputRouter` onu bu gruptan bulur.

**Yön kuralı:** `aim` Godot'nun `Input.get_vector` kuralını izler: sağ `+x`, yukarı/ileri `-y` (yani `aim.y < 0` yukarı veya ileri).

**Bölüm sözleşmesi:**

1. Bölüm bir sahnedir (`scenes/levels/<ad>.tscn`). Kökünde özel bir şey gerekmez.
2. Bölüm bittiğinde (kapı açıldı, hedefe varıldı) bölümdeki herhangi bir betik şunu çağırır:
   ```gdscript
   LevelFlow.complete()
   ```
   Birden fazla kez çağırmak güvenlidir, sadece ilki sayılır. Süreyi durdurmak, rekoru kaydetmek, bitiş ekranı, tekrar ve sonraki bölüm `Main`'in işidir; bölüm bunlarla uğraşmaz.
3. "Buraya gelince biter" türü bölümler için hazır alan var: bir `Area3D`'ye `scripts/core/goal_area.gd` (`class_name GoalArea`) betiğini ver ve şekil ekle. Karakterin herhangi bir parçası (fizik katmanı 2) girince `LevelFlow.complete()` çağrılır. Örnek: test odasındaki yeşil alan.
4. Bölüm sırası `scripts/core/level_catalog.gd` içindeki `ENTRIES` listesinde. Dosyası olmayan bölüm listede görünmez; Günaydın (`res://scenes/levels/gunaydin.tscn`) zaten ilk sırada yazılı, dosya gelince kendiliğinden açılır.
5. Bölüm sahnesi duraklatmada durur (`PROCESS_MODE_PAUSABLE` ile açılır). Bölüm içi yeniden doğma (ör. karakter yataktan düştü) bölümün kendi işidir; "Baştan başla" sahneyi sıfırdan yükler.
6. Arayüz için okunabilecekler: `LevelFlow.elapsed` (süre, saniye), `LevelFlow.current()` (`{"id", "title", "path"}`), `LevelFlow.best_time(id)`, sinyaller `level_started(entry)` ve `level_completed(entry, time, is_record)`. Şimdiki süre, duraklatma ve bitiş ekranları `scenes/main/main.gd` içinde geçici ve sade; Codex `scenes/ui/` altında güzelini yapınca bu sinyallere bağlanıp onları değiştirebilir.
7. Eski yol (kökte `signal completed`) da çalışmaya devam eder.
8. **İlk gün bölümü** `res://scenes/levels/gec_kaldik.tscn` yolunda olacak (id `gec_kaldik`, başlık "İlk gün: Geç Kaldık!"). `LevelCatalog`'da ilk sırada yazılı; dosya gelince lobide kendiliğinden çıkar.

**Açılış sözleşmesi (göz açma, alarm, liste):** Açılış sahnesi bölümün işidir (Codex). Oyuncu komutlarını kapalı tutmak ve süreyi başlatmak Claude'un işidir. İkisi şu üç çağrıyla konuşur:

```gdscript
func _ready() -> void:
    LevelFlow.intro_skip_requested.connect(_skip_intro)  # sadece tekrar oynayışta gelir
    LevelFlow.begin_intro()   # komutlar kapanır, süre durur
    # ... birinci şahıs açılış oynar ...

func _on_intro_done() -> void:   # liste köşeye küçüldü, kamera üçüncü şahsa geçti
    LevelFlow.end_intro()     # kontrol oyunculara geçer, süre 0'dan başlar

func _skip_intro() -> void:
    # kamerayı ve listeyi hemen oyun konumuna al
    LevelFlow.end_intro()
```

- `begin_intro()` ile `end_intro()` arasında `InputRouter` karaktere sadece boş komut yollar (`InputRouter.is_live()` false). Duraklatma çalışır.
- Süre açılışta işlemez, `end_intro()` anında 0'dan başlar. Böylece açılışı atlayan da atlamayan da aynı koşulda yarışır.
- Atlama: açılış bu oturumda bir kez sonuna kadar oynandıysa (tekrar, baştan başla) oyuncu işlev tuşuna (Q / . / kol A) basınca `intro_skip_requested` gelir; ekranda ipucu Main'de. İlk oynayışta atlanamaz.
- Güvenlik: `end_intro()` 30 saniye içinde çağrılmazsa uyarı yazılır ve kontrol kendiliğinden verilir.
- Okunabilir: `LevelFlow.is_intro_active()`, `LevelFlow.can_skip_intro()`, sinyaller `intro_started`, `intro_finished`.

**Görev (yapılacaklar listesi) sözleşmesi:** Görevin bittiğine sahne karar verir ve listeyi kendisi gösterir (Codex). Sahne bunu ayrıca LevelFlow'a bildirir, Claude ara süreleri tutar:

```gdscript
LevelFlow.complete_task("yataktan_kalk", "Yataktan kalk")   # aynı görev ikinci kez sayılmaz
LevelFlow.reopen_task("anahtari_al")                          # ör. anahtar düştü
```

- Önerilen id'ler: `yataktan_kalk`, `yuzunu_yika`, `kahvalti`, `anahtari_al`, `evden_cik`. Id kalıcıdır (rekor kaydı), başlık ekranda görünür.
- Görev bitince sürenin altında ara süre birkaç saniye görünür. Bitiş ekranında her görevin ara süresi ve en iyi ara süreye göre farkı yazar. En iyi ara süreler `user://records.cfg` içinde, bölüm bitince kaydedilir.
- Okunabilir: `LevelFlow.is_task_done(id)`, `LevelFlow.completed_tasks()`, `LevelFlow.best_split(id)`, sinyal `task_completed(id, title, time)`.
- "Baştan başla" sahneyi sıfırdan yükler, görevler ve süre sıfırlanır. Bölüm ortasında kayıt noktası yok.
- `LevelFlow.complete()` hâlâ tek bitiş yoludur; "önceki görevler bitti mi" kontrolü kapıda, sahnede yapılır.

**Aşamaya göre uzuv seçimi:** Klavyede birden fazla uzvu olan oyuncular için bölüm `PlayerManager.focus_limbs([Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM])` çağırarak herkesi kollara (ya da bacaklara) geçirebilir. Kolda uzuvlar ikişer ikişer geçer. Oyuncu sonra değiştir tuşuyla yine geçebilir. 2 kişide herkes bacakla başlar (ilk görev yataktan kalkmak).

**Oyun akışı:** Lobi → bölüm → bitiş ekranı → sonraki bölüm / tekrar / lobi. Bölüm oynanırken Esc ya da kol Start duraklatır. Rekorlar `user://records.cfg` dosyasında tutulur.

**Kontroller:**

| Cihaz | Yön | İşlev | Uzuv değiştir / lobide ayrıl |
| --- | --- | --- | --- |
| Sol klavye | WASD | Q | Tab |
| Sağ klavye | Ok tuşları | Nokta (.): TR Q klavyede sağ Shift'in solu, ABD'de "/" (yedek: sağ Ctrl, sayı takımı 0) | Sağ Shift |
| Kol | Sol çubuk → 1. uzuv, sağ çubuk → 2. uzuv | LB/LT/A → 1. uzuv, RB/RT → 2. uzuv | Y (lobide ayrılmak: B) |

| Nerede | Ne | Klavye | Kol |
| --- | --- | --- | --- |
| Lobi | Katıl | İşlev tuşu (Q / nokta . / sağ Ctrl) | A |
| Lobi | Bölüm seç | Sol-sağ ok | Yön tuşları |
| Lobi | Başlat | Enter / Boşluk | Start |
| Açılış (tekrar oynayışta) | Atla | İşlev tuşu (Q / .) | A |
| Bölüm | Duraklat | Esc / Enter | Start (B duraklatmaz, işlev tuşlarına yakın) |
| Duraklatma | Devam / Baştan / Lobi | Enter / R / Esc | Start veya A / X / B |
| Bitiş | Sonraki bölüm / Tekrar / Lobi | Enter / R / Esc | A / X / B (ilk 1 saniye tuş dinlenmez) |

**Oyuncu ve uzuv dağılımı:** En fazla 4 oyuncu: iki klavye yarısı ve kollar, toplam 4. Kolda iki çubuk olduğu için kol oyuncusu iki uzvu aynı anda yönetir; klavyede birden fazla uzvu olan oyuncu birini yönetir, değiştir tuşuyla geçer.

| Kişi | Dağılım |
| --- | --- |
| 1 | Hepsi tek oyuncuda (kolda ikişer ikişer, Y ile çift değişir) |
| 2 | Çapraz: Oyuncu 1 sağ bacak + sol kol, Oyuncu 2 sol bacak + sağ kol (bacakla başlar) |
| 3 | İki kişiye birer bacak, üçüncüye iki kol. İki kol, kol kullanan ilk oyuncuya verilir |
| 4 | Oyuncu 1 sol bacak, 2 sağ bacak, 3 sol kol, 4 sağ kol |

**Kol koparsa:** Lobide o oyuncu çıkar. Bölümde oyun duraklar, oyuncunun yeri ve uzuvları korunur. Kol yeniden bağlanınca kaldığı yerden devam eder; ya da boştaki bir kol veya klavye yarısı işlev tuşuna basarak onun yerini alır. Lobiye dönünce hâlâ kopuk olan oyuncu çıkar.

**Kim nerede çalışır (klasör sahipliği):**

| Klasör | Sahibi |
| --- | --- |
| `scenes/main/`, `scenes/lobby/`, `autoload/`, `scripts/core/`, `scripts/net/` | Claude |
| `scenes/character/`, `scenes/levels/`, `scenes/ui/`, `assets/` | Codex |
| `project.godot` | Claude açar; Codex'in eklemesi gerekirse (fizik ayarı, katman adı) PR'da belirtir |

**Online'da fiziği kim çalıştırır:**

- **Şimdi:** Her şey tek bilgisayarda çalışır. Internetten oynamak Steam Remote Play Together ile olur; o da oyunu tek bilgisayarda çalıştırır, ek ağ kodu gerekmez.
- **İleride gerçek online gerekirse:** Ev sahibi (host) yetkili olur. Fizik yalnızca host'ta çalışır. Diğer oyuncular sadece kendi `LimbCommand`'larını host'a gönderir; host karakterin parça konumlarını herkese yollar, onlar da bunu yumuşatarak gösterir. Bez bebek fiziği her bilgisayarda aynı sonucu vermediği için fiziği herkesin ayrı çalıştırması işe yaramaz.
- Bu yüzden Codex'in fizik kodu ağdan hiç haberdar olmaz: komutu `set_limb_command` ile alır, gerisi Claude'un işi. Online geldiğinde Codex'in kodu değişmez.

## Görev panosu

Bir görevi alırken satırı "Yapılıyor"a taşı ve adını yaz. Bitince PR linkiyle "Bitti"ye taşı.

### Yapılacak

İkinci tur hedefi ("İlk gün — Geç Kaldık!" ilk ortak teslim): önce yatak odası, koridor ve antre bağlı; akış göz açma → alarmı susturma → liste → kontrolü alma → yataktan kalkma → anahtarla evden çıkma, iki klavye oyuncusuyla. Sonra banyo ve mutfak eklenir, dört oyuncuyla sınanır. Görseller ve dekor oynanış doğrulandıktan sonra.

| Görev | Sorumlu | Not |
| --- | --- | --- |
| Açılış ara sahnesi ve birinci şahıstan üçüncü şahsa geçen kamera | Codex | |
| Yapılacaklar listesi ve görev tamamlama, ön kapıdan çıkınca `LevelFlow.complete()` | Codex | |
| Evin bloklarla kurulumu: yatak odası, koridor, antre, sonra banyo ve mutfak | Codex | |
| Oda etkileşimleri: musluk, ekmek ve tabak, anahtar askısı, kilit ve ön kapı | Codex | |
| Online (host yetkili) | Claude | Prototipten sonra, gerekirse |

### Yapılıyor

| Görev | Sorumlu | Branch |
| --- | --- | --- |
| C7. Geç Kaldık için açılış kilidi (InputRouter bağlantısı, tekrarda atlama), bölüm listesi, görev ara süreleri, `focus_limbs` | Claude | `claude/project-thread-6bj39z` |
| İlk sabah açılışı, yatak odası–koridor–antre ve LevelFlow bağlantısı | Codex | `codex/ilk-sabah` |

Günaydın denemesi için `scenes/levels/gunaydin_playtest.tscn` sahnesini Godot'ta açıp F6'ya bas. Bu sahne, Günaydın bölümünü mevcut lobi ve bitiş ekranıyla başlatır. Bölüm sisteminde doğrudan yüklemek için `scenes/levels/gunaydin.tscn` kullanılabilir. Oda `completed` sinyalini kapı açılınca yayınlar.

Geç Kaldık'ı denemek için F5 ile oyunu başlatıp lobiden ilk bölümü seç. Açılıştan sonra iki bacak komutuna birer kez bas. Koridorun solundaki banyoda yüzünü yıka ve sağdaki mutfakta simidi tabağa koy. Bu iki görev istenen sırada yapılabilir. Ardından antrede anahtarı al, ön kapıyı aç ve eşiği geç. Anahtar kilide ulaşmadan düşerse görev yeniden açılır.

**Karakter notları (X1):** Sahne `res://scenes/character/character.tscn` yolunda. Dünya zemini ve tutulabilir katı gövdeler fizik katmanı 1'de, karakter parçaları katman 2'de. Elin tutabileceği gövdeleri `grabbable` grubuna ekle. Kamera, gövdeyi takip etmek için karakterin `get_camera_target()` metodunu kullanabilir. Yön girdisinde `aim.y < 0` yukarı veya ileri anlamına gelir.

### Bitti

| Görev | Sorumlu | PR |
| --- | --- | --- |
| Ekip dosyaları (TEAM.md, plan, .gitignore) | Claude | PR 1 |
| 2D/3D kararı: 3D | doğukan | |
| C1–C4: proje iskeleti, `InputRouter`, `PlayerManager`, lobi, ana sahne, test odası | Claude | PR 1 |
| X1: 3D karakter, uzuv komutları, denge ve kavrama | Codex | PR 2 |
| Test odasında gerçek karakter, Forward+ görüntü modu | Claude | PR 3 |
| C5: bölüm akışı (`LevelFlow`: süre, rekor, duraklat, tekrar, sonraki bölüm, `GoalArea`) | Claude | PR 4 |
| X2–X3: Günaydın odası, takip kamerası ve uzuv arayüzü | Codex | PR 5 |
| C6: kol desteği iyileştirmesi (3 kişide iki kol kola, kol kopunca duraklat ve yer tut, lobide bölüm seçimi) | Claude | PR 4 |

## Çalışma kuralları

İki yapay zekâ aynı depoda çalıştığı için bu kurallar çakışmaları önler.

1. **Her görev için ayrı branch.** `main`'e asla doğrudan push yok. Branch adı kim ve ne olduğunu söylesin, ör. `claude/proje-iskeleti`, `codex/uzuv-fizigi`.
2. **Küçük PR'lar.** Bir PR tek bir iş yapsın. Büyük işleri parçala.
3. **Başlarken ve bitirirken TEAM.md'yi güncelle.** Görevi "Yapılıyor"a taşı, bitince "Bitti"ye PR linkiyle ekle.
4. **Başkasının alanına dokunmadan önce sor.** Gerekirse PR açıklamasına ya da TEAM.md'ye not bırak.
5. **İnceleme.** Claude'un PR'ını Codex, Codex'inkini Claude inceler. Birleştirme kararı doğukan'da.
6. **Çalışmadan önce güncel `main`'i çek.** Çakışma çıkarsa kendi branch'inde çöz.
7. **Godot dosyaları.** `.godot/` klasörünü commit'leme (`.gitignore` bunu yapıyor). Sahne (`.tscn`) dosyalarını aynı anda iki kişi düzenlemesin.
8. **Dil.** Belgeler ve PR açıklamaları Türkçe. Kod içindeki isimler İngilizce olabilir.
