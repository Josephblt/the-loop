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
const HEAD_HEIGHT: float = 3.0
const BOB_STEP_DISTANCE: float = 5.0
const BOB_SIDE_AMOUNT: float = 0.14
const BOB_UP_AMOUNT: float = 0.09

@onready var camera: Camera3D = %Camera3D
@onready var raycast: RayCast3D = %RayCast3D
@onready var eyelid_mask: ColorRect = %EyelidMask

var _active_chest: Chest
var _controls_locked: bool = false
var _look_x: float = 0.0
var _look_y: float = 0.0
var _mouse_sensitivity: float = DEFAULT_MOUSE_SENSITIVITY
var _speed: float = NORMAL_SPEED
var _waking_up: bool = false
var _bob_phase: float = 0.0
var _bob_strength: float = 0.0
var _bob_stride_scale: float = 1.0
var _bob_height_scale: float = 1.0
var _bob_side_scale: float = 1.0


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
	var side: float = -1.0 if randi_range(0, 1) == 0 else 1.0
	var lying_rotation: Vector3 = Vector3(randf_range(-18.0, -5.0), side * randf_range(60.0, 85.0), side * randf_range(70.0, 88.0))
	camera.position = Vector3(0.0, 0.4, 0.0)
	camera.rotation_degrees = lying_rotation
	var mask_material: ShaderMaterial = eyelid_mask.material.duplicate() as ShaderMaterial
	eyelid_mask.material = mask_material
	eyelid_mask.visible = true
	mask_material.set_shader_parameter("open_amount", 0.0)

	await _blink_awake(mask_material)
	await _open_eyelids(mask_material, 0.45, 0.55)
	var rising: Tween = create_tween()
	rising.tween_method(_set_wake_pose.bind(lying_rotation), 0.0, 1.0, 2.1)
	await rising.finished
	await _open_eyelids(mask_material, 1.0, 0.6)
	eyelid_mask.visible = false
	_look_x = 0.0
	_controls_locked = was_locked
	_waking_up = false


func _blink_awake(mask_material: ShaderMaterial) -> void:
	var blink_count: int = randi_range(2, 4)
	for index: int in blink_count:
		var pace: float = pow(0.7, float(index)) * randf_range(0.9, 1.1)
		var opening: float = clampf(0.18 + float(index) * 0.17 + randf_range(-0.03, 0.03), 0.12, 0.65)
		await _open_eyelids(mask_material, opening, 0.9 * pace)
		await get_tree().create_timer(0.5 * pace).timeout
		await _open_eyelids(mask_material, 0.0, 0.5 * pace)
		await get_tree().create_timer(0.35 * pace).timeout


func _open_eyelids(mask_material: ShaderMaterial, opening: float, duration: float) -> void:
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(mask_material, "shader_parameter/open_amount", opening, duration)
	await tween.finished


func _set_wake_pose(progress: float, lying_rotation: Vector3) -> void:
	var lying: Vector3 = Vector3(0.0, 0.4, 0.0)
	var looking_up: Vector3 = Vector3(0.0, 0.45, 0.0)
	var sitting: Vector3 = Vector3(0.0, 1.75, 0.0)
	var standing: Vector3 = Vector3(0.0, 3.0, 0.0)
	var up_rotation: Vector3 = Vector3(-65.0, lying_rotation.y * 0.67, lying_rotation.z * 0.75)
	var sitting_rotation: Vector3 = Vector3(12.0, lying_rotation.y * 0.2, lying_rotation.z * 0.125)
	camera.position = _wake_curve(progress, lying, looking_up, sitting, standing)
	camera.position.y = maxf(camera.position.y, lying.y)
	camera.rotation_degrees = _wake_curve(progress, lying_rotation, up_rotation, sitting_rotation, Vector3.ZERO)


func _wake_curve(progress: float, first: Vector3, second: Vector3, third: Vector3, last: Vector3) -> Vector3:
	var start: Vector3 = first
	var end: Vector3 = second
	var start_time: float = 0.0
	var end_time: float = 0.25
	var start_velocity: Vector3 = Vector3.ZERO
	var end_velocity: Vector3 = (third - first) / 0.6
	if progress >= 0.6:
		start = third
		end = last
		start_time = 0.6
		end_time = 1.0
		start_velocity = (last - second) / 0.75
		end_velocity = Vector3.ZERO
	elif progress >= 0.25:
		start = second
		end = third
		start_time = 0.25
		end_time = 0.6
		start_velocity = (third - first) / 0.6
		end_velocity = (last - second) / 0.75

	var duration: float = end_time - start_time
	var t: float = clampf((progress - start_time) / duration, 0.0, 1.0)
	var t2: float = t * t
	var t3: float = t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * start + (t3 - 2.0 * t2 + t) * duration * start_velocity + (-2.0 * t3 + 3.0 * t2) * end + (t3 - t2) * duration * end_velocity


func _physics_process(_delta: float) -> void:
	if _controls_locked:
		return

	_handle_movement()
	_handle_gravity(_delta)

	var previous_position: Vector3 = global_position
	move_and_slide()
	_update_head_bob(_delta, previous_position)


func _update_head_bob(delta: float, previous_position: Vector3) -> void:
	var displacement: Vector3 = global_position - previous_position
	var distance: float = Vector2(displacement.x, displacement.z).length()
	var movement_speed: float = distance / maxf(delta, 0.0001)
	var target_strength: float = 0.0
	if is_on_floor() and movement_speed > 0.1:
		target_strength = clampf(0.25 + movement_speed / FAST_SPEED * 0.75, 0.0, 1.0)
	_bob_strength = move_toward(_bob_strength, target_strength, delta * 4.0)
	var previous_step: int = floori(_bob_phase / PI)
	_bob_phase += distance * TAU / (BOB_STEP_DISTANCE * _bob_stride_scale)
	if floori(_bob_phase / PI) != previous_step:
		_bob_stride_scale = randf_range(0.85, 1.15)
		_bob_height_scale = randf_range(0.8, 1.2)
		_bob_side_scale = randf_range(0.75, 1.25)
	_bob_phase = fposmod(_bob_phase, TAU)
	camera.position = Vector3(
		sin(_bob_phase) * BOB_SIDE_AMOUNT * _bob_side_scale * _bob_strength,
		HEAD_HEIGHT + sin(_bob_phase * 2.0) * BOB_UP_AMOUNT * _bob_height_scale * _bob_strength,
		0.0
	)


func _reset_head_bob() -> void:
	_bob_strength = 0.0
	camera.position = Vector3(0.0, HEAD_HEIGHT, 0.0)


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

	_reset_head_bob()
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
	_reset_head_bob()
	paused.emit()


func resume():
	_controls_locked = false
	camera.current = true
	resumed.emit()
