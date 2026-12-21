extends Camera3D

signal finished

const SAMPLE_RATE := 22050

@onready var curtain_top: ColorRect = $IntroOverlay/EyesTop
@onready var curtain_bottom: ColorRect = $IntroOverlay/EyesBottom
@onready var caption: Label = $IntroOverlay/Caption
@onready var checklist: PanelContainer = $IntroOverlay/Checklist
@onready var alarm: AudioStreamPlayer3D = $AlarmSound
@onready var clock: Node3D = $"../AlarmClock"
@onready var arm: MeshInstance3D = $"../AlarmArm"

var _sequence: Tween


func play() -> void:
	make_current()
	caption.show()
	if DisplayServer.get_name() != "headless":
		alarm.stream = _make_alarm()
		alarm.play()

	var sequence := create_tween()
	_sequence = sequence
	sequence.tween_interval(0.45)
	sequence.tween_method(_open_eyes, 0.0, 1.0, 0.7)
	sequence.tween_interval(0.35)
	sequence.tween_property(self, "quaternion",
		global_transform.looking_at(clock.global_position, Vector3.UP).basis.get_rotation_quaternion(),
		1.05
	).set_trans(Tween.TRANS_SINE)
	sequence.tween_interval(0.55)
	sequence.tween_callback(arm.show)
	sequence.tween_property(arm, "position", Vector3(-1.67, 0.98, -0.84), 0.35)
	sequence.tween_callback(_silence_alarm)
	sequence.tween_property(arm, "position", Vector3(-1.0, 0.72, -0.48), 0.28)
	sequence.tween_callback(arm.hide)
	sequence.tween_interval(0.4)
	sequence.tween_callback(checklist.show)
	sequence.tween_interval(2.7)
	sequence.finished.connect(_finish)


func stop() -> void:
	if _sequence and _sequence.is_valid():
		_sequence.kill()
	_silence_alarm()
	arm.hide()
	$IntroOverlay.hide()


func _finish() -> void:
	stop()
	finished.emit()


func _open_eyes(amount: float) -> void:
	var height := (1.0 - amount) * 0.5
	curtain_top.anchor_bottom = height
	curtain_bottom.anchor_top = 1.0 - height


func _silence_alarm() -> void:
	alarm.stop()
	alarm.stream = null
	caption.hide()
	clock.get_node("Light").hide()


func _make_alarm() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = SAMPLE_RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = SAMPLE_RATE
	var samples := PackedByteArray()
	samples.resize(SAMPLE_RATE * 2)
	for index in SAMPLE_RATE:
		var time := float(index) / SAMPLE_RATE
		var pulse := fmod(time, 0.18)
		if time < 0.54 and pulse < 0.12:
			var envelope := minf(pulse, 0.12 - pulse) / 0.012
			var tone := sin(TAU * 880.0 * time) + 0.35 * sin(TAU * 1320.0 * time)
			var sample := int(clampf(envelope, 0.0, 1.0) * tone * 4800.0)
			samples.encode_s16(index * 2, sample)
	sound.data = samples
	return sound
