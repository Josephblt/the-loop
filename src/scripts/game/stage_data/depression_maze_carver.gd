class_name DepressionMazeCarver


const LANE_WIDTH: int = 7
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _cells: Dictionary = {}
var _lane_cells: Dictionary = {}
var _path_cells: Dictionary = {}
var _path_owners: Dictionary = {}
var _path_edges: Dictionary = {}
var _debug_cells: Dictionary = {}
var debug_cells: Dictionary:
	get:
		return _debug_cells
var _lane_carver: DenialMazeCarver
var _fill_carver: DenialMazeCarver
var _randomizer: RandomNumberGenerator = RandomNumberGenerator.new()
var _area_connections: Dictionary = {}
var _join_cells: Array[Vector2i] = []


func _init(floor_cells: Array[Vector2i], memory_centers: Array[Vector2i], memory_entrances: Array[Vector2i], maze_size: int, maze_seed: int) -> void:
	_randomizer.seed = maze_seed
	var center: int = int(maze_size / 2.0)
	var half_width: int = int(LANE_WIDTH / 2.0)
	var lane_floor_cells: Array[Vector2i] = []
	for cell: Vector2i in floor_cells:
		_cells[cell] = true
		if absi(cell.x - center) > half_width and absi(cell.y - center) > half_width:
			continue
		_lane_cells[cell] = true
		_debug_cells[cell] = Vector2i(1, 0)
		lane_floor_cells.append(cell)
	_lane_carver = DenialMazeCarver.new(lane_floor_cells, maze_seed)
	for index: int in memory_centers.size():
		_wind_path(memory_centers[index], memory_entrances[index], index, maze_size)
	if OS.is_debug_build():
		_print_memory_path_lengths(memory_centers.size())
	_fill_segregated_areas(maze_seed)


func has_passage(cell: Vector2i, neighbour: Vector2i) -> bool:
	if not _cells.has(cell) or not _cells.has(neighbour):
		return false
	if _path_edges.has(_edge(cell, neighbour)):
		return true
	var in_lane: bool = _lane_cells.has(cell)
	if in_lane != _lane_cells.has(neighbour):
		return false
	if in_lane:
		return _lane_carver.has_passage(cell, neighbour)
	if _path_cells.has(cell) or _path_cells.has(neighbour):
		return false
	return _fill_carver.has_passage(cell, neighbour)


func _print_memory_path_lengths(room_count: int) -> void:
	var lengths: Dictionary = {}
	for cell: Vector2i in _path_owners:
		var owner: int = int(_path_owners[cell])
		lengths[owner] = int(lengths.get(owner, 0)) + 1
	for index: int in room_count:
		print("Depression memory path ", index + 1, " length: ", int(lengths.get(index, 0)), " cells")


func _fill_segregated_areas(maze_seed: int) -> void:
	var remaining: Array[Vector2i] = []
	var remaining_cells: Dictionary = {}
	for cell: Vector2i in _cells:
		if _lane_cells.has(cell) or _path_cells.has(cell):
			continue
		remaining.append(cell)
		remaining_cells[cell] = true
	_fill_carver = DenialMazeCarver.new(remaining, maze_seed + 1)
	for cell: Vector2i in _debug_cells:
		var region: Vector2i = _debug_cells[cell]
		if region.x == 2:
			_join_cells.append(cell)
	var visited: Dictionary = {}
	var area_index: int = 0
	for start: Vector2i in remaining:
		if visited.has(start):
			continue
		var exits: Array[Vector4i] = _collect_area(start, area_index, remaining_cells, visited)
		if exits.is_empty():
			push_warning("Depression fill area has no connection to the main paths")
			continue
		_open_area_exit(exits)
		area_index += 1


