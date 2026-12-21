extends Node3D
## Geliştirme için basit test odası: zemin, ışık, kamera ve bir karakter.
## Bölüm sözleşmesini gösterir: yeşil alana (GoalArea) girince ya da F1'e basınca
## LevelFlow.complete() çağrılır ve bölüm biter.
## Ekranın sol üstünde her uzva giden komutu yazar.
##
## Açılış kilidi örneği: bölüm başlarken LevelFlow.begin_intro() çağrılır, 2 saniyelik
## sahte açılış bitince LevelFlow.end_intro(). Bu sırada uzuvlar komut almaz, süre durur.
## Tekrar oynayışta işlev tuşu açılışı atlar (intro_skip_requested).
## Görev örneği: F2 "Test görevi"ni tamamlar (LevelFlow.complete_task).

const INTRO_SECONDS := 2.0

var _overlay: Label
var _intro_label: Label
var _intro_left := 0.0


func _ready() -> void:
	var layer := CanvasLayer.new()
	_overlay = Label.new()
	_overlay.position = Vector2(16, 12)
	_overlay.add_theme_font_size_override(&"font_size", 16)
	layer.add_child(_overlay)
	_intro_label = Label.new()
	_intro_label.set_anchors_preset(Control.PRESET_CENTER)
	_intro_label.add_theme_font_size_override(&"font_size", 40)
	_intro_label.text = "Gözler açılıyor..."
	layer.add_child(_intro_label)
	add_child(layer)

	LevelFlow.intro_skip_requested.connect(_finish_intro)
	LevelFlow.begin_intro()
	_intro_left = INTRO_SECONDS


func _finish_intro() -> void:
	_intro_left = 0.0
	_intro_label.visible = false
	LevelFlow.end_intro()


func _process(delta: float) -> void:
	if _intro_left > 0.0:
		_intro_left -= delta
		if _intro_left <= 0.0:
			_finish_intro()
	var lines: PackedStringArray = ["Test odası  ·  yeşil alana gir ya da F1: bölümü bitir  ·  F2: test görevi  ·  Esc: duraklat", ""]
	for limb in Limb.ALL:
		var cmd := InputRouter.get_command(limb)
		var p := PlayerManager.owner_of(limb)
		lines.append("%-10s %-10s aim=(%+.2f, %+.2f) %s" % [
			Limb.display_name(limb), p.display_name() if p else "-",
			cmd.aim.x, cmd.aim.y, "İŞLEV" if cmd.action else "",
		])
	_overlay.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			LevelFlow.complete()
		elif event.physical_keycode == KEY_F2:
			LevelFlow.complete_task("test_gorevi", "Test görevi")
