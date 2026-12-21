extends Node
## Giriş cihazlarını okur, her fizik adımında dört uzvun her biri için bir
## LimbCommand üretir ve "character" grubundaki karakter(ler)e gönderir.
## Oyunda Input'u okuyan tek yer burasıdır. Autoload adı: InputRouter.
## Sözleşme: TEAM.md > Teknik sözleşme.

const CHARACTER_GROUP := &"character"
const JOY_DEADZONE := 0.2
const JOY_TRIGGER_THRESHOLD := 0.5

## Cihazdan gelen tek seferlik düğmeler (lobi ve uzuv değiştirme için).
## RESTART: R / kol X. PREV, NEXT: sol-sağ ok / kol yön tuşları (lobide bölüm seçmek için).
enum Press { NONE, ACTION, SWITCH, START, BACK, RESTART, PREV, NEXT }

## Klavye düzenleri. Her tuş: [fiziksel tuş kodu, konum]. Konum sağ/sol Ctrl-Shift ayrımı için.
## Bir işe birden fazla tuş verilebilir: [[kod, konum], [kod, konum], ...] (herhangi biri yeter).
## Fiziksel kodlar ABD klavyesindeki yere göredir: KEY_SLASH, Türkçe Q klavyede sağ Shift'in
## hemen solundaki "." tuşudur (ABD'de "/"). Çoğu laptopta sağ Ctrl olmadığı için sağ oyuncunun
## ana işlev tuşu bu; sağ Ctrl ve sayı tuş takımı 0 da çalışır.
const _ANY := KEY_LOCATION_UNSPECIFIED
const KEYBOARD_LAYOUTS := {
	PlayerData.DeviceKind.KEYBOARD_LEFT: {
		"up": [KEY_W, _ANY], "down": [KEY_S, _ANY], "left": [KEY_A, _ANY], "right": [KEY_D, _ANY],
		"action": [KEY_Q, _ANY], "switch": [KEY_TAB, _ANY],
	},
	PlayerData.DeviceKind.KEYBOARD_RIGHT: {
		"up": [KEY_UP, _ANY], "down": [KEY_DOWN, _ANY], "left": [KEY_LEFT, _ANY], "right": [KEY_RIGHT, _ANY],
		"action": [[KEY_SLASH, _ANY], [KEY_CTRL, KEY_LOCATION_RIGHT], [KEY_KP_0, _ANY]],
		"switch": [KEY_SHIFT, KEY_LOCATION_RIGHT],
	},
}

## false iken komut gönderilmez (ör. lobide). Main yönetir.
var enabled := false

var _commands := {}
## Basılı klavye tuşları: "kod:konum" -> true. Sağ/sol ayrımı için olaylardan tutuyoruz.
var _pressed_keys := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for limb in Limb.ALL:
		_commands[limb] = LimbCommand.idle(limb)


## Oyuncu komutları şu an karaktere gidiyor mu. Açılış sahnesi sürerken
## (LevelFlow.is_intro_active()) enabled açık olsa da false: karakter boş komut alır.
func is_live() -> bool:
	return enabled and not LevelFlow.is_intro_active()


## Bu uzva bu adımda gönderilen son komut (arayüz ve hata ayıklama için).
func get_command(limb: Limb.Id) -> LimbCommand:
	return _commands[limb]


## Uzuv şu an aktif olarak yönetiliyor mu (klavyede birden fazla uzvu olan oyuncu için önemli).
func is_limb_active(limb: Limb.Id) -> bool:
	var p := PlayerManager.owner_of(limb)
	return p != null and p.connected and _active_limbs(p).has(limb)


## Bir giriş olayını cihaz + düğmeye çevirir. Lobi bunu kullanır.
## Dönüş: {"kind": DeviceKind, "joy_id": int, "button": Button} ya da boş sözlük.
func decode_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return {"kind": PlayerData.DeviceKind.KEYBOARD_LEFT, "joy_id": -1, "button": Press.START}
		if event.physical_keycode == KEY_ESCAPE:
			return {"kind": PlayerData.DeviceKind.KEYBOARD_LEFT, "joy_id": -1, "button": Press.BACK}
		if event.physical_keycode == KEY_R:
			return {"kind": PlayerData.DeviceKind.KEYBOARD_LEFT, "joy_id": -1, "button": Press.RESTART}
		if event.physical_keycode == KEY_LEFT:
			return {"kind": PlayerData.DeviceKind.KEYBOARD_RIGHT, "joy_id": -1, "button": Press.PREV}
		if event.physical_keycode == KEY_RIGHT:
			return {"kind": PlayerData.DeviceKind.KEYBOARD_RIGHT, "joy_id": -1, "button": Press.NEXT}
		for kind in KEYBOARD_LAYOUTS:
			var layout: Dictionary = KEYBOARD_LAYOUTS[kind]
			if _key_matches(event, layout["action"]):
				return {"kind": kind, "joy_id": -1, "button": Press.ACTION}
			if _key_matches(event, layout["switch"]):
				return {"kind": kind, "joy_id": -1, "button": Press.SWITCH}
	elif event is InputEventJoypadButton and event.pressed:
		var button := Press.NONE
		match event.button_index:
			JOY_BUTTON_A, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				button = Press.ACTION
			JOY_BUTTON_Y:
				button = Press.SWITCH
			JOY_BUTTON_START:
				button = Press.START
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				button = Press.BACK
			JOY_BUTTON_X:
				button = Press.RESTART
			JOY_BUTTON_DPAD_LEFT:
				button = Press.PREV
			JOY_BUTTON_DPAD_RIGHT:
				button = Press.NEXT
		if button != Press.NONE:
			return {"kind": PlayerData.DeviceKind.JOYPAD, "joy_id": event.device, "button": button}
	return {}


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var id := _key_id(event.physical_keycode, event.location)
		if event.pressed:
			_pressed_keys[id] = true
		else:
			_pressed_keys.erase(id)
			# Konumsuz kaydı da temizle (aynı tuşun iki kopyası basılıysa sorun değil, nadir).
			_pressed_keys.erase(_key_id(event.physical_keycode, _ANY))
		if event.pressed:
			_pressed_keys[_key_id(event.physical_keycode, _ANY)] = true

	if not is_live():
		return
	var decoded := decode_event(event)
	if decoded.get("button") == Press.SWITCH:
		var p := PlayerManager.find_player(decoded["kind"], decoded["joy_id"])
		if p != null:
			var step := 2 if p.device_kind == PlayerData.DeviceKind.JOYPAD else 1
			PlayerManager.cycle_active_limb(p, step)


