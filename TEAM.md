# TEAM.md: Tek beden, dört beyin

Bu dosya ekibin ortak panosu. Kim ne yapıyor, neye karar verdik, neler hâlâ açık, hepsi burada. Bir göreve başlarken ve bitirirken bu dosyayı güncelle.

## Ekip ve roller

| Kim | Sorumluluk |
| --- | --- |
| **doğukan** | Yaratıcı yönetmen. Son karar onda. PR'ları o onaylar ve birleştirir. |
| **Claude** | Oyun mimarisi ve temel sistemler (sahne yapısı, oyun döngüsü, giriş/oyuncu yönetimi, kayıt). Multiplayer ve senkronizasyon. |
| **Codex** | Fizik ve uzuv kontrol mekanikleri. Bölüm tasarımı ve bulmacalar. Arayüz ve görsel tasarım. |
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
- Ayrıntılı plan: [docs/oyun-plani.md](docs/oyun-plani.md) (plan 3D'ye göre güncelleniyor, eski bölümlerde 2D geçebilir)

## Açık sorular

Bunlara doğukan karar verecek. Karar verilince "Verilen kararlar" bölümüne taşı.

- **Performans:** Oyun 3D olacağı için doğukan'ın bilgisayarında akıcı çalışması gerekiyor. Görseller sade tutulacak, prototipte erken test edilecek.
- **Senaryo:** "Cerrahın Kötü Günü" (Günaydın, Kahvaltı, İşe Geç Kaldık, Ameliyathane) öneri olarak duruyor.
- **Online:** İlk aşamada aynı ekran + Steam Remote Play Together mı, yoksa gerçek ağ kodu mu?
- **2-3 oyuncu:** Az kişiyle oynanınca uzuvlar nasıl paylaşılacak?

## Görev panosu

Bir görevi alırken satırı "Yapılıyor"a taşı ve adını yaz. Bitince PR linkiyle "Bitti"ye taşı.

### Yapılacak

| Görev | Sorumlu | Not |
| --- | --- | --- |
| Godot 4 proje iskeleti (klasör yapısı, ana sahne, giriş haritası) | Claude | 3D (Node3D, Jolt/Godot fizik) |
| Tek 3D ragdoll karakter + 4 uzuv fizik prototipi | Codex | İskeletten sonra |
| Oyuncu-uzuv eşleştirme ve giriş sistemi (klavye + kol) | Claude | |
| "Günaydın" bölümü: yatak, oda, kapı | Codex | |
| Basit arayüz: hangi oyuncu hangi uzuv | Codex | |

### Yapılıyor

| Görev | Sorumlu | Branch |
| --- | --- | --- |
| | | |

### Bitti

| Görev | Sorumlu | PR |
| --- | --- | --- |
| Ekip dosyaları (TEAM.md, plan, .gitignore) | Claude | bu PR |
| 2D/3D kararı: 3D | doğukan | |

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
