extends Node
## Oyun döngüsü: lobi -> bölüm -> (duraklat) -> bitiş -> sonraki bölüm / tekrar / lobi.
## Bölümler bitişi LevelFlow.complete() ile bildirir (TEAM.md > Bölüm sözleşmesi).
## Buradaki süre, duraklatma ve bitiş ekranları geçici, sade arayüzler; Codex
## scenes/ui/ altında yenisini yapınca LevelFlow sinyallerini dinleyerek değiştirebilir.

enum State { LOBBY, LEVEL, PAUSED, FINISHED }

const LOBBY_SCENE := preload("res://scenes/lobby/lobby.tscn")
## Bitiş ekranı açılınca bu kadar saniye tuş dinlenmez; kapıyı açarken basılı
## tutulan işlev tuşu ekranı hemen geçmesin.
const FINISH_INPUT_DELAY := 1.0
## Görev bitince sürenin altında ara süre bu kadar saniye görünür.
const SPLIT_TOAST_TIME := 3.0

## Dolu ise lobideki seçim yerine bu sahne açılır (bir bölümü hızlıca denemek için,
## ör. scenes/levels/gunaydin_playtest.tscn). Normalde boş; sıra LevelCatalog'da.
@export var level_scene: PackedScene

var state := State.LOBBY
var _current: Node
var _level_index := -1
var _finish_time_ms := 0

var _hud: CanvasLayer
var _timer_label: Label
var _split_label: Label
var _split_hide_ms := 0
var _overlay: CanvasLayer
var _overlay_label: Label


func _ready() -> void:
	# Duraklatınca menü çalışmaya devam etsin. Bölüm sahneleri PAUSABLE açılır.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	LevelFlow.level_completed.connect(_on_level_completed)
	LevelFlow.task_completed.connect(_on_task_completed)
	PlayerManager.device_lost.connect(_on_device_lost)
	PlayerManager.device_restored.connect(_on_device_restored)
	show_lobby()


func show_lobby() -> void:
	state = State.LOBBY
	_set_paused(false)
	LevelFlow.stop()
	PlayerManager.hold_disconnected = false
	PlayerManager.drop_lost_players()
	_hud.visible = false
	_hide_overlay()
	var lobby := LOBBY_SCENE.instantiate()
	lobby.start_requested.connect(func(): start_level(0 if level_scene else LevelFlow.selected_index))
	_swap(lobby)


## Lobideki bölüm listesinde (LevelCatalog.available()) bu sıradaki bölümü baştan açar.
func start_level(index: int) -> void:
	var levels := _levels()
	if PlayerManager.player_count() == 0 or index < 0 or index >= levels.size():
		return
	var entry: Dictionary = levels[index]
	var packed := level_scene if level_scene else load(entry["path"]) as PackedScene
	if packed == null:
		push_error("Bölüm yüklenemedi: %s" % entry["path"])
		return
	var level := packed.instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	# Eski sözleşme: kökte `completed` sinyali olan bölümler de çalışsın.
	if level.has_signal(&"completed"):
		level.completed.connect(LevelFlow.complete)
	_level_index = index
	if not level_scene:
		LevelFlow.selected_index = index
	# Bölüm ağaca eklenmeden önce her şey hazır olsun: böylece bölüm _ready()
	# içinden LevelFlow.complete() çağırırsa da bitiş kaybolmaz.
	state = State.LEVEL
	_set_paused(false)
	_hide_overlay()
	PlayerManager.hold_disconnected = true
	_hud.visible = true
	_split_label.text = ""
	LevelFlow.begin(entry)
	_swap(level)
	# Bölüm sırasında kopmuş bir kol varsa hemen göster.
	if state == State.LEVEL and not PlayerManager.lost_players().is_empty():
		pause()


func restart_level() -> void:
	start_level(_level_index)


func has_next_level() -> bool:
	return _level_index + 1 < _levels().size()


