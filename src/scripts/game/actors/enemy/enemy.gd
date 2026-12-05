class_name Enemy
extends GPUParticles3D


signal player_entered(player: Player)
signal player_exited(player: Player)


@export var ai_behaviour: EnemyBehaviour


var _target_speed: float = 0.0
var _acceleration: float = 0.0
var _current_speed: float = 0.0


func set_movement(target_speed: float, acceleration: float) -> void:
	_target_speed = maxf(target_speed, 0.0)
	_acceleration = maxf(acceleration, 0.0)


func move_to(target: Vector3, delta: float) -> void:
	_current_speed = move_toward(_current_speed, _target_speed, _acceleration * delta)
	var destination: Vector3 = target
	destination.y = global_position.y
	global_position = global_position.move_toward(destination, _current_speed * delta)


func stop_moving() -> void:
	_target_speed = 0.0
	_current_speed = 0.0


func _on_player_detector_body_entered(body: Node3D) -> void:
	if body is Player:
		player_entered.emit(body as Player)


func _on_player_detector_body_exited(body: Node3D) -> void:
	if body is Player:
		player_exited.emit(body as Player)


func appear() -> void:
	emitting = true


func disappear() -> void:
	emitting = false
