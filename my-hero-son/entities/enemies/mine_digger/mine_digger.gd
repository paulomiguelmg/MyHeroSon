class_name MineDigger
extends CharacterBody2D

## Escavadeira monstro da Mina: grande, lenta e resistente. Patrulha o
## salão (vira na parede e na borda); quando vê o herói, avança devagar na
## direção dele. Com o herói perto e à frente, dá uma "mordida": abre a
## caçamba-boca com o farol-olho piscando e tremendo (aviso), dá um tranco
## para a frente com a boca machucando e depois fica parada um pouco (a
## janela para contra-atacar). O contato entre ataques tira 2 PV. Não é
## chefe: sem barra na HUD. Origem nos pés (meio da borda de baixo das
## esteiras). Dá para pular por cima da mordida ou atirar de uma
## plataforma acima. Golpes corpo a corpo empurram pouco (ela é pesada).

enum Phase { ROAM, WARN, LUNGE, RECOVER }

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Distância (px) à frente dos pés onde procura chão (meio comprimento).
const LEDGE_CHECK_AHEAD: float = 40.0
const LEDGE_CHECK_DEPTH: float = 12.0
## Altura (px) do peito do herói, usada para ver se ele está à vista.
const TARGET_CHEST_HEIGHT: float = 28.0
## Quadros da faixa mine_digger.png.
const FRAME_CLOSED_A: int = 0
const FRAME_CLOSED_B: int = 1
const FRAME_OPEN: int = 2
const GLOW_SCALE_MIN: float = 0.7
const GLOW_SCALE_MAX: float = 1.4
const GLOW_PULSE_SPEED: float = 26.0
## Tremor (px) do desenho durante o aviso.
const WARN_SHAKE: float = 1.0

@export var roam_speed: float = 22.0
## Velocidade (px/s) avançando na direção do herói.
@export var chase_speed: float = 32.0
## Troca de quadro do motor (corpo balança) a cada este tempo (s).
@export var engine_frame_time: float = 0.12
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 500.0
## 1 = começa indo para a direita, -1 = esquerda.
@export var start_direction: int = -1
@export var explosion_scene: PackedScene
## Dano por contato durante a patrulha e a preparação.
@export var contact_damage: int = 2
## Pesada: o empurrão dos golpes chega multiplicado por isto (1 = normal).
@export var knockback_scale: float = 0.5
## Distância (px) em que ela percebe o herói.
@export var sight_range: float = 260.0
@export_group("Mordida")
## O herói precisa estar à frente, a até esta distância (px) na horizontal...
@export var bite_range: float = 110.0
## ...e a até esta diferença de altura (px) dos pés.
@export var bite_height: float = 72.0
## Tempo (s) de boca aberta, olho piscando e tremendo antes do tranco.
@export var warn_time: float = 0.5
## Velocidade (px/s) e duração (s) do tranco da mordida.
@export var lunge_speed: float = 240.0
@export var lunge_time: float = 0.22
## Tempo (s) parada depois da mordida (janela para contra-atacar).
@export var recover_time: float = 0.7
## Espera (s) mínima entre uma mordida e a próxima.
@export var bite_cooldown: float = 1.4

var direction: int = -1
## Empurrão recebido (ex.: investida da Forma Rinoceronte).
var _knockback: Knockback = Knockback.new()

var _phase: Phase = Phase.ROAM
var _timer: float = 0.0
var _cooldown: float = 0.0
var _engine_time: float = 0.0
var _glow_time: float = 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var bite_hitbox: HitboxComponent = $BiteHitbox
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _glow: Sprite2D = $Visual/Glow
@onready var _ledge_ray: RayCast2D = $LedgeRay
@onready var _sight: RayCast2D = $Sight


