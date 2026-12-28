extends Node

## Atalho F6 para jogar o Saguão na condição de quem acabou de vencer o Tigre.
## As portas, o dano e o elevador continuam sendo os da campanha.
func _ready() -> void:
	GameState.save_path = "user://piloto_vertice.json"
	GameState.reset()
	GameState.unlock_form(preload("res://data/forms/tiger_form.tres"))
	get_tree().change_scene_to_file.call_deferred("res://levels/rooms/room_tower_01.tscn")
