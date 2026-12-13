class_name ChestUI
extends CanvasItem


@onready var _animation_player: AnimationPlayer = %AnimationPlayer


func _on_chest_detected(_chest: Chest) -> void:
	_animation_player.play("show")


func _on_chest_lost(_chest: Chest) -> void:
	_animation_player.play("hide")
