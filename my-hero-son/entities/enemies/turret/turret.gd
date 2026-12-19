class_name Turret
extends StaticBody2D

## Torre inimiga (tarefa 2.6): fica parada, gira o cano na direção do
## herói quando ele está perto e à vista, acende a ponta como aviso e atira.
## Encostar nela não machuca (só o tiro) e ela explode ao morrer. Golpes
## corpo a corpo só dão um tranco no desenho (ela é presa no chão).
## Origem nos pés da base. Montada no chão: mira para cima e só um pouco
## abaixo da horizontal (`max_below_horizon`), em graus (0 = direita,
## -90 = cima, 180 = esquerda). Assim, em cima de um pedestal, ainda acerta
## o herói no chão perto dela.

## Som do tiro.
const SHOT_SOUND: StringName = &"enemy_shoot"
const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Altura (px) do peito do herói, para onde a torre mira.
const TARGET_CHEST_HEIGHT: float = 28.0
## Quadros do cano: normal e aceso (aviso antes do tiro).
const BARREL_IDLE: int = 0
const BARREL_LIT: int = 1

@export var shot_scene: PackedScene
@export var explosion_scene: PackedScene
## Dano de encostar no corpo. 0 = encostar não machuca (decisão do dono):
## só os ataques machucam.
@export var contact_damage: int = 0
## Distância (px) em que a torre "vê" o herói.
@export var sight_range: float = 280.0
## Tempo (s) entre um tiro e o próximo.
@export var fire_interval: float = 1.8
## Tempo (s) com a ponta acesa antes de atirar (dá tempo de reagir).
@export var warn_time: float = 0.4
## Velocidade (graus por segundo) com que o cano gira.
@export var turn_speed: float = 120.0
## O cano anda em passos deste tamanho (graus), como um robô.
@export var aim_step: float = 22.5
## Quanto (graus) o cano desce abaixo da horizontal, para cada lado.
@export var max_below_horizon: float = 30.0
## Ponta do cano: distância do giro até a boca (px).
@export var muzzle_distance: float = 22.0

var _cooldown: float = 0.0
var _warn_timer: float = 0.0
var _aim_angle: float = -90.0

@onready var health: HealthComponent = $HealthComponent
@onready var _visual: Node2D = $Visual
@onready var _visual_base: Vector2 = _visual.position
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _barrel: Sprite2D = $Visual/Barrel
@onready var _sight: RayCast2D = $Sight


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_contact.damage = contact_damage
	_cooldown = fire_interval * 0.5
	_update_barrel()


func _physics_process(delta: float) -> void:
	var target: Player = _find_target()
	if target == null:
		_warn_timer = 0.0
		_barrel.frame = BARREL_IDLE
		return
	var to_target: Vector2 = target.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT) - _barrel.global_position
	var wanted: float = _limit_angle(rad_to_deg(to_target.angle()))
	# gira sempre por cima (nunca pelo arco proibido de baixo): com o herói
	# bem embaixo, o alvo pula de um limite para o outro e o caminho mais
	# curto passaria por baixo da torre.
	var current: float = _unwrap_aim(_aim_angle)
	_aim_angle = wrapf(move_toward(current, _unwrap_aim(wanted), turn_speed * delta), -180.0, 180.0)
	_update_barrel()
	if _warn_timer > 0.0:
		_warn_timer -= delta
		if _warn_timer <= 0.0:
			_fire()
		return
	_cooldown -= delta
	if _cooldown <= 0.0:
		_warn_timer = warn_time
		_barrel.frame = BARREL_LIT


## Golpe corpo a corpo do herói: presa no chão, só dá um tranco no desenho.
func apply_knockback(push_velocity: Vector2) -> void:
	Knockback.jolt(_visual, _visual_base, push_velocity)


## Ângulo do cano agora (graus, já no passo do robô).
func get_aim_angle() -> float:
	return wrapf(snappedf(_aim_angle, aim_step), -180.0, 180.0)


## Herói perto, vivo e sem parede no meio.
func _find_target() -> Player:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null or player.get_health().is_dead():
		return null
	var chest: Vector2 = player.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)
	if chest.distance_to(_barrel.global_position) > sight_range:
		return null
	_sight.target_position = _sight.to_local(chest)
	_sight.force_raycast_update()
	return null if _sight.is_colliding() else player


## Fora do arco permitido (ex.: herói bem abaixo da torre), mira no limite
## mais perto: um pouco abaixo da horizontal, para o lado do herói.
func _limit_angle(angle: float) -> float:
	var right_limit: float = max_below_horizon
	var left_limit: float = 180.0 - max_below_horizon
	if angle <= right_limit or angle >= left_limit:
		return angle
	return right_limit if angle < 90.0 else left_limit


## Ângulo num intervalo contínuo que só cobre o arco permitido (do limite
## da esquerda, passando por cima, até o da direita).
func _unwrap_aim(angle: float) -> float:
	return angle - 360.0 if angle > max_below_horizon else angle


func _update_barrel() -> void:
	_barrel.rotation_degrees = get_aim_angle()


func _fire() -> void:
	_cooldown = fire_interval
	_barrel.frame = BARREL_IDLE
	if shot_scene == null:
		return
	var direction: Vector2 = Vector2.from_angle(deg_to_rad(get_aim_angle()))
	var shot: Projectile = shot_scene.instantiate() as Projectile
	shot.aim_direction = direction
	shot.global_position = _barrel.global_position + direction * muzzle_distance
	get_parent().add_child(shot)
	Audio.play(SHOT_SOUND, shot.global_position)


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, -30.0)
		get_parent().add_child(explosion)
	queue_free()
