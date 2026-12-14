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
const WAKE_LID_COLOR: Color = Color(0.047058824, 0.019607844, 0.08235294)

@onready var camera: Camera3D = %Camera3D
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


func wake_up() -> void:
	if _waking_up:
		return
	_waking_up = true
	var was_locked: bool = _controls_locked
	_controls_locked = true
	velocity = Vector3.ZERO
	camera.current = true

	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "WakeUpEyelids"
	layer.layer = 20
	add_child(layer)
	var top: ColorRect = _make_eyelid(layer, "UpperEyelid", 0.0, 0.5)
	var bottom: ColorRect = _make_eyelid(layer, "LowerEyelid", 0.5, 1.0)

	await _open_eyelids(top, bottom, 0.18, 0.35)
	await get_tree().create_timer(0.12).timeout
	await _close_eyelids(top, bottom, 0.14)
	await get_tree().create_timer(0.25).timeout
	await _open_eyelids(top, bottom, 0.5, 1.1)
	layer.queue_free()
	_controls_locked = was_locked
	_waking_up = false


func _make_eyelid(layer: CanvasLayer, lid_name: String, top_anchor: float, bottom_anchor: float) -> ColorRect:
	var lid: ColorRect = ColorRect.new()
	lid.name = lid_name
	lid.color = WAKE_LID_COLOR
	lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lid.anchor_right = 1.0
	lid.anchor_top = top_anchor
	lid.anchor_bottom = bottom_anchor
	layer.add_child(lid)
	return lid


func _open_eyelids(top: ColorRect, bottom: ColorRect, opening: float, duration: float) -> void:
	var tween: Tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(top, "anchor_bottom", 0.5 - opening, duration)
	tween.tween_property(bottom, "anchor_top", 0.5 + opening, duration)
	await tween.finished


func _close_eyelids(top: ColorRect, bottom: ColorRect, duration: float) -> void:
	await _open_eyelids(top, bottom, 0.0, duration)


func _physics_process(_delta: float) -> void:
	if _controls_locked:
		return

	_handle_movement()
	_handle_gravity(_delta)

	move_and_slide()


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
	camera.rotation_degrees.x = _look_x	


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
	var original_yaw: float = rotation_degrees.y
	var original_pitch: float = camera.rotation_degrees.x
	_controls_locked = true

	for target: Vector3 in targets:
		var direction: Vector3 = to_local(target) - camera.position
		var horizontal_distance: float = Vector2(direction.x, direction.z).length()
		var yaw_change: float = rad_to_deg(atan2(-direction.x, -direction.z))
		var target_yaw: float = rotation_degrees.y + yaw_change
		var target_pitch: float = clampf(rad_to_deg(atan2(direction.y, horizontal_distance)), -80.0, 80.0)

		var turn: Tween = create_tween().set_parallel(true)
		turn.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		turn.tween_property(self, "rotation_degrees:y", target_yaw, turn_duration)
		turn.tween_property(camera, "rotation_degrees:x", target_pitch, turn_duration)
		await turn.finished

		await get_tree().create_timer(hold_duration).timeout

	var return_turn: Tween = create_tween().set_parallel(true)
	return_turn.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
	return_turn.tween_property(self, "rotation_degrees:y", original_yaw, turn_duration * 1.2)
	return_turn.tween_property(camera, "rotation_degrees:x", original_pitch, turn_duration * 1.2)
	await return_turn.finished

	_look_y = original_yaw
	_look_x = original_pitch
	_controls_locked = was_locked


func pause():
	_controls_locked = true
	paused.emit()


func resume():
	_controls_locked = false
	camera.current = true
	resumed.emit()