func _collect_area(start: Vector2i, area_index: int, remaining: Dictionary, visited: Dictionary) -> Array[Vector4i]:
	var queue: Array[Vector2i] = [start]
	var exits: Array[Vector4i] = []
	visited[start] = true
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		_debug_cells[cell] = Vector2i(3, area_index)
		for direction: Vector2i in DIRECTIONS:
			var neighbour: Vector2i = cell + direction
			if remaining.has(neighbour) and not visited.has(neighbour):
				visited[neighbour] = true
				queue.append(neighbour)
			elif _lane_cells.has(neighbour) or _path_cells.has(neighbour):
				exits.append(Vector4i(cell.x, cell.y, neighbour.x, neighbour.y))
	return exits


func _open_area_exit(exits: Array[Vector4i]) -> void:
	var candidates: Array[Vector4i] = []
	var minimum_count: int = 1000000
	for exit: Vector4i in exits:
		var target: Vector2i = Vector2i(exit.z, exit.w)
		if not _path_owners.has(target):
			continue
		var count: int = int(_area_connections.get(_path_owners[target], 0))
		if count < minimum_count:
			candidates.clear()
			minimum_count = count
		if count == minimum_count:
			candidates.append(exit)
	if candidates.is_empty():
		candidates = exits
	var exit: Vector4i = _most_spaced_exit(candidates)
	var from: Vector2i = Vector2i(exit.x, exit.y)
	var to: Vector2i = Vector2i(exit.z, exit.w)
	_path_edges[_edge(from, to)] = true
	_debug_cells[from] = Vector2i(2, 0)
	_debug_cells[to] = Vector2i(2, 0)
	_join_cells.append(to)
	if _path_owners.has(to):
		var owner: int = int(_path_owners[to])
		_area_connections[owner] = int(_area_connections.get(owner, 0)) + 1


func _most_spaced_exit(exits: Array[Vector4i]) -> Vector4i:
	var best: Array[Vector4i] = []
	var best_distance: int = -1
	for exit: Vector4i in exits:
		var target: Vector2i = Vector2i(exit.z, exit.w)
		var nearest: int = 1000000
		for join: Vector2i in _join_cells:
			nearest = mini(nearest, target.distance_squared_to(join))
		if nearest > best_distance:
			best.clear()
			best_distance = nearest
		if nearest == best_distance:
			best.append(exit)
	return best[_randomizer.randi_range(0, best.size() - 1)]


func _wind_path(center: Vector2i, entrance: Vector2i, index: int, maze_size: int) -> void:
	if not _can_wind(entrance):
		return
	var previous: Vector2i = entrance
	_path_cells[entrance] = true
	_path_owners[entrance] = index
	_debug_cells[entrance] = Vector2i(0, index)
	var radius: int = maxi(absi(entrance.x - center.x), absi(entrance.y - center.y))
	while radius < maze_size:
		var ring: Array[Vector2i] = _ring(center, radius)
		var start: int = ring.find(previous)
		if start < 0:
			return
		for step: int in range(1, ring.size()):
			var cell: Vector2i = ring[(start + step) % ring.size()]
			if not _can_wind(cell):
				_connect_if_found(previous, cell, index)
				return
			_path_edges[_edge(previous, cell)] = true
			_path_cells[cell] = true
			_path_owners[cell] = index
			_debug_cells[cell] = Vector2i(0, index)
			previous = cell
		var next: Vector2i = _outward_cell(previous, center, radius)
		if not _can_wind(next):
			_connect_if_found(previous, next, index)
			return
		_path_edges[_edge(previous, next)] = true
		_path_cells[next] = true
		_path_owners[next] = index
		_debug_cells[next] = Vector2i(0, index)
		previous = next
		radius += 1


func _can_wind(cell: Vector2i) -> bool:
	return _cells.has(cell) and not _lane_cells.has(cell) and not _path_cells.has(cell)


func _connect_if_found(tip: Vector2i, neighbour: Vector2i, owner: int) -> void:
	if not _lane_cells.has(neighbour) and _path_owners.get(neighbour, owner) == owner:
		return
	_path_edges[_edge(tip, neighbour)] = true
	_debug_cells[tip] = Vector2i(2, 0)
	_debug_cells[neighbour] = Vector2i(2, 0)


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
