class_name MazePathGraph
extends RefCounted


var _astar: AStar2D = AStar2D.new()
var _cell_ids: Dictionary = {}


func _init(grid: MazeGrid) -> void:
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