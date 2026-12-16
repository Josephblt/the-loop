class_name Player
extends CharacterBody3D


signal chest_detected(chest: Chest)
signal chest_lost(chest: Chest)
signal paused
signal resumed


const FAST_SPEED: float = 16.0
const NORMAL_SPEED: float = 8.0
const SLOW_SPEED: float = 1.0
const DEFAULT_MOUSE_SENSITIVITY: float = 0.25
const JUMP_VELOCITY: float = 10.0

@onready var player_camera: PlayerCamera = %Camera3D
@onready var raycast: RayCast3D = %RayCast3D

var _active_chest: Chest
var _controls_locked: bool = false
var _look_x: float = 0.0
var _look_y: float = 0.0
var _mouse_sensitivity: float = DEFAULT_MOUSE_SENSITIVITY
var _speed: float = NORMAL_SPEED
var _waking_up: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_look_y = rotation_degrees.y


func set_spawn_transform(spawn_transform: Transform3D) -> void:
	transform = spawn_transform
	_look_y = rotation_degrees.y


func _physics_process(_delta: float) -> void:
	if _controls_locked:
		return

	_handle_movement()
	_handle_gravity(_delta)

	var previous_position: Vector3 = global_position
	move_and_slide()
	player_camera.update_head_bob(_delta, global_position - previous_position, is_on_floor())


func _input(event: InputEvent) -> void:
	if _controls_locked:
		return

	if event is InputEventMouseMotion:
		_handle_look(event.relative)
	
	_handle_speed()
	_handle_jump()
	_handle_chests()


func _handle_chests() -> void:
	var chest: Chest = null
	
	if raycast.is_colliding():
		var collider: Node = raycast.get_collider() as Node
		chest = collider.get_parent() as Chest
		
	if chest:	
		var origin: Vector3 = raycast.to_global(Vector3.ZERO)
		var collision_point: Vector3 = raycast.get_collision_point()
		var origin2D: Vector2 = Vector2(origin.x, origin.z)
		var collision_point2D: Vector2 = Vector2(collision_point.x, collision_point.z)

		var collision_distance: float = origin2D.distance_to(collision_point2D)
		if collision_distance > chest.interaction_distance:
			chest = null

	if chest:
		_active_chest = chest	
		chest_detected.emit(_active_chest)
	else:
		_active_chest = null
		chest_lost.emit(_active_chest)

	if Input.is_action_just_pressed("Interact") and _active_chest:
		_active_chest.open()


func _handle_gravity(delta: float) -> void:
	velocity += get_gravity() * 4.0 * delta


func _handle_jump() -> void:
	if Input.is_action_pressed("Jump"):
		velocity.y = JUMP_VELOCITY
	# if Input.is_action_just_pressed("Jump") and is_on_floor():
	# 	velocity.y = JUMP_VELOCITY


func _handle_look(motion: Vector2) -> void:
	_look_y -= motion.x * _mouse_sensitivity
	_look_x -= motion.y * _mouse_sensitivity
	_look_x = clamp(_look_x, -80, 80) 
	rotation_degrees.y = _look_y 
	player_camera.rotation_degrees.x = _look_x	


func _handle_movement() -> void:
	if is_on_floor() or !is_on_floor():
		var input_dir: Vector2 = Input.get_vector("Left", "Right", "Forward", "Back")
	
		var direction: Vector3 = (global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if direction:
			velocity.x = direction.x * _speed
			velocity.z = direction.z * _speed
		else:
			velocity.x = move_toward(velocity.x, 0, _speed)
			velocity.z = move_toward(velocity.z, 0, _speed)


func _handle_speed() -> void:
	_speed = NORMAL_SPEED
	if Input.is_action_pressed("Ease"):
		_speed = SLOW_SPEED
	if Input.is_action_pressed("Run"):
		_speed = FAST_SPEED


func glance_at(targets: Array[Vector3], turn_duration: float = 0.75, hold_duration: float = 0.75) -> void:
	if targets.is_empty():
		return

	var was_locked: bool = _controls_locked
	_controls_locked = true
	await player_camera.glance_at(targets, self, turn_duration, hold_duration)
	_look_y = rotation_degrees.y
	_look_x = player_camera.rotation_degrees.x
	_controls_locked = was_locked


func pause():
	_controls_locked = true
	player_camera.reset_head_bob()
	paused.emit()


func resume():
	_controls_locked = false
	player_camera.current = true
	resumed.emit()


func wake_up() -> void:
	if _waking_up:
		return
	_waking_up = true
	var was_locked: bool = _controls_locked
	_controls_locked = true
	velocity = Vector3.ZERO
	await player_camera.wake_up()
	_look_x = player_camera.rotation_degrees.x
	_controls_locked = was_locked
	_waking_up = false
