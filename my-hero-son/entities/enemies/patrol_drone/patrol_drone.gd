class_name PatrolDrone
extends Area2D

## Drone de patrulha da base aérea (inimigo comum voador).
## Voa de um lado para o outro na altura em que foi posto (`patrol_distance`
## para cada lado do ponto de partida), balançando de leve. Quando o herói
## passa embaixo e à frente, perto e sem parede no meio, ele para, acende o
## olho âmbar (aviso, `warn_time`), trava a mira no peito do herói e mergulha
## em linha reta até aquele ponto; depois sobe de volta à altura da
## patrulha e espera `cooldown` antes de mergulhar de novo. Quem sai do
## lugar durante o aviso escapa. Só o mergulho machuca (encostar no drone
## parado ou patrulhando não, decisão do dono); 3 de vida; explode.
## Golpes corpo a corpo jogam o drone para trás no ar (recuo que freia, sem
## entrar em parede) e ele volta à altura da patrulha.
## Não colide com o cenário (voa), por isso só mergulha com caminho livre.
## Origem no centro do corpo.

enum Mode { PATROL, WARN, DIVE, RETURN, RECOIL }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Altura (px) do peito do herói, para onde o drone mira.
const TARGET_CHEST_HEIGHT: float = 28.0
## Quadros da folha: hélices (2) com o olho verde e com o olho âmbar.
const FRAME_LIT_OFFSET: int = 2
const PROPELLER_FPS: float = 16.0
## Brilho do aviso (mesma estrelinha dos chefes).
const GLINT_COLOR: Color = Color(1.0, 0.78, 0.35)
## Chegou ao ponto (px).
const ARRIVE_DISTANCE: float = 3.0
## Freada (px/s²) do recuo de um golpe e velocidade (px/s) em que ele acaba.
const RECOIL_FRICTION: float = 900.0
const RECOIL_MIN_SPEED: float = 10.0
## Folga (px) entre o drone e a parede quando o recuo bate nela.
const RECOIL_WALL_MARGIN: float = 8.0

@export var explosion_scene: PackedScene
## Dano de encostar fora do mergulho. 0 = encostar não machuca.
@export var contact_damage: int = 0
## Dano do corpo durante o mergulho.
@export var dive_damage: int = 2
## Distância (px) para cada lado do ponto de partida.
@export var patrol_distance: float = 96.0
@export var patrol_speed: float = 50.0
## Balanço na patrulha: altura (px) e voltas por segundo.
@export var bob_height: float = 3.0
@export var bob_speed: float = 0.8
## O herói precisa estar até esta distância (px) na horizontal e abaixo do
## drone, até `max_dive_depth` px mais baixo.
@export var sight_range: float = 150.0
@export var max_dive_depth: float = 200.0
## Tempo (s) parado com o olho aceso antes do mergulho.
@export var warn_time: float = 0.45
@export var dive_speed: float = 230.0
@export var return_speed: float = 90.0
## Espera (s) depois de voltar, antes de poder mergulhar de novo.
@export var cooldown: float = 1.2
## 1 = começa indo para a direita, -1 = esquerda.
@export var start_direction: int = 1

var direction: int = 1

var _mode: Mode = Mode.PATROL
var _home: Vector2
var _timer: float = 0.0
var _cooldown_left: float = 0.0
var _time: float = 0.0
var _dive_target: Vector2
var _dead: bool = false
var _recoil_velocity: Vector2 = Vector2.ZERO

@onready var health: HealthComponent = $HealthComponent
@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _sight: RayCast2D = $Sight
@onready var _contact: HitboxComponent = $ContactHitbox


func _ready() -> void:
	_home = global_position
	direction = start_direction
	_time = randf() * TAU
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_contact.damage = contact_damage


