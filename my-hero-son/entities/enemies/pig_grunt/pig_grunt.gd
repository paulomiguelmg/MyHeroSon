class_name PigGrunt
extends CharacterBody2D

## Porquinho robô: capanga da Central da Polícia. Anda devagar com escudo e
## cassetete, vira ao encontrar parede ou borda. O escudo bloqueia os golpes
## que vêm de FRENTE (como o Porco samurai); pelas costas, de cima ou logo
## depois do cassetete (a guarda abre) o golpe entra. Com o herói perto e à
## frente, para, fica avermelhado com um brilho (aviso, `windup_time`) e dá
## uma cassetada curta. O corpo é seguro quando a guarda abre.
## Origem nos pés. Placeholder desenhado por código (`_draw`).

enum Phase { WALK, WINDUP, STRIKE, RECOVER }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Tom avermelhado do aviso.
const WARN_COLOR: Color = Color(1.6, 0.55, 0.5)
const GLINT_COLOR: Color = Color(1.0, 0.45, 0.35)
const GLINT_OFFSET: Vector2 = Vector2(14.0, -30.0)
## Quanto (px) o desenho avança na cassetada.
const STRIKE_LEAN: float = 3.0
const LEDGE_CHECK_AHEAD: float = 10.0
const LEDGE_CHECK_DEPTH: float = 12.0
## Cores do conceito: armadura grafite, detalhes vermelhos, rosto rosado.
const ARMOR_COLOR: Color = Color(0.24, 0.25, 0.3)
const TRIM_COLOR: Color = Color(0.72, 0.16, 0.18)
const FACE_COLOR: Color = Color(0.93, 0.62, 0.64)
const SHIELD_COLOR: Color = Color(0.5, 0.54, 0.6)
const STICK_COLOR: Color = Color(0.85, 0.85, 0.9)

@export var walk_speed: float = 30.0
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 500.0
## 1 = começa indo para a direita, -1 = esquerda.
@export var start_direction: int = -1
@export var explosion_scene: PackedScene
## Dano por contato durante a patrulha e a preparação.
@export var contact_damage: int = 1
@export_group("Escudo")
## O escudo cobre do chão até esta altura (px); golpes acima (cabeça) entram.
@export var shield_cover_height: float = 40.0
@export_group("Cassetete")
## O herói precisa estar à frente, até esta distância (px) na horizontal...
@export var attack_range: float = 36.0
## ...e com os pés até esta diferença de altura (px).
@export var attack_height_tolerance: float = 24.0
## Aviso (s): parado, avermelhado e com brilho.
@export var windup_time: float = 0.4
## Tempo (s) da cassetada com dano.
@export var strike_time: float = 0.15
## Parado (s) depois da cassetada: a guarda está aberta, janela para bater.
@export var recover_time: float = 0.6
## Espera (s) depois de recuperar, antes de poder atacar de novo.
@export var attack_cooldown: float = 0.9
@export var attack_damage: int = 2

var direction: int = -1
var _knockback: Knockback = Knockback.new()
var _phase: Phase = Phase.WALK
var _phase_timer: float = 0.0
var _cooldown: float = 0.0
var _lean: float = 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _hurtbox: PigGruntHurtbox = $Hurtbox
@onready var _ledge_ray: RayCast2D = $LedgeRay
@onready var _attack_offset_x: float = absf(attack_hitbox.position.x)


func _ready() -> void:
	direction = start_direction
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_contact.setup_contact(contact_damage)
	attack_hitbox.damage = attack_damage
	attack_hitbox.active = false
	_hurtbox.guard_check = blocks_hit
	_update_facing()


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	_cooldown = maxf(_cooldown - delta, 0.0)
	match _phase:
		Phase.WALK:
			_walk()
		Phase.WINDUP:
			velocity.x = 0.0
			_tick_phase(delta, _start_strike)
		Phase.STRIKE:
			velocity.x = 0.0
			_tick_phase(delta, _start_recover)
		Phase.RECOVER:
			velocity.x = 0.0
			_tick_phase(delta, _back_to_walk)
	_contact.active = _phase != Phase.STRIKE and _phase != Phase.RECOVER and not _knockback.is_active()
	_knockback.apply(self, delta)
	move_and_slide()


func _draw() -> void:
	# Pernas e corpo (olhando para a direita; `direction` espelha pelo sinal).
	var d: float = float(direction)
	_rect(-7.0, -14.0, 5.0, 14.0, ARMOR_COLOR, d)
	_rect(2.0, -14.0, 5.0, 14.0, ARMOR_COLOR, d)
	_rect(-9.0, -34.0, 18.0, 22.0, ARMOR_COLOR, d)
	_rect(-9.0, -24.0, 18.0, 3.0, TRIM_COLOR, d)
	# Cabeça rosada com focinho e capacete.
	_rect(-6.0, -46.0, 14.0, 12.0, FACE_COLOR, d)
	_rect(4.0, -42.0, 6.0, 5.0, FACE_COLOR.darkened(0.15), d)
	_rect(-7.0, -49.0, 15.0, 5.0, ARMOR_COLOR, d)
	_rect(2.0, -45.0, 2.0, 2.0, Color.BLACK, d)
	# Escudo na frente e cassetete (sobe no aviso, desce na cassetada).
	_rect(8.0, -36.0, 4.0, 26.0, SHIELD_COLOR, d)
	_rect(8.0, -30.0, 4.0, 3.0, TRIM_COLOR, d)
	var stick_up: bool = _phase == Phase.WINDUP
	if stick_up:
		_rect(2.0, -62.0, 3.0, 20.0, STICK_COLOR, d)
	elif _phase == Phase.STRIKE:
		_rect(6.0, -26.0, 24.0, 3.0, STICK_COLOR, d)
	else:
		_rect(-12.0, -32.0, 3.0, 18.0, STICK_COLOR, d)