func _ready() -> void:
	direction = start_direction
	_update_facing()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	bite_hitbox.active = false
	_contact.setup_contact(contact_damage)
	_glow.visible = false


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	_cooldown -= delta
	var target: Player = _find_target()
	match _phase:
		Phase.ROAM:
			_roam(delta, target)
		Phase.WARN:
			velocity.x = 0.0
			_timer -= delta
			_glow_time += delta
			var pulse: float = (sin(_glow_time * GLOW_PULSE_SPEED) + 1.0) * 0.5
			_glow.scale = Vector2.ONE * lerpf(GLOW_SCALE_MIN, GLOW_SCALE_MAX, pulse)
			_sprite.position.x = WARN_SHAKE * (1.0 if int(_glow_time * 30.0) % 2 == 0 else -1.0)
			if _timer <= 0.0:
				_glow.visible = false
				_sprite.position.x = 0.0
				bite_hitbox.reset_hits()
				bite_hitbox.active = true
				_phase = Phase.LUNGE
				_timer = lunge_time
		Phase.LUNGE:
			_timer -= delta
			velocity.x = direction * lunge_speed
			_ledge_ray.force_raycast_update()
			if _timer <= 0.0 or not _ledge_ray.is_colliding():
				bite_hitbox.active = false
				velocity.x = 0.0
				_phase = Phase.RECOVER
				_timer = recover_time
		Phase.RECOVER:
			velocity.x = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_sprite.frame = FRAME_CLOSED_A
				_cooldown = bite_cooldown
				_phase = Phase.ROAM
	_contact.active = _phase != Phase.LUNGE and _phase != Phase.RECOVER and not _knockback.is_active()
	_knockback.apply(self, delta)
	move_and_slide()


## Mostrando o aviso (boca aberta, olho piscando, antes do tranco).
func is_warning() -> bool:
	return _phase == Phase.WARN


## No tranco da mordida (a boca machuca).
func is_biting() -> bool:
	return _phase == Phase.LUNGE


## Empurra o inimigo (golpes corpo a corpo e investida da Forma
## Rinoceronte), mais fraco porque ela é pesada (`knockback_scale`).
func apply_knockback(push_velocity: Vector2) -> void:
	_contact.active = false
	_knockback.push(push_velocity * knockback_scale, self)


func _roam(delta: float, target: Player) -> void:
	var speed: float = roam_speed
	if target:
		var dx: float = target.global_position.x - global_position.x
		var dy: float = absf(target.global_position.y - global_position.y)
		var side: int = signi(int(dx))
		if side != 0 and side != direction:
			direction = side
			_update_facing()
		speed = chase_speed
		if _cooldown <= 0.0 and absf(dx) <= bite_range and dy <= bite_height and is_on_floor():
			_start_warning()
			return
	if is_on_floor() and _should_turn():
		if target:
			speed = 0.0  # perseguindo: para na borda/parede em vez de dar as costas
		else:
			direction = -direction
			_update_facing()
	velocity.x = direction * speed
	_engine_time += delta
	if _engine_time >= engine_frame_time:
		_engine_time = 0.0
		_sprite.frame = FRAME_CLOSED_B if _sprite.frame == FRAME_CLOSED_A else FRAME_CLOSED_A


func _start_warning() -> void:
	_phase = Phase.WARN
	_timer = warn_time
	_glow_time = 0.0
	_glow.visible = true
	_sprite.frame = FRAME_OPEN
	velocity.x = 0.0


func _should_turn() -> bool:
	if is_on_wall() and signf(get_wall_normal().x) == -direction:
		return true
	_ledge_ray.force_raycast_update()
	return not _ledge_ray.is_colliding()


func _update_facing() -> void:
	_visual.scale.x = direction
	bite_hitbox.scale.x = direction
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


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if explosion_scene:
		for offset: Vector2 in [Vector2(-20, -30), Vector2(18, -44), Vector2(0, -20)]:
			var explosion: Node2D = explosion_scene.instantiate() as Node2D
			explosion.global_position = global_position + offset
			get_parent().add_child(explosion)
	queue_free()
