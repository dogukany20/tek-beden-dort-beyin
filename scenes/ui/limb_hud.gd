extends CanvasLayer

const NOTICE_SECONDS := 1.7
const LIMB_COLORS := [
	Color("#f9bf63"), Color("#8bc9ff"), Color("#ff9a95"), Color("#c9a7ff")
]

@export var role_style: StyleBox
@export var changed_role_style: StyleBox

@onready var objective: Label = %Objective
@onready var hint: Label = %Hint
@onready var roles: GridContainer = %Roles

var _role_panels: Array[PanelContainer] = []
var _role_labels: Array[Label] = []
var _notices: Array[Timer] = []


func _ready() -> void:
	for index in PlayerManager.MAX_PLAYERS:
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", 14)
		panel.add_child(label)
		roles.add_child(panel)
		_role_panels.append(panel)
		_role_labels.append(label)

		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = NOTICE_SECONDS
		timer.timeout.connect(_update_limbs)
		add_child(timer)
		_notices.append(timer)
	PlayerManager.players_changed.connect(_update_limbs)
	PlayerManager.automatic_limb_changed.connect(_flash_role)
	_update_limbs()


func set_objective(title: String, instructions: String) -> void:
	objective.text = title
	hint.text = instructions


func set_checklist(completed_count: int, total: int = 4) -> void:
	%Checklist.text = "%d / %d" % [completed_count, total]
	%Checklist.show()


func show_bed_hint(released: Array[bool]) -> void:
	var prompts := PackedStringArray()
	for limb in [Limb.Id.LEFT_LEG, Limb.Id.RIGHT_LEG]:
		var player := PlayerManager.owner_of(limb)
		if released[limb]:
			prompts.append("✓ " + Limb.display_name(limb))
		elif player != null and InputRouter.is_limb_active(limb):
			prompts.append("%s [%s]" % [Limb.display_name(limb), _action_key(player, limb)])
		elif player != null:
			prompts.append("%s [%s ile değiştir]" % [Limb.display_name(limb), _switch_key(player)])
	hint.text = "  ·  ".join(prompts)


func _update_limbs() -> void:
	for index in _role_panels.size():
		var panel := _role_panels[index]
		if index >= PlayerManager.players.size():
			panel.hide()
			_notices[index].stop()
			continue
		var player: PlayerData = PlayerManager.players[index]
		var active := PackedStringArray()
		var color := Color.WHITE
		for limb in player.limbs:
			if InputRouter.is_limb_active(limb):
				active.append(Limb.display_name(limb))
				color = LIMB_COLORS[limb]
		var label := _role_labels[index]
		var flashing := player.connected and not _notices[index].is_stopped()
		var names := " / ".join(active) if player.connected else "Bağlantı yok"
		label.text = "O%d%s%s" % [index + 1, " → " if flashing else " · ", names]
		label.add_theme_color_override(&"font_color", color if active.size() == 1 else Color.WHITE)
		panel.add_theme_stylebox_override(&"panel", changed_role_style if flashing else role_style)
		panel.show()


func _flash_role(player: PlayerData) -> void:
	if player.connected:
		_notices[player.index].start()
		_update_limbs()


func _action_key(player: PlayerData, limb: Limb.Id) -> String:
	match player.device_kind:
		PlayerData.DeviceKind.KEYBOARD_LEFT:
			return "Q"
		PlayerData.DeviceKind.KEYBOARD_RIGHT:
			return ". / sağ Ctrl"
		_:
			return "RB" if player.limbs.find(limb) % 2 == 1 else "LB"


func _switch_key(player: PlayerData) -> String:
	match player.device_kind:
		PlayerData.DeviceKind.KEYBOARD_LEFT:
			return "Tab"
		PlayerData.DeviceKind.KEYBOARD_RIGHT:
			return "sağ Shift"
		_:
			return "Y"