func _notification(what: int) -> void:
	# Pencere odağı kaybolunca tuşlar "basılı" kalmasın.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pressed_keys.clear()


func _physics_process(_delta: float) -> void:
	for limb in Limb.ALL:
		_commands[limb] = LimbCommand.idle(limb)
	# Kapalıyken de (bitiş ekranı, açılış) boş komut gönderilir: karakter son komutta
	# takılı kalmasın, ör. el kapıyı tutmaya devam etmesin.
	if is_live():
		for p in PlayerManager.players:
			_read_player(p)

	var cmds: Array = _commands.values()
	for character in get_tree().get_nodes_in_group(CHARACTER_GROUP):
		if not character.has_method("set_limb_command"):
			push_warning("'%s' character grubunda ama set_limb_command yok." % character.name)
			continue
		for cmd in cmds:
			character.set_limb_command(cmd)


## Oyuncunun şu an hareket ettirebildiği uzuvlar.
func _active_limbs(p: PlayerData) -> Array[Limb.Id]:
	var result: Array[Limb.Id] = []
	if p.limbs.is_empty():
		return result
	var count := 2 if p.device_kind == PlayerData.DeviceKind.JOYPAD else 1
	for i in count:
		if p.active_limb_slot + i < p.limbs.size():
			result.append(p.limbs[p.active_limb_slot + i])
	return result


func _read_player(p: PlayerData) -> void:
	if not p.connected:
		return
	var active := _active_limbs(p)
	if p.device_kind == PlayerData.DeviceKind.JOYPAD:
		# Sol çubuk + LB/LT/A ilk uzvu, sağ çubuk + RB/RT ikinci uzvu yönetir.
		if active.size() >= 1:
			var aim := _joy_stick(p.joy_id, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
			var action := Input.is_joy_button_pressed(p.joy_id, JOY_BUTTON_LEFT_SHOULDER) \
				or Input.get_joy_axis(p.joy_id, JOY_AXIS_TRIGGER_LEFT) > JOY_TRIGGER_THRESHOLD \
				or Input.is_joy_button_pressed(p.joy_id, JOY_BUTTON_A)
			_commands[active[0]] = LimbCommand.new(active[0], aim, action)
		if active.size() >= 2:
			var aim := _joy_stick(p.joy_id, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
			var action := Input.is_joy_button_pressed(p.joy_id, JOY_BUTTON_RIGHT_SHOULDER) \
				or Input.get_joy_axis(p.joy_id, JOY_AXIS_TRIGGER_RIGHT) > JOY_TRIGGER_THRESHOLD
			_commands[active[1]] = LimbCommand.new(active[1], aim, action)
	else:
		var layout: Dictionary = KEYBOARD_LAYOUTS[p.device_kind]
		var aim := Vector2(
			_key_strength(layout["right"]) - _key_strength(layout["left"]),
			_key_strength(layout["down"]) - _key_strength(layout["up"]),
		)
		var action := _key_down(layout["action"])
		for limb in active:
			_commands[limb] = LimbCommand.new(limb, aim, action)


func _joy_stick(device: int, axis_x: JoyAxis, axis_y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, axis_x), Input.get_joy_axis(device, axis_y))
	if v.length() < JOY_DEADZONE:
		return Vector2.ZERO
	# Ölü bölgeyi çıkarıp 0..1'e yeniden ölçekle.
	return v.normalized() * inverse_lerp(JOY_DEADZONE, 1.0, minf(v.length(), 1.0))


func _key_id(code: int, location: int) -> String:
	return "%d:%d" % [code, location]


## Tek tuş [kod, konum] mu, yoksa tuş listesi [[kod, konum], ...] mi?
func _specs(spec: Array) -> Array:
	return spec if spec[0] is Array else [spec]


func _key_down(spec: Array) -> bool:
	for s in _specs(spec):
		if _pressed_keys.has(_key_id(s[0], s[1])):
			return true
	return false


func _key_strength(spec: Array) -> float:
	return 1.0 if _key_down(spec) else 0.0


func _key_matches(event: InputEventKey, spec: Array) -> bool:
	for s in _specs(spec):
		if event.physical_keycode == s[0] and (s[1] == _ANY or event.location == s[1]):
			return true
	return false
