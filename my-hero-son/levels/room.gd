class_name Room
extends Node2D

## Sala comum: recomeça a sala quando o herói morre.
## (Checkpoint de verdade vem na tarefa 2.9.)

## Espera (s) antes de recomeçar a sala quando o herói morre.
@export var restart_delay: float = 1.5
## Limites da câmera do herói (a tela não mostra fora da sala).
## Tamanho zero = câmera livre.
@export var camera_limits: Rect2i = Rect2i()


func _ready() -> void:
	EventBus.player_died.connect(_on_player_died)
	if camera_limits.size != Vector2i.ZERO:
		_apply_camera_limits()


func _on_player_died() -> void:
	# timer pausável: com o menu de pausa aberto, a sala espera
	await get_tree().create_timer(restart_delay, false).timeout
	get_tree().reload_current_scene()


func _apply_camera_limits() -> void:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		return
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	camera.limit_left = camera_limits.position.x
	camera.limit_top = camera_limits.position.y
	camera.limit_right = camera_limits.end.x
	camera.limit_bottom = camera_limits.end.y
	camera.reset_smoothing()
