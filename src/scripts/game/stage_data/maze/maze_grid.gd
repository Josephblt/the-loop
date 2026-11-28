class_name MazeGrid
extends RefCounted


const DIRECTIONS: Array[Vector2i] = [
	Vector2i.UP,
	Vector2i.RIGHT,
	Vector2i.DOWN,
	Vector2i.LEFT,
]

var _size: int
var _cell_size: float
var _walkable_cells: Dictionary = {}
var _blocked_edges: Dictionary = {}
var _distance_values: Dictionary = {}
var _last_player_cell: Vector2i
var _has_distance_values: bool = false


func _init(layout: StageLayout) -> void:
	_size = layout.maze_size
	_cell_size = layout.cell_size

	for floor_transform: Transform3D in layout.maze_floor_transforms:
		_walkable_cells[world_to_cell(floor_transform.origin)] = true

	_add_gate_cells(layout)

	for wall: MazeWall in layout.maze_walls:
		if wall.wall_size != MazeWall.WallSize.SMALL:
			_blocked_edges[_edge_key(wall.cell, wall.neighbour)] = true


func update_distances(player_position: Vector3) -> void:
	var player_cell: Vector2i = world_to_cell(player_position)
	if _has_distance_values and player_cell == _last_player_cell:
		return

	_last_player_cell = player_cell
	_has_distance_values = true

	for cell: Vector2i in _walkable_cells.keys():
		_distance_values[cell] = distance_squared(cell, player_cell)


func get_distance_squared(cell: Vector2i) -> int:
	return int(_distance_values.get(cell, -1))


func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < _size and cell.y >= 0 and cell.y < _size


func is_walkable(cell: Vector2i) -> bool:
	return _walkable_cells.has(cell)


func get_walkable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in _walkable_cells.keys():
		cells.append(cell)
	return cells


func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	if not is_walkable(cell):
		return neighbors

	for direction: Vector2i in DIRECTIONS:
		var neighbor: Vector2i = cell + direction
		if is_walkable(neighbor) and not _blocked_edges.has(_edge_key(cell, neighbor)):
			neighbors.append(neighbor)

	return neighbors


func distance_squared(first: Vector2i, second: Vector2i) -> int:
	var offset: Vector2i = first - second
	return offset.x * offset.x + offset.y * offset.y


func world_to_cell(position: Vector3) -> Vector2i:
	var center: int = int(_size / 2.0)
	return Vector2i(
		roundi(position.x / _cell_size) + center,
		roundi(position.z / _cell_size) + center
	)


func cell_to_world(cell: Vector2i) -> Vector3:
	var center: int = int(_size / 2.0)
	return Vector3(
		float(cell.x - center) * _cell_size,
		0.0,
		float(cell.y - center) * _cell_size
	)


func _edge_key(first: Vector2i, second: Vector2i) -> Vector2i:
	var first_id: int = first.x * _size + first.y
	var second_id: int = second.x * _size + second.y
	return Vector2i(mini(first_id, second_id), maxi(first_id, second_id))


func _add_gate_cells(layout: StageLayout) -> void:
	var center: int = int(_size / 2.0)
	var last: int = _size - 1
	var inner: int = int(layout.acceptance_room_size / 2.0) + layout.spawn_room_entrance_offset + 1
	var gate_cells: Array[Vector2i] = [
		Vector2i(center, 0),
		Vector2i(center, last),
		Vector2i(0, center),
		Vector2i(last, center),
		Vector2i(center, center - inner),
		Vector2i(center, center + inner),
		Vector2i(center - inner, center),
		Vector2i(center + inner, center),
	]

	for cell: Vector2i in gate_cells:
		_walkable_cells[cell] = true
