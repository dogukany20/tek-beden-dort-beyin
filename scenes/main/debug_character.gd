extends Node3D
## Geçici, fiziksiz test karakteri. Sözleşmeyi uygular (character grubu + set_limb_command)
## ve uzuv uçlarını gelen komuta göre kaydırır. Girişleri denemek içindir; gerçek karakter
## scenes/character/character.tscn (Codex).

const BASE_OFFSETS := {
	Limb.Id.LEFT_LEG: Vector3(-0.15, -0.55, 0),
	Limb.Id.RIGHT_LEG: Vector3(0.15, -0.55, 0),
	Limb.Id.LEFT_ARM: Vector3(-0.45, 0.25, 0),
	Limb.Id.RIGHT_ARM: Vector3(0.45, 0.25, 0),
}
const REACH := 0.35

var _commands := {}
var _tips := {}
var _labels := {}


func _ready() -> void:
	add_to_group(InputRouter.CHARACTER_GROUP)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.25
	capsule.height = 0.9
	body.mesh = capsule
	add_child(body)
	for limb in Limb.ALL:
		_commands[limb] = LimbCommand.idle(limb)
		var tip := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.1
		sphere.height = 0.2
		tip.mesh = sphere
		tip.material_override = StandardMaterial3D.new()
		add_child(tip)
		_tips[limb] = tip
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 24
		label.pixel_size = 0.004
		label.position = Vector3(0, 0.18, 0)
		tip.add_child(label)
		_labels[limb] = label


## Sözleşme: InputRouter her fizik adımında her uzuv için bunu çağırır.
func set_limb_command(cmd: LimbCommand) -> void:
	_commands[cmd.limb] = cmd


func get_camera_target() -> Vector3:
	return global_position


func _process(_delta: float) -> void:
	for limb in Limb.ALL:
		var cmd: LimbCommand = _commands[limb]
		var tip: MeshInstance3D = _tips[limb]
		# aim.y < 0 yukarı/ileri. Kollarda yukarı, bacaklarda öne doğru gösteriyoruz.
		var offset := Vector3(cmd.aim.x, -cmd.aim.y, 0) if Limb.is_arm(limb) else Vector3(cmd.aim.x, 0, cmd.aim.y)
		tip.position = BASE_OFFSETS[limb] + offset * REACH
		var owner_player := PlayerManager.owner_of(limb)
		var color := owner_player.color() if owner_player else Color(0.4, 0.4, 0.4)
		if not InputRouter.is_limb_active(limb):
			color = color.darkened(0.5)
		(tip.material_override as StandardMaterial3D).albedo_color = color.lightened(0.5) if cmd.action else color
		tip.scale = Vector3.ONE * (1.4 if cmd.action else 1.0)
		var who := owner_player.display_name() if owner_player else "-"
		(_labels[limb] as Label3D).text = "%s\n%s" % [Limb.display_name(limb), who]
