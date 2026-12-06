class_name DebugOverlay
extends MarginContainer

const BUILD_METADATA_PATH: String = "res://data/build_metadata.json"
const LOCAL_BUILD_NUMBER: String = "Local"

@onready var _build_number_label: Label = %BuildNumber
@onready var _fps_label: Label = %FPS
@onready var _run_timer_label: Label = %RunTimer
@onready var _caught_label: Label = %Caught

var _elapsed_seconds: float = 0.0
var _caught: bool = false


func _ready() -> void:
	_build_number_label.text = "Build " + _get_build_number()
	_update_run_timer()


func _process(delta: float) -> void:
	_fps_label.text = str(Engine.get_frames_per_second()) + " FPS"
	if not get_tree().paused:
		_elapsed_seconds += delta
	_update_run_timer()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("Pause") or event.is_echo():
		return
	if _caught:
		get_viewport().set_input_as_handled()
		return
	get_tree().paused = not get_tree().paused
	_update_run_timer()
	get_viewport().set_input_as_handled()


func show_caught() -> void:
	if _caught:
		return
	_caught = true
	_caught_label.visible = true
	get_tree().paused = true
	_update_run_timer()


func _update_run_timer() -> void:
	var tenths: int = int(_elapsed_seconds * 10.0)
	var minutes: int = int(tenths / 600.0)
	var seconds: int = int(tenths / 10.0) % 60
	_run_timer_label.text = "Run %02d:%02d.%d" % [minutes, seconds, tenths % 10]
	if get_tree().paused:
		_run_timer_label.text += " PAUSED"


func _get_build_number() -> String:
	if not FileAccess.file_exists(BUILD_METADATA_PATH):
		return LOCAL_BUILD_NUMBER

	var metadata_value: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_METADATA_PATH))
	if not metadata_value is Dictionary:
		return LOCAL_BUILD_NUMBER

	var metadata: Dictionary = metadata_value as Dictionary
	var run_number: String = str(metadata.get("run_number", "")).strip_edges()
	if run_number.is_empty() or run_number == "Unavailable":
		return LOCAL_BUILD_NUMBER
	return "#" + run_number