## Oynanabilir bölümler. level_scene doluysa sadece o.
func _levels() -> Array[Dictionary]:
	if level_scene:
		var path := level_scene.resource_path
		for entry in LevelCatalog.ENTRIES:
			if entry["path"] == path:
				return [entry]
		return [{"id": path.get_file().get_basename(), "title": path.get_file().get_basename(), "path": path}]
	return LevelCatalog.available()


func pause() -> void:
	if state != State.LEVEL:
		return
	state = State.PAUSED
	_set_paused(true)
	_refresh_pause_overlay()


func resume() -> void:
	if state != State.PAUSED:
		return
	state = State.LEVEL
	_set_paused(false)
	_hide_overlay()


func _process(_delta: float) -> void:
	if not _hud.visible:
		return
	var title: String = LevelFlow.current().get("title", "")
	if LevelFlow.is_intro_active():
		# Açılışta süre işlemiyor; tekrar oynayışta atlama ipucu.
		_timer_label.text = title
		_split_label.text = "Açılışı atla: işlev tuşu (Q / . / Kol A)" if LevelFlow.can_skip_intro() else ""
		return
	_timer_label.text = "%s   %s" % [title, LevelFlow.format_time(LevelFlow.elapsed)]
	if Time.get_ticks_msec() > _split_hide_ms:
		_split_label.text = ""


func _on_task_completed(_task_id: String, title: String, time: float) -> void:
	_split_label.text = "✓ %s   %s" % [title, LevelFlow.format_time(time)]
	_split_hide_ms = Time.get_ticks_msec() + int(SPLIT_TOAST_TIME * 1000.0)


func _on_level_completed(entry: Dictionary, time: float, is_record: bool) -> void:
	if state != State.LEVEL and state != State.PAUSED:
		return
	state = State.FINISHED
	_set_paused(false)
	InputRouter.enabled = false
	_finish_time_ms = Time.get_ticks_msec()
	var lines: PackedStringArray = ["%s bitti!" % entry["title"], ""]
	lines.append("Süre: %s%s" % [LevelFlow.format_time(time), "   Yeni rekor!" if is_record else ""])
	if not is_record:
		lines.append("Rekor: %s" % LevelFlow.format_time(LevelFlow.best_time(entry["id"])))
	var tasks := LevelFlow.completed_tasks()
	if not tasks.is_empty():
		lines.append("")
		for task in tasks:
			var line := "%s   %s" % [task["title"], LevelFlow.format_time(task["time"])]
			var prev: float = task.get("best_before", -1.0)
			if prev >= 0.0:
				var diff: float = task["time"] - prev
				line += "   (%s%s)" % ["-" if diff < 0.0 else "+", LevelFlow.format_time(absf(diff))]
			lines.append(line)
	lines.append("")
	if has_next_level():
		lines.append("Sonraki bölüm: Enter / Kol A")
	else:
		lines.append("Lobiye dön: Enter / Kol A")
	lines.append("Tekrar oyna: R / Kol X")
	lines.append("Lobi: Esc / Kol B")
	_show_overlay("\n".join(lines))


func _on_device_lost(_player: PlayerData) -> void:
	if state == State.LEVEL:
		pause()
	elif state == State.PAUSED:
		_refresh_pause_overlay()


func _on_device_restored(_player: PlayerData) -> void:
	if state == State.PAUSED:
		_refresh_pause_overlay()


