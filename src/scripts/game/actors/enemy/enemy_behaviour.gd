class_name EnemyBehaviour
extends Node


var _enemy: Enemy
var _player: Player


func setup(enemy: Enemy, player: Player) -> void:
	_enemy = enemy
	_player = player
	_enemy.player_entered.connect(_on_player_entered)
	_enemy.player_exited.connect(_on_player_exited)


func _on_player_entered(_player_body: Player) -> void:
	pass


func _on_player_exited(_player_body: Player) -> void:
	pass
