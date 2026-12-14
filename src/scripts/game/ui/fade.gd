class_name Fade
extends ColorRect

signal fade_in_completed
signal fade_out_completed

@export var auto_start: bool = false
@export var interruptible: bool = false
@export var enable_timer: bool = false
@export var wait_time: float = 0.0
@export var fade_duration: float = 1.0

@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var timer: Timer = $Timer

var can_fade_out: bool = false


func _ready() -> void:
	if wait_time > 0.0:
		timer.wait_time = wait_time
	animation_player.speed_scale = 1.0 / fade_duration
	if auto_start:
		fade_in()


func _input(_event: InputEvent) -> void:
	if !interruptible:
		return

	if !can_fade_out:
		return

	if Input.is_action_just_pressed("Interact"):
		print("Interact pressed, attempting to fade out")
		fade_out()


func fade_in() -> void:
	can_fade_out = true
	animation_player.play("fade")
	await animation_player.animation_finished
	if enable_timer:
		timer.start()
	fade_in_completed.emit()
	

func fade_out() -> void:
	can_fade_out = false
	animation_player.play_backwards("fade")
	await animation_player.animation_finished
	fade_out_completed.emit()


func _on_timer_timeout() -> void:
	if can_fade_out:
		fade_out()
