class_name RhinoRock
extends Node2D

## Pedra do teto do Rinoceronte, com cristais do minério raro.
## A origem fica no chão, no lugar marcado:
## 1. Espera `warn_delay` (as pedras não avisam todas juntas).
## 2. Aviso (`warn_time`): sombra crescendo no chão e poeira caindo do teto.
## 3. Cai de `drop_height` px acima do chão; machuca quem estiver embaixo.
## 4. No chão vira obstáculo sólido (camada world) por `rest_time` s, racha
##    e se desfaz. Se o herói estiver embaixo quando ela cai, só fica sólida
##    depois que ele sair (para ninguém ficar preso dentro dela).
## A investida do Rinoceronte arrebenta as pedras (`shatter`).

signal landed

enum Phase { WAIT, WARN, FALL, REST }

const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.45)
## Anel de poeira em volta da sombra (aceso e apagado) e ritmo (s) do pisca.
const MARK_COLOR: Color = Color(0.95, 0.82, 0.6, 0.8)
const MARK_DIM_COLOR: Color = Color(0.95, 0.82, 0.6, 0.35)
const MARK_BLINK_TIME: float = 0.1
const ROCK_COLOR: Color = Color(0.48, 0.43, 0.42)
const CRYSTAL_COLOR: Color = Color(0.55, 0.9, 1.0)
## Camada world (o herói pisa e esbarra na pedra caída).
const WORLD_LAYER: int = 1

@export var drop_height: float = 300.0
@export var warn_delay: float = 0.0
@export var warn_time: float = 0.85
@export var fall_gravity: float = 1100.0
@export var max_fall_speed: float = 520.0
## Tempo (s) parada no chão como obstáculo e, no fim, rachada.
@export var rest_time: float = 3.0
@export var crack_time: float = 0.6
## Meia largura (px) da pedra e raio máximo da sombra.
@export var half_width: float = 10.0
@export var shadow_radius: float = 13.0
@export var land_shake_strength: float = 1.5

var _phase: Phase = Phase.WAIT
var _timer: float = 0.0
var _fall_speed: float = 0.0
var _solid: bool = false

@onready var _body: StaticBody2D = $Body
@onready var _sprite: Sprite2D = $Body/Sprite
@onready var _hitbox: HitboxComponent = $Body/Hitbox
@onready var _dust: CPUParticles2D = $Dust


func _ready() -> void:
	_timer = warn_delay
	_body.collision_layer = 0
	_body.position = Vector2(0.0, -drop_height)
	_body.visible = false
	_hitbox.active = false
	_dust.position = Vector2(0.0, -drop_height)
	_dust.emitting = false
	if warn_delay <= 0.0:
		_start_warn()


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.WAIT:
			_timer -= delta
			if _timer <= 0.0:
				_start_warn()
		Phase.WARN:
			_timer -= delta
			queue_redraw()
			if _timer <= 0.0:
				_phase = Phase.FALL
				_fall_speed = 0.0
				_body.visible = true
				_hitbox.active = true
				_hitbox.reset_hits()
				_dust.emitting = false
		Phase.FALL:
			_fall_speed = minf(_fall_speed + fall_gravity * delta, max_fall_speed)
			_body.position.y += _fall_speed * delta
			queue_redraw()
			if _body.position.y >= -half_width:
				_land()
		Phase.REST:
			_timer -= delta
			if not _solid and not _player_inside():
				_solid = true
				_body.collision_layer = WORLD_LAYER
			if _timer <= crack_time:
				_sprite.frame = 1
			if _timer <= 0.0:
				shatter()


func _draw() -> void:
	if _phase != Phase.WARN and _phase != Phase.FALL:
		return
	# A sombra cresce enquanto a pedra se aproxima.
	var progress: float
	if _phase == Phase.WARN:
		progress = 1.0 - _timer / maxf(warn_time, 0.01) * 0.5
	else:
		progress = 1.0
	var radius: float = shadow_radius * clampf(progress, 0.3, 1.0)
	# No chão escuro a sombra sozinha some: um anel de poeira clara pisca
	# em volta dela.
	var blink: bool = int(_timer / MARK_BLINK_TIME) % 2 == 0 or _phase == Phase.FALL
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, radius, SHADOW_COLOR)
	draw_arc(Vector2.ZERO, radius + 1.0, 0.0, TAU, 20, MARK_COLOR if blink else MARK_DIM_COLOR, 2.0)


func get_body() -> StaticBody2D:
	return $Body as StaticBody2D


func is_resting() -> bool:
	return _phase == Phase.REST


func is_falling() -> bool:
	return _phase == Phase.FALL


## Ponto do chão onde a pedra vai cair (o lugar marcado).
func get_mark() -> Vector2:
	return global_position


## Desfaz a pedra em pedrinhas (e cristais) e some.
func shatter() -> void:
	for color: Color in [ROCK_COLOR, CRYSTAL_COLOR]:
		var bits := CPUParticles2D.new()
		bits.one_shot = true
		bits.explosiveness = 1.0
		bits.amount = 10 if color == ROCK_COLOR else 4
		bits.lifetime = 0.45
		bits.direction = Vector2(0.0, -1.0)
		bits.spread = 70.0
		bits.initial_velocity_min = 60.0
		bits.initial_velocity_max = 150.0
		bits.gravity = Vector2(0.0, 500.0)
		bits.scale_amount_min = 1.0
		bits.scale_amount_max = 3.0
		bits.color = color
		bits.global_position = _body.global_position
		bits.finished.connect(bits.queue_free)
		get_parent().add_child(bits)
		bits.emitting = true
	queue_free()


func _start_warn() -> void:
	_phase = Phase.WARN
	_timer = warn_time
	_dust.emitting = true
	queue_redraw()


func _land() -> void:
	_phase = Phase.REST
	_timer = rest_time
	_body.position.y = -half_width
	_hitbox.active = false
	queue_redraw()
	landed.emit()
	if EventBus.has_signal(&"screen_shake_requested"):
		EventBus.emit_signal(&"screen_shake_requested", land_shake_strength, 0.12)


func _player_inside() -> bool:
	for area: Area2D in _hitbox.get_overlapping_areas():
		if area is HurtboxComponent:
			return true
	return false
