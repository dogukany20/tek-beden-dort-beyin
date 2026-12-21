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
## Açılış sahnesi başladı: oyuncu komutları kapalı, süre durmuş.
signal intro_started
## Açılış bitti (ya da atlandı): kontrol oyuncularda, süre başladı.
signal intro_finished
## Bir oyuncu açılışı atlamak istedi (yalnızca can_skip_intro() true iken gelir).
## Açılışı oynatan betik bunu dinler, kamerayı oyun konumuna alır ve end_intro() çağırır.
signal intro_skip_requested
## Bir görev tamamlandı. time: bölüm başından beri geçen süre (ara süre).
signal task_completed(task_id: String, title: String, time: float)

const RECORDS_PATH := "user://records.cfg"
const RECORDS_SECTION := "best_times"
const SPLITS_SECTION := "best_splits"
## Açılış bu kadar saniyede end_intro() ile bitmezse oyun kilitli kalmasın diye kendiliğinden biter.
const INTRO_TIMEOUT := 30.0

## Lobide seçili bölümün sırası (LevelCatalog.available() içinde).
var selected_index := 0

## Bölüm başladığından beri geçen süre (saniye). Duraklatınca durur.
var elapsed := 0.0

var _entry: Dictionary = {}
var _running := false
var _records := ConfigFile.new()
var _intro_active := false
var _intro_elapsed := 0.0
## Bu oturumda açılışı en az bir kez görülen bölümler (id -> true). Tekrarda atlanabilir.
var _intro_seen := {}
## Bu deneyişte tamamlanan görevler, sırayla: [{"id", "title", "time"}].
var _tasks: Array[Dictionary] = []


func _ready() -> void:
	# Duraklatma menüsünde süre de dursun.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_records.load(RECORDS_PATH)


func _process(delta: float) -> void:
	if _intro_active:
		_intro_elapsed += delta
		if _intro_elapsed > INTRO_TIMEOUT:
			push_warning("Açılış %d saniyede bitmedi, kontrol oyunculara veriliyor. end_intro() çağrılmalı." % INTRO_TIMEOUT)
			end_intro()
	elif _running:
		elapsed += delta


## Bölüm çağırır (ör. _ready içinde): açılış sahnesi başlıyor. Bitene kadar
## InputRouter oyuncu komutlarını kapalı tutar (karakter boş komut alır) ve süre işlemez.
## Bölüm oynanmıyorsa ya da açılış zaten sürüyorsa bir şey yapmaz.
func begin_intro() -> void:
	if not _running or _intro_active:
		return
	_intro_active = true
	_intro_elapsed = 0.0
	elapsed = 0.0
	intro_started.emit()


## Bölüm çağırır: açılış bitti, kontrol oyunculara geçer ve süre sıfırdan başlar.
## Birden fazla kez çağırmak güvenlidir.
func end_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	elapsed = 0.0
	if not _entry.is_empty():
		_intro_seen[_entry["id"]] = true
	intro_finished.emit()


## Açılış sahnesi sürüyor mu.
func is_intro_active() -> bool:
	return _intro_active


## Açılış atlanabilir mi: bu bölümün açılışı bu oturumda daha önce sonuna kadar
## oynandıysa (tekrar ve baştan başla) evet, ilk oynayışta hayır.
func can_skip_intro() -> bool:
	return _intro_active and not _entry.is_empty() and _intro_seen.has(_entry["id"])


## Main çağırır: oyuncu açılışı atla dedi.
func request_intro_skip() -> void:
	if can_skip_intro():
		intro_skip_requested.emit()


## Bölüm çağırır: yapılacaklar listesindeki bir görev bitti. Ara süre kaydedilir,
## bitiş ekranında gösterilir. Aynı görevi ikinci kez bildirmek bir şey yapmaz.
## task_id kalıcı bir ad olsun (ör. "yataktan_kalk"), title ekranda görünen ad.
func complete_task(task_id: String, title: String = "") -> void:
	if not _running or is_task_done(task_id):
		return
	var t := elapsed
	_tasks.append({"id": task_id, "title": title if title != "" else task_id, "time": t})
	task_completed.emit(task_id, title, t)


## Bölüm çağırır: biten bir görev yeniden açıldı (ör. anahtar düştü, "Anahtarı geri al").
## Tekrar complete_task() çağrılınca yeni ara süre yazılır.
func reopen_task(task_id: String) -> void:
	_tasks = _tasks.filter(func(t: Dictionary): return t["id"] != task_id)


## Bu görev bu deneyişte bitti mi.
func is_task_done(task_id: String) -> bool:
	return _tasks.any(func(t: Dictionary): return t["id"] == task_id)


## Bu deneyişte tamamlanan görevler, tamamlanma sırasıyla: [{"id", "title", "time"}].
func completed_tasks() -> Array[Dictionary]:
	return _tasks


## Bu görevin bu bölümdeki en iyi ara süresi (saniye), yoksa -1.
func best_split(task_id: String) -> float:
	if _entry.is_empty():
		return -1.0
	return float(_records.get_value(SPLITS_SECTION, "%s/%s" % [_entry["id"], task_id], -1.0))


## Bölümü bitmiş say. Bölüm oynanmıyorsa ya da zaten bittiyse hiçbir şey yapmaz,
## yani birden fazla kez çağırmak güvenlidir.
func complete() -> void:
	if not _running:
		return
	# Açılış bitmeden bitirilirse (hata ya da hızlı test) açılışı kapat.
	if _intro_active:
		end_intro()
	_running = false
	var id: String = _entry["id"]
	var best := best_time(id)
	var is_record := best < 0.0 or elapsed < best
	if is_record:
		_records.set_value(RECORDS_SECTION, id, elapsed)
	# Görev ara sürelerinin en iyileri de (bölüm bitince) saklanır.
	for task in _tasks:
		var key := "%s/%s" % [id, task["id"]]
		var prev := float(_records.get_value(SPLITS_SECTION, key, -1.0))
		task["best_before"] = prev
		if prev < 0.0 or task["time"] < prev:
			_records.set_value(SPLITS_SECTION, key, task["time"])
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
	_intro_active = false
	_tasks = []
	level_started.emit(entry)


## Main çağırır: bölümden lobiye çıkılıyor.
func stop() -> void:
	_running = false
	_intro_active = false
	_entry = {}
	_tasks = []


## 83.456 -> "1:23.45"
static func format_time(seconds: float) -> String:
	var total_cs := int(round(maxf(seconds, 0.0) * 100.0))
	return "%d:%02d.%02d" % [total_cs / 6000, (total_cs / 100) % 60, total_cs % 100]
