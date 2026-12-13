class_name AcceptanceRoom
extends Node3D


signal player_entered
signal player_exited


@onready var chest_gold: Chest = %ChestGold
@onready var anger_gate: Gate = %AngerGate
@onready var anger_altar_left: FireFixture = %AngerAltarLeft
@onready var anger_altar_right: FireFixture = %AngerAltarRight
@onready var bargaining_gate: Gate = %BargainingGate
@onready var bargaining_altar_left: FireFixture = %BargainingAltarLeft
@onready var bargaining_altar_right: FireFixture = %BargainingAltarRight
@onready var denial_gate: Gate = %DenialGate
@onready var denial_altar_left: FireFixture = %DenialAltarLeft
@onready var denial_altar_right: FireFixture = %DenialAltarRight	
@onready var depression_gate: Gate = %DepressionGate
@onready var depression_altar_left: FireFixture = %DepressionAltarLeft
@onready var depression_altar_right: FireFixture = %DepressionAltarRight


func dissolve_chest() -> void:
	chest_gold.dissolve()


func materialize_chest() -> void:
	chest_gold.materialize()


func close_gate(stage: GriefStagesStack.GriefStages, immediately: bool) -> void:
	match stage:
		GriefStagesStack.GriefStages.ANGER:
			anger_gate.close(immediately)
			anger_altar_left.extinguish()
			anger_altar_right.extinguish()
		GriefStagesStack.GriefStages.DENIAL:
			denial_gate.close(immediately)
			denial_altar_left.extinguish()
			denial_altar_right.extinguish()
		GriefStagesStack.GriefStages.BARGAINING:
			bargaining_gate.close(immediately)
			bargaining_altar_left.extinguish()
			bargaining_altar_right.extinguish()
		GriefStagesStack.GriefStages.DEPRESSION:
			depression_gate.close(immediately)
			depression_altar_left.extinguish()
			depression_altar_right.extinguish()


func open_gate(stage: GriefStagesStack.GriefStages, immediately: bool) -> void:
	match stage:
		GriefStagesStack.GriefStages.ANGER:
			anger_gate.open(immediately)
			anger_altar_left.ignite()
			anger_altar_right.ignite()
		GriefStagesStack.GriefStages.DENIAL:
			denial_gate.open(immediately)
			denial_altar_left.ignite()
			denial_altar_right.ignite()
		GriefStagesStack.GriefStages.BARGAINING:
			bargaining_gate.open(immediately)
			bargaining_altar_left.ignite()
			bargaining_altar_right.ignite()
		GriefStagesStack.GriefStages.DEPRESSION:
			depression_gate.open(immediately)
			depression_altar_left.ignite()
			depression_altar_right.ignite()


func close_gates(immediately: bool) -> void:
	anger_gate.close(immediately)
	anger_altar_left.extinguish()
	anger_altar_right.extinguish()
	denial_gate.close(immediately)
	denial_altar_left.extinguish()
	denial_altar_right.extinguish()
	bargaining_gate.close(immediately)
	bargaining_altar_left.extinguish()
	bargaining_altar_right.extinguish()
	depression_gate.close(immediately)
	depression_altar_left.extinguish()
	depression_altar_right.extinguish()


func open_gates(immediately: bool) -> void:
	anger_gate.open(immediately)
	anger_altar_left.ignite()
	anger_altar_right.ignite()
	denial_gate.open(immediately)
	denial_altar_left.ignite()
	denial_altar_right.ignite()
	bargaining_gate.open(immediately)
	bargaining_altar_left.ignite()
	bargaining_altar_right.ignite()
	depression_gate.open(immediately)
	depression_altar_left.ignite()
	depression_altar_right.ignite()


func serialize() -> Dictionary:
	return {
		"anger_gate": anger_gate.is_closed(),
		"denial_gate": denial_gate.is_closed(),
		"bargaining_gate": bargaining_gate.is_closed(),
		"depression_gate": depression_gate.is_closed(),
	}


func _on_player_entered(_body: Node3D) -> void:
	player_entered.emit()	


func _on_player_exited(_body: Node3D) -> void:
	player_exited.emit()
