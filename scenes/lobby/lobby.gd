extends Control
## Oyuncular işlev tuşuna basarak katılır. Uzuvlar kişi sayısına göre otomatik dağıtılır.

signal start_requested

var _slots: Array[Label] = []
var _hint: Label
var _level_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("1d2230")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 80
	box.offset_right = -80
	box.offset_top = 50
	box.offset_bottom = -50
	box.add_theme_constant_override(&"separation", 18)
	add_child(box)

	var title := Label.new()
	title.text = "Tek Beden, Dört Beyin"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 48)
	box.add_child(title)

	var help := Label.new()
	help.text = (
		"Katılmak için işlev tuşuna bas:  Sol klavye Q  ·  Sağ klavye nokta (.) veya sağ Ctrl  ·  Kol A\n"
		+ "Ayrılmak için:  Tab  ·  sağ Shift  ·  Kol B\n"
		+ "Oyunda uzuv değiştirmek için:  Tab  ·  sağ Shift  ·  Kol Y    Duraklatmak: Esc / Kol Start"
	)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_color_override(&"font_color", Color("aab3c5"))
	box.add_child(help)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 24)
	box.add_child(grid)
	for i in PlayerManager.MAX_PLAYERS:
		var slot := Label.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_theme_font_size_override(&"font_size", 24)
		grid.add_child(slot)
		_slots.append(slot)

	_level_label = Label.new()
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.add_theme_font_size_override(&"font_size", 26)
	box.add_child(_level_label)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override(&"font_size", 28)
	box.add_child(_hint)

	PlayerManager.players_changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var decoded := InputRouter.decode_event(event)
	if decoded.is_empty():
		return
	var kind: PlayerData.DeviceKind = decoded["kind"]
	var joy_id: int = decoded["joy_id"]
	match decoded["button"]:
		InputRouter.Press.ACTION:
			PlayerManager.join(kind, joy_id)
		InputRouter.Press.SWITCH, InputRouter.Press.BACK:
			# Esc klavyede kimseyi çıkarmasın; klavyede ayrılmak Tab / sağ Shift ile.
			var leaving: bool = decoded["button"] == InputRouter.Press.SWITCH or kind == PlayerData.DeviceKind.JOYPAD
			var p := PlayerManager.find_player(kind, joy_id)
			if leaving and p != null:
				PlayerManager.leave(p)
		InputRouter.Press.START:
			if PlayerManager.player_count() > 0 and not LevelCatalog.available().is_empty():
				get_viewport().set_input_as_handled()
				start_requested.emit()
				return
		InputRouter.Press.PREV:
			_select_level(-1)
		InputRouter.Press.NEXT:
			_select_level(1)
	get_viewport().set_input_as_handled()


func _select_level(step: int) -> void:
	var count := LevelCatalog.available().size()
	if count > 0:
		LevelFlow.selected_index = posmod(LevelFlow.selected_index + step, count)
	_refresh()


func _refresh() -> void:
	var levels := LevelCatalog.available()
	if levels.is_empty():
		_level_label.text = "Hiç bölüm bulunamadı"
	else:
		LevelFlow.selected_index = clampi(LevelFlow.selected_index, 0, levels.size() - 1)
		var entry: Dictionary = levels[LevelFlow.selected_index]
		var best := LevelFlow.best_time(entry["id"])
		var record := "   (rekor %s)" % LevelFlow.format_time(best) if best >= 0.0 else ""
		var arrows := "◀  %s  ▶" if levels.size() > 1 else "%s"
		_level_label.text = "Bölüm: " + arrows % entry["title"] + record
		if levels.size() > 1:
			_level_label.text += "\n(seçmek için sol-sağ ok / kol yön tuşları)"
	for i in _slots.size():
		var slot := _slots[i]
		if i < PlayerManager.player_count():
			var p := PlayerManager.players[i]
			var limb_names := p.limbs.map(func(l): return Limb.display_name(l))
			slot.text = "%s\n%s\n\n%s" % [p.display_name(), p.device_name(), "\n".join(limb_names)]
			slot.add_theme_color_override(&"font_color", p.color())
		else:
			slot.text = "Boş yer\n(katılmak için işlev tuşu)"
			slot.add_theme_color_override(&"font_color", Color("5b647a"))
	if PlayerManager.player_count() == 0:
		_hint.text = "En az bir oyuncu katılmalı"
	else:
		_hint.text = "Başlamak için Enter / Boşluk / Kol Start"
