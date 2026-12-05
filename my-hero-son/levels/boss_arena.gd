class_name BossArena
extends Node2D

## Sala de chefe: prende a câmera na arena, liga o chefe ao herói,
## recomeça a sala quando o herói morre e abre a saída na vitória.
## Se o chefe já foi derrotado (GameState), a sala começa aberta.

@export var player: Player
@export var boss: Boss
@export var exit_hint: CanvasItem
## Porta para a próxima sala, ligada só depois da vitória (opcional).
@export var exit_door: SceneDoor
## Limites da câmera durante a luta e depois da vitória (x, y, largura, altura).
@export var fight_camera_limits: Rect2i = Rect2i(0, -90, 640, 360)
@export var open_camera_limits: Rect2i = Rect2i(0, -90, 936, 360)
## Espera (s) antes de recomeçar a sala quando o herói morre.
@export var restart_delay: float = 1.5
## Em arenas largas, a câmera puxa para o lado do chefe (0 = não puxa;
## 0.5 = metade do caminho) para os dois aparecerem na tela.
@export_range(0.0, 1.0) var camera_boss_pull: float = 0.0
## Quanto (px) a câmera pode se afastar do herói ao puxar.
@export var camera_boss_pull_max: float = 150.0
## Rapidez com que a câmera acompanha o puxão (maior = mais rápido).
@export var camera_pull_speed: float = 4.0

@onready var _camera: Camera2D = player.get_node("Camera2D") as Camera2D


func _ready() -> void:
	EventBus.player_died.connect(_on_player_died)
	exit_hint.visible = false
	if exit_door:
		exit_door.active = false
	if GameState.is_boss_defeated(boss.boss_id):
		boss.queue_free()
		_open_exit()
		return
	_set_camera_limits(fight_camera_limits)
	boss.target = player
	boss.defeated.connect(_open_exit)


func _process(delta: float) -> void:
	if camera_boss_pull <= 0.0:
		return
	var goal: float = 0.0
	if is_instance_valid(boss):
		var gap: float = (boss.global_position.x - player.global_position.x) * camera_boss_pull
		goal = clampf(gap, -camera_boss_pull_max, camera_boss_pull_max)
		# o deslocamento não respeita os limites da câmera: a tela não pode
		# passar das paredes da arena
		var half_width: float = get_viewport_rect().size.x / 2.0
		var left: float = _camera.limit_left + half_width
		var right: float = _camera.limit_right - half_width
		var base: float = clampf(_camera.global_position.x, left, right)
		goal = clampf(goal, left - base, right - base)
	_camera.offset.x = lerpf(_camera.offset.x, goal, minf(camera_pull_speed * delta, 1.0))


func _open_exit() -> void:
	_set_camera_limits(open_camera_limits)
	exit_hint.visible = true
	if exit_door:
		exit_door.active = true


func _set_camera_limits(limits: Rect2i) -> void:
	_camera.limit_left = limits.position.x
	_camera.limit_top = limits.position.y
	_camera.limit_right = limits.end.x
	_camera.limit_bottom = limits.end.y


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()
