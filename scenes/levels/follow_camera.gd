extends Camera3D

@export var offset := Vector3(0.0, 2.65, 4.5)
@export var follow_speed := 5.0

var target: Node3D


func follow(character: Node3D, snap: bool = false) -> void:
	target = character
	if snap:
		_update_view(1.0)


func _process(delta: float) -> void:
	if is_instance_valid(target):
		_update_view(1.0 - exp(-follow_speed * delta))


func _update_view(weight: float) -> void:
	var focus: Vector3 = target.get_camera_target()
	focus.y = clampf(focus.y, 0.85, 1.45)
	global_position = global_position.lerp(focus + offset, weight)
	# Keep yaw and pitch fixed so screen-relative controls stay predictable.
	look_at(global_position - offset, Vector3.UP)
