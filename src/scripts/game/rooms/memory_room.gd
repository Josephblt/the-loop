class_name MemoryRoom
extends Node3D


signal cinematics_ended
signal chest_opened(chest_index: int)
signal player_entered
signal player_exited


const MIN_ORBIT_SPEED: float = 0.1
const MAX_ORBIT_SPEED: float = 0.5
const DISTANCE_VARIATION: float = 0.5
const HEIGHT_VARIATION: float = 1

@export var ui_fade: Fade

@onready var camera: Camera3D = %Camera3D
@onready var chest: Chest = %Chest
@onready var altar_left: FireFixture = %AltarLeft
@onready var altar_right: FireFixture = %AltarRight

var _chest_index: int
var _orbit_speed: float = 0.3
var _session_seed: int


func _ready() -> void:
	_randomize_camera_start()


func _process(delta: float) -> void:
	if camera.current:
		_orbit_camera(delta)


func _orbit_camera(delta: float) -> void:
	var pivot: Vector3 = chest.global_position
	var offset: Vector3 = camera.global_position - pivot
	offset = offset.rotated(Vector3.UP, _orbit_speed * delta)
	camera.global_position = pivot + offset
	camera.look_at(pivot, Vector3.UP)


func _randomize_camera_start() -> void:
	var randomizer: RandomNumberGenerator = RandomNumberGenerator.new()
	randomizer.seed = _session_seed + _chest_index
	
	var pivot: Vector3 = chest.global_position
	var offset: Vector3 = camera.global_position - pivot
	var angle: float = randomizer.randf_range(0.0, TAU)
	var distance_scale: float = randomizer.randf_range(1.0 - DISTANCE_VARIATION, 1.0 + DISTANCE_VARIATION)

	offset.y += randomizer.randf_range(-HEIGHT_VARIATION, HEIGHT_VARIATION)
	offset.x *= distance_scale
	offset.z *= distance_scale
	offset = offset.rotated(Vector3.UP, angle)

	_orbit_speed = randomizer.randf_range(MIN_ORBIT_SPEED, MAX_ORBIT_SPEED)
	camera.global_position = pivot + offset
	camera.look_at(pivot, Vector3.UP)


func setup_room(session_seed: int, chest_index: int) -> void:
	_chest_index = chest_index
	_session_seed = session_seed
	SceneRandomizer.randomize_scene(self, session_seed)


func start_cinematics() -> void:
	camera.current = true
	ui_fade.fade_in()
	await ui_fade.fade_in_completed
	altar_left.ignite()
	altar_right.ignite()
	chest.materialize()
	await chest.materialized
	ui_fade.fade_out()
	await ui_fade.fade_out_completed
	cinematics_ended.emit()


func _on_body_entered(_body: Node3D) -> void:
	player_entered.emit()


func _on_body_exited(_body: Node3D) -> void:
	player_exited.emit()


func _on_chest_opened(_chest: Chest) -> void:
	altar_left.extinguish()
	altar_right.extinguish()
	chest_opened.emit(_chest_index)