## Em que parte do ataque está (os testes usam).
func get_phase() -> Phase:
	return _phase


## O escudo está levantado (frente protegida)? Só cai na cassetada e depois.
func is_guarding() -> bool:
	return _phase == Phase.WALK or _phase == Phase.WINDUP


## O golpe `hitbox` bate no escudo? O lado é o do DONO do golpe (o herói, ou
## a direção do tiro), porque a área de dano do corte fica deslocada para a
## frente do herói e, colado por trás, passaria da posição do porquinho.
## Sem dono identificável, vale a posição da área de dano.
func blocks_hit(hitbox: HitboxComponent) -> bool:
	if not is_guarding():
		return false
	var side: int = _attacker_side(hitbox)
	return side == direction and _attack_height_y(hitbox) >= global_position.y - shield_cover_height


## O golpe vindo de `point` (mundo) bate no escudo? Só de frente, no corpo
## (até `shield_cover_height` dos pés) e com o escudo levantado.
func blocks_hit_from(point: Vector2) -> bool:
	if not is_guarding():
		return false
	var side: int = int(signf(point.x - global_position.x))
	return side == direction and point.y >= global_position.y - shield_cover_height


## Altura (y no mundo) do golpe: para o herói vale a dos pés dele (um corte
## que começa no alto, de quem está no chão, ainda é um golpe de frente);
## para o resto, a da área de dano.
func _attack_height_y(hitbox: HitboxComponent) -> float:
	var node: Node = hitbox.get_parent()
	while node != null:
		if node is Player:
			return (node as Player).global_position.y
		node = node.get_parent()
	return hitbox.global_position.y


## De que lado (-1/1) do porquinho vem o golpe; 0 = em cima dele.
func _attacker_side(hitbox: HitboxComponent) -> int:
	var node: Node = hitbox.get_parent()
	while node != null:
		if node is Player:
			return int(signf((node as Player).global_position.x - global_position.x))
		if node is Projectile:
			var shot: Projectile = node as Projectile
			var moving: float = shot.aim_direction.x if shot.aim_direction != Vector2.ZERO else float(shot.direction)
			if moving != 0.0:
				# Um tiro que anda para a esquerda veio da direita.
				return int(-signf(moving))
			break
		node = node.get_parent()
	return int(signf(hitbox.global_position.x - global_position.x))


## Empurra o inimigo. Uma cassetada que ainda não saiu é cancelada.
func apply_knockback(push_velocity: Vector2) -> void:
	_contact.active = false
	_knockback.push(push_velocity, self)
	if _phase == Phase.WINDUP or _phase == Phase.STRIKE:
		_start_recover()


func _walk() -> void:
	if _knockback.is_active():
		return
	if is_on_floor() and _should_turn():
		direction = -direction
		_update_facing()
	velocity.x = direction * walk_speed
	if _cooldown <= 0.0 and is_on_floor() and _hero_in_reach():
		_start_windup()


func _hero_in_reach() -> bool:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null or player.get_health().is_dead():
		return false
	var dx: float = (player.global_position.x - global_position.x) * direction
	var dy: float = absf(player.global_position.y - global_position.y)
	return dx >= 0.0 and dx <= attack_range and dy <= attack_height_tolerance


func _tick_phase(delta: float, on_end: Callable) -> void:
	_phase_timer -= delta
	if _phase_timer <= 0.0:
		on_end.call()


func _start_windup() -> void:
	_phase = Phase.WINDUP
	_phase_timer = windup_time
	modulate = WARN_COLOR
	var glint: BossGlint = BossGlint.create(GLINT_COLOR)
	glint.position = Vector2(GLINT_OFFSET.x * direction, GLINT_OFFSET.y)
	add_child(glint)
	queue_redraw()


func _start_strike() -> void:
	_phase = Phase.STRIKE
	_phase_timer = strike_time
	modulate = Color.WHITE
	attack_hitbox.reset_hits()
	attack_hitbox.active = true
	queue_redraw()


func _start_recover() -> void:
	_phase = Phase.RECOVER
	_phase_timer = recover_time
	attack_hitbox.active = false
	modulate = Color.WHITE
	queue_redraw()


func _back_to_walk() -> void:
	_phase = Phase.WALK
	_cooldown = attack_cooldown
	queue_redraw()


func _should_turn() -> bool:
	if is_on_wall() and signf(get_wall_normal().x) == -direction:
		return true
	_ledge_ray.force_raycast_update()
	return not _ledge_ray.is_colliding()


func _update_facing() -> void:
	_ledge_ray.position.x = LEDGE_CHECK_AHEAD * direction
	_ledge_ray.target_position = Vector2(0.0, LEDGE_CHECK_DEPTH)
	attack_hitbox.position.x = _attack_offset_x * direction
	queue_redraw()


func _rect(x: float, y: float, w: float, h: float, color: Color, d: float) -> void:
	var x0: float = x if d >= 0.0 else -x - w
	draw_rect(Rect2(x0, y, w, h), color)


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	modulate = HIT_FLASH_COLOR
	# O flash volta para a cor do estado de AGORA (o aviso é avermelhado).
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void: modulate = HIT_FLASH_COLOR.lerp(_state_color(), t),
		0.0, 1.0, HIT_FLASH_TIME)


func _state_color() -> Color:
	return WARN_COLOR if _phase == Phase.WINDUP else Color.WHITE


func _on_died() -> void:
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, -20.0)
		get_parent().add_child(explosion)
	queue_free()
