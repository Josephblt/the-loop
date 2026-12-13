class_name GriefStagesStack


enum GriefStages {
	ACCEPTANCE,
	ANGER,
	BARGAINING,
	DENIAL,
	DEPRESSION
}

var _available_grief_stage_stack: Array[GriefStages]


func _init(session_seed: int) -> void:
	var stages: Array[GriefStages] = []
	stages.assign(GriefStages.values())
	stages.erase(GriefStages.ACCEPTANCE)
	
	var randomizer: RandomNumberGenerator = RandomNumberGenerator.new()
	randomizer.seed = session_seed
	ArrayRandomizer.shuffle(stages, randomizer)	

	stages.append(GriefStages.ACCEPTANCE)
	_available_grief_stage_stack = stages


func total_stages_count() -> int:
	return GriefStages.size()


func available_stages_count() -> int:
	return _available_grief_stage_stack.size()


func peek() -> GriefStages:
	return _available_grief_stage_stack.front()


func pop() -> GriefStages:
	return _available_grief_stage_stack.pop_front()
		

func serialize() -> Dictionary:
	return {
		"available_grief_stage_stack": _available_grief_stage_stack,
	}


func deserialize(data: Dictionary) -> void:
	_available_grief_stage_stack = data.get("available_grief_stage_stack", [])
