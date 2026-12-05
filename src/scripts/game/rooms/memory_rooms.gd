class_name MemoryRooms
extends Node3D


signal chest_opened(chest_index: int)
signal all_chests_opened()
signal player_entered
signal player_exited

const MEMORY_ROOM_HORIZONTAL_SCENE: PackedScene = preload("res://game/rooms/memory_rooms/memory_room_horizontal.tscn")
const MEMORY_ROOM_VERTICAL_SCENE: PackedScene = preload("res://game/rooms/memory_rooms/memory_room_vertical.tscn")

var _rooms_count: int = 0


func setup_rooms(stage_layout: StageLayout) -> void:
	var room_transforms: Array[Transform3D] = stage_layout.memory_room_transforms
	_rooms_count = room_transforms.size()
	for index: int in room_transforms.size():
		var angle = fposmod(room_transforms[index].basis.get_euler().y, TAU)
		var room: MemoryRoom = null
		var inverted: bool = false
		
		if is_equal_approx(angle, fposmod(0, TAU)):
			room = MEMORY_ROOM_VERTICAL_SCENE.instantiate() as MemoryRoom
		 
		if is_equal_approx(angle, fposmod(deg_to_rad(90), TAU)):
			room = MEMORY_ROOM_HORIZONTAL_SCENE.instantiate() as MemoryRoom
		
		if is_equal_approx(angle, fposmod(deg_to_rad(180), TAU)):
			room = MEMORY_ROOM_VERTICAL_SCENE.instantiate() as MemoryRoom
			inverted = true
		
		if is_equal_approx(angle, fposmod(deg_to_rad(270), TAU)):
			room = MEMORY_ROOM_HORIZONTAL_SCENE.instantiate() as MemoryRoom
			inverted = true
		
		room.name = "MemoryRoom%d" % (index + 1)
		room.transform = room_transforms[index]
		room.rotation.y = 0.0
		if inverted:
			room.rotate_y(deg_to_rad(180))
		room.setup_room(stage_layout.session_seed, index)
		room.chest_opened.connect(_on_chest_opened)
		add_child(room)
		var activator: Activator = room.get_node("Activator") as Activator
		activator.body_entered.connect(_on_room_body_entered)
		activator.body_exited.connect(_on_room_body_exited)


func _on_room_body_entered(body: Node3D) -> void:
	if body is Player:
		player_entered.emit()


func _on_room_body_exited(body: Node3D) -> void:
	if body is Player:
		player_exited.emit()


func _on_chest_opened(chest_index: int) -> void:
	chest_opened.emit(chest_index)
	_rooms_count -= 1
	if _rooms_count == 0:
		all_chests_opened.emit()
