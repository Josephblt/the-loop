class_name DepressionMazeCarver


var _cells: Dictionary = {}
var _maze_size: int
var _open_edges: Dictionary = {}
var _debug_cells: Dictionary = {}
var debug_cells: Dictionary:
	get:
		return _debug_cells
var _randomizer: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(floor_cells: Array[Vector2i], memory_centers: Array[Vector2i], memory_entrances: Array[Vector2i], maze_size: int, maze_seed: int) -> void:
	_maze_size = maze_size
	_randomizer.seed = maze_seed
	for cell: Vector2i in floor_cells:
		_cells[cell] = true
	_grow_memory_paths(memory_centers, memory_entrances)


func has_passage(cell: Vector2i, neighbour: Vector2i) -> bool:
	if _cells.has(cell) and _cells.has(neighbour) and not _debug_cells.has(cell) and not _debug_cells.has(neighbour):
		return true
	return _open_edges.has(_edge(cell, neighbour))


func _grow_memory_paths(memory_centers: Array[Vector2i], memory_entrances: Array[Vector2i]) -> void:
	var owners: Dictionary = {}
	var parents: Dictionary = {}
	var tried_edges: Dictionary = {}
	var tips: Array[Vector2i] = []
	var routes: Array[Array] = []
	var centers: Array[Vector2i] = []
	var cursors: Array[int] = []
	var fallback: Array[bool] = []
	var active: Array[bool] = []
	for room_index: int in memory_entrances.size():
		var entrance: Vector2i = memory_entrances[room_index]
		if not _cells.has(entrance) or owners.has(entrance):
			continue
		var route: Array[Vector2i] = _spiral_route(memory_centers[room_index], entrance)
		var path_index: int = routes.size()
		owners[entrance] = path_index
		_debug_cells[entrance] = Vector2i(0, path_index)
		tips.append(entrance)
		routes.append(route)
		centers.append(memory_centers[room_index])
		cursors.append(0)
		fallback.append(false)
		active.append(true)

	while active.has(true):
		for index: int in routes.size():
			if active[index]:
				_advance_path(index, routes[index], centers[index], tips, cursors, fallback, active, owners, parents, tried_edges)


func _advance_path(index: int, route: Array, center: Vector2i, tips: Array[Vector2i], cursors: Array[int], fallback: Array[bool], active: Array[bool], owners: Dictionary, parents: Dictionary, tried_edges: Dictionary) -> void:
	var next_cell: Vector2i = _next_cell(index, route, center, tips[index], cursors, fallback, owners, tried_edges)
	if next_cell == tips[index]:
		_backtrack_path(index, tips, active, owners, parents)
		return
	tried_edges[_edge(tips[index], next_cell)] = true
	if owners.has(next_cell):
		var other_index: int = int(owners[next_cell])
		if other_index == index:
			active[index] = false
			return
		_open_edges[_edge(tips[index], next_cell)] = true
		if active[other_index]:
			_trim_path_to(other_index, next_cell, tips, owners, parents)
		active[index] = false
		active[other_index] = false
		return
	_open_edges[_edge(tips[index], next_cell)] = true
	owners[next_cell] = index
	parents[next_cell] = tips[index]
	_debug_cells[next_cell] = Vector2i(0, index)
	tips[index] = next_cell
	if not fallback[index]:
		cursors[index] += 1


func _next_cell(index: int, route: Array, center: Vector2i, tip: Vector2i, cursors: Array[int], fallback: Array[bool], owners: Dictionary, tried_edges: Dictionary) -> Vector2i:
	if not fallback[index] and cursors[index] + 1 < route.size():
		var next_cell: Vector2i = route[cursors[index] + 1]
		if not tried_edges.has(_edge(tip, next_cell)) and (not owners.has(next_cell) or int(owners[next_cell]) != index):
			return next_cell
	fallback[index] = true
	return _next_swirl_cell(tip, center, owners, tried_edges)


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
	if not parents.has(cell):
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
	for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var neighbour: Vector2i = cell + direction
		if _cells.has(neighbour) and not tried_edges.has(_edge(cell, neighbour)):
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
		var score: float = tangent.dot(Vector2(candidate - cell)) + _randomizer.randf() * 0.8
		if score > best_score:
			best = candidate
			best_score = score
	return best


func _spiral_route(center: Vector2i, entrance: Vector2i) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	var offset: Vector2i = entrance - center
	var radius: int = maxi(absi(offset.x), absi(offset.y))
	var entry: Vector2i = entrance
	var direction: int = 1 if _randomizer.randi_range(0, 1) == 0 else -1
	while radius < _maze_size and _cells.has(entry):
		var ring: Array[Vector2i] = _ring(center, radius)
		var start_index: int = ring.find(entry)
		if start_index < 0:
			break
		for step: int in ring.size():
			var cell: Vector2i = ring[posmod(start_index + step * direction, ring.size())]
			if not _cells.has(cell):
				return route
			route.append(cell)
		entry = _outward_cell(route.back(), center, radius)
		radius += 1
	return route


func _ring(center: Vector2i, radius: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(-radius, radius + 1):
		cells.append(center + Vector2i(x, -radius))
	for y: int in range(-radius + 1, radius + 1):
		cells.append(center + Vector2i(radius, y))
	for x: int in range(radius - 1, -radius - 1, -1):
		cells.append(center + Vector2i(x, radius))
	for y: int in range(radius - 1, -radius, -1):
		cells.append(center + Vector2i(-radius, y))
	return cells


func _outward_cell(cell: Vector2i, center: Vector2i, radius: int) -> Vector2i:
	var offset: Vector2i = cell - center
	if absi(offset.x) == radius:
		return cell + Vector2i(signi(offset.x), 0)
	return cell + Vector2i(0, signi(offset.y))


func _edge(cell: Vector2i, neighbour: Vector2i) -> Vector4i:
	if neighbour.x < cell.x or (neighbour.x == cell.x and neighbour.y < cell.y):
		return Vector4i(neighbour.x, neighbour.y, cell.x, cell.y)
	return Vector4i(cell.x, cell.y, neighbour.x, neighbour.y)