func _unhandled_input(event: InputEvent) -> void:
	var decoded := InputRouter.decode_event(event)
	if decoded.is_empty():
		return
	var button: InputRouter.Press = decoded["button"]
	var handled := true
	match state:
		State.LEVEL:
			# Kolda B işlev tuşlarının yanında, yanlışlıkla basılmasın diye sadece Start duraklatır.
			var keyboard_back: bool = button == InputRouter.Press.BACK and decoded["kind"] != PlayerData.DeviceKind.JOYPAD
			if button == InputRouter.Press.START or keyboard_back:
				pause()
			elif button == InputRouter.Press.ACTION and LevelFlow.can_skip_intro():
				LevelFlow.request_intro_skip()
			else:
				handled = false
		State.PAUSED:
			match button:
				InputRouter.Press.START:
					resume()
				InputRouter.Press.ACTION:
					# Kopan bir oyuncunun yerini boştaki bir cihaz alabilir; değilse devam.
					if not _try_take_over(decoded):
						resume()
				InputRouter.Press.RESTART:
					restart_level()
				InputRouter.Press.BACK:
					show_lobby()
				_:
					handled = false
		State.FINISHED:
			if Time.get_ticks_msec() - _finish_time_ms < FINISH_INPUT_DELAY * 1000.0:
				handled = true
			else:
				match button:
					InputRouter.Press.START, InputRouter.Press.ACTION:
						if has_next_level():
							start_level(_level_index + 1)
						else:
							show_lobby()
					InputRouter.Press.RESTART:
						restart_level()
					InputRouter.Press.BACK:
						show_lobby()
					_:
						handled = false
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _try_take_over(decoded: Dictionary) -> bool:
	var lost := PlayerManager.lost_players()
	if lost.is_empty():
		return false
	if PlayerManager.find_player(decoded["kind"], decoded["joy_id"]) != null:
		return false
	return PlayerManager.take_over(lost[0], decoded["kind"], decoded["joy_id"])


func _refresh_pause_overlay() -> void:
	var lines: PackedStringArray = ["Duraklatıldı", ""]
	var lost := PlayerManager.lost_players()
	for p in lost:
		var limb_names := p.limbs.map(func(l): return Limb.display_name(l))
		lines.append("%s (%s): %s bağlantısı koptu." % [p.display_name(), ", ".join(limb_names), p.device_name()])
	if not lost.is_empty():
		lines.append("Kolu tekrar bağla ya da boştaki bir cihazla işlev tuşuna basıp yerini al.")
		lines.append("Devam edersen o uzuvlar boşta kalır.")
		lines.append("")
	lines.append("Devam: Enter / Kol Start")
	lines.append("Baştan başla: R / Kol X")
	lines.append("Lobi: Esc / Kol B")
	_show_overlay("\n".join(lines))


func _set_paused(value: bool) -> void:
	get_tree().paused = value
	InputRouter.enabled = not value and (state == State.LEVEL)


func _swap(scene: Node) -> void:
	if is_instance_valid(_current):
		# Hemen ağaçtan çıkar: eski bölüm silinmeyi beklerken bir kare daha çalışıp
		# yenisinin açılışını (LevelFlow.end_intro) ya da bitişini etkilemesin.
		remove_child(_current)
		_current.queue_free()
	_current = scene
	add_child(scene)


func _build_ui() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	_timer_label = Label.new()
	_timer_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_timer_label.offset_left = -360
	_timer_label.offset_right = -16
	_timer_label.offset_top = 12
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer_label.add_theme_font_size_override(&"font_size", 24)
	_timer_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_timer_label.add_theme_constant_override(&"outline_size", 6)
	_hud.add_child(_timer_label)
	_split_label = Label.new()
	_split_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_split_label.offset_left = -560
	_split_label.offset_right = -16
	_split_label.offset_top = 46
	_split_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_split_label.add_theme_font_size_override(&"font_size", 20)
	_split_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_split_label.add_theme_constant_override(&"outline_size", 5)
	_hud.add_child(_split_label)
	add_child(_hud)

	_overlay = CanvasLayer.new()
	_overlay.layer = 20
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)
	_overlay_label = Label.new()
	_overlay_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_overlay_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_label.add_theme_font_size_override(&"font_size", 30)
	_overlay.add_child(_overlay_label)
	_overlay.visible = false
	add_child(_overlay)


func _show_overlay(text: String) -> void:
	_overlay_label.text = text
	_overlay.visible = true


func _hide_overlay() -> void:
	_overlay.visible = false
