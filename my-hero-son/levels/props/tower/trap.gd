class_name TowerTrap
extends Node2D

## Origem nas rodas/soleira ou no centro da fenda. A mala viaja em relação
## ao ponto de partida. Não muda de direção quando o jogador salta por cima.
enum Kind { DOOR, CART, SAW }
enum Phase { IDLE, WARN, LIVE, RETRACT, REST, SPENT }

const BOOM := preload("res://entities/effects/explosion.tscn")
const BLADE_RADIUS := 18.0
const BLAST_RADIUS := 62.0
const BLAST_TIME := 0.15
const DOOR_RANGE := 100.0
const DOOR_DELAY := 0.62
const CART_RANGE := 358.0
const CART_DELAY := 0.44
const CART_SPEED := 310.0
const CART_ACCEL := 610.0
const SAW_SPIN := 0.54
const EXTEND := 0.23
const HOLD := 0.42
const WITHDRAW := 0.28
const REST := 1.38

@export var kind: Kind
@export_range(-1, 1, 2) var direction: int = 1
@export var travel := 100.0

var phase := Phase.IDLE
var elapsed := 0.0
var distance := 0.0
var _speed := 0.0
var _player: Player

@onready var _danger: HitboxComponent = $Danger
@onready var _shape: CollisionShape2D = $Danger/Shape
@onready var _contact: Area2D = $Contact
@onready var _luggage: HurtboxComponent = $Luggage
@onready var _art: Node2D = $Art


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	var shape := CircleShape2D.new()
	shape.radius = BLADE_RADIUS if kind == Kind.SAW else BLAST_RADIUS
	_shape.shape = shape
	_danger.damage = 2 if kind == Kind.SAW else 3
	if kind == Kind.SAW:
		_art.z_index = 1
		# O centro do disco repousa dentro da parede.
		_danger.position.x = -direction * BLADE_RADIUS
	else:
		_danger.position.y = -26
		_danger.collision_mask = 32 | 64
		if kind == Kind.CART:
			_art.scale.y = 0.73
			$Luggage/Shape.disabled = false
			$Contact/Shape.disabled = false
			_luggage.health.died.connect(_explode)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.get_health().is_dead():
		_danger.active = false
		return
	elapsed += delta
	match phase:
		Phase.IDLE:
			if _nearby():
				_change(Phase.WARN)
				Audio.play([&"shield_block", &"reel_stop", &"drill_medium"][kind], global_position, 0.0)
		Phase.WARN:
			if kind == Kind.DOOR and elapsed >= DOOR_DELAY:
				_explode()
			elif kind == Kind.CART and elapsed >= CART_DELAY:
				_change(Phase.LIVE)
				Audio.play(&"dash", global_position, 0.0)
			elif kind == Kind.SAW and elapsed >= SAW_SPIN:
				_change(Phase.LIVE)
				_danger.reset_hits()
		Phase.LIVE:
			if kind == Kind.SAW:
				_blade(minf(elapsed / EXTEND, 1.0))
				if elapsed >= EXTEND + HOLD:
					_change(Phase.RETRACT)
			elif kind == Kind.CART:
				_speed = move_toward(_speed, CART_SPEED, CART_ACCEL * delta)
				var previous := distance
				distance = minf(distance + _speed * delta, travel)
				position.x += direction * (distance - previous)
				if _contact.has_overlapping_areas() or distance >= travel:
					_explode()
		Phase.RETRACT:
			_blade(maxf(1.0 - elapsed / WITHDRAW, 0.0))
			if elapsed >= WITHDRAW:
				_change(Phase.REST)
		Phase.REST:
			if elapsed >= REST:
				_change(Phase.IDLE)
		Phase.SPENT:
			if elapsed >= BLAST_TIME:
				_danger.active = false
			if elapsed >= 0.65:
				set_physics_process(false)
	if phase != Phase.IDLE and phase != Phase.REST:
		_art.queue_redraw()


func _nearby() -> bool:
	var diff := _player.global_position - global_position
	match kind:
		Kind.DOOR:
			return absf(diff.x) <= DOOR_RANGE and diff.y >= -46 and diff.y <= 12
		Kind.CART:
			return absf(diff.x) <= CART_RANGE and diff.y >= -42 and diff.y <= 12
		_:
			return absf(diff.x) < travel + 84 and absf(diff.y - 22) < 136


func _blade(fraction: float) -> void:
	distance = lerpf(-BLADE_RADIUS, travel - BLADE_RADIUS, smoothstep(0.0, 1.0, fraction))
	_danger.position.x = direction * distance
	_danger.active = distance > -BLADE_RADIUS + 2


func _change(next: Phase) -> void:
	phase = next
	elapsed = 0.0
	_art.queue_redraw()


func _explode() -> void:
	if phase == Phase.SPENT:
		return
	_change(Phase.SPENT)
	_luggage.collision_layer = 0
	_contact.set_deferred("monitoring", false)
	_danger.active = true
	var fx := BOOM.instantiate() as Explosion
	fx.position = _danger.position
	fx.max_radius = BLAST_RADIUS
	fx.z_index = 4
	add_child(fx)
	EventBus.screen_shake_requested.emit(3.0, 0.16)
