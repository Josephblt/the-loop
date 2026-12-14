class_name Chest
extends Node3D


signal materializing(chest: Chest)
signal materialized(chest: Chest)
signal opening(chest: Chest)
signal opened(chest: Chest)


const OUTLINE_LAYER: int = 2
const HIGHLIGHT_MATERIAL: ShaderMaterial = preload("uid://dehlmi65vnf1q")

@export var interaction_distance: float = 5.0

@onready var chest_animation_player: AnimationPlayer = %ChestAnimationPlayer
@onready var base: GeometryInstance3D = %MeshInstance3DBase
@onready var cover: GeometryInstance3D = %MeshInstance3DCover


func _update_outline(enabled: bool) -> void:
	base.set_layer_mask_value(OUTLINE_LAYER, enabled)
	cover.set_layer_mask_value(OUTLINE_LAYER, enabled)


func _update_highlight(enabled: bool) -> void:
	if enabled:
		base.material_overlay = HIGHLIGHT_MATERIAL
		cover.material_overlay = HIGHLIGHT_MATERIAL
	else:
		base.material_overlay = null
		cover.material_overlay = null


func materialize(immediately: bool = false) -> void:
	if immediately:
		chest_animation_player.play("materialize_immediately")		
	else:
		materializing.emit(self)
		chest_animation_player.play("materialize")
		await chest_animation_player.animation_finished
		materialized.emit(self)


func open(immediately: bool = false) -> void:
	if immediately:
		chest_animation_player.play("open_immediately")		
	else:
		opening.emit(self)
		chest_animation_player.play("open")
		await chest_animation_player.animation_finished
		opened.emit(self)
	
	