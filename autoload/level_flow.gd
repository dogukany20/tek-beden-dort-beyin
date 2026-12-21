extends Node
## Bölüm akışı: hangi bölüm oynanıyor, süre ve bitiş. Autoload adı: LevelFlow.
##
## Bölümler (kapı, bitiş alanı vb.) yalnızca şunu çağırır:
##     LevelFlow.complete()
## Gerisini (süreyi durdurmak, bitiş ekranı, yeniden deneme, sonraki bölüm) Main yapar.
## Ayrıntı: TEAM.md > Teknik sözleşme > Bölüm sözleşmesi.

## Bir bölüm başladı (ya da baştan başladı).
signal level_started(entry: Dictionary)
## Bölüm bitti. time: saniye. is_record: önceki en iyi süreden kısa mı (ilk bitiriş de rekor sayılır).
signal level_completed(entry: Dictionary, time: float, is_record: bool)

const RECORDS_PATH := "user://records.cfg"
const RECORDS_SECTION := "best_times"

## Lobide seçili bölümün sırası (LevelCatalog.available() içinde).
var selected_index := 0

## Bölüm başladığından beri geçen süre (saniye). Duraklatınca durur.
var elapsed := 0.0

var _entry: Dictionary = {}
var _running := false
var _records := ConfigFile.new()


func _ready() -> void:
	# Duraklatma menüsünde süre de dursun.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_records.load(RECORDS_PATH)


func _process(delta: float) -> void:
	if _running:
		elapsed += delta


## Bölümü bitmiş say. Bölüm oynanmıyorsa ya da zaten bittiyse hiçbir şey yapmaz,
## yani birden fazla kez çağırmak güvenlidir.
func complete() -> void:
	if not _running:
		return
	_running = false
	var id: String = _entry["id"]
	var best := best_time(id)
	var is_record := best < 0.0 or elapsed < best
	if is_record:
		_records.set_value(RECORDS_SECTION, id, elapsed)
		_records.save(RECORDS_PATH)
	level_completed.emit(_entry, elapsed, is_record)


## Bölüm şu an oynanıyor mu (bitmemiş ve lobide değiliz).
func is_running() -> bool:
	return _running


## Oynanan bölümün bilgisi: {"id", "title", "path"}. Lobideyken boş.
func current() -> Dictionary:
	return _entry


## Bu bölümün en iyi süresi (saniye), hiç bitirilmediyse -1.
func best_time(id: String) -> float:
	return float(_records.get_value(RECORDS_SECTION, id, -1.0))


## Main çağırır: bölüm sahnesi yüklendi, süre sıfırdan başlıyor.
func begin(entry: Dictionary) -> void:
	_entry = entry
	elapsed = 0.0
	_running = true
	level_started.emit(entry)


## Main çağırır: bölümden lobiye çıkılıyor.
func stop() -> void:
	_running = false
	_entry = {}


## 83.456 -> "1:23.45"
static func format_time(seconds: float) -> String:
	var total_cs := int(round(maxf(seconds, 0.0) * 100.0))
	return "%d:%02d.%02d" % [total_cs / 6000, (total_cs / 100) % 60, total_cs % 100]
