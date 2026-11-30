class_name DepressionMazeCarver


const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _cells: Dictionary = {}
var _open_edges: Dictionary = {}
var _memory_entrances: Dictionary = {}
var _debug_cells: Dictionary = {}
var debug_cells: Dictionary:
	get:
		return _debug_cells
var _randomizer: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(floor_cells: Array[Vector2i], memory_entrances: Array[Vector2i], maze_seed: int) -> void:
	_randomizer.seed = maze_seed
	for cell: Vector2i in floor_cells:
		_cells[cell] = true
	_grow_memory_paths(memory_entrances)


func has_passage(cell: Vector2i, neighbour: Vector2i) -> bool:
	if _cells.has(cell) and _cells.has(neighbour) and not _debug_cells.has(cell) and not _debug_cells.has(neighbour):
		return true
	return _open_edges.has(_edge(cell, neighbour))


func _grow_memory_paths(memory_entrances: Array[Vector2i]) -> void:
	var owners: Dictionary = {}
	var parents: Dictionary = {}
	var tried_edges: Dictionary = {}
	var tips: Array[Vector2i] = []
	var origins: Array[Vector2i] = []
	for entrance: Vector2i in memory_entrances:
		if not _cells.has(entrance) or owners.has(entrance):
			continue
		owners[entrance] = tips.size()
		_memory_entrances[entrance] = true
		_debug_cells[entrance] = Vector2i(0, tips.size())
		tips.append(entrance)
		origins.append(entrance)

	var active: Array[bool] = []
	for index: int in tips.size():
		active.append(true)
	while active.has(true):
		for index: int in tips.size():
			if not active[index]:
				continue
			var next_cell: Vector2i = _next_swirl_cell(tips[index], origins[index], owners, tried_edges)
			if next_cell == tips[index]:
				_backtrack_path(index, tips, active, owners, parents)
				continue
			tried_edges[_edge(tips[index], next_cell)] = true
			_open_edges[_edge(tips[index], next_cell)] = true
			if owners.has(next_cell):
				var other_index: int = int(owners[next_cell])
				if active[other_index]:
					_trim_path_to(other_index, next_cell, tips, owners, parents)
				active[index] = false
				active[other_index] = false
				continue
			owners[next_cell] = index
			parents[next_cell] = tips[index]
			_debug_cells[next_cell] = Vector2i(0, index)
			tips[index] = next_cell


func _trim_path_to(index: int, target: Vector2i, tips: Array[Vector2i], owners: Dictionary, parents: Dictionary) -> void:
	while tips[index] != target:
		var cell: Vector2i = tips[index]
		var previous: Vector2i = parents[cell]
		_open_edges.erase(_edge(previous, cell))
		owners.erase(cell)
		parents.erase(cell)
		_debug_cells.erase(cell)
		tips[index] = previous


func _backtrack_path(index: int, tips: Array[Vector2i], active: Array[bool], owners: Dictionary, parents: Dictionary) -> void:
	var cell: Vector2i = tips[index]
	if _memory_entrances.has(cell):
		active[index] = false
		return
	var previous: Vector2i = parents[cell]
	_open_edges.erase(_edge(previous, cell))
	owners.erase(cell)
	parents.erase(cell)
	_debug_cells.erase(cell)
	tips[index] = previous


func _next_swirl_cell(cell: Vector2i, origin: Vector2i, owners: Dictionary, tried_edges: Dictionary) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for neighbour: Vector2i in _neighbours(cell):
		if tried_edges.has(_edge(cell, neighbour)):
			continue
		if not owners.has(neighbour) or int(owners[neighbour]) != int(owners[cell]):
			candidates.append(neighbour)
	if candidates.is_empty():
		return cell
	ArrayRandomizer.shuffle(candidates, _randomizer)
	var best: Vector2i = candidates[0]
	var best_score: float = -INF
	var radial: Vector2 = Vector2(cell - origin)
	var tangent: Vector2 = Vector2(-radial.y, radial.x).normalized()
	for candidate: Vector2i in candidates:
		var direction: Vector2 = Vector2(candidate - cell)
		var score: float = tangent.dot(direction) + _randomizer.randf() * 0.8
		if score > best_score:
			best = candidate
			best_score = score
	return best


func _neighbours(cell: Vector2i) -> Array[Vector2i]:
	var neighbours: Array[Vector2i] = []
	for direction: Vector2i in DIRECTIONS:
		var neighbour: Vector2i = cell + direction
		if _cells.has(neighbour):
			neighbours.append(neighbour)
	return neighbours


func _edge(cell: Vector2i, neighbour: Vector2i) -> Vector4i:
	if neighbour.x < cell.x or (neighbour.x == cell.x and neighbour.y < cell.y):
		return Vector4i(neighbour.x, neighbour.y, cell.x, cell.y)
	return Vector4i(cell.x, cell.y, neighbour.x, neighbour.y)
