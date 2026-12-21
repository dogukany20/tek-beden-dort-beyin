extends Camera3D

@export var offset := Vector3(0.0, 2.65, 4.5)
@export var follow_speed := 5.0
@export var cutaway_walls := false

var target: Node3D
var _walls: Array[MeshInstance3D] = []


func _ready() -> void:
	if cutaway_walls:
		for wall in get_tree().get_nodes_in_group(&"camera_wall"):
			if wall is MeshInstance3D and get_parent().is_ancestor_of(wall):
				_walls.append(wall)


func follow(character: Node3D, snap: bool = false) -> void:
	target = character
	if snap:
		_update_view(1.0)


func _process(delta: float) -> void:
	if current and is_instance_valid(target):
		_update_view(1.0 - exp(-follow_speed * delta))
		if cutaway_walls:
			_update_cutaway()


func _update_view(weight: float) -> void:
	var focus: Vector3 = target.get_camera_target()
	focus.y = clampf(focus.y, 0.85, 1.45)
	global_position = global_position.lerp(focus + offset, weight)
	# Keep yaw and pitch fixed so screen-relative controls stay predictable.
	look_at(global_position - offset, Vector3.UP)


func _update_cutaway() -> void:
	var center: Vector3 = target.get_camera_target()
	for wall in _walls:
		var camera_point := wall.to_local(global_position)
		# Keep a small extra margin until a hidden wall clears the character.
		var bounds := wall.get_aabb().grow(0.14 if wall.visible else 0.23)
		var blocks_character := false
		for sample in [Vector3.ZERO, Vector3.UP * 0.38, Vector3.DOWN * 0.35]:
			if bounds.intersects_segment(camera_point, wall.to_local(center + sample)) != null:
				blocks_character = true
				break
		wall.visible = not blocks_character
