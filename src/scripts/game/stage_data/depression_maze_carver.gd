class_name DepressionMazeCarver


const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _cells: Dictionary = {}
var _open_edges: Dictionary = {}
var _memory_path_cells: Dictionary = {}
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
	_finish_memory_paths(floor_cells)
	_fill_remaining_cells(floor_cells)
	_connect_isolated_areas(floor_cells)
	_remove_dead_ends(floor_cells)


func has_passage(cell: Vector2i, neighbour: Vector2i) -> bool:
	return _open_edges.has(_edge(cell, neighbour))


func _grow_memory_paths(memory_entrances: Array[Vector2i]) -> void:
	var owners: Dictionary = {}
	var tips: Array[Vector2i] = []
	var origins: Array[Vector2i] = []
	for entrance: Vector2i in memory_entrances:
		if not _cells.has(entrance) or owners.has(entrance):
			continue
		owners[entrance] = tips.size()
		_memory_path_cells[entrance] = true
		_memory_entrances[entrance] = true
		_debug_cells[entrance] = Vector2i(0, tips.size())
		tips.append(entrance)
		origins.append(entrance)

	var active: Array[bool] = []
	for index: int in tips.size():
		active.append(true)
	var growing: bool = true
	while growing:
		growing = false
		for index: int in tips.size():
			if not active[index]:
				continue
			var next_cell: Vector2i = _next_swirl_cell(tips[index], origins[index], owners)
			if next_cell == tips[index]:
				active[index] = false
				continue
			_open_edges[_edge(tips[index], next_cell)] = true
			if owners.has(next_cell):
				active[index] = false
				active[int(owners[next_cell])] = false
				continue
			owners[next_cell] = index
			_memory_path_cells[next_cell] = true
			_debug_cells[next_cell] = Vector2i(0, index)
			tips[index] = next_cell
			growing = true


func _next_swirl_cell(cell: Vector2i, origin: Vector2i, owners: Dictionary) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for neighbour: Vector2i in _neighbours(cell):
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
		if owners.has(candidate):
			score += 2.0
		if score > best_score:
			best = candidate
			best_score = score
	return best


func _finish_memory_paths(floor_cells: Array[Vector2i]) -> void:
	for cell: Vector2i in floor_cells:
		if not _memory_path_cells.has(cell) or _memory_entrances.has(cell):
			continue
		var open_count: int = 0
		var candidates: Array[Vector2i] = []
		for neighbour: Vector2i in _neighbours(cell):
			if has_passage(cell, neighbour):
				open_count += 1
			elif _memory_path_cells.has(neighbour):
				candidates.append(neighbour)
		if open_count >= 2 or candidates.is_empty():
			continue
		var next_cell: Vector2i = candidates[_randomizer.randi_range(0, candidates.size() - 1)]
		_open_edges[_edge(cell, next_cell)] = true


func _fill_remaining_cells(floor_cells: Array[Vector2i]) -> void:
	var assigned: Dictionary = _memory_path_cells.duplicate()
	for start: Vector2i in floor_cells:
		if assigned.has(start):
			continue
		var component: Array[Vector2i] = [start]
		var component_cells: Dictionary = {start: true}
		assigned[start] = true
		var head: int = 0
		while head < component.size():
			var cell: Vector2i = component[head]
			head += 1
			for neighbour: Vector2i in _neighbours(cell):
				if assigned.has(neighbour):
					continue
				assigned[neighbour] = true
				component_cells[neighbour] = true
				component.append(neighbour)
		for cell: Vector2i in component:
			_debug_cells[cell] = Vector2i(1, 0)
		_carve_filler_component(component, component_cells)


func _carve_filler_component(component: Array[Vector2i], component_cells: Dictionary) -> void:
	var visited: Dictionary = {component[0]: true}
	var stack: Array[Vector2i] = [component[0]]
	while not stack.is_empty():
		var cell: Vector2i = stack.back()
		var candidates: Array[Vector2i] = []
		for neighbour: Vector2i in _neighbours(cell):
			if component_cells.has(neighbour) and not visited.has(neighbour):
				candidates.append(neighbour)
		if candidates.is_empty():
			stack.pop_back()
			continue
		var next_cell: Vector2i = candidates[_randomizer.randi_range(0, candidates.size() - 1)]
		_open_edges[_edge(cell, next_cell)] = true
		visited[next_cell] = true
		stack.append(next_cell)

	var connections: Array[Vector4i] = []
	for cell: Vector2i in component:
		for neighbour: Vector2i in _neighbours(cell):
			if _memory_path_cells.has(neighbour):
				connections.append(_edge(cell, neighbour))
	if not connections.is_empty():
		var connection: Vector4i = connections[_randomizer.randi_range(0, connections.size() - 1)]
		_open_edges[connection] = true


func _connect_isolated_areas(floor_cells: Array[Vector2i]) -> void:
	var components: Dictionary = _components(floor_cells)
	_mark_isolated_areas(components, floor_cells)
	while not components.is_empty():
		var bridge: Vector4i = _find_bridge(floor_cells, components)
		if bridge.x < 0:
			return
		_open_edges[bridge] = true
		components = _components(floor_cells)


func _mark_isolated_areas(components: Dictionary, floor_cells: Array[Vector2i]) -> void:
	if components.is_empty():
		return
	var component_sizes: Dictionary = {}
	for component: int in components.values():
		component_sizes[component] = int(component_sizes.get(component, 0)) + 1
	var main_component: int = -1
	var main_size: int = 0
	for component: int in component_sizes:
		if int(component_sizes[component]) > main_size:
			main_component = component
			main_size = int(component_sizes[component])
	var isolated_ids: Dictionary = {}
	for cell: Vector2i in floor_cells:
		var component: int = int(components[cell])
		if component == main_component or _memory_path_cells.has(cell):
			continue
		if not isolated_ids.has(component):
			isolated_ids[component] = isolated_ids.size()
		_debug_cells[cell] = Vector2i(2, int(isolated_ids[component]))


func _components(floor_cells: Array[Vector2i]) -> Dictionary:
	var components: Dictionary = {}
	var component_count: int = 0
	for cell: Vector2i in floor_cells:
		if components.has(cell):
			continue
		_mark_component(cell, component_count, components)
		component_count += 1
	return components if component_count > 1 else {}


func _find_bridge(floor_cells: Array[Vector2i], components: Dictionary) -> Vector4i:
	for cell: Vector2i in floor_cells:
		for neighbour: Vector2i in _neighbours(cell):
			if components[cell] != components[neighbour]:
				return _edge(cell, neighbour)
	return Vector4i(-1, -1, -1, -1)


func _mark_component(start: Vector2i, component: int, components: Dictionary) -> void:
	var queue: Array[Vector2i] = [start]
	components[start] = component
	var index: int = 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for neighbour: Vector2i in _neighbours(cell):
			if components.has(neighbour) or not has_passage(cell, neighbour):
				continue
			components[neighbour] = component
			queue.append(neighbour)


func _remove_dead_ends(floor_cells: Array[Vector2i]) -> void:
	for cell: Vector2i in floor_cells:
		var open_count: int = 0
		var closed: Array[Vector2i] = []
		for neighbour: Vector2i in _neighbours(cell):
			if has_passage(cell, neighbour):
				open_count += 1
			elif not (_memory_path_cells.has(cell) and _memory_path_cells.has(neighbour)):
				closed.append(neighbour)
		if open_count >= 2 or closed.is_empty():
			continue
		var next_cell: Vector2i = closed[_randomizer.randi_range(0, closed.size() - 1)]
		_open_edges[_edge(cell, next_cell)] = true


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
