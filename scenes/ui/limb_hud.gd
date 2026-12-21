extends CanvasLayer

const LIMB_COLORS := [
	Color("#faa338"), Color("#539eeb"), Color("#e9514c"), Color("#966bd0")
]

@onready var objective: Label = %Objective
@onready var hint: Label = %Hint
@onready var limb_labels: Array[Node] = %Limbs.get_children()


func _ready() -> void:
	PlayerManager.players_changed.connect(_update_limbs)
	_update_limbs()


func set_objective(title: String, instructions: String) -> void:
	objective.text = title
	hint.text = instructions


func set_checklist(completed_count: int) -> void:
	var tasks := ["Yataktan kalk", "Anahtarı al", "Kapıyı aç", "Dışarı çık"]
	var lines := PackedStringArray(["Bugün yapılacaklar"])
	for index in tasks.size():
		lines.append(("✓ " if index < completed_count else "□ ") + tasks[index])
	%Checklist.text = "\n".join(lines)
	%Checklist.show()


func _update_limbs() -> void:
	for limb in Limb.ALL:
		var player := PlayerManager.owner_of(limb)
		var label := limb_labels[limb] as Label
		var player_name := player.display_name() if player else "Boş"
		var active := "  ●" if InputRouter.is_limb_active(limb) else ""
		label.text = "%s · %s%s" % [Limb.display_name(limb), player_name, active]
		label.modulate = LIMB_COLORS[limb]
