class_name MazePathGraph
extends RefCounted


var _astar: AStar2D = AStar2D.new()
var _cell_ids: Dictionary = {}
var _grid: MazeGrid


func _init(grid: MazeGrid) -> void:
	_grid = grid
	var cells: Array[Vector2i] = grid.get_walkable_cells()

	for cell: Vector2i in cells:
		var id: int = _astar.get_available_point_id()
		var world_position: Vector3 = grid.cell_to_world(cell)
		_cell_ids[cell] = id
		_astar.add_point(id, Vector2(world_position.x, world_position.z))

	for cell: Vector2i in cells:
		var id: int = int(_cell_ids[cell])
		for neighbor: Vector2i in grid.get_neighbors(cell):
			var neighbor_id: int = int(_cell_ids[neighbor])
			if id < neighbor_id:
				_astar.connect_points(id, neighbor_id)


func get_point_count() -> int:
	return _astar.get_point_count()


func get_path(start: Vector2i, target: Vector2i) -> PackedVector2Array:
	if not _cell_ids.has(start) or not _cell_ids.has(target):
		return PackedVector2Array()

	return _astar.get_point_path(int(_cell_ids[start]), int(_cell_ids[target]))


func get_path_to_view(start: Vector2i, player_position: Vector2, forward: Vector2, half_fov: float, radius_squared: int) -> PackedVector2Array:
	if not _cell_ids.has(start):
		return PackedVector2Array()

	var start_id: int = int(_cell_ids[start])
	var queue: Array[int] = [start_id]
	var previous: Dictionary = {start_id: -1}
	var head: int = 0
	while head < queue.size():
		var current_id: int = queue[head]
		head += 1
		var position: Vector2 = _astar.get_point_position(current_id)
		var cell: Vector2i = _grid.world_to_cell(Vector3(position.x, 0.0, position.y))
		var distance: int = _grid.get_distance_squared(cell)
		var direction: Vector2 = position - player_position
		if distance >= radius_squared and not direction.is_zero_approx() and absf(forward.angle_to(direction)) <= half_fov:
			return _reconstruct_path(current_id, previous)

		for neighbor_id: int in _astar.get_point_connections(current_id):
			if previous.has(neighbor_id):
				continue
			var neighbor_position: Vector2 = _astar.get_point_position(neighbor_id)
			var neighbor_cell: Vector2i = _grid.world_to_cell(Vector3(neighbor_position.x, 0.0, neighbor_position.y))
			var neighbor_distance: int = _grid.get_distance_squared(neighbor_cell)
			if neighbor_distance < radius_squared and neighbor_distance < distance:
				continue
			previous[neighbor_id] = current_id
			queue.append(neighbor_id)

	return PackedVector2Array()


func _reconstruct_path(goal_id: int, previous: Dictionary) -> PackedVector2Array:
	var reversed_path: PackedVector2Array = PackedVector2Array()
	var current_id: int = goal_id
	while current_id >= 0:
		reversed_path.append(_astar.get_point_position(current_id))
		current_id = int(previous[current_id])

	var path: PackedVector2Array = PackedVector2Array()
	for index: int in range(reversed_path.size() - 1, -1, -1):
		path.append(reversed_path[index])
	return path
