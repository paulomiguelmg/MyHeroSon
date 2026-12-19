class_name MonkeyGrunt
extends CharacterBody2D

## Macaquinho robô: capanga da Central da Polícia. Fica pendurado num ponto
## alto (`hang_point`, onde o nó é posto), balançando de leve. Com o herói
## perto e à vista (sem parede no meio), acende a lente vermelha (aviso,
## `warn_time`) e joga uma porca de sucata em arco nos pés dele. Ao levar
## dano solta a mão e cai; no chão só foge, correndo até a parede (não
## ataca). Encostar não machuca: só a porca. Origem na mão (o corpo fica
## abaixo). Placeholder desenhado por código (`_draw`).

enum Phase { HANG, WINDUP, THROW, FALL, FLEE }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Altura (px) do peito do herói, usada para ver se ele está à vista.
## Distância (px) à frente dos pés onde a fuga procura chão, e a profundidade.
const LEDGE_CHECK_AHEAD: float = 10.0
const LEDGE_CHECK_DEPTH: float = 12.0
const TARGET_CHEST_HEIGHT: float = 28.0
## Cores do conceito: aço cinza e vermelho, uma lente vermelha.
const STEEL_COLOR: Color = Color(0.55, 0.58, 0.64)
const DARK_COLOR: Color = Color(0.25, 0.27, 0.32)
const RED_COLOR: Color = Color(0.75, 0.15, 0.17)
const LENS_ON_COLOR: Color = Color(1.0, 0.85, 0.7)
const GRIP_COLOR: Color = Color(0.3, 0.3, 0.34)

@export var gravity: float = 1350.0
@export var max_fall_speed: float = 500.0
@export var explosion_scene: PackedScene
@export var bolt_scene: PackedScene
## Dano de encostar no corpo. 0 = encostar não machuca: só a porca.
@export var contact_damage: int = 0
## Distância (px) em que o macaquinho percebe o herói.
@export var sight_range: float = 240.0
## Tempo (s) entre uma jogada e a próxima.
@export var throw_interval: float = 2.0
## Aviso (s): a lente acende antes de jogar.
@export var warn_time: float = 0.45
## Tempo (s) parado depois de jogar.
@export var throw_recover_time: float = 0.35
## Mão que joga (px, olhando para a direita, a partir do ponto de pendurar).
@export var hand_offset: Vector2 = Vector2(10.0, 14.0)
## Balanço leve: amplitude (graus) e velocidade (rad/s).
@export var sway_degrees: float = 4.0
@export var sway_speed: float = 2.2
@export_group("Fuga")
@export var flee_speed: float = 150.0
## Abaixo de hang_point.y + este valor (px) o macaquinho some (caiu do mundo).
@export var kill_depth: float = 900.0
@export_group("Arco da porca")
@export var bolt_gravity: float = 700.0
@export var bolt_flight_speed: float = 180.0
@export var bolt_min_flight_time: float = 0.5
@export var bolt_max_flight_time: float = 1.0
@export var bolt_max_speed: float = 380.0

var direction: int = -1
## Ponto onde está pendurado (mundo); fixado ao entrar na cena.
var hang_point: Vector2 = Vector2.ZERO
var _knockback: Knockback = Knockback.new()
var _phase: Phase = Phase.HANG
var _timer: float = 0.0
var _cooldown: float = 0.0
var _sway_time: float = 0.0
var _last_target: Vector2 = Vector2.ZERO
## Empurrão recebido enquanto pendurado: vale se ele cair no mesmo quadro.
var _pending_push: Vector2 = Vector2.ZERO

@onready var health: HealthComponent = $HealthComponent
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _sight: RayCast2D = $Sight
@onready var _ledge_ray: RayCast2D = $LedgeRay


