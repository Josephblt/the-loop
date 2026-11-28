class_name MazeDenial
extends EnemyBehaviour


const ORBIT_SPEED_MULTIPLIER: float = 3.0
const REPLAN_INTERVAL: float = 0.15

enum Mode { ATTACK, ORBIT, WANDER }

var _grid: MazeGrid
var _graph: MazePathGraph
var _layout: StageLayout
var _randomizer: RandomNumberGenerator = RandomNumberGenerator.new()
var _mode: Mode = Mode.WANDER
var _orbit_radius_squared: int = 0
var _orbit_goal: Vector2 = Vector2.ZERO
var _last_player_cell: Vector2i = Vector2i(-9999, -9999)
var _replan_time: float = 0.0


func setup_maze(enemy: Enemy, player: Player, grid: MazeGrid, graph: MazePathGraph, layout: StageLayout) -> void:
	super.setup(enemy, player)
	_grid = grid
	_graph = graph
	_layout = layout
	_randomizer.seed = layout.session_seed


func activate() -> void:
	_grid.update_distances(_player.global_position)
	_orbit_radius_squared = maxi(_grid.get_distance_squared(_grid.world_to_cell(_enemy.global_position)), 0)


func _physics_process(delta: float) -> void:
	_replan_time -= delta
	var player_cell: Vector2i = _grid.world_to_cell(_player.global_position)
	if _in_memory_room(player_cell):
		_wander(delta)
		return
	if _in_player_view():
		_attack(delta, player_cell)
		return
	_orbit(delta, player_cell)


func _attack(delta: float, player_cell: Vector2i) -> void:
	var enemy_cell: Vector2i = _grid.world_to_cell(_enemy.global_position)
	_orbit_radius_squared = mini(_orbit_radius_squared, maxi(_grid.get_distance_squared(enemy_cell), 0))
	if _mode != Mode.ATTACK or player_cell != _last_player_cell or not _enemy.has_path():
		_enemy.set_path(_graph.get_path(enemy_cell, player_cell), Color.RED)
		_last_player_cell = player_cell
	_mode = Mode.ATTACK
	_enemy.move_along_path(delta, _player.movement_speed)


func _orbit(delta: float, player_cell: Vector2i) -> void:
	var goal_visible: bool = _point_in_view(_orbit_goal)
	if _mode != Mode.ORBIT or player_cell != _last_player_cell or not goal_visible or not _enemy.has_path():
		if _replan_time > 0.0:
			return
		_plan_orbit(player_cell)
		_replan_time = REPLAN_INTERVAL
	if _mode == Mode.ORBIT:
		_enemy.move_along_path(delta, _player.movement_speed * ORBIT_SPEED_MULTIPLIER)
	else:
		_wander(delta)


func _plan_orbit(player_cell: Vector2i) -> void:
	var enemy_cell: Vector2i = _grid.world_to_cell(_enemy.global_position)
	var player_position: Vector2 = _flat(_player.global_position)
	var forward: Vector2 = _camera_forward()
	var half_fov: float = _half_horizontal_fov()
	var path: PackedVector2Array = _graph.get_path_to_view(enemy_cell, player_position, forward, half_fov, _orbit_radius_squared)
	if path.is_empty():
		var low: int = 0
		var high: int = ceili(sqrt(float(_orbit_radius_squared)))
		while low < high:
			var middle: int = int((low + high + 1) / 2.0)
			var candidate: PackedVector2Array = _graph.get_path_to_view(enemy_cell, player_position, forward, half_fov, middle * middle)
			if candidate.is_empty():
				high = middle - 1
			else:
				low = middle
		path = _graph.get_path_to_view(enemy_cell, player_position, forward, half_fov, low * low)
	if path.is_empty():
		_mode = Mode.WANDER
		_enemy.clear_path()
		return
	_enemy.set_path(path, Color.GREEN)
	_orbit_goal = path[path.size() - 1]
	_last_player_cell = player_cell
	_mode = Mode.ORBIT


func _wander(delta: float) -> void:
	if _mode != Mode.WANDER:
		_enemy.clear_path()
	_mode = Mode.WANDER
	if not _enemy.has_path() and _replan_time <= 0.0:
		var cells: Array[Vector2i] = _grid.get_walkable_cells()
		var target: Vector2i = cells[_randomizer.randi_range(0, cells.size() - 1)]
		_enemy.set_path(_graph.get_path(_grid.world_to_cell(_enemy.global_position), target))
		_replan_time = REPLAN_INTERVAL
	_enemy.move_along_path(delta, _player.movement_speed)


func _in_memory_room(player_cell: Vector2i) -> bool:
	var half_size: int = int(_layout.memory_room_size / 2.0)
	for room_transform: Transform3D in _layout.memory_room_transforms:
		var center: Vector2i = _grid.world_to_cell(room_transform.origin)
		if absi(player_cell.x - center.x) <= half_size and absi(player_cell.y - center.y) <= half_size:
			return true
	return false


func _in_player_view() -> bool:
	return _point_in_view(_flat(_enemy.global_position))


func _point_in_view(point: Vector2) -> bool:
	var direction: Vector2 = point - _flat(_player.global_position)
	if direction.is_zero_approx():
		return true
	return absf(_camera_forward().angle_to(direction)) <= _half_horizontal_fov()


func _camera_forward() -> Vector2:
	return _flat(-_player.camera.global_basis.z).normalized()


func _half_horizontal_fov() -> float:
	var camera: Camera3D = _player.camera
	var horizontal_fov: float = deg_to_rad(camera.fov)
	if camera.keep_aspect == Camera3D.KEEP_HEIGHT:
		var viewport_size: Vector2 = camera.get_viewport().get_visible_rect().size
		if viewport_size.y > 0.0:
			horizontal_fov = 2.0 * atan(tan(horizontal_fov * 0.5) * viewport_size.x / viewport_size.y)
	return horizontal_fov / 20.0


func _flat(position: Vector3) -> Vector2:
	return Vector2(position.x, position.z)
