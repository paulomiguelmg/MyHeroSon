class_name BossTiger
extends CharacterBody2D

## Chefe Tigre. Este script é o "corpo": física, visual e atalhos.
## As decisões ficam nos estados (pasta states/), como no Player.
##
## Ataques: investida (bate na parede e fica tonto), salto em cima do
## herói e garras de perto. Com metade da vida fica furioso: mais rápido,
## pausas menores e o salto solta ondas de choque no chão.

## Derrotado (depois da animação de morte).
signal defeated

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
const TELEGRAPH_COLOR: Color = Color(1.0, 0.35, 0.3)
## "Agachar" antes de atacar (escala vertical do visual).
const CROUCH_SCALE_Y: float = 0.85

@export var boss_id: StringName = &"tiger"
@export var display_name: String = "TIGRE"
## Forma que o herói ganha ao vencer.
@export var reward_form: FormData

@export_group("Física")
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 600.0

@export_group("Comportamento")
## Pausa (s) entre ataques.
@export var idle_time: float = 0.8
@export var enraged_idle_time: float = 0.45
## Abaixo desta fração da vida, fica furioso.
@export_range(0.0, 1.0) var enrage_health_ratio: float = 0.5
@export var enraged_speed_multiplier: float = 1.25
## Distância (px) em que prefere atacar com as garras.
@export var claw_range: float = 70.0
## Tempo (s) da apresentação antes da luta.
@export var intro_time: float = 1.2

@export_group("Investida")
@export var dash_telegraph_time: float = 0.5
@export var enraged_dash_telegraph_time: float = 0.35
@export var dash_speed: float = 330.0
@export var dash_damage: int = 3
## Segurança: tempo máximo (s) correndo.
@export var dash_max_time: float = 3.0
## Tempo (s) tonto depois de bater na parede.
@export var stun_time: float = 0.8
@export var stun_bounce_speed: float = 60.0

@export_group("Salto")
@export var pounce_telegraph_time: float = 0.35
@export var pounce_jump_velocity: float = 520.0
@export var pounce_max_horizontal_speed: float = 300.0
@export var shockwave_scene: PackedScene

@export_group("Garras")
@export var claw_telegraph_time: float = 0.25
@export var claw_active_time: float = 0.15
@export var claw_recover_time: float = 0.35
@export var claw_lunge_speed: float = 120.0

## 1 = direita, -1 = esquerda.
var facing: int = -1
## Quem o chefe persegue (a arena preenche).
var target: Player
## Último ataque e quantas vezes seguidas foi usado (evita repetir demais).
var last_attack: StringName = &""
var repeat_count: int = 0

var _base_contact_damage: int = 0

@onready var health: HealthComponent = $HealthComponent
@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var claw_hitbox: HitboxComponent = $ClawHitbox
@onready var _visual: Node2D = $Visual
@onready var _body_color: ColorRect = $Visual/Body
@onready var _claw_visual: ColorRect = $Visual/Claw
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	for child: Node in _state_machine.get_children():
		var state: BossTigerState = child as BossTigerState
		if state:
			state.boss = self
	_base_contact_damage = contact_hitbox.damage
	set_claw_active(false)
	set_facing(facing)
	health.damaged.connect(_on_damaged)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func is_enraged() -> bool:
	return health.current_health <= int(health.max_health * enrage_health_ratio)


func get_speed_multiplier() -> float:
	return enraged_speed_multiplier if is_enraged() else 1.0


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	facing = direction
	_visual.scale.x = direction
	claw_hitbox.position.x = absf(claw_hitbox.position.x) * direction


func face_target() -> void:
	if target:
		set_facing(int(signf(target.global_position.x - global_position.x)))


func distance_to_target() -> float:
	if target == null:
		return INF
	return absf(target.global_position.x - global_position.x)


## Aviso visual de ataque: fica avermelhado e agacha.
func set_telegraph(on: bool) -> void:
	_visual.modulate = TELEGRAPH_COLOR if on else Color.WHITE
	_visual.scale.y = CROUCH_SCALE_Y if on else 1.0


func set_claw_active(on: bool) -> void:
	claw_hitbox.active = on
	if on:
		claw_hitbox.reset_hits()
	_claw_visual.visible = on


## Durante a investida o contato machuca mais.
func set_dash_damage(on: bool) -> void:
	contact_hitbox.damage = dash_damage if on else _base_contact_damage


func set_visual_visible(on: bool) -> void:
	_visual.visible = on


func begin_fight() -> void:
	EventBus.boss_fight_started.emit(display_name, health.max_health)


func spawn_shockwaves() -> void:
	if shockwave_scene == null:
		return
	for direction: int in [-1, 1]:
		var wave: Projectile = shockwave_scene.instantiate() as Projectile
		wave.direction = direction
		wave.global_position = global_position
		get_parent().add_child(wave)


## Chamado pelo estado Dead ao fim da animação de morte.
func finish_defeat() -> void:
	GameState.mark_boss_defeated(boss_id)
	GameState.unlock_form(reward_form)
	EventBus.boss_defeated.emit(boss_id)
	defeated.emit()
	queue_free()


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_body_color.self_modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_body_color, "self_modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.boss_health_changed.emit(current, maximum)


func _on_died() -> void:
	_state_machine.transition_to(BossTigerState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
