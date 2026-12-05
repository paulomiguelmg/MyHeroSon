class_name BossTiger
extends Boss

## Chefe Tigre. Este script é o "corpo": física, visual e atalhos.
## As decisões ficam nos estados (pasta states/), como no Player.
##
## Robô-tigre bípede (ver reference/bosses/tiger/). Luta em pé:
## canhão do braço e salto de longe, garras de perto. De vez em quando
## cai sobre as 4 patas para a investida (bate na parede e fica tonto).
## Com metade da vida fica furioso: mais rápido, pausas menores, o canhão
## dá 2 tiros (baixo e alto) e o salto solta ondas de choque no chão.

const TELEGRAPH_COLOR: Color = Color(1.0, 0.35, 0.3)
## A área de dano por contato é um pouco menor que o corpo (mais justo).
const CONTACT_SHRINK: float = 4.0
const POSE_IDLE: StringName = &"idle"
const POSE_CROUCH: StringName = &"crouch"
const POSE_CHARGE: StringName = &"charge"

@export_group("Comportamento")
## Pausa (s) entre ataques.
@export var idle_time: float = 0.8
@export var enraged_idle_time: float = 0.45
## Distância (px) em que prefere atacar com as garras.
@export var claw_range: float = 80.0
## Tempo (s) da apresentação antes da luta.
@export var intro_time: float = 1.2

@export_group("Postura")
## Colisão em pé e sobre 4 patas (origem nos pés).
@export var standing_body_size: Vector2 = Vector2(40, 100)
@export var all_fours_body_size: Vector2 = Vector2(56, 72)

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

@export_group("Canhão")
@export var cannon_shot_scene: PackedScene
@export var cannon_telegraph_time: float = 0.55
@export var enraged_cannon_telegraph_time: float = 0.4
@export var cannon_shot_interval: float = 0.5
@export var cannon_recover_time: float = 0.4
## Distância (px) do centro do chefe até a boca do canhão.
@export var cannon_muzzle_x: float = 54.0
## Altura (px acima do chão) do tiro baixo (pular por cima)...
@export var cannon_low_height: float = 30.0
## ...e do tiro alto (passa por cima do herói em pé).
@export var cannon_high_height: float = 66.0

@export_group("Garras")
@export var claw_telegraph_time: float = 0.25
@export var claw_active_time: float = 0.15
@export var claw_recover_time: float = 0.35
@export var claw_lunge_speed: float = 120.0

var _base_contact_damage: int = 0
var _on_all_fours: bool = false

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var claw_hitbox: HitboxComponent = $ClawHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _cannon_glow: ColorRect = $Visual/CannonGlow
@onready var _claw_visual: ColorRect = $Visual/Claw
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _contact_shape: CollisionShape2D = $ContactHitbox/CollisionShape2D
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	flash_target = _sprite
	for child: Node in _state_machine.get_children():
		var state: BossTigerState = child as BossTigerState
		if state:
			state.boss = self
	_base_contact_damage = contact_hitbox.damage
	set_claw_active(false)
	set_cannon_glow(false)
	_apply_posture()
	set_facing(facing)
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction
	claw_hitbox.position.x = absf(claw_hitbox.position.x) * direction


## Aviso visual de ataque: fica avermelhado.
func set_telegraph(on: bool) -> void:
	_visual.modulate = TELEGRAPH_COLOR if on else Color.WHITE


func set_claw_active(on: bool) -> void:
	claw_hitbox.active = on
	if on:
		claw_hitbox.reset_hits()
	_claw_visual.visible = on


## Em pé (padrão) ou sobre as 4 patas (investida). Troca visual e colisão.
func set_on_all_fours(on: bool) -> void:
	if on == _on_all_fours:
		return
	_on_all_fours = on
	_apply_posture()


func is_on_all_fours() -> bool:
	return _on_all_fours


## Pose do sprite: &"idle" (em pé), &"crouch" (inclinado, aviso da investida)
## ou &"charge" (abaixado, correndo).
func set_pose(pose: StringName) -> void:
	if _sprite.animation != pose:
		_sprite.play(pose)


func set_cannon_glow(on: bool) -> void:
	_cannon_glow.visible = on


## Dispara um tiro reto na altura pedida (px acima do chão).
func fire_cannon_shot(height: float) -> void:
	if cannon_shot_scene == null:
		return
	var shot: Projectile = cannon_shot_scene.instantiate() as Projectile
	shot.direction = facing
	shot.global_position = global_position + Vector2(facing * cannon_muzzle_x, -height)
	get_parent().add_child(shot)


## Durante a investida o contato machuca mais.
func set_dash_damage(on: bool) -> void:
	contact_hitbox.damage = dash_damage if on else _base_contact_damage


func set_visual_visible(on: bool) -> void:
	_visual.visible = on


func spawn_shockwaves() -> void:
	if shockwave_scene == null:
		return
	for direction: int in [-1, 1]:
		var wave: Projectile = shockwave_scene.instantiate() as Projectile
		wave.direction = direction
		wave.global_position = global_position
		get_parent().add_child(wave)


func _apply_posture() -> void:
	var size: Vector2 = all_fours_body_size if _on_all_fours else standing_body_size
	set_pose(POSE_CHARGE if _on_all_fours else POSE_IDLE)
	# As formas ficam com a base nos pés (origem do chefe).
	for shape_node: CollisionShape2D in [_body_shape, _hurtbox_shape, _contact_shape]:
		var rect: RectangleShape2D = shape_node.shape as RectangleShape2D
		var shrink: float = CONTACT_SHRINK if shape_node == _contact_shape else 0.0
		rect.size = size - Vector2(shrink, shrink)
		shape_node.position = Vector2(0.0, -size.y / 2.0)


func _on_died() -> void:
	_state_machine.transition_to(BossTigerState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
