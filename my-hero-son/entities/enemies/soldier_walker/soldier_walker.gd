class_name SoldierWalker
extends CharacterBody2D

## Soldado robô andador: patrulha para um lado, vira ao encontrar parede
## ou borda e explode ao morrer. O corpo machuca levemente na patrulha
## e na preparação da estocada. Com o herói perto e à frente, ele
## para, fica avermelhado com um brilho na mão (aviso, `windup_time`), dá
## uma estocada curta para a frente (`AttackHitbox`) e fica parado um
## instante (a janela para contra-atacar). Golpes corpo a corpo empurram o
## soldado e cancelam a estocada que ainda não saiu.

enum Phase { WALK, WINDUP, LUNGE, RECOVER }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Tom avermelhado do aviso da estocada.
const WARN_COLOR: Color = Color(1.6, 0.55, 0.5)
## Brilho do aviso (mesma estrelinha dos chefes), na mão da frente.
const GLINT_COLOR: Color = Color(1.0, 0.45, 0.35)
const GLINT_OFFSET: Vector2 = Vector2(12.0, -26.0)
## Quanto (px) o desenho avança na estocada.
const LUNGE_LEAN: float = 4.0
## Distância (px) à frente dos pés onde procura chão.
const LEDGE_CHECK_AHEAD: float = 10.0
const LEDGE_CHECK_DEPTH: float = 12.0

@export var walk_speed: float = 40.0
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 500.0
## 1 = começa indo para a direita, -1 = esquerda.
@export var start_direction: int = -1
@export var explosion_scene: PackedScene
## Dano por contato durante a patrulha e a preparação.
@export var contact_damage: int = 1
@export_group("Estocada")
## O herói precisa estar à frente, até esta distância (px) na horizontal...
@export var attack_range: float = 44.0
## ...e com os pés até esta diferença de altura (px).
@export var attack_height_tolerance: float = 24.0
## Aviso (s): parado, avermelhado e com brilho na mão.
@export var windup_time: float = 0.35
## Tempo (s) da estocada com dano.
@export var lunge_time: float = 0.15
## Passinho (px/s) para a frente durante a estocada.
@export var lunge_speed: float = 90.0
## Parado (s) depois da estocada: a janela para bater nele.
@export var recover_time: float = 0.45
## Espera (s) depois de recuperar, antes de poder estocar de novo.
@export var attack_cooldown: float = 0.8
@export var attack_damage: int = 2

var direction: int = -1
## Empurrão recebido (golpes corpo a corpo e investida da Forma Rinoceronte).
var _knockback: Knockback = Knockback.new()
var _phase: Phase = Phase.WALK
var _phase_timer: float = 0.0
var _cooldown: float = 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _ledge_ray: RayCast2D = $LedgeRay
@onready var _attack_offset_x: float = absf(attack_hitbox.position.x)


func _ready() -> void:
	direction = start_direction
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_contact.setup_contact(contact_damage)
	attack_hitbox.damage = attack_damage
	attack_hitbox.active = false
	_update_facing()
	if _sprite.sprite_frames:
		# Com arte, o retângulo greybox some.
		$Visual/Body.visible = false
		_sprite.play(&"walk")


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	_cooldown = maxf(_cooldown - delta, 0.0)
	match _phase:
		Phase.WALK:
			_walk()
		Phase.WINDUP:
			velocity.x = 0.0
			_tick_phase(delta, _start_lunge)
		Phase.LUNGE:
			velocity.x = direction * lunge_speed
			_tick_phase(delta, _start_recover)
		Phase.RECOVER:
			velocity.x = 0.0
			_tick_phase(delta, _back_to_walk)
	_contact.active = _phase != Phase.LUNGE and _phase != Phase.RECOVER and not _knockback.is_active()
	_knockback.apply(self, delta)
	move_and_slide()


## Em que parte do ataque está (os testes usam).
func get_phase() -> Phase:
	return _phase


## Empurra o inimigo (golpes corpo a corpo e investida da Forma
## Rinoceronte). Uma estocada que ainda não saiu é cancelada.
func apply_knockback(push_velocity: Vector2) -> void:
	_contact.active = false
	_knockback.push(push_velocity, self)
	if _phase == Phase.WINDUP or _phase == Phase.LUNGE:
		_start_recover()


func _walk() -> void:
	if _knockback.is_active():
		return  # sendo empurrado: não anda nem vira
	if is_on_floor() and _should_turn():
		direction = -direction
		_update_facing()
	velocity.x = direction * walk_speed
	if _cooldown <= 0.0 and is_on_floor() and _hero_in_reach():
		_start_windup()


## O herói está perto e à frente (na altura do soldado)?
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
	_sprite.pause()
	_visual.modulate = WARN_COLOR
	var glint: BossGlint = BossGlint.create(GLINT_COLOR)
	glint.position = Vector2(GLINT_OFFSET.x * direction, GLINT_OFFSET.y)
	add_child(glint)


func _start_lunge() -> void:
	_phase = Phase.LUNGE
	_phase_timer = lunge_time
	_visual.modulate = Color.WHITE
	_visual.position.x = LUNGE_LEAN * direction
	attack_hitbox.reset_hits()
	attack_hitbox.active = true


func _start_recover() -> void:
	_phase = Phase.RECOVER
	_phase_timer = recover_time
	attack_hitbox.active = false
	_visual.modulate = Color.WHITE
	_visual.position.x = 0.0


func _back_to_walk() -> void:
	_phase = Phase.WALK
	_cooldown = attack_cooldown
	_sprite.play(&"walk")


func _should_turn() -> bool:
	if is_on_wall() and signf(get_wall_normal().x) == -direction:
		return true
	_ledge_ray.force_raycast_update()
	return not _ledge_ray.is_colliding()


func _update_facing() -> void:
	_visual.scale.x = direction
	_ledge_ray.position.x = LEDGE_CHECK_AHEAD * direction
	_ledge_ray.target_position = Vector2(0.0, LEDGE_CHECK_DEPTH)
	attack_hitbox.position.x = _attack_offset_x * direction


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var back_color: Color = WARN_COLOR if _phase == Phase.WINDUP else Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", back_color, HIT_FLASH_TIME)


func _on_died() -> void:
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, -16.0)
		get_parent().add_child(explosion)
	queue_free()
