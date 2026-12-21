extends CanvasLayer

@onready var objective: Label = %Objective
@onready var hint: Label = %Hint
@onready var controls: Label = %Controls


func _ready() -> void:
	PlayerManager.players_changed.connect(_update_limbs)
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
	var parts := PackedStringArray()
	for player in PlayerManager.players:
		var active := PackedStringArray()
		for limb in player.limbs:
			if InputRouter.is_limb_active(limb):
				active.append(Limb.display_name(limb).to_lower())
		if not active.is_empty():
			parts.append("O%d %s" % [player.index + 1, "/".join(active)])
	controls.text = "   ·   ".join(parts)
	controls.visible = not parts.is_empty()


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
