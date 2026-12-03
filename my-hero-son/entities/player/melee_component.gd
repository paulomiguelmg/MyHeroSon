class_name MeleeComponent
extends Node2D

## Golpe corpo a corpo com a lâmina de energia do antebraço: liga um
## HitboxComponent à frente do herói por poucos instantes e mostra o arco
## vermelho do corte. Pode ser usado parado, correndo ou no ar.
## Avisa o Player com `swung` para ele mostrar a pose do golpe.

## Começou um golpe.
signal swung

@export var player: Player
@export var hitbox: HitboxComponent
## Arco do corte (efeito que some sozinho).
@export var slash_effect_scene: PackedScene
## Centro do arco em relação aos pés (olhando para a direita).
@export var slash_effect_offset: Vector2 = Vector2(12.0, -28.0)
## Quanto tempo (s) o golpe fica ativo.
@export var active_time: float = 0.12
## Tempo (s) até poder golpear de novo (conta desde o início do golpe).
@export var cooldown_time: float = 0.3
## Distância do centro do golpe até os pés do herói (olhando para a direita).
@export var reach_offset: Vector2 = Vector2(18.0, -28.0)

var _active_timer: float = 0.0
var _cooldown_timer: float = 0.0


func _ready() -> void:
	hitbox.active = false


func _physics_process(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
	if _active_timer > 0.0:
		_active_timer -= delta
		_place_in_front()
		if _active_timer <= 0.0 or not player.can_attack():
			_end_swing()
		return
	if player.can_attack() and _cooldown_timer <= 0.0 and Input.is_action_just_pressed(&"melee"):
		_start_swing()


func is_swinging() -> bool:
	return _active_timer > 0.0


func _start_swing() -> void:
	_active_timer = active_time
	_cooldown_timer = cooldown_time
	hitbox.reset_hits()
	hitbox.active = true
	_place_in_front()
	_spawn_slash_effect()
	swung.emit()


func _end_swing() -> void:
	_active_timer = 0.0
	hitbox.active = false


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
