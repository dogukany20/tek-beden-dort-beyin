extends Node3D
## Geliştirme için basit test odası: zemin, ışık, kamera ve bir karakter.
## Bölüm sözleşmesini gösterir: yeşil alana (GoalArea) girince ya da F1'e basınca
## LevelFlow.complete() çağrılır ve bölüm biter.
## Ekranın sol üstünde her uzva giden komutu yazar.

var _overlay: Label


func _ready() -> void:
	var layer := CanvasLayer.new()
	_overlay = Label.new()
	_overlay.position = Vector2(16, 12)
	_overlay.add_theme_font_size_override(&"font_size", 16)
	layer.add_child(_overlay)
	add_child(layer)


func _process(_delta: float) -> void:
	var lines: PackedStringArray = ["Test odası  ·  yeşil alana gir ya da F1: bölümü bitir  ·  Esc: duraklat", ""]
	for limb in Limb.ALL:
		var cmd := InputRouter.get_command(limb)
		var p := PlayerManager.owner_of(limb)
		lines.append("%-10s %-10s aim=(%+.2f, %+.2f) %s" % [
			Limb.display_name(limb), p.display_name() if p else "-",
			cmd.aim.x, cmd.aim.y, "İŞLEV" if cmd.action else "",
		])
	_overlay.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		LevelFlow.complete()
