class_name MemoryRoomsLayout


const DEPRESSION_MIN_RADIUS_RATIO: float = 0.28
const DEPRESSION_MAX_RADIUS_RATIO: float = 0.38
const DEPRESSION_SECTOR_FRACTION: float = 0.3
const DEPRESSION_MIN_SPACING: int = 18
const DEPRESSION_CROSS_CLEARANCE: int = 4


var _randomizer: RandomNumberGenerator
var _stage_layout: StageLayout
var _grief_stage: GriefStagesStack.GriefStages


func _init(stage_layout: StageLayout, grief_stage: GriefStagesStack.GriefStages) -> void:
	_stage_layout = stage_layout
	_grief_stage = grief_stage
	_randomizer = RandomNumberGenerator.new()
	_randomizer.seed = stage_layout.session_seed


func calculate_transforms() -> Array[Transform3D]:
	var positions: Array[Vector2i] = _room_positions(_stage_layout.memory_room_count)
	var room_transforms: Array[Transform3D] = []
	var maze_center: int = int(_stage_layout.maze_size / 2.0)
	
	for position: Vector2i in positions:
		var rotation: float = float(_randomizer.randi_range(0, 3)) * (PI / 2.0)
		var offset: Vector2i = position - Vector2i(maze_center, maze_center)
		var world_position: Vector3 = Vector3(float(offset.x), 0.0, float(offset.y)) * _stage_layout.cell_size
		room_transforms.append(Transform3D(Basis(Vector3.UP, rotation), world_position))
		
	return room_transforms


func _room_positions(room_count: int) -> Array[Vector2i]:
	if _grief_stage == GriefStagesStack.GriefStages.DEPRESSION:
		return _depression_room_positions(room_count)
	var candidates: Array[Vector2i] = _room_candidates()
	ArrayRandomizer.shuffle(candidates, _randomizer)
	var selected: Array[Vector2i] = []
	for candidate: Vector2i in candidates:
		if _overlaps_room(candidate, selected):
			continue
		selected.append(candidate)
		if selected.size() == room_count:
			break
	return selected


func _depression_room_positions(room_count: int) -> Array[Vector2i]:
	if room_count <= 0:
		return []
	var available: Array[Vector2i] = _room_candidates()
	var center: Vector2 = Vector2.ONE * float(int(_stage_layout.maze_size / 2.0))
	var minimum_radius: float = float(_stage_layout.maze_size) * DEPRESSION_MIN_RADIUS_RATIO
	var maximum_radius: float = float(_stage_layout.maze_size) * DEPRESSION_MAX_RADIUS_RATIO
	var sector_step: float = TAU / float(room_count)
	for _attempt: int in 64:
		var phase: float = _randomizer.randf_range(0.0, sector_step)
		var selected: Array[Vector2i] = []
		for sector: int in room_count:
			var angle: float = phase + float(sector) * sector_step
			var candidates: Array[Vector2i] = _sector_candidates(available, center, minimum_radius, maximum_radius, angle, sector_step)
			ArrayRandomizer.shuffle(candidates, _randomizer)
			for candidate: Vector2i in candidates:
				if _has_room_spacing(candidate, selected):
					selected.append(candidate)
					break
		if selected.size() == room_count:
			return selected
	push_warning("Could not place all Depression memory rooms in radial sectors")
	return []


func _sector_candidates(available: Array[Vector2i], center: Vector2, minimum_radius: float, maximum_radius: float, angle: float, sector_step: float) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	for cell: Vector2i in available:
		var offset: Vector2 = Vector2(cell) - center
		var radius: float = offset.length()
		if radius < minimum_radius or radius > maximum_radius:
			continue
		if absf(wrapf(offset.angle() - angle, -PI, PI)) <= sector_step * DEPRESSION_SECTOR_FRACTION:
			candidates.append(cell)
	return candidates


func _has_room_spacing(candidate: Vector2i, selected: Array[Vector2i]) -> bool:
	for position: Vector2i in selected:
		if candidate.distance_squared_to(position) < DEPRESSION_MIN_SPACING * DEPRESSION_MIN_SPACING:
			return false
	return true


func _room_candidates() -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	var room_half_size: int = int(_stage_layout.memory_room_size / 2.0)
	var minimum_center: int = room_half_size + 1
	var maximum_center: int = _stage_layout.maze_size - room_half_size - 1
	for x: int in range(minimum_center, maximum_center):
		for y: int in range(minimum_center, maximum_center):
			var position: Vector2i = Vector2i(x, y)
			if _room_is_available(position):
				candidates.append(position)
	return candidates


func _room_is_available(position: Vector2i) -> bool:
	var bounds: Rect2i = _room_bounds(position)
	if bounds.intersects(_acceptance_room_border()):
		return false
	if _grief_stage == GriefStagesStack.GriefStages.DEPRESSION and _intersects_depression_cross(bounds):
		return false
	for approach: Rect2i in _gate_approaches():
		if bounds.intersects(approach):
			return false
	return true


func _intersects_depression_cross(bounds: Rect2i) -> bool:
	var center: int = int(_stage_layout.maze_size / 2.0)
	var half_width: int = int(DepressionMazeCarver.LANE_WIDTH / 2.0)
	var horizontal: Rect2i = Rect2i(0, center - half_width, _stage_layout.maze_size, DepressionMazeCarver.LANE_WIDTH)
	var vertical: Rect2i = Rect2i(center - half_width, 0, DepressionMazeCarver.LANE_WIDTH, _stage_layout.maze_size)
	return bounds.intersects(horizontal.grow(DEPRESSION_CROSS_CLEARANCE)) or bounds.intersects(vertical.grow(DEPRESSION_CROSS_CLEARANCE))


func _overlaps_room(candidate: Vector2i, selected: Array[Vector2i]) -> bool:
	var bounds: Rect2i = _room_bounds(candidate)
	for position: Vector2i in selected:
		if bounds.intersects(_room_bounds(position).grow(1)):
			return true
	return false


func _room_bounds(position: Vector2i) -> Rect2i:
	var room_half_size: int = int(_stage_layout.memory_room_size / 2.0)
	var offset: Vector2i = Vector2i(room_half_size, room_half_size)
	return Rect2i(position - offset, Vector2i(_stage_layout.memory_room_size, _stage_layout.memory_room_size))


func _acceptance_room_border() -> Rect2i:
	var maze_center: int = int(_stage_layout.maze_size / 2.0)
	var room_half_size: int = int(_stage_layout.acceptance_room_size / 2.0)
	var start: Vector2i = Vector2i(maze_center - room_half_size - 1, maze_center - room_half_size - 1)
	return Rect2i(start, Vector2i(_stage_layout.acceptance_room_size + 2, _stage_layout.acceptance_room_size + 2))


func _gate_approaches() -> Array[Rect2i]:
	var maze_center: int = int(_stage_layout.maze_size / 2.0)
	var memory_room_half_size: int = int(_stage_layout.memory_room_size / 2.0)
	var acceptance_room_half_size: int = int(_stage_layout.acceptance_room_size / 2.0)
	var approach_offset: int = maze_center - memory_room_half_size
	var approach_length: int = maze_center - acceptance_room_half_size
	var far_approach_start: int = maze_center + acceptance_room_half_size + 1
	return [
		Rect2i(approach_offset, 0, _stage_layout.memory_room_size, approach_length),
		Rect2i(approach_offset, far_approach_start, _stage_layout.memory_room_size, approach_length),
		Rect2i(0, approach_offset, approach_length, _stage_layout.memory_room_size),
		Rect2i(far_approach_start, approach_offset, approach_length, _stage_layout.memory_room_size),
	]
