class_name Enemy
extends GPUParticles3D


signal player_entered(player: Player)
signal player_exited(player: Player)


@onready var _navigation_agent: NavigationAgent3D = %NavigationAgent3D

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


func navigate_to(target: Vector3) -> void:
	var navigation_target: Vector3 = target
	navigation_target.y = global_position.y
	_navigation_agent.path_height_offset = -global_position.y
	_navigation_agent.target_position = navigation_target


func move_along_path(delta: float, speed: float) -> void:
	var next_position: Vector3 = _navigation_agent.get_next_path_position()
	if _navigation_agent.is_navigation_finished():
		return

	next_position.y = global_position.y
	global_position = global_position.move_toward(next_position, speed * delta)


func appear() -> void:
	emitting = true


func disappear() -> void:
	emitting = false
