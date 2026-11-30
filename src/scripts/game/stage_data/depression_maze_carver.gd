class_name DepressionMazeCarver


const LANE_WIDTH: int = 7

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


func _init(floor_cells: Array[Vector2i], memory_centers: Array[Vector2i], memory_entrances: Array[Vector2i], maze_size: int, maze_seed: int) -> void:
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
	return true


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
