class_name MazeDepression
extends EnemyBehaviour


signal lethal_engulfment

enum State { INACTIVE, PURSUE, HIDDEN, WAITING }

@export_range(1.0, 5.0, 0.1) var speed_multiplier: float = 2.5
@export_range(0.1, 40.0, 0.1) var acceleration: float = 12.0
@export_range(0.0, 30.0, 0.5) var reappear_distance: float = 11.2

var state: State = State.INACTIVE
var _navigation_region: NavigationRegion3D
var _cell_size: float
var _path: PackedVector3Array = PackedVector3Array()
var _path_index: int = 0
var _last_target_cell: Vector2i = Vector2i(999999, 999999)
var _last_player_position: Vector3
var _waiting_distance: float = 0.0
var _player_passed_enemy: bool = false


func setup_maze(enemy: Enemy, player: Player, navigation_region: NavigationRegion3D, cell_size: float) -> void:
	super.setup(enemy, player)
	_navigation_region = navigation_region
	_cell_size = cell_size
	_last_player_position = player.global_position
	_enemy.disappear()


func start_pursuit() -> void:
	if state != State.INACTIVE:
		return
	state = State.PURSUE
	_last_target_cell = Vector2i(999999, 999999)
	_last_player_position = _player.global_position
	_enemy.appear()


func enter_memory_room() -> void:
	if state != State.PURSUE:
		return
	state = State.HIDDEN
	_enemy.stop_moving()
	_enemy.disappear()


func leave_memory_room() -> void:
	if state != State.HIDDEN:
		return
	state = State.WAITING
	_waiting_distance = 0.0
	_player_passed_enemy = false
	_last_player_position = _player.global_position


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var player_position: Vector3 = _player.global_position
	var displacement: Vector2 = Vector2(player_position.x - _last_player_position.x, player_position.z - _last_player_position.z)
	_last_player_position = player_position
	if state == State.WAITING and _player_passed_enemy:
		_waiting_distance += displacement.length()
		if _waiting_distance >= reappear_distance:
			state = State.PURSUE
			_last_target_cell = Vector2i(999999, 999999)
			_enemy.appear()
	if state != State.PURSUE:
		return
	if displacement.is_zero_approx():
		_enemy.stop_moving()
		return
	var player_speed: float = displacement.length() / delta
	_enemy.set_movement(player_speed * speed_multiplier, acceleration)
	_follow_path(delta)


func _follow_path(delta: float) -> void:
	var target_cell: Vector2i = Vector2i(roundi(_player.global_position.x / _cell_size), roundi(_player.global_position.z / _cell_size))
	if target_cell != _last_target_cell:
		var navigation_map: RID = _navigation_region.get_navigation_map()
		_path = NavigationServer3D.map_get_path(navigation_map, _enemy.global_position, _player.global_position, true)
		_path_index = 1
		_last_target_cell = target_cell
	if _path_index >= _path.size():
		return
	var waypoint: Vector3 = _path[_path_index]
	waypoint.y = _enemy.global_position.y
	_enemy.move_to(waypoint, delta)
	if _enemy.global_position.distance_squared_to(waypoint) < 0.25:
		_path_index += 1


func _on_player_entered(_player_body: Player) -> void:
	if state == State.PURSUE:
		lethal_engulfment.emit()


func _on_player_exited(_player_body: Player) -> void:
	if state == State.WAITING:
		_player_passed_enemy = true
