class_name LevelCatalog
extends RefCounted
## Oyundaki bölümlerin sırası. Yeni bölüm eklemek için ENTRIES'e bir satır ekle.
## Dosyası henüz olmayan bölümler listede görünmez, böylece Codex'in bölümü
## birleşmeden önce de oyun çalışır.
## Ayrıntı: TEAM.md > Teknik sözleşme > Bölüm sözleşmesi.

## id: rekor kaydı için kalıcı ad (değiştirme). title: ekranda görünen ad.
const ENTRIES: Array[Dictionary] = [
	{"id": "gec_kaldik", "title": "İlk gün: Geç Kaldık!", "path": "res://scenes/levels/gec_kaldik.tscn"},
	{"id": "gunaydin", "title": "Günaydın", "path": "res://scenes/levels/gunaydin.tscn"},
	{"id": "test_odasi", "title": "Test odası", "path": "res://scenes/main/test_level.tscn"},
]


## Dosyası projede bulunan bölümler, oyun sırasıyla.
static func available() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in ENTRIES:
		if ResourceLoader.exists(entry["path"]):
			result.append(entry)
	return result
