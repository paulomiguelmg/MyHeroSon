class_name Room
extends Node2D

## Sala comum: recomeça a sala quando o herói morre.
## (Checkpoint de verdade vem na tarefa 2.9.)

## Espera (s) antes de recomeçar a sala quando o herói morre.
@export var restart_delay: float = 1.5


func _ready() -> void:
	EventBus.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()
