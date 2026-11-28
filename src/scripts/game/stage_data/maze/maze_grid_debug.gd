class_name MazeGridDebug
extends Node3D


const LINE_HEIGHT: float = 0.8
const LABEL_HEIGHT: float = 1.4

var _grid: MazeGrid
var _player: Player
var _cell_size: float
var _cells: Array[Vector2i] = []
var _labels: Array[Label3D] = []
var _last_player_cell: Vector2i = Vector2i(-9999, -9999)
var _lines: ImmediateMesh = ImmediateMesh.new()
var _line_material: StandardMaterial3D = StandardMaterial3D.new()


func setup(grid: MazeGrid, player: Player, cell_size: float) -> void:
	_grid = grid
	_player = player
	_cell_size = cell_size
	_cells = grid.get_walkable_cells()

	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.vertex_color_use_as_albedo = true

	var lines: MeshInstance3D = MeshInstance3D.new()
	lines.name = "GridLines"
	lines.mesh = _lines
	add_child(lines)

	_create_labels()
	_update_debug()


func _process(_delta: float) -> void:
	if _grid == null or _player == null:
		return

	var player_cell: Vector2i = _grid.world_to_cell(_player.global_position)
	if player_cell != _last_player_cell:
		_update_debug()


func _create_labels() -> void:
	for index: int in _cells.size():
		var label: Label3D = Label3D.new()
		label.name = "Distance%d" % index
		label.font_size = 32
		label.pixel_size = 0.01
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = _grid.cell_to_world(_cells[index]) + Vector3.UP * LABEL_HEIGHT
		add_child(label)
		_labels.append(label)


func _update_debug() -> void:
	var player_cell: Vector2i = _grid.world_to_cell(_player.global_position)
	_last_player_cell = player_cell

	var maximum_distance: int = 1
	for cell: Vector2i in _cells:
		maximum_distance = maxi(maximum_distance, _grid.distance_squared(cell, player_cell))

	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES, _line_material)

	for index: int in _cells.size():
		var cell: Vector2i = _cells[index]
		var distance_squared: int = _grid.distance_squared(cell, player_cell)
		var intensity: float = float(distance_squared) / float(maximum_distance)
		var color: Color = Color(1.0, 0.35 * (1.0 - intensity), 0.35 * (1.0 - intensity))

		_labels[index].text = str(distance_squared)
		_labels[index].modulate = color
		_lines.surface_set_color(color)
		_add_cell_outline(cell)

	_lines.surface_end()


func _add_cell_outline(cell: Vector2i) -> void:
	var center: Vector3 = _grid.cell_to_world(cell) + Vector3.UP * LINE_HEIGHT
	var half_size: float = _cell_size * 0.5
	var north_west: Vector3 = center + Vector3(-half_size, 0.0, -half_size)
	var north_east: Vector3 = center + Vector3(half_size, 0.0, -half_size)
	var south_east: Vector3 = center + Vector3(half_size, 0.0, half_size)
	var south_west: Vector3 = center + Vector3(-half_size, 0.0, half_size)

	_add_line(north_west, north_east)
	_add_line(north_east, south_east)
	_add_line(south_east, south_west)
	_add_line(south_west, north_west)


func _add_line(start: Vector3, end: Vector3) -> void:
	_lines.surface_add_vertex(start)
	_lines.surface_add_vertex(end)