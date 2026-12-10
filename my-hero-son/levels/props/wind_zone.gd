class_name WindZone
extends Area2D

## Vento do lado de fora do prédio: em rajadas, empurra o herói na
## horizontal enquanto ele estiver dentro da área (no chão e no ar).
## O empurrão testa a colisão antes (`test_move`), então respeita paredes e não mexe no
## código do Player (a velocidade dele continua a mesma; o vento só soma
## um deslocamento). Riscos brancos (partículas) mostram a rajada.
##
## A origem é o canto de cima à esquerda da área (`size`).

## Folga (px) acima do chão ao testar o empurrão.
const FLOOR_LIFT: float = 1.0
## Tag das Formas pesadas (ex.: Rinoceronte), que o vento quase não mexe.
const HEAVY_ABILITY: StringName = &"heavy"

## Tamanho da área (px), a partir da origem (canto de cima à esquerda).
@export var size: Vector2 = Vector2(320, 240)
## Força da rajada em px/s (negativo = para a esquerda).
@export var force: float = -60.0
## Duração da rajada e da calmaria entre elas (s).
@export var gust_time: float = 1.6
@export var calm_time: float = 2.2
## Tempo (s) para a rajada chegar à força total e para parar.
@export var ramp_time: float = 0.35
## Quanto do empurrão vale numa Forma pesada (tag `heavy`): 0 = nada.
@export_range(0.0, 1.0) var heavy_push_scale: float = 0.0
## Em que ponto do ciclo começa (s), para salas com mais de uma área.
@export var start_offset: float = 0.0
## Desligado = sem vento nem riscos (os testes de rota desligam).
@export var active: bool = true:
	set(value):
		active = value
		if is_node_ready():
			_streaks.emitting = false

var _time: float = 0.0
var _player: Player

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _streaks: CPUParticles2D = $Streaks


func _ready() -> void:
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size / 2.0
	_streaks.position = Vector2(size.x if force < 0.0 else 0.0, size.y / 2.0)
	_streaks.emission_rect_extents = Vector2(4.0, size.y / 2.0)
	_streaks.direction = Vector2(signf(force), 0.0)
	_streaks.lifetime = size.x / maxf(_streaks.initial_velocity_min, 1.0)
	_time = start_offset
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, gust_time + calm_time)
	var strength: float = get_strength()
	_streaks.emitting = active and strength > 0.5
	if _player and strength > 0.0 and not _player.get_health().is_dead():
		if _player.has_ability(HEAVY_ABILITY):
			strength *= heavy_push_scale
		if strength > 0.0:
			_push(Vector2(force * strength * delta, 0.0))


## Quanto da força está valendo agora (0 = calmaria, 1 = rajada cheia).
func get_strength() -> float:
	if not active or _time >= gust_time:
		return 0.0
	var ramp: float = maxf(ramp_time, 0.001)
	return clampf(minf(_time, gust_time - _time) / ramp, 0.0, 1.0)


## Empurra o herói sem atravessar paredes. O teste é feito 1 px acima
## (`FLOOR_LIFT`), senão o chão em que ele pisa conta como colisão e
## o vento não empurra quem está parado no chão.
func _push(motion: Vector2) -> void:
	var lifted: Transform2D = _player.global_transform.translated(Vector2(0.0, -FLOOR_LIFT))
	if not _player.test_move(lifted, motion):
		_player.global_position += motion


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player = body as Player


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