func _physics_process(delta: float) -> void:
	_time += delta
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	match _mode:
		Mode.PATROL:
			_patrol(delta)
		Mode.WARN:
			_timer -= delta
			if _timer <= 0.0:
				_mode = Mode.DIVE
		Mode.DIVE:
			if _fly_to(_dive_target, dive_speed, delta):
				_mode = Mode.RETURN
		Mode.RETURN:
			if _fly_to(Vector2(global_position.x, _home.y), return_speed, delta):
				_mode = Mode.PATROL
				_cooldown_left = cooldown
		Mode.RECOIL:
			_recoil(delta)
	_contact.damage = dive_damage if _mode == Mode.DIVE else contact_damage
	_update_sprite()


## Em que parte do ataque está (os testes usam).
func get_mode() -> Mode:
	return _mode


## Golpe corpo a corpo do herói: o drone recua no ar (o ataque acaba) e
## depois volta à altura da patrulha.
func apply_knockback(push_velocity: Vector2) -> void:
	if _dead:
		return
	_recoil_velocity = push_velocity
	_mode = Mode.RECOIL


## Altura (y) da patrulha.
func get_home() -> Vector2:
	return _home


func _patrol(delta: float) -> void:
	var x: float = global_position.x + direction * patrol_speed * delta
	# Fora do trecho (depois de um mergulho ou recuo): só vira, sem pular de
	# volta para o limite.
	if absf(x - _home.x) >= patrol_distance and signf(x - _home.x) == direction:
		direction = -direction
	global_position = Vector2(x, _home.y + sin(_time * bob_speed * TAU) * bob_height)
	if _cooldown_left > 0.0:
		return
	var target: Vector2 = _find_target()
	if target != Vector2.INF:
		_dive_target = target
		_mode = Mode.WARN
		_timer = warn_time
		direction = 1 if target.x >= global_position.x else -1
		var glint: BossGlint = BossGlint.create(GLINT_COLOR)
		glint.position = _sprite.position + Vector2(5.0 * direction, 2.0)
		add_child(glint)


## Peito do herói (ponto do mergulho) se ele estiver embaixo, perto e à
## vista; senão Vector2.INF.
func _find_target() -> Vector2:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null or player.get_health().is_dead():
		return Vector2.INF
	var chest: Vector2 = player.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)
	var depth: float = chest.y - global_position.y
	if absf(chest.x - global_position.x) > sight_range or depth <= 0.0 or depth > max_dive_depth:
		return Vector2.INF
	_sight.target_position = _sight.to_local(chest)
	_sight.force_raycast_update()
	return Vector2.INF if _sight.is_colliding() else chest


## Recuo de um golpe: anda e freia; uma parede no caminho para o drone
## antes dela. No fim, volta à altura da patrulha.
func _recoil(delta: float) -> void:
	var step: Vector2 = _recoil_velocity * delta
	var query := PhysicsRayQueryParameters2D.create(global_position,
		global_position + step + step.normalized() * RECOIL_WALL_MARGIN, _sight.collision_mask)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position += step
		_recoil_velocity = _recoil_velocity.move_toward(Vector2.ZERO, RECOIL_FRICTION * delta)
	else:
		_recoil_velocity = Vector2.ZERO
	if _recoil_velocity.length() <= RECOIL_MIN_SPEED:
		_mode = Mode.RETURN


## Anda em linha reta até `point`; devolve true ao chegar.
func _fly_to(point: Vector2, speed: float, delta: float) -> bool:
	global_position = global_position.move_toward(point, speed * delta)
	return global_position.distance_to(point) <= ARRIVE_DISTANCE


func _update_sprite() -> void:
	var lit: bool = _mode == Mode.WARN or _mode == Mode.DIVE
	_sprite.frame = (FRAME_LIT_OFFSET if lit else 0) + int(_time * PROPELLER_FPS) % 2
	_visual.scale.x = direction
	if _mode == Mode.RECOIL:
		# tomba para trás enquanto recua
		_visual.rotation_degrees = -12.0 * signf(_recoil_velocity.x) * direction
		return
	# inclina um pouco na direção do voo
	_visual.rotation_degrees = 12.0 * direction if _mode == Mode.DIVE else 0.0


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if _dead:
		return
	_dead = true
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position
		get_parent().add_child.call_deferred(explosion)
	queue_free()
