extends CasinoUnit

enum GuardState { WATCH, WALK, BRACE, SPIN, STUN }

# Atlas 8 × 8. Passos 0–23, carga 24–37, giro 38–54, recuperação 55–63.
const BODY = preload("res://assets/sprites/jungle_royale/brutamontes.png")
const CELL := Vector2(480, 288)
const FOOT := Vector2(240, 273)
const STEP := 33.0
const SPEED := 66.0
const REACH := 180.0
const WINDUP := 0.72
const SPIN_TIME := 0.45
const RECOVERY := 1.2
# Projeção da manopla nos quadros 44 a 52, incluindo a largura de Miguel.
const FIST_REACH := [55, 72, 78, 78, 76, 68, 62, 51, 40]

@export var bounds: Vector2
var state := GuardState.WATCH
var elapsed := 0.0
var facing := -1
var start_x := 0.0
var destination := 0.0
var struck := false
var stride := 0.0
var pose := 24
var plant_time := 0.0
var last_step := 12
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _barrier: StaticBody2D = $Barrier
@onready var _solid_layer: int = _barrier.collision_layer

func _ready() -> void:
	super._ready()
	hurt.hit_blocked.connect(func(_hit: HitboxComponent): _flash(0, position))

func _die() -> void:
	_barrier.collision_layer = 0
	super._die()

func blocks(at: Vector2) -> bool:
	return _defending() and (at.x - global_position.x) * facing > 0

func _defending() -> bool:
	return state in [GuardState.WATCH, GuardState.WALK, GuardState.BRACE]

func blast(_relayed: bool) -> void:
	_change(GuardState.STUN)
	pose = 56
	_flash(0, position)
	queue_redraw()

func _change(next: GuardState) -> void:
	state = next
	elapsed = 0.0
	_contact.active = _defending()
	if not _contact.active:
		_barrier.collision_layer = 0

func _approach(delta: float) -> void:
	if not can_start(296, 84):
		if state == GuardState.WALK:
			_change(GuardState.WATCH)
			pose = 24
		return
	var gap := hero.global_position.x - global_position.x
	facing = 1 if gap > 0 else -1
	if absf(gap) <= REACH:
		# A mira trava ao plantar os pés. Miguel pode saltar ou sair pelas costas.
		start_x = position.x
		destination = clampf(start_x + facing * maxf(0.0, absf(gap) - 25.0), bounds.x, bounds.y)
		last_step = pose if state == GuardState.WALK else 12
		plant_time = absf(last_step - 12) / 60.0
		_change(GuardState.BRACE)
		return
	var next := clampf(position.x + facing * SPEED * delta, bounds.x, bounds.y)
	if is_equal_approx(next, position.x):
		pose = 24
		_change(GuardState.WATCH)
		return
	if state != GuardState.WALK:
		_change(GuardState.WALK)
		stride = STEP
	stride = fmod(stride + absf(next - position.x), STEP * 2.0)
	position.x = next
	pose = int(stride * 12.0 / STEP)

func _spin() -> void:
	var t := minf(elapsed / SPIN_TIME, 1.0)
	pose = 38 + int(t * 16)
	position.x = lerpf(start_x, destination, smoothstep(0.0, 0.84, t))
	if not struck and pose >= 44 and pose <= 52 and is_instance_valid(hero):
		var gap := hero.global_position - global_position
		var forward := gap.x * facing
		if forward >= -8 and forward <= FIST_REACH[pose - 44] and gap.y > -57 and gap.y < 21:
			struck = true
			strike(3)
	if t >= 1.0:
		_change(GuardState.STUN)

func _physics_process(delta: float) -> void:
	# Se Miguel ainda está atravessando, não remonte a barreira dentro dele.
	if _defending() and _barrier.collision_layer == 0 and not _contact.has_overlapping_areas():
		_barrier.collision_layer = _solid_layer
	elapsed += delta
	match state:
		GuardState.WATCH, GuardState.WALK:
			_approach(delta)
		GuardState.BRACE:
			# Conclui o apoio antes de abrir o peito, mesmo se Miguel entrar correndo.
			if elapsed < plant_time:
				pose = roundi(lerpf(last_step, 12, elapsed / plant_time))
			else:
				pose = 24 + int(13 * smoothstep(plant_time, WINDUP * 0.84, elapsed))
			if elapsed >= WINDUP:
				_change(GuardState.SPIN)
				struck = false
		GuardState.SPIN:
			_spin()
		GuardState.STUN:
			pose = 55 + int(8 * smoothstep(0.25, RECOVERY, elapsed))
			if elapsed >= RECOVERY:
				_change(GuardState.WATCH)
				pose = 24
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.14))
	draw_circle(Vector2.ZERO, 34, Color("06111fb5"))
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1) / 3.0)
	var cell := Vector2(pose % 8, floori(pose / 8.0))
	draw_texture_rect_region(BODY, Rect2(-FOOT, CELL), Rect2(cell * CELL, CELL))
