class_name DepressionMazeCarver


const LANE_WIDTH: int = 7

var _cells: Dictionary = {}
var _lane_cells: Dictionary = {}
var _debug_cells: Dictionary = {}
var debug_cells: Dictionary:
	get:
		return _debug_cells
var _lane_carver: DenialMazeCarver


func _init(floor_cells: Array[Vector2i], maze_size: int, maze_seed: int) -> void:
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


func has_passage(cell: Vector2i, neighbour: Vector2i) -> bool:
	if not _cells.has(cell) or not _cells.has(neighbour):
		return false
	var in_lane: bool = _lane_cells.has(cell)
	if in_lane != _lane_cells.has(neighbour):
		return false
	if in_lane:
		return _lane_carver.has_passage(cell, neighbour)
	return true
