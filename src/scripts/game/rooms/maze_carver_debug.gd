class_name MazeCarverDebug
extends MeshInstance3D


const MEMORY_COLORS: Array[Color] = [
	Color(0.1, 0.9, 1.0, 0.8),
	Color(1.0, 0.8, 0.1, 0.8),
	Color(0.8, 0.3, 1.0, 0.8),
	Color(0.2, 1.0, 0.4, 0.8),
	Color(0.2, 0.5, 1.0, 0.8),
]
const FILL_COLOR: Color = Color(0.55, 0.55, 0.55, 0.45)


func setup(debug_cells: Dictionary, maze_size: int, cell_size: float) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var debug_mesh: ImmediateMesh = ImmediateMesh.new()
	debug_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for cell: Vector2i in debug_cells:
		var region: Vector2i = debug_cells[cell]
		_add_cell(debug_mesh, cell, region, maze_size, cell_size)
	debug_mesh.surface_end()
	mesh = debug_mesh

	print("Depression maze colors: memory paths cyan/yellow/purple/green/blue; fill gray; isolated areas use darker distinct colors")


func _add_cell(debug_mesh: ImmediateMesh, cell: Vector2i, region: Vector2i, maze_size: int, cell_size: float) -> void:
	var center_cell: int = int(maze_size / 2.0)
	var center: Vector3 = Vector3(float(cell.x - center_cell) * cell_size, 0.6, float(cell.y - center_cell) * cell_size)
	var half_size: float = cell_size * 0.45
	var northwest: Vector3 = center + Vector3(-half_size, 0.0, -half_size)
	var northeast: Vector3 = center + Vector3(half_size, 0.0, -half_size)
	var southeast: Vector3 = center + Vector3(half_size, 0.0, half_size)
	var southwest: Vector3 = center + Vector3(-half_size, 0.0, half_size)
	var color: Color = _region_color(region)

	debug_mesh.surface_set_color(color)
	debug_mesh.surface_add_vertex(northwest)
	debug_mesh.surface_add_vertex(northeast)
	debug_mesh.surface_add_vertex(southeast)
	debug_mesh.surface_add_vertex(northwest)
	debug_mesh.surface_add_vertex(southeast)
	debug_mesh.surface_add_vertex(southwest)


func _region_color(region: Vector2i) -> Color:
	if region.x == 0:
		if region.y < MEMORY_COLORS.size():
			return MEMORY_COLORS[region.y]
		return Color.from_hsv(fposmod(float(region.y) * 0.618034, 1.0), 0.85, 1.0, 0.8)
	if region.x == 2:
		return Color.from_hsv(fposmod(float(region.y) * 0.618034, 1.0), 0.9, 0.65, 0.85)
	return FILL_COLOR
