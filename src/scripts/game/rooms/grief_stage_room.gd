class_name GriefStageRoom
extends Node3D

signal player_entered(grief_state_room: GriefStageRoom)
signal player_exited(grief_state_room: GriefStageRoom)
signal chest_opened()


@export var chest_gold: ChestGold
@export var enemy: Enemy
@export var fire_fixtures: Array[FireFixture] = []
@export var anger_gate: Gate
@export var denial_gate: Gate
@export var bargaining_gate: Gate
@export var depression_gate: Gate
@export var grief_stage: GriefStagesStack.GriefStages

var _gate_flags: Array[bool]:
	get:
		if grief_stage == GriefStagesStack.GriefStages.ACCEPTANCE:
			return [depression_gate.is_open, denial_gate.is_open, anger_gate.is_open, bargaining_gate.is_open]
		match grief_stage:
			GriefStagesStack.GriefStages.ANGER:
				return [anger_gate.is_open]
			GriefStagesStack.GriefStages.DENIAL:
				return [denial_gate.is_open]
			GriefStagesStack.GriefStages.BARGAINING:
				return [bargaining_gate.is_open]
			GriefStagesStack.GriefStages.DEPRESSION:
				return [depression_gate.is_open]
		return []
var _fire_fixture_flags: Array[bool]:
	get:
		var flags: Array[bool] = []
		for index: int in fire_fixtures.size():
			flags.append(fire_fixtures[index].is_ignited)
		return flags


func setup_room(stage_layout: StageLayout, data: Dictionary) -> void:
	match(grief_stage):
		GriefStagesStack.GriefStages.ANGER:
			transform = stage_layout.anger_room_transform
		GriefStagesStack.GriefStages.DENIAL:
			transform = stage_layout.denial_room_transform
		GriefStagesStack.GriefStages.BARGAINING:
			transform = stage_layout.bargaining_room_transform
		GriefStagesStack.GriefStages.DEPRESSION:
			transform = stage_layout.depression_room_transform

	_setup_gates(data)
	_setup_fire_fixtures(data)
	
	
	SceneRandomizer.randomize_scene(self, stage_layout.session_seed)


func _setup_gates(data: Dictionary) -> void:
	if data.is_empty():
		return

	var gate_flags: Array[bool] = data["gate_flags"]
	if grief_stage == GriefStagesStack.GriefStages.ACCEPTANCE:
		if gate_flags.size() >= 4:
			_set_gate_state(depression_gate, gate_flags[0])
			_set_gate_state(denial_gate, gate_flags[1])
			_set_gate_state(anger_gate, gate_flags[2])
			_set_gate_state(bargaining_gate, gate_flags[3])
	elif not gate_flags.is_empty():
		_set_gate_state(_gate_for_stage(grief_stage), gate_flags[0])


func _set_gate_state(gate: Gate, is_open: bool) -> void:
	if is_open:
		gate.open(true)
	else:
		gate.close(true)


func _setup_fire_fixtures(data: Dictionary) -> void:
	if data.is_empty():
		return

	var fire_fixture_flags: Array[bool] = data["fire_fixture_flags"]	
	for index: int in fire_fixtures.size():
		if fire_fixture_flags[index]:
			fire_fixtures[index].ignite()
		else:
			fire_fixtures[index].extinguish()


func materialize_chest() -> void:
	chest_gold.materialize()


func dissolve_chest() -> void:
	chest_gold.dissolve()


func enemy_appear() -> void:
	enemy.appear()


func enemy_disappear() -> void:
	enemy.disappear()


func open_gate(stage: GriefStagesStack.GriefStages, immediately: bool) -> void:
	var gate: Gate = _gate_for_stage(stage)
	if gate != null:
		gate.open(immediately)


func close_gate(stage: GriefStagesStack.GriefStages, immediately: bool) -> void:
	var gate: Gate = _gate_for_stage(stage)
	if gate != null:
		gate.close(immediately)


func open_gates(immediately: bool) -> void:
	open_gate(GriefStagesStack.GriefStages.ANGER, immediately)
	open_gate(GriefStagesStack.GriefStages.DENIAL, immediately)
	open_gate(GriefStagesStack.GriefStages.BARGAINING, immediately)
	open_gate(GriefStagesStack.GriefStages.DEPRESSION, immediately)


func close_gates(immediately: bool) -> void:
	close_gate(GriefStagesStack.GriefStages.ANGER, immediately)
	close_gate(GriefStagesStack.GriefStages.DENIAL, immediately)
	close_gate(GriefStagesStack.GriefStages.BARGAINING, immediately)
	close_gate(GriefStagesStack.GriefStages.DEPRESSION, immediately)


func _gate_for_stage(stage: GriefStagesStack.GriefStages) -> Gate:
	match stage:
		GriefStagesStack.GriefStages.ANGER:
			return anger_gate
		GriefStagesStack.GriefStages.DENIAL:
			return denial_gate
		GriefStagesStack.GriefStages.BARGAINING:
			return bargaining_gate
		GriefStagesStack.GriefStages.DEPRESSION:
			return depression_gate
	return null


func ignite_fire_fixtures() -> void:
	for fixture: FireFixture in fire_fixtures:
		fixture.ignite()


func extinguish_fire_fixtures() -> void:
	for fixture: FireFixture in fire_fixtures:
		fixture.extinguish()


func serialize_grief_stage_room() -> Dictionary:
	return {
		"gate_flags": _gate_flags,
		"fire_fixture_flags": _fire_fixture_flags,
		"chest_materialized": chest_gold.visible,
		"enemy_visible": enemy.visible
	}
	

func _on_chest_interaction_triggered(_interactable: Interactable) -> void:
	chest_opened.emit()


func _on_player_exited(_body: Node3D) -> void:
	player_exited.emit(self)


func _on_player_entered(_body: Node3D) -> void:
	player_entered.emit(self)
