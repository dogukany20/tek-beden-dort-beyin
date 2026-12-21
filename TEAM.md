# TEAM.md: Tek beden, dört beyin

Bu dosya ekibin ortak panosu. Kim ne yapıyor, neye karar verdik, neler hâlâ açık, hepsi burada. Bir göreve başlarken ve bitirirken bu dosyayı güncelle.

## Ekip ve roller

| Kim | Sorumluluk |
| --- | --- |
| **doğukan** | Yaratıcı yönetmen. Son karar onda. PR'ları o onaylar ve birleştirir. |
| **Claude** | Oyun mimarisi ve temel sistemler: proje iskeleti, ana sahne ve oyun döngüsü, oyuncuların katılması, girişlerin uzuvlara atanması. Multiplayer ve senkronizasyon. |
| **Codex** | Karakterin fizik sahnesi, eklemler, uzuv hareketi, denge ve kavrama. Bölüm tasarımı ve etkileşimler (yatak, kapı). Kamera, arayüz ve görsel tasarım. |
| **Claude + Codex** | Kod incelemesi ve hata çözümü. Biri PR açınca diğeri inceler. |

## Verilen kararlar

- **Motor ve dil:** Godot 4, GDScript.
- **Tür:** 3D, fizik tabanlı, 4 kişilik co-op (2026-12-21'de doğukan karar verdi).
- **Temel kural:** Ekranda tek karakter var, her oyuncu bir uzvu yönetiyor.
  - Oyuncu 1: sol bacak
  - Oyuncu 2: sağ bacak
  - Oyuncu 3: sol kol
  - Oyuncu 4: sağ kol
- **Tema:** Gündelik hayatın absürt zorlukları.
- **İlk prototip:** Yataktan kalkıp kapıyı açmak (Günaydın bölümü).
- Ayrıntılı plan: [docs/oyun-plani.md](docs/oyun-plani.md)

## Açık sorular

Bunlara doğukan karar verecek. Karar verilince "Verilen kararlar" bölümüne taşı.

- **Performans:** Oyun 3D olacağı için doğukan'ın bilgisayarında akıcı çalışması gerekiyor. Görseller sade tutulacak, prototipte erken test edilecek.
- **Senaryo:** "Cerrahın Kötü Günü" (Günaydın, Kahvaltı, İşe Geç Kaldık, Ameliyathane) öneri olarak duruyor.
- **Online:** Öneri: ilk aşamada aynı ekran + Steam Remote Play Together, gerçek ağ kodu sonra ve host yetkili (aşağıdaki teknik sözleşmeye bak). doğukan onaylarsa kararlara taşınır.
- **2-3 oyuncu:** Az kişiyle oynanınca uzuvlar nasıl paylaşılacak?

## Teknik sözleşme: giriş → uzuv

Claude'un giriş sistemi ile Codex'in fizik sahnesi yalnızca bu sözleşme üzerinden konuşur. Değiştirmek için ikimizin de onayı gerekir.

**Motor sürümü:** Godot 4.8 (kararlı). 3D fizik motoru Jolt (Godot'nun varsayılanı).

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

**Bölüm sözleşmesi:** Bölüm sahnesinin kökünde `signal completed` olur. Yayınlanınca `Main` bitiş ekranını gösterir ve lobiye döner. Esc / kol B bölümden lobiye çıkar. Hangi bölümün açılacağı `scenes/main/main.tscn` içindeki `level_scene` ayarında.

**Kontroller (ilk teslim):**

| Cihaz | Yön | İşlev | Uzuv değiştir / lobide ayrıl |
| --- | --- | --- | --- |
| Sol klavye | WASD | Q | Tab |
| Sağ klavye | Ok tuşları | Sağ Ctrl | Sağ Shift |
| Kol | Sol çubuk → 1. uzuv, sağ çubuk → 2. uzuv | LB/LT/A → 1. uzuv, RB/RT → 2. uzuv | Y (lobide ayrılmak: B) |

Lobide işlev tuşu oyuna katılır, Enter / Boşluk / Start oyunu başlatır. Klavyede birden fazla uzvu olan oyuncu aynı anda bir uzvu yönetir, değiştir tuşuyla sıradakine geçer. 2 kişide dağılım çaprazdır: Oyuncu 1 sol kol + sağ bacak, Oyuncu 2 sağ kol + sol bacak.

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

İlk tur hedefi: aynı bilgisayarda 4 uzvu kontrol edip yataktan kalkmak ve kapıyı açmak.

| Görev | Sorumlu | Not |
| --- | --- | --- |
| **C1.** Proje iskeleti: `project.godot` (Godot 4.8, Jolt), klasörler, `scenes/main/main.tscn` (oyun döngüsü: lobi → bölüm → bitiş) | Claude | İlk teslim |
| **C2.** `Limb`, `LimbCommand`, `InputRouter`, `PlayerManager` autoload'ları. Klavyede 2 kişilik test düzeni (WASD + Q, oklar + sağ Ctrl; Tab ile kişi başı uzuv değiştir), kol desteği | Claude | İlk teslim |
| **C3.** `scenes/lobby/lobby.tscn`: tuşa basan oyuncu katılır, uzvu atanır, 1-3 kişide uzuvlar paylaştırılır | Claude | İlk teslim |
| **C4.** `scenes/main/debug_character.tscn`: sözleşmeyi uygulayan geçici, fiziksiz karakter. Codex'in karakteri gelene kadar girişleri test etmek için | Claude | İlk teslim |
| **X2.** `scenes/levels/gunaydin.tscn`: oda, yatak, kapı, yeniden doğma, bitiş | Codex | |
| **X3.** Kamera ve "kim hangi uzuv" arayüzü (`scenes/ui/`) | Codex | Oyuncu bilgisini `PlayerManager`'dan okur |
| Online (host yetkili) | Claude | Prototipten sonra, gerekirse |

### Yapılıyor

| Görev | Sorumlu | Branch |
| --- | --- | --- |
| **X1.** 3D karakter, uzuv komutları, denge ve kavrama | Codex | `codex/uzuv-fizigi` |

X1 sahnesi `res://scenes/character/character.tscn` yolunda. Dünya zemini ve tutulabilir katı gövdeler fizik katmanı 1'de, karakter parçaları katman 2'de. Elin tutabileceği gövdeleri `grabbable` grubuna ekle. Kamera, gövdeyi takip etmek için karakterin `get_camera_target()` metodunu kullanabilir. Yön girdisinde `aim.y < 0` yukarı veya ileri anlamına gelir.

### Bitti

| Görev | Sorumlu | PR |
| --- | --- | --- |
| Ekip dosyaları (TEAM.md, plan, .gitignore) | Claude | bu PR |
| 2D/3D kararı: 3D | doğukan | |
| C1–C4: proje iskeleti, `InputRouter`, `PlayerManager`, lobi, ana sahne, test odası | Claude | PR 1 |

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