func _ready() -> void:
	hang_point = global_position
	_contact.damage = contact_damage
	_cooldown = throw_interval * 0.5
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.HANG:
			_cooldown -= delta
			_sway_time += delta
			var target: Player = _find_target()
			if target:
				_last_target = target.global_position
				if _cooldown <= 0.0:
					direction = 1 if target.global_position.x >= global_position.x else -1
					_start_windup()
		Phase.WINDUP:
			_timer -= delta
			var target: Player = _find_target()
			if target:
				_last_target = target.global_position
			if _timer <= 0.0:
				_throw()
				_phase = Phase.THROW
				_timer = throw_recover_time
		Phase.THROW:
			_timer -= delta
			if _timer <= 0.0:
				_cooldown = throw_interval
				_phase = Phase.HANG
		Phase.FALL:
			velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
			velocity.x = 0.0
			_knockback.apply(self, delta)
			move_and_slide()
			if is_on_floor():
				_phase = Phase.FLEE
				_pick_flee_direction()
		Phase.FLEE:
			velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
			velocity.x = direction * flee_speed
			if is_on_wall() or (is_on_floor() and _no_floor_ahead()):
				velocity.x = 0.0
			_knockback.apply(self, delta)
			move_and_slide()
	_pending_push = Vector2.ZERO
	if global_position.y > hang_point.y + kill_depth:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var d: float = float(direction)
	var hanging: bool = _phase == Phase.HANG or _phase == Phase.WINDUP or _phase == Phase.THROW
	var lens_color: Color = LENS_ON_COLOR if _phase == Phase.WINDUP else RED_COLOR
	if hanging:
		# Balança de leve em volta da mão.
		var angle: float = deg_to_rad(sway_degrees) * sin(_sway_time * sway_speed)
		draw_set_transform(Vector2.ZERO, angle, Vector2.ONE)
		_rect(-1.0, -8.0, 2.0, 8.0, GRIP_COLOR, d)
		_rect(-3.0, -2.0, 6.0, 3.0, GRIP_COLOR, d)
		# Corpo comprido pendurado, braços para cima.
		_rect(-5.0, 2.0, 10.0, 16.0, STEEL_COLOR, d)
		_rect(-5.0, 10.0, 10.0, 3.0, RED_COLOR, d)
		_rect(-4.0, 18.0, 3.0, 12.0, DARK_COLOR, d)
		_rect(1.0, 18.0, 3.0, 12.0, DARK_COLOR, d)
		_rect(-1.0, 0.0, 3.0, 10.0, DARK_COLOR, d)
		_rect(-5.0, -2.0, 11.0, 9.0, STEEL_COLOR, d)
		_rect(1.0, 1.0, 4.0, 4.0, lens_color, d)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# Encolhido no chão (pés em y = 34).
		_rect(-6.0, 14.0, 12.0, 14.0, STEEL_COLOR, d)
		_rect(-6.0, 20.0, 12.0, 3.0, RED_COLOR, d)
		_rect(-4.0, 28.0, 3.0, 6.0, DARK_COLOR, d)
		_rect(1.0, 28.0, 3.0, 6.0, DARK_COLOR, d)
		_rect(-5.0, 6.0, 11.0, 9.0, STEEL_COLOR, d)
		_rect(1.0, 9.0, 4.0, 4.0, RED_COLOR, d)


## Em que parte do ataque está (os testes usam).
func get_phase() -> Phase:
	return _phase


## Mostrando o aviso (lente acesa, antes de jogar).
func is_warning() -> bool:
	return _phase == Phase.WINDUP


## Ponto de onde sai a porca, no mundo.
func get_hand_position() -> Vector2:
	return global_position + Vector2(hand_offset.x * direction, hand_offset.y)


## Velocidade inicial da porca para sair de `from` e cair em `to`.
func solve_launch(from: Vector2, to: Vector2) -> Vector2:
	return SpitterSeed.solve_arc(from, to, bolt_gravity, bolt_flight_speed,
		bolt_min_flight_time, bolt_max_flight_time, bolt_max_speed)


## Empurra o inimigo (só faz efeito depois de cair; pendurado ele não sai).
func apply_knockback(push_velocity: Vector2) -> void:
	if _phase == Phase.FALL or _phase == Phase.FLEE:
		_knockback.push(push_velocity, self)
	else:
		_pending_push = push_velocity  # vale se o dano chegar no mesmo quadro


func _start_windup() -> void:
	_phase = Phase.WINDUP
	_timer = warn_time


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
	if bolt_scene == null:
		return
	var bolt: SpitterSeed = bolt_scene.instantiate() as SpitterSeed
	var from: Vector2 = get_hand_position()
	bolt.fall_gravity = bolt_gravity
	bolt.velocity = solve_launch(from, _last_target)
	bolt.global_position = from
	get_parent().add_child(bolt)


## Foge para o lado oposto ao herói.
func _pick_flee_direction() -> void:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null:
		direction = -1 if player.global_position.x >= global_position.x else 1


## Sem chão logo à frente (borda): a fuga para em vez de despencar.
func _no_floor_ahead() -> bool:
	_ledge_ray.position.x = LEDGE_CHECK_AHEAD * direction
	_ledge_ray.force_raycast_update()
	return not _ledge_ray.is_colliding()


func _rect(x: float, y: float, w: float, h: float, color: Color, d: float) -> void:
	var x0: float = x if d >= 0.0 else -x - w
	draw_rect(Rect2(x0, y, w, h), color)


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	# Levou dano: solta a mão e cai (o aviso em andamento é cancelado).
	if _phase == Phase.HANG or _phase == Phase.WINDUP or _phase == Phase.THROW:
		_phase = Phase.FALL
		if _pending_push != Vector2.ZERO:
			_knockback.push(_pending_push, self)
			_pending_push = Vector2.ZERO
	modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, 18.0)
		get_parent().add_child(explosion)
	queue_free()
