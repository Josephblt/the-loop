class_name MemoryRoom
extends Node3D


signal chest_opened(chest_index: int)
signal player_entered
signal player_exited	


@onready var chest: Chest = %Chest
@onready var altar_left: FireFixture = %AltarLeft
@onready var altar_right: FireFixture = %AltarRight

var _chest_index: int


func setup_room(session_seed: int, chest_index: int) -> void:
	_chest_index = chest_index
	SceneRandomizer.randomize_scene(self, session_seed)


func _on_body_entered(_body: Node3D) -> void:
	player_entered.emit()


func _on_body_exited(_body: Node3D) -> void:
	player_exited.emit()


func _on_chest_opened(_chest: Chest) -> void:
	altar_left.extinguish()
	altar_right.extinguish()
	chest_opened.emit(_chest_index)
