class_name FireFixture
extends StaticBody3D


@onready var fire: Fire = %Fire


func ignite() -> void:
	fire.ignite()


func extinguish() -> void:
	fire.extinguish()
