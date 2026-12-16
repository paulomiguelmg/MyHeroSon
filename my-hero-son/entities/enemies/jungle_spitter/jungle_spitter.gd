class_name JungleSpitter
extends StaticBody2D

## Planta-robô carnívora da Selva: presa no chão ou num galho, fica fechada
## até o herói chegar perto e estar à vista. Então abre a boca (aviso com
## brilho), cospe uma semente-granada em arco que cai perto dele, fica um
## pouco aberta, fecha e espera.
## Fechada ela é um escudo: os tiros batem, somem com uma faísca e não
## fazem dano (`HurtboxComponent.shielded`). Só apanha de boca aberta.
## Origem nos pés (raízes). A arte olha para a direita; vira para o herói.

enum Phase { CLOSED, OPENING, WARNING, OPEN, CLOSING }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Altura (px) do peito do herói, usada para ver se ele está à vista.
const TARGET_CHEST_HEIGHT: float = 28.0
## Quadros da faixa jungle_spitter.png.
const FRAME_CLOSED: int = 0
const FRAME_HALF: int = 1
const FRAME_OPEN: int = 2
const FRAME_SPIT: int = 3
## Brilho do aviso: pulsa entre estas escalas, nesta velocidade (rad/s).
const GLOW_SCALE_MIN: float = 0.8
const GLOW_SCALE_MAX: float = 1.25
const GLOW_PULSE_SPEED: float = 30.0
## Respiração, preparação e tranco somente no desenho (pivô nos pés).
const MOTION_RESPONSE: float = 24.0
const BREATH_SPEED: float = 5.0
const BREATH_AMOUNT: float = 0.025
const READY_SCALE: Vector2 = Vector2(1.04, 0.96)
const SPIT_SCALE: Vector2 = Vector2(0.93, 1.07)
const OPEN_SCALE: Vector2 = Vector2(1.015, 1.025)

@export var seed_scene: PackedScene
@export var explosion_scene: PackedScene
## Faísca quando um golpe bate na planta fechada.
@export var block_spark_scene: PackedScene
## Dano de encostar no corpo. 0 = encostar não machuca (decisão do dono):
## só os ataques machucam.
@export var contact_damage: int = 0
## Distância (px) em que a planta percebe o herói.
@export var sight_range: float = 240.0
## Tempo (s) fechada entre um cuspe e o próximo.
@export var fire_interval: float = 1.6
## Tempo (s) do quadro do meio ao abrir e ao fechar.
@export var open_anim_time: float = 0.08
## Tempo (s) de boca aberta com brilho antes de cuspir (o aviso).
@export var warn_time: float = 0.4
## Tempo (s) que ela fica aberta depois de cuspir (janela para acertar).
@export var open_time: float = 0.7
## Tempo (s) do quadro do tranco do cuspe.
@export var spit_pose_time: float = 0.12
## Boca (px, olhando para a direita, a partir dos pés): de onde sai a semente.
@export var mouth_offset: Vector2 = Vector2(12.0, -36.0)
@export_group("Arco da semente")
## Gravidade (px/s²) da semente; a mira usa o mesmo valor.
@export var seed_gravity: float = 640.0
## Velocidade horizontal (px/s) usada para escolher o tempo de voo.
@export var seed_flight_speed: float = 170.0
## Tempo de voo (s) mínimo e máximo: o mínimo garante um arco visível.
@export var seed_min_flight_time: float = 0.55
@export var seed_max_flight_time: float = 1.1
## Velocidade máxima (px/s) da semente; longe demais, ela cai antes.
@export var seed_max_speed: float = 360.0

## Grupo opcional das sementes de uma cuspidora invocada por chefe.
var seed_group: StringName = &""

var _phase: Phase = Phase.CLOSED
var _timer: float = 0.0
var _cooldown: float = 0.0
var _facing: int = 1
var _glow_time: float = 0.0
var _last_target: Vector2 = Vector2.ZERO
var _breath_phase: float = 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var _visual: Node2D = $Visual
@onready var _visual_base: Vector2 = _visual.position
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _glow: Sprite2D = $Visual/Glow
@onready var _glow_base: Vector2 = _glow.position
@onready var _sight: RayCast2D = $Sight


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hurtbox.hit_blocked.connect(_on_hit_blocked)
	_contact.damage = contact_damage
	_cooldown = fire_interval * 0.5
	_set_closed()


func _process(delta: float) -> void:
	_breath_phase = fposmod(_breath_phase + delta * BREATH_SPEED, TAU)
	var breath: float = sin(_breath_phase) * BREATH_AMOUNT
	var desired: Vector2 = Vector2.ONE
	match _phase:
		Phase.OPENING:
			desired = READY_SCALE
		Phase.WARNING:
			var charge: float = 1.0 - clampf(_timer / maxf(warn_time, 0.01), 0.0, 1.0)
			desired = OPEN_SCALE.lerp(READY_SCALE, charge)
		Phase.OPEN:
			var elapsed: float = open_time - _timer
			var recovery: float = clampf(elapsed / maxf(spit_pose_time, 0.01), 0.0, 1.0)
			desired = SPIT_SCALE.lerp(OPEN_SCALE, smoothstep(0.0, 1.0, recovery))
		Phase.CLOSING:
			desired = READY_SCALE
	desired += Vector2(-breath * 0.5, breath)
	_sprite.scale = _sprite.scale.lerp(desired, 1.0 - exp(-MOTION_RESPONSE * delta))
	_glow.position = _glow_base * _sprite.scale


