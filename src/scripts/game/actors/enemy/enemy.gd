class_name Enemy
extends GPUParticles3D


signal player_entered(player: Player)
signal player_exited(player: Player)


@export var ai_behaviour: EnemyBehaviour
@export_range(20.0, 600.0, 10.0) var hearing_distance: float = 400.0
@export_range(0.1, 2.0, 0.05) var minimum_pitch: float = 0.5
@export_range(0.1, 3.0, 0.05) var maximum_pitch: float = 1.5
@export_range(1.0, 100.0, 1.0) var speed_at_maximum_pitch: float = 40.0

@onready var _fire_audio: AudioStreamPlayer3D = %FireAudio


var _target_speed: float = 0.0
var _acceleration: float = 0.0
var _current_speed: float = 0.0


func _ready() -> void:
	_fire_audio.max_distance = hearing_distance
	_update_audio_pitch()
	if emitting:
		_fire_audio.play()


func set_movement(target_speed: float, acceleration: float) -> void:
	_target_speed = maxf(target_speed, 0.0)
	_acceleration = maxf(acceleration, 0.0)


func move_to(target: Vector3, delta: float) -> void:
	_current_speed = move_toward(_current_speed, _target_speed, _acceleration * delta)
	_update_audio_pitch()
	var destination: Vector3 = target
	destination.y = global_position.y
	global_position = global_position.move_toward(destination, _current_speed * delta)


func stop_moving() -> void:
	_target_speed = 0.0
	_current_speed = 0.0
	_update_audio_pitch()


func _update_audio_pitch() -> void:
	var speed_fraction: float = clampf(_current_speed / speed_at_maximum_pitch, 0.0, 1.0)
	_fire_audio.pitch_scale = lerpf(minimum_pitch, maximum_pitch, speed_fraction)


func _on_player_detector_body_entered(body: Node3D) -> void:
	if body is Player:
		player_entered.emit(body as Player)


func _on_player_detector_body_exited(body: Node3D) -> void:
	if body is Player:
		player_exited.emit(body as Player)


func appear() -> void:
	emitting = true
	if not _fire_audio.playing:
		_fire_audio.play()


func disappear() -> void:
	emitting = false
	_fire_audio.stop()
