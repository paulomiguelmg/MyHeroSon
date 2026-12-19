class_name MineMiner
extends CharacterBody2D

## Mineiro robô da Mina: patrulha como o soldado andador (vira na parede e
## na borda). Quando vê o herói (perto e sem parede no meio), para, vira
## para ele, ergue o braço com o farol do capacete piscando (aviso) e
## arremessa uma pedra de minério em arco que cai perto dele (a mesma
## semente-granada da planta da Selva, `SpitterSeed`, com outra arte).
## Encostar não machuca (só a pedra); explode ao morrer. Origem nos pés.

enum Phase { WALK, WINDUP, THROW }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Distância (px) à frente dos pés onde procura chão.
const LEDGE_CHECK_AHEAD: float = 10.0
const LEDGE_CHECK_DEPTH: float = 12.0
## Altura (px) do peito do herói, usada para ver se ele está à vista.
const TARGET_CHEST_HEIGHT: float = 28.0
## Quadros da faixa mine_miner.png.
const FRAME_WALK_A: int = 0
const FRAME_WALK_B: int = 1
const FRAME_THROW: int = 2
## Brilho do aviso: pulsa entre estas escalas, nesta velocidade (rad/s).
const GLOW_SCALE_MIN: float = 0.7
const GLOW_SCALE_MAX: float = 1.3
const GLOW_PULSE_SPEED: float = 30.0

@export var walk_speed: float = 35.0
## Troca de quadro da caminhada a cada este tempo (s).
@export var walk_frame_time: float = 0.18
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 500.0
## 1 = começa indo para a direita, -1 = esquerda.
@export var start_direction: int = -1
@export var ore_scene: PackedScene
@export var explosion_scene: PackedScene
## Dano de encostar no corpo. 0 = encostar não machuca (decisão do dono):
## só os ataques machucam.
@export var contact_damage: int = 0
## Distância (px) em que o mineiro percebe o herói.
@export var sight_range: float = 220.0
## Tempo (s) entre um arremesso e o próximo (andando).
@export var throw_interval: float = 2.2
## Tempo (s) de braço erguido com o farol piscando antes de arremessar.
@export var warn_time: float = 0.45
## Tempo (s) parado depois de arremessar.
@export var throw_recover_time: float = 0.35
## Mão erguida (px, olhando para a direita, a partir dos pés): de onde sai a pedra.
@export var hand_offset: Vector2 = Vector2(10.0, -54.0)
@export_group("Arco da pedra")
## Gravidade (px/s²) da pedra; a mira usa o mesmo valor.
@export var ore_gravity: float = 700.0
## Velocidade horizontal (px/s) usada para escolher o tempo de voo.
@export var ore_flight_speed: float = 180.0
## Tempo de voo (s) mínimo e máximo: o mínimo garante um arco visível.
@export var ore_min_flight_time: float = 0.5
@export var ore_max_flight_time: float = 1.0
## Velocidade máxima (px/s) da pedra; longe demais, ela cai antes.
@export var ore_max_speed: float = 380.0

var direction: int = -1
## Empurrão recebido (ex.: investida da Forma Rinoceronte).
var _knockback: Knockback = Knockback.new()

var _phase: Phase = Phase.WALK
var _timer: float = 0.0
var _cooldown: float = 0.0
var _walk_time: float = 0.0
var _glow_time: float = 0.0
var _last_target: Vector2 = Vector2.ZERO

@onready var health: HealthComponent = $HealthComponent
@onready var _visual: Node2D = $Visual
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _glow: Sprite2D = $Visual/Glow
@onready var _ledge_ray: RayCast2D = $LedgeRay
@onready var _sight: RayCast2D = $Sight


func _ready() -> void:
	direction = start_direction
	_update_facing()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_contact.damage = contact_damage
	_glow.visible = false
	_cooldown = throw_interval * 0.5


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	var target: Player = _find_target()
	if target:
		_last_target = target.global_position
	match _phase:
		Phase.WALK:
			_cooldown -= delta
			if target and _cooldown <= 0.0 and is_on_floor():
				var side: int = signi(int(target.global_position.x - global_position.x))
				if side != 0:
					direction = side
					_update_facing()
				_start_windup()
			else:
				_walk(delta)
		Phase.WINDUP:
			velocity.x = 0.0
			_timer -= delta
			_glow_time += delta
			var pulse: float = (sin(_glow_time * GLOW_PULSE_SPEED) + 1.0) * 0.5
			_glow.scale = Vector2.ONE * lerpf(GLOW_SCALE_MIN, GLOW_SCALE_MAX, pulse)
			if _timer <= 0.0:
				_glow.visible = false
				_throw()
				_phase = Phase.THROW
				_timer = throw_recover_time
		Phase.THROW:
			velocity.x = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_cooldown = throw_interval
				_phase = Phase.WALK
				_sprite.frame = FRAME_WALK_A
	_knockback.apply(self, delta)
	move_and_slide()


## Empurra o inimigo (golpes corpo a corpo e investida da Forma Rinoceronte).
func apply_knockback(push_velocity: Vector2) -> void:
	_knockback.push(push_velocity, self)


## Mostrando o aviso (braço erguido e farol piscando, antes de arremessar).
func is_warning() -> bool:
	return _phase == Phase.WINDUP


## Ponto de onde sai a pedra, no mundo.
func get_hand_position() -> Vector2:
	return global_position + Vector2(hand_offset.x * direction, hand_offset.y)


## Velocidade inicial da pedra para sair de `from` e cair em `to`.
func solve_launch(from: Vector2, to: Vector2) -> Vector2:
	return SpitterSeed.solve_arc(from, to, ore_gravity, ore_flight_speed,
		ore_min_flight_time, ore_max_flight_time, ore_max_speed)


func _walk(delta: float) -> void:
	if is_on_floor() and _should_turn():
		direction = -direction
		_update_facing()
	velocity.x = direction * walk_speed
	_walk_time += delta
	if _walk_time >= walk_frame_time:
		_walk_time = 0.0
		_sprite.frame = FRAME_WALK_B if _sprite.frame == FRAME_WALK_A else FRAME_WALK_A


func _start_windup() -> void:
	_phase = Phase.WINDUP
	_timer = warn_time
	_glow_time = 0.0
	_glow.visible = true
	_sprite.frame = FRAME_THROW
	velocity.x = 0.0


func _should_turn() -> bool:
	if is_on_wall() and signf(get_wall_normal().x) == -direction:
		return true
	_ledge_ray.force_raycast_update()
	return not _ledge_ray.is_colliding()


func _update_facing() -> void:
	_visual.scale.x = direction
	_ledge_ray.position.x = LEDGE_CHECK_AHEAD * direction
	_ledge_ray.target_position = Vector2(0.0, LEDGE_CHECK_DEPTH)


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


func _throw() -> void:
	if ore_scene == null:
		return
	var ore: SpitterSeed = ore_scene.instantiate() as SpitterSeed
	var from: Vector2 = get_hand_position()
	ore.fall_gravity = ore_gravity
	ore.velocity = solve_launch(from, _last_target)
	ore.global_position = from
	get_parent().add_child(ore)


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, -24.0)
		get_parent().add_child(explosion)
	queue_free()
