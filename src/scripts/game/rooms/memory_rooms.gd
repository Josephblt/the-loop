class_name MemoryRooms
extends Node3D


signal cinematics_started
signal cinematics_ended
signal chest_materialized(chest_index: int)
signal chest_opened(chest_index: int)
signal all_chests_opened()
signal player_entered
signal player_exited


const MEMORY_ROOM_VERTICAL_SCENE: PackedScene = preload("res://game/rooms/memory_rooms/memory_room_vertical.tscn")
const MEMORY_ROOM_HORIZONTAL_SCENE: PackedScene = preload("res://game/rooms/memory_rooms/memory_room_horizontal.tscn")

@export var ui_fade: Fade

var _rooms_count: int = 0


func setup_rooms(stage_layout: StageLayout) -> void:
	var room_transforms: Array[Transform3D] = stage_layout.memory_room_transforms
	
	for index: int in room_transforms.size():
		var angle = fposmod(room_transforms[index].basis.get_euler().y, TAU)
		var memory_room: MemoryRoom = null
		var inverted: bool = false
		
		if is_equal_approx(angle, fposmod(0, TAU)):
			memory_room = MEMORY_ROOM_VERTICAL_SCENE.instantiate() as MemoryRoom
		 
		if is_equal_approx(angle, fposmod(deg_to_rad(90), TAU)):
			memory_room = MEMORY_ROOM_HORIZONTAL_SCENE.instantiate() as MemoryRoom
		
		if is_equal_approx(angle, fposmod(deg_to_rad(180), TAU)):
			memory_room = MEMORY_ROOM_VERTICAL_SCENE.instantiate() as MemoryRoom
			inverted = true
		
		if is_equal_approx(angle, fposmod(deg_to_rad(270), TAU)):
			memory_room = MEMORY_ROOM_HORIZONTAL_SCENE.instantiate() as MemoryRoom
			inverted = true
		
		memory_room.name = "MemoryRoom%d" % (index + 1)
		memory_room.ui_fade = ui_fade
		memory_room.transform = room_transforms[index]
		memory_room.rotation.y = 0.0
		if inverted:
			memory_room.rotate_y(deg_to_rad(180))
		
		memory_room.setup_room(stage_layout.session_seed, index)
		memory_room.chest_opened.connect(_on_chest_opened)
		memory_room.player_entered.connect(_on_player_entered)
		memory_room.player_exited.connect(_on_player_exited)
		add_child(memory_room)


func start_cinematics() -> void:
	cinematics_started.emit()
	for memory_room in get_children():
		if memory_room is MemoryRoom:
			memory_room.start_cinematics()
			await memory_room.cinematics_ended
	
	print("Cinematics ended for all memory rooms")
	cinematics_ended.emit()


func _on_chest_opened(chest_index: int) -> void:
	chest_opened.emit(chest_index)
	_rooms_count -= 1
	if _rooms_count == 0:
		all_chests_opened.emit()


func _on_player_entered(_body: Node3D) -> void:
	player_entered.emit()


func _on_player_exited(_body: Node3D) -> void:
	player_exited.emit()
