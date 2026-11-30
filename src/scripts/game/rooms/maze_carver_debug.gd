class_name MazeCarverDebug
extends MeshInstance3D


const LANE_COLOR: Color = Color(0.1, 0.9, 1.0, 0.65)
const CONNECTION_COLOR: Color = Color(1.0, 0.05, 0.05, 0.95)
const PATH_COLORS: Array[Color] = [
	Color(1.0, 0.75, 0.1, 0.8),
	Color(0.9, 0.25, 0.9, 0.8),
	Color(0.2, 1.0, 0.3, 0.8),
	Color(1.0, 0.3, 0.2, 0.8),
	Color(0.3, 0.5, 1.0, 0.8),
]


func setup(debug_cells: Dictionary, maze_size: int, cell_size: float) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var debug_mesh: ImmediateMesh = ImmediateMesh.new()
	debug_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for cell: Vector2i in debug_cells:
		_add_cell(debug_mesh, cell, debug_cells[cell], maze_size, cell_size)
	debug_mesh.surface_end()
	mesh = debug_mesh

	print("Depression gate cross: cyan; memory spirals: separate colors; fill areas: muted colors; joins: red")


func _add_cell(debug_mesh: ImmediateMesh, cell: Vector2i, region: Vector2i, maze_size: int, cell_size: float) -> void:
	var center_cell: int = int(maze_size / 2.0)
	var center: Vector3 = Vector3(float(cell.x - center_cell) * cell_size, 0.6, float(cell.y - center_cell) * cell_size)
	var half_size: float = cell_size * 0.45
	var northwest: Vector3 = center + Vector3(-half_size, 0.0, -half_size)
	var northeast: Vector3 = center + Vector3(half_size, 0.0, -half_size)
	var southeast: Vector3 = center + Vector3(half_size, 0.0, half_size)
	var southwest: Vector3 = center + Vector3(-half_size, 0.0, half_size)
	var color: Color = LANE_COLOR
	if region.x == 0:
		color = PATH_COLORS[region.y % PATH_COLORS.size()]
	elif region.x == 2:
		color = CONNECTION_COLOR
	elif region.x == 3:
		color = Color.from_hsv(fposmod(float(region.y) * 0.618034 + 0.12, 1.0), 0.4, 0.55, 0.75)
	debug_mesh.surface_set_color(color)
	debug_mesh.surface_add_vertex(northwest)
	debug_mesh.surface_add_vertex(northeast)
	debug_mesh.surface_add_vertex(southeast)
	debug_mesh.surface_add_vertex(northwest)
	debug_mesh.surface_add_vertex(southeast)
	debug_mesh.surface_add_vertex(southwest)
