extends "res://levels/full_width_arena.gd"

## A prévia roda com progresso próprio, inclusive em uma nova tentativa.
func _enter_tree() -> void:
	GameState.save_path = "user://girafa_vertice_teste.json"
	GameState.reset()
