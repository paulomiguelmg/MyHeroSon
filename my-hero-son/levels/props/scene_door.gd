class_name SceneDoor
extends Area2D

## Porta simples para outra sala: quando o herói encosta, troca de cena.
## (Provisório até as transições de sala de verdade, com mapa.)

@export_file("*.tscn") var target_scene: String = ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not target_scene.is_empty():
		get_tree().change_scene_to_file.call_deferred(target_scene)
