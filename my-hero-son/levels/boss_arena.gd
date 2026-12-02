class_name BossArena
extends Node2D

## Sala de chefe: prende a câmera na arena, liga o chefe ao herói,
## recomeça a sala quando o herói morre e abre a saída na vitória.
## Se o chefe já foi derrotado (GameState), a sala começa aberta.

@export var player: Player
@export var boss: BossTiger
@export var exit_hint: CanvasItem
## Limites da câmera durante a luta e depois da vitória (x, y, largura, altura).
@export var fight_camera_limits: Rect2i = Rect2i(0, 0, 480, 270)
@export var open_camera_limits: Rect2i = Rect2i(0, 0, 776, 270)
## Espera (s) antes de recomeçar a sala quando o herói morre.
@export var restart_delay: float = 1.5

@onready var _camera: Camera2D = player.get_node("Camera2D") as Camera2D


func _ready() -> void:
	EventBus.player_died.connect(_on_player_died)
	exit_hint.visible = false
	if GameState.is_boss_defeated(boss.boss_id):
		boss.queue_free()
		_open_exit()
		return
	_set_camera_limits(fight_camera_limits)
	boss.target = player
	boss.defeated.connect(_open_exit)


func _open_exit() -> void:
	_set_camera_limits(open_camera_limits)
	exit_hint.visible = true


func _set_camera_limits(limits: Rect2i) -> void:
	_camera.limit_left = limits.position.x
	_camera.limit_top = limits.position.y
	_camera.limit_right = limits.end.x
	_camera.limit_bottom = limits.end.y


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()
