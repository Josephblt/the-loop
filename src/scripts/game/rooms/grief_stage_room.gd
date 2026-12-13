class_name GriefStageRoom
extends Node3D

@export var grief_stage: GriefStagesStack.GriefStages

@onready var chest_gold: Chest = %ChestGold
@onready var gate: Gate = %Gate
@onready var altar_left: FireFixture = %AltarLeft
@onready var altar_right: FireFixture = %AltarRight


func setup_room(stage_layout: StageLayout) -> void:
	close_gate(true)
	
	match(grief_stage):
		GriefStagesStack.GriefStages.ANGER:
			transform = stage_layout.anger_room_transform
		GriefStagesStack.GriefStages.DENIAL:
			transform = stage_layout.denial_room_transform
		GriefStagesStack.GriefStages.BARGAINING:
			transform = stage_layout.bargaining_room_transform
		GriefStagesStack.GriefStages.DEPRESSION:
			transform = stage_layout.depression_room_transform

	SceneRandomizer.randomize_scene(self, stage_layout.session_seed)


func materialize_chest() -> void:
	chest_gold.materialize()


func dissolve_chest() -> void:
	chest_gold.dissolve()


func open_gate(immediately: bool) -> void:
	gate.open(immediately)


func close_gate(immediately: bool) -> void:
	gate.close(immediately)


func serialize() -> Dictionary:
	return {
	}


func _on_player_entered() -> void:
	pass


func _on_player_exited() -> void:
	pass
