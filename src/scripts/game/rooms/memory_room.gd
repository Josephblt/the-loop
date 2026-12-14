class_name MemoryRoom
extends Node3D


signal cinematic_ended
signal chest_opened(chest_index: int)
signal player_entered
signal player_exited


@onready var camera: Camera3D = %Camera3D
@onready var chest: Chest = %Chest
@onready var altar_left: FireFixture = %AltarLeft
@onready var altar_right: FireFixture = %AltarRight
@onready var ui_fade: Fade = %Fade

var _chest_index: int


func _process(_delta: float) -> void:
	pass


func _orbit_camera() -> void:
	pass


func setup_room(session_seed: int, chest_index: int) -> void:
	_chest_index = chest_index
	SceneRandomizer.randomize_scene(self, session_seed)


func start_cinematic() -> void:
	camera.current = true
	ui_fade.fade_in()
	await ui_fade.fade_in_completed
	end_cinematic()


func end_cinematic() -> void:
	cinematic_ended.emit()


func _on_body_entered(_body: Node3D) -> void:
	player_entered.emit()


func _on_body_exited(_body: Node3D) -> void:
	player_exited.emit()


func _on_chest_opened(_chest: Chest) -> void:
	altar_left.extinguish()
	altar_right.extinguish()
	chest_opened.emit(_chest_index)
