extends Node3D

const WORLD_MASK := 1
const GRAB_RADIUS := 0.23
const LIMB_STIFFNESS := 125.0
const LIMB_DAMPING := 14.0

@export var walking_assist := false
var reach_target: Node3D

@onready var torso: RigidBody3D = $Torso
@onready var limbs: Array[RigidBody3D] = [$LeftLeg, $RightLeg, $LeftArm, $RightArm]
@onready var anchors: Array[PinJoint3D] = [$LeftHip, $RightHip, $LeftShoulder, $RightShoulder]
var _aims: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _actions: Array[bool] = [false, false, false, false]
var _previous_actions: Array[bool] = [false, false, false, false]
var _grabs: Dictionary[int, PinJoint3D] = {}
var _hand_probe := SphereShape3D.new()
var _anchor_offsets: Array[Vector3] = []


func _ready() -> void:
	_hand_probe.radius = GRAB_RADIUS
	for anchor in anchors:
		_anchor_offsets.append(torso.to_local(anchor.global_position))


func set_limb_command(cmd: LimbCommand) -> void:
	var index := int(cmd.limb)
	if index < 0 or index >= _aims.size():
		return
	_aims[index] = cmd.aim.limit_length()
	_actions[index] = cmd.action


func get_camera_target() -> Vector3:
	return torso.global_position


func is_holding(body: PhysicsBody3D) -> bool:
	for joint in _grabs.values():
		if is_instance_valid(joint) and joint.get_node_or_null(joint.node_b) == body:
			return true
	return false


func _physics_process(_delta: float) -> void:
	var right := Vector3.RIGHT
	var forward := Vector3.FORWARD
	var camera := get_viewport().get_camera_3d()
	if camera:
		right = camera.global_basis.x.slide(Vector3.UP).normalized()
		forward = Vector3.UP.cross(right)

	var supported := false
	var walk_direction := Vector3.ZERO
	for index in limbs.size():
		var limb := limbs[index]
		var left_side := index == Limb.Id.LEFT_LEG or index == Limb.Id.LEFT_ARM
		var side := -1.0 if left_side else 1.0
		var aim := _aims[index]
		var anchor := torso.to_global(_anchor_offsets[index])
		if index < Limb.Id.LEFT_ARM:
			walk_direction += right * aim.x - forward * aim.y
			var foot := limb.to_global(Vector3.DOWN * 0.29)
			var on_ground := _foot_supported(foot)
			supported = supported or on_ground
			var stride := 0.45 if walking_assist else 1.0
			var lift := 0.13 * aim.length() * stride + (0.12 if _actions[index] else 0.0)
			# A neutral leg hangs directly under its hip. Widening the stance
			# here keeps the motors pushing sideways into the floor at rest.
			var target := anchor + right * (aim.x * 0.25 * stride)
			target += forward * (-aim.y * 0.28 * stride) + Vector3.UP * (-0.47 + lift)
			_drive_limb(limb, target, Vector3.DOWN, target - anchor)
			if _previous_actions[index] and not _actions[index] and on_ground:
				var step := right * aim.x - forward * aim.y
				torso.apply_central_impulse(Vector3.UP * 4.0 + step * 2.8)
		else:
			var reach := 1.0 if _actions[index] else aim.length()
			var target := anchor + right * (side * (0.30 - 0.04 * reach) + aim.x * 0.22)
			target += forward * (0.33 * reach) + Vector3.UP * (-aim.y * 0.42 - 0.12)
			if _actions[index] and not _grabs.has(index) and is_instance_valid(reach_target):
				var to_target := reach_target.global_position - anchor
				if to_target.length_squared() < 0.92 * 0.92:
					target = anchor + to_target.normalized() * minf(to_target.length(), 0.34)
			_drive_limb(limb, target, Vector3.RIGHT * side, target - anchor)
			_update_grab(index, limb.to_global(Vector3.RIGHT * side * 0.26))
		_previous_actions[index] = _actions[index]

	var walking := walking_assist and not walk_direction.is_zero_approx()
	if walking and (supported or _foot_supported(torso.global_position - Vector3.UP * 1.0)):
		var desired := walk_direction.limit_length() * 1.35
		var velocity := torso.linear_velocity.slide(Vector3.UP)
		torso.apply_central_force(((desired - velocity) * 32.0).limit_length(42.0))
		supported = true
	if supported:
		var roll_and_pitch := torso.angular_velocity.slide(Vector3.UP)
		var upright := torso.global_basis.y.cross(Vector3.UP)
		var strength := 72.0 if walking else 45.0
		torso.apply_torque(upright * strength - roll_and_pitch * 6.0)


func _drive_limb(
	limb: RigidBody3D, target: Vector3, local_axis: Vector3, direction: Vector3
) -> void:
	var relative_velocity := limb.linear_velocity - torso.linear_velocity
	var force := (target - limb.global_position) * LIMB_STIFFNESS
	force -= relative_velocity * LIMB_DAMPING
	limb.apply_central_force(force.limit_length(135.0))
	torso.apply_central_force(-force.limit_length(135.0))
	var axis := limb.global_basis * local_axis
	var torque := axis.cross(direction.normalized()) * 19.0
	limb.apply_torque(torque - limb.angular_velocity * 2.4)


func _foot_supported(foot: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(
		foot + Vector3.UP * 0.08, foot - Vector3.UP * 0.22, WORLD_MASK
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.normal.dot(Vector3.UP) > 0.55


func _update_grab(index: int, hand: Vector3) -> void:
	var joint := _grabs.get(index) as PinJoint3D
	if is_instance_valid(joint):
		if _actions[index] and is_instance_valid(joint.get_node_or_null(joint.node_b)):
			return
		joint.queue_free()
		_grabs.erase(index)
	if not _actions[index]:
		return

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _hand_probe
	query.transform.origin = hand
	query.collision_mask = WORLD_MASK
	var hits := get_world_3d().direct_space_state.intersect_shape(query)
	for hit in hits:
		var body := hit.collider as PhysicsBody3D
		if body == null or not body.is_in_group(&"grabbable"):
			continue
		var grip_point := body.get_node_or_null("GripPoint") as Marker3D
		if grip_point and grip_point.global_position.distance_to(hand) > GRAB_RADIUS:
			continue
		joint = PinJoint3D.new()
		joint.position = to_local(hand)
		add_child(joint)
		joint.node_a = joint.get_path_to(limbs[index])
		joint.node_b = joint.get_path_to(body)
		_grabs[index] = joint
		break
