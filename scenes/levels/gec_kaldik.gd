extends Node3D

const CHARACTER := preload("res://scenes/character/character.tscn")
const OPEN_ANGLE := deg_to_rad(75.0)
const PASSABLE_ANGLE := deg_to_rad(60.0)
const OPEN_SPEED := 1.9
const LEGS := [Limb.Id.LEFT_LEG, Limb.Id.RIGHT_LEG]
const ARMS := [Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM]
const ENTRY_Z := -4.22
const ENTRY_LEAVE_Z := -3.88
const TASK_COUNT := 6

@onready var bed_spawn: Marker3D = $BedSpawn
@onready var floor_spawn: Marker3D = $FloorSpawn
@onready var camera: Camera3D = $FollowCamera
@onready var hud: CanvasLayer = $LimbHud
@onready var door: AnimatableBody3D = $Door
@onready var key: RigidBody3D = $HouseKey
@onready var intro: Camera3D = $IntroCamera
@onready var corridor_spawn: Marker3D = $CorridorSpawn
@onready var exit: Area3D = $Exit
@onready var bathroom: Marker3D = $BathroomStation
@onready var kitchen: Marker3D = $KitchenStation

var _character: Node3D
var _sleeping := true
var _waking := false
var _finished := false
var _leg_released: Array[bool] = [false, false]
var _door_angle := 0.0
var _intro_active := true
var _wake_input_armed := false
var _at_entry := false
var _has_key := false
var _door_unlocked := false
var _door_open := false
var _at_exit := false
var _checkpoint: Marker3D
var _station: Marker3D
var _station_hold := 0.0


func _ready() -> void:
	_checkpoint = floor_spawn
	_spawn_character(bed_spawn, true)
	door.remove_from_group(&"grabbable")
	hud.hide()
	intro.finished.connect(_finish_intro)
	LevelFlow.intro_skip_requested.connect(_finish_intro)
	LevelFlow.intro_finished.connect(_start_play)
	LevelFlow.begin_intro()
	intro.play()


func _finish_intro() -> void:
	if LevelFlow.is_intro_active():
		LevelFlow.end_intro()
	else:
		_start_play()


func _start_play() -> void:
	if not _intro_active:
		return
	intro.stop()
	camera.make_current()
	_intro_active = false
	_focus_for_small_team(LEGS)
	hud.show()
	_refresh_progress()
	hud.set_objective("Yataktan kalk · Her tuşa bir kez bas", "")
	hud.show_bed_hint(_leg_released)


func _physics_process(delta: float) -> void:
	if _intro_active or _finished:
		return
	if _sleeping:
		if not _waking:
			if not _wake_input_armed:
				# The key used to skip the opening must be released before
				# it can count as a leg action.
				_wake_input_armed = LEGS.all(
					func(limb: Limb.Id): return not InputRouter.get_command(limb).action
				)
				return
			_check_wake_up()
		return

	if _character.get_camera_target().y < -2.0:
		_spawn_character(_checkpoint, false)
		return

	if _character.get_camera_target().z < corridor_spawn.global_position.z:
		_checkpoint = corridor_spawn

	_update_entry()
	_update_house_tasks(delta)

	if not _door_unlocked:
		_update_key()

	_update_door(delta)
	_update_exit()


func _update_door(delta: float) -> void:
	if _door_angle < OPEN_ANGLE and (_door_open or _character.is_holding(door)):
		_door_angle = move_toward(_door_angle, OPEN_ANGLE, OPEN_SPEED * delta)
		door.rotation.y = _door_angle

	# The exit volume is beyond the doorframe. Reaching it through an
	# already-moving door is also proof that the opening was wide enough.
	var reached_landing := _door_angle > 0.0 and exit.overlaps_body(_character.get_node("Torso"))
	if _door_open or (_door_angle < PASSABLE_ANGLE and not reached_landing):
		return
	_door_open = true
	_character.reach_target = null
	LevelFlow.complete_task("kapiyi_ac", "Kapıyı aç")
	_refresh_progress()
	_focus_for_small_team(LEGS)
	_show_route_hint()


func _focus_for_small_team(limbs: Array) -> void:
	if PlayerManager.player_count() < 4:
		PlayerManager.focus_limbs(limbs)


func _update_entry() -> void:
	var body_z: float = _character.get_camera_target().z
	var near_entry := body_z < (ENTRY_LEAVE_Z if _at_entry else ENTRY_Z)
	if near_entry == _at_entry:
		return
	_at_entry = near_entry
	_character.reach_target = null
	if _at_entry and not _door_open:
		_character.reach_target = $Door/GripPoint if _door_unlocked else key
		if not _has_key or _door_unlocked:
			_focus_for_small_team(ARMS)
	elif not _at_entry and (not _has_key or _door_unlocked):
		_focus_for_small_team(LEGS)
	_show_route_hint()


func _update_exit() -> void:
	var inside := _door_open and exit.overlaps_body(_character.get_node("Torso"))
	if inside and _chores_done():
		_finished = true
		LevelFlow.complete_task("evden_cik", "Evden çık")
		_refresh_progress()
		LevelFlow.complete()
	elif inside != _at_exit:
		_at_exit = inside
		_show_route_hint()


