class_name MeleeComponent
extends Node2D

## Golpe corpo a corpo com a lâmina de energia do antebraço.
## Tempo do golpe:
##   1. preparação (`startup_time`): o braço sobe, ainda sem dano;
##   2. corte (`active_time`): o arco vermelho varre de cima para a frente e
##      o HitboxComponent fica ligado;
##   3. o resto da animação é só a volta à pose normal (o herói já pode agir).
## Pode ser usado parado, correndo ou no ar.
## Avisa o Player com `swung` para ele mostrar a pose do golpe.

## Começou um golpe (início da preparação).
signal swung

@export var player: Player
@export var hitbox: HitboxComponent
## Arco do corte (efeito que some sozinho).
@export var slash_effect_scene: PackedScene
## Centro do arco em relação aos pés (o ombro do herói, olhando para a direita).
@export var slash_effect_offset: Vector2 = Vector2(0.0, -32.0)
## Preparação (s) antes de o corte começar a causar dano.
@export var startup_time: float = 0.066
## Quanto tempo (s) o corte causa dano (o arco varrendo).
@export var active_time: float = 0.2
## Tempo (s) até poder golpear de novo (conta desde o início do golpe).
@export var cooldown_time: float = 0.4
## Distância do centro da área de dano até os pés (olhando para a direita).
@export var reach_offset: Vector2 = Vector2(30.0, -42.0)

var _startup_timer: float = 0.0
var _active_timer: float = 0.0
var _cooldown_timer: float = 0.0


func _ready() -> void:
	hitbox.active = false


func _physics_process(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
	if not player.can_attack():
		_cancel()
		return
	if _startup_timer > 0.0:
		_startup_timer -= delta
		if _startup_timer <= 0.0:
			_start_cut()
		return
	if _active_timer > 0.0:
		_active_timer -= delta
		_place_in_front()
		if _active_timer <= 0.0:
			_end_cut()
		return
	if _cooldown_timer <= 0.0 and Input.is_action_just_pressed(&"melee"):
		_start_swing()


## Está no meio do golpe (preparação ou corte)?
func is_swinging() -> bool:
	return _startup_timer > 0.0 or _active_timer > 0.0


func _start_swing() -> void:
	_cooldown_timer = cooldown_time
	swung.emit()
	if startup_time <= 0.0:
		_start_cut()
	else:
		_startup_timer = startup_time


func _start_cut() -> void:
	_startup_timer = 0.0
	_active_timer = active_time
	hitbox.reset_hits()
	hitbox.active = true
	_place_in_front()
	_spawn_slash_effect()


func _end_cut() -> void:
	_active_timer = 0.0
	hitbox.active = false


func _cancel() -> void:
	_startup_timer = 0.0
	_end_cut()


func _place_in_front() -> void:
	hitbox.position = Vector2(reach_offset.x * player.facing, reach_offset.y)


## O arco é filho deste nó, então acompanha o herói enquanto some.
func _spawn_slash_effect() -> void:
	if slash_effect_scene == null:
		return
	var effect: OneShotEffect = slash_effect_scene.instantiate() as OneShotEffect
	effect.position = Vector2(slash_effect_offset.x * player.facing, slash_effect_offset.y)
	effect.face(player.facing)
	add_child(effect)