func _physics_process(delta: float) -> void:
	var target: Player = _find_target()
	if target:
		_last_target = target.global_position
	match _phase:
		Phase.CLOSED:
			_cooldown -= delta
			if _cooldown <= 0.0 and target:
				_face(signi(int(target.global_position.x - global_position.x)))
				_enter(Phase.OPENING, open_anim_time, FRAME_HALF)
		Phase.OPENING:
			_timer -= delta
			if _timer <= 0.0:
				hurtbox.shielded = false
				_glow.visible = true
				_glow_time = 0.0
				_enter(Phase.WARNING, warn_time, FRAME_OPEN)
		Phase.WARNING:
			_timer -= delta
			_glow_time += delta
			var pulse: float = (sin(_glow_time * GLOW_PULSE_SPEED) + 1.0) * 0.5
			_glow.scale = Vector2.ONE * lerpf(GLOW_SCALE_MIN, GLOW_SCALE_MAX, pulse)
			if _timer <= 0.0:
				_glow.visible = false
				_spit()
				_enter(Phase.OPEN, open_time, FRAME_SPIT)
		Phase.OPEN:
			_timer -= delta
			if _sprite.frame == FRAME_SPIT and _timer <= open_time - spit_pose_time:
				_sprite.frame = FRAME_OPEN
			if _timer <= 0.0:
				hurtbox.shielded = true
				_enter(Phase.CLOSING, open_anim_time, FRAME_HALF)
		Phase.CLOSING:
			_timer -= delta
			if _timer <= 0.0:
				_cooldown = fire_interval
				_set_closed()


## Golpe corpo a corpo do herói: presa no chão, só dá um tranco no desenho
## (aberta ou fechada).
func apply_knockback(push_velocity: Vector2) -> void:
	Knockback.jolt(_visual, _visual_base, push_velocity)


## Boca aberta (aviso ou depois do cuspe): é quando ela leva dano.
func is_open() -> bool:
	return not hurtbox.shielded


## Mostrando o aviso (boca aberta com brilho, antes de cuspir).
func is_warning() -> bool:
	return _phase == Phase.WARNING


## Ponto de onde sai a semente, no mundo.
func get_mouth_position() -> Vector2:
	return global_position + Vector2(mouth_offset.x * _facing, mouth_offset.y)


## Velocidade inicial para a semente sair de `from` e cair em `to`: escolhe
## o tempo de voo pela distância (com um mínimo, para sempre haver arco) e
## limita a velocidade (alvo longe = cai antes).
func solve_launch(from: Vector2, to: Vector2) -> Vector2:
	var delta_pos: Vector2 = to - from
	var flight_time: float = clampf(absf(delta_pos.x) / seed_flight_speed,
		seed_min_flight_time, seed_max_flight_time)
	var velocity: Vector2 = Vector2(delta_pos.x / flight_time,
		delta_pos.y / flight_time - 0.5 * seed_gravity * flight_time)
	return velocity.limit_length(seed_max_speed)


func _enter(phase: Phase, time: float, frame: int) -> void:
	_phase = phase
	_timer = time
	_sprite.frame = frame


func _set_closed() -> void:
	hurtbox.shielded = true
	_glow.visible = false
	_enter(Phase.CLOSED, 0.0, FRAME_CLOSED)


func _face(direction: int) -> void:
	if direction != 0:
		_facing = direction
		_visual.scale.x = _facing


## Herói perto, vivo e sem parede no meio.
func _find_target() -> Player:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null or player.get_health().is_dead():
		return null
	var chest: Vector2 = player.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)
	if chest.distance_to(_sight.global_position) > sight_range:
		return null
	_sight.target_position = _sight.to_local(chest)
	_sight.force_raycast_update()
	return null if _sight.is_colliding() else player


func _spit() -> void:
	if seed_scene == null:
		return
	var shot: SpitterSeed = seed_scene.instantiate() as SpitterSeed
	var from: Vector2 = get_mouth_position()
	shot.fall_gravity = seed_gravity
	shot.velocity = solve_launch(from, _last_target)
	shot.global_position = from
	if seed_group != &"":
		shot.add_to_group(seed_group)
	get_parent().add_child(shot)


func _on_hit_blocked(hitbox: HitboxComponent) -> void:
	if block_spark_scene == null:
		return
	var spark: Node2D = block_spark_scene.instantiate() as Node2D
	spark.global_position = hitbox.global_position
	get_parent().add_child.call_deferred(spark)


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if is_queued_for_deletion():
		return
	set_physics_process(false)
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, mouth_offset.y)
		get_parent().add_child.call_deferred(explosion)
	queue_free()