func _update_house_tasks(delta: float) -> void:
	var position_on_floor: Vector3 = _character.get_camera_target().slide(Vector3.UP)
	var next_station: Marker3D
	for station in [bathroom, kitchen]:
		var radius := 0.96 if station == _station else 0.62
		if not LevelFlow.is_task_done(station.get_meta(&"task_id")) and position_on_floor.distance_to(
			station.global_position.slide(Vector3.UP)
		) < radius:
			next_station = station
			break
	if _station != next_station:
		_station = next_station
		_station_hold = 0.0
		if _station:
			_focus_for_small_team(ARMS)
		_show_route_hint()
	if not _station:
		return

	var holding := ARMS.any(func(limb: Limb.Id): return InputRouter.get_command(limb).action)
	_station_hold = _station_hold + delta if holding else 0.0
	if _station_hold < 0.55:
		return
	LevelFlow.complete_task(_station.get_meta(&"task_id"), _station.get_meta(&"task_title"))
	_station.get_node("Sign").text += "  ✓"
	_station.get_node("Done").show()
	_station = null
	_station_hold = 0.0
	if not _has_key or _door_unlocked:
		_focus_for_small_team(LEGS)
	_refresh_progress()
	_show_route_hint()


func _chores_done() -> bool:
	return LevelFlow.is_task_done("yuzunu_yika") and LevelFlow.is_task_done("kahvalti")


func _refresh_progress() -> void:
	hud.set_checklist(LevelFlow.completed_tasks().size(), TASK_COUNT)


func _show_route_hint() -> void:
	if _station:
		hud.set_objective(_station.get_meta(&"task_title"), "Bir kolun işlev tuşunu kısa süre basılı tut.")
		return
	if _at_exit:
		hud.set_objective("Evde kalan işler var", _remaining_routes())
		return
	if _at_entry:
		if _door_open:
			hud.set_objective("Ön kapı açık", "Eşiği geç." if _chores_done() else _remaining_routes())
		elif _door_unlocked:
			hud.set_objective("Ön kapıyı aç", "Bir kol yeşil kapı kolunu tutsun.")
		elif _has_key:
			var tip := "Bir kol tutsun, bacaklar kilide yaklaşsın."
			if PlayerManager.player_count() < 4:
				tip += " Uzuv değiştir: Tab / sağ Shift / Y."
			hud.set_objective("Anahtarı kilide götür", tip)
		else:
			hud.set_objective("Anahtarı al", "Anahtara yaklaş ve bir kolla tut.")
		return
	hud.set_objective("Bugün yapılacaklar", _remaining_routes())


func _remaining_routes() -> String:
	var routes := PackedStringArray()
	if not LevelFlow.is_task_done("yuzunu_yika"):
		routes.append("Banyo solda")
	if not LevelFlow.is_task_done("kahvalti"):
		routes.append("Mutfak sağda")
	if not _door_open:
		routes.append("Anahtar ve kapı antrede" if not _door_unlocked else "Ön kapıyı aç")
	elif routes.is_empty():
		routes.append("Ön kapıdan çık")
	return " · ".join(routes)


func _update_key() -> void:
	var holding: bool = _character.is_holding(key)
	if holding and not _has_key:
		_has_key = true
		key.collision_mask = 0
		LevelFlow.complete_task("anahtari_al", "Anahtarı al")
		_refresh_progress()
		_show_route_hint()
	elif not holding and _has_key:
		_has_key = false
		key.collision_mask = 1
		LevelFlow.reopen_task("anahtari_al")
		_refresh_progress()
		_show_route_hint()

	var lock: Vector3 = $Door/GripPoint.global_position
	var body_position: Vector3 = _character.get_camera_target()
	if holding and body_position.slide(Vector3.UP).distance_to(lock.slide(Vector3.UP)) < 0.72:
		_door_unlocked = true
		key.queue_free()
		door.add_to_group(&"grabbable")
		_character.reach_target = $Door/GripPoint
		_focus_for_small_team(ARMS)
		_show_route_hint()
	elif not holding and key.global_position.y < 0.55:
		key.global_position = $KeyRest.global_position
		key.linear_velocity = Vector3.ZERO
		key.angular_velocity = Vector3.ZERO


func _check_wake_up() -> void:
	for limb in LEGS:
		var action := InputRouter.get_command(limb).action
		if action and InputRouter.is_limb_active(limb):
			_leg_released[limb] = true
	hud.show_bed_hint(_leg_released)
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
	LevelFlow.complete_task("yataktan_kalk", "Yataktan kalk")
	_refresh_progress()
	_show_route_hint()


func _spawn_character(marker: Marker3D, asleep: bool) -> void:
	if is_instance_valid(_character):
		_character.remove_from_group(&"character")
		_character.queue_free()
	_character = CHARACTER.instantiate()
	_character.transform = marker.transform
	_character.walking_assist = true
	if _at_entry and not _door_open:
		_character.reach_target = $Door/GripPoint if _door_unlocked else key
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
