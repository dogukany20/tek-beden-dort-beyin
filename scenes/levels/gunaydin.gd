extends Node3D

signal completed

const CHARACTER := preload("res://scenes/character/character.tscn")
const OPEN_ANGLE := deg_to_rad(75.0)
const OPEN_SPEED := 1.9

@onready var bed_spawn: Marker3D = $BedSpawn
@onready var floor_spawn: Marker3D = $FloorSpawn
@onready var camera: Camera3D = $FollowCamera
@onready var hud: CanvasLayer = $LimbHud
@onready var door: AnimatableBody3D = $Door
@onready var key: RigidBody3D = $HouseKey
@onready var intro: Camera3D = $IntroCamera
@onready var corridor_spawn: Marker3D = $CorridorSpawn
@onready var exit: Area3D = $Exit

var _character: Node3D
var _sleeping := true
var _waking := false
var _finished := false
var _leg_released: Array[bool] = [false, false]
var _leg_pressed: Array[bool] = [false, false]
var _door_angle := 0.0
var _intro_active := true
var _has_key := false
var _door_open := false
var _checkpoint: Marker3D


func _ready() -> void:
	_checkpoint = floor_spawn
	_spawn_character(bed_spawn, true)
	door.remove_from_group(&"grabbable")
	hud.hide()
	intro.finished.connect(_start_play)
	intro.play()


func _start_play() -> void:
	camera.make_current()
	_intro_active = false
	hud.show()
	hud.set_checklist(0)
	hud.set_objective("Yataktan kalk", "İki bacakla sırayla işlev tuşuna basıp bırak.")


func _physics_process(delta: float) -> void:
	if _intro_active or _finished:
		return
	if _sleeping:
		if not _waking:
			_check_wake_up()
		return

	if _character.get_camera_target().y < -2.0:
		_spawn_character(_checkpoint, false)
		return

	if _character.get_camera_target().z < corridor_spawn.global_position.z:
		_checkpoint = corridor_spawn

	if not _has_key and _character.is_holding(key):
		_has_key = true
		key.queue_free()
		door.add_to_group(&"grabbable")
		hud.set_checklist(2)
		hud.set_objective("Ön kapıyı aç", "Bir kolu yeşil kapı koluna uzat, işlev tuşunu basılı tut.")
	elif not _has_key and key.global_position.y < 0.55:
		key.global_position = $KeyRest.global_position
		key.linear_velocity = Vector3.ZERO
		key.angular_velocity = Vector3.ZERO

	if not _door_open and _character.is_holding(door):
		_door_angle = move_toward(_door_angle, OPEN_ANGLE, OPEN_SPEED * delta)
		door.rotation.y = _door_angle
		if is_equal_approx(_door_angle, OPEN_ANGLE):
			_door_open = true
			hud.set_checklist(3)
			hud.set_objective("Dışarı çık", "Ön kapının eşiğini geç.")
	if _door_open and exit.overlaps_body(_character.get_node("Torso")):
		_finished = true
		hud.set_checklist(4)
		completed.emit()


func _check_wake_up() -> void:
	for limb in [Limb.Id.LEFT_LEG, Limb.Id.RIGHT_LEG]:
		var action := InputRouter.get_command(limb).action
		if _leg_pressed[limb] and not action and InputRouter.is_limb_active(limb):
			_leg_released[limb] = true
		_leg_pressed[limb] = action
	if _leg_released[0] and _leg_released[1]:
		_stand_up()


func _stand_up() -> void:
	_waking = true
	var pose := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	pose.tween_property(_character, "position", floor_spawn.position, 0.45)
	pose.tween_property(_character, "rotation", floor_spawn.rotation, 0.45)
	await pose.finished
	_sleeping = false
	_spawn_character(floor_spawn, false)
	hud.set_checklist(1)
	hud.set_objective(
		"Anahtarı al", "Bacakları yönlendirerek halıyı takip et. Anahtara uzan ve tut."
	)


func _spawn_character(marker: Marker3D, asleep: bool) -> void:
	if is_instance_valid(_character):
		_character.remove_from_group(&"character")
		_character.queue_free()
	_character = CHARACTER.instantiate()
	_character.transform = marker.transform
	_character.walking_assist = true
	if asleep:
		_character.remove_from_group(&"character")
		_character.set_physics_process(false)
		for part in _character.get_children():
			if part is RigidBody3D:
				part.freeze = true
				part.collision_layer = 0
				part.collision_mask = 0
	add_child(_character)
	camera.follow(_character, asleep)
