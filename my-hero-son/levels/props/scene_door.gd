class_name SceneDoor
extends Area2D

## Porta simples para outra sala: quando o herói encosta, troca de cena.
## (Provisório até as transições de sala de verdade, com mapa.)
## Desligada (`active = false`), fica invisível e não leva a lugar nenhum;
## a BossArena liga a porta de saída quando o chefe é derrotado.

@export_file("*.tscn") var target_scene: String = ""
@export var active: bool = true:
	set(value):
		active = value
		visible = value


func _ready() -> void:
	visible = active
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if active and body is Player and not target_scene.is_empty():
		get_tree().change_scene_to_file.call_deferred(target_scene)
