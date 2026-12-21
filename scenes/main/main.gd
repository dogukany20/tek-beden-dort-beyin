extends Node
## Oyun döngüsü: lobi -> bölüm -> bitiş -> lobi.
## Bölüm sahnesi sözleşmesi: kökünde `signal completed` olabilir; yayınlanınca bölüm biter.

enum State { LOBBY, LEVEL, FINISHED }

const LOBBY_SCENE := preload("res://scenes/lobby/lobby.tscn")

## Başlat'a basılınca açılacak bölüm. Şimdilik test odası; Günaydın hazır olunca değişecek.
@export var level_scene: PackedScene = preload("res://scenes/main/test_level.tscn")

var state := State.LOBBY
var _current: Node
var _finish_layer: CanvasLayer


func _ready() -> void:
	show_lobby()


func show_lobby() -> void:
	state = State.LOBBY
	InputRouter.enabled = false
	_hide_finish()
	var lobby := LOBBY_SCENE.instantiate()
	lobby.start_requested.connect(start_level)
	_swap(lobby)


func start_level() -> void:
	if PlayerManager.player_count() == 0:
		return
	state = State.LEVEL
	var level := level_scene.instantiate()
	if level.has_signal(&"completed"):
		level.completed.connect(_on_level_completed)
	_swap(level)
	InputRouter.enabled = true


func _on_level_completed() -> void:
	if state != State.LEVEL:
		return
	state = State.FINISHED
	InputRouter.enabled = false
	_show_finish()


func _unhandled_input(event: InputEvent) -> void:
	var decoded := InputRouter.decode_event(event)
	if decoded.is_empty():
		return
	match state:
		State.LEVEL:
			if decoded["button"] == InputRouter.Press.BACK:
				show_lobby()
				get_viewport().set_input_as_handled()
		State.FINISHED:
			if decoded["button"] in [InputRouter.Press.START, InputRouter.Press.ACTION]:
				show_lobby()
				get_viewport().set_input_as_handled()


func _swap(scene: Node) -> void:
	if is_instance_valid(_current):
		_current.queue_free()
	_current = scene
	add_child(scene)


func _show_finish() -> void:
	_finish_layer = CanvasLayer.new()
	var label := Label.new()
	label.text = "Bölüm bitti!\n\nLobiye dönmek için Enter / Start"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 40)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_finish_layer.add_child(label)
	add_child(_finish_layer)


func _hide_finish() -> void:
	if is_instance_valid(_finish_layer):
		_finish_layer.queue_free()
	_finish_layer = null
