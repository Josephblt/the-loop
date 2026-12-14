class_name MemoryRoom
extends Node3D


signal cinematics_ended
signal chest_opened(chest_index: int)
signal player_entered
signal player_exited


const ORBIT_SPEED: float = 0.35

@export var ui_fade: Fade

@onready var camera: Camera3D = %Camera3D
@onready var chest: Chest = %Chest
@onready var altar_left: FireFixture = %AltarLeft
@onready var altar_right: FireFixture = %AltarRight

var _chest_index: int


func _process(delta: float) -> void:
	_orbit_camera(delta)


func _orbit_camera(delta: float) -> void:
	var pivot: Vector3 = chest.global_position
	var offset: Vector3 = camera.global_position - pivot
	offset = offset.rotated(Vector3.UP, ORBIT_SPEED * delta)
	camera.global_position = pivot + offset
	camera.look_at(pivot, Vector3.UP)


func setup_room(session_seed: int, chest_index: int) -> void:
	_chest_index = chest_index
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
