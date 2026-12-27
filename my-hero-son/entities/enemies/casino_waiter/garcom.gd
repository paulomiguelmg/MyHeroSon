class_name CasinoWaiter
extends Node2D

## O prato permanece filho do garçom. Só a coordenada de voo é global.
enum Phase { SERVE, WINDUP, OUT, BACK, RECOVER }

const BODY = preload("res://assets/sprites/jungle_royale/garcom.png")
const DISC = preload("res://assets/sprites/jungle_royale/bandeja.png")
const EXPLOSION = preload("res://entities/effects/explosion.tscn")
const WINDUP := 0.55
const OUT_TIME := 0.65
const BACK_TIME := 0.85
const RECOVERY := 0.7
# Ponto de pega medido em cada pose do braço, em relação aos pés.
const HAND = [Vector2(6.29, -60.77),
	Vector2(7.54, -60.61),
	Vector2(8.77, -60.43),
	Vector2(9.96, -60.23),
	Vector2(11.10, -60.00),
	Vector2(12.20, -59.76),
	Vector2(13.25, -59.49),
	Vector2(14.24, -59.21),
	Vector2(15.17, -58.91),
	Vector2(16.03, -58.60),
	Vector2(16.82, -58.28),
	Vector2(17.53, -57.96),
	Vector2(18.16, -57.63),
	Vector2(18.72, -57.31),
	Vector2(19.18, -56.99),
	Vector2(19.57, -56.67),
	Vector2(19.86, -56.36)]

@export var reach := 190.0
@export var notice := 216.0
@export var delay := 0.35
## Limites da pista onde o garçom serve. Não cobre a entrada nem a espera da placa.
@export var lane := Vector2(96, 420)
@onready var health: HealthComponent = $HealthComponent
@onready var tray: HitboxComponent = $Bandeja
var phase := Phase.SERVE
var facing := -1
var pose := 8
var elapsed := 0.0
var launch := Vector2.ZERO
var turn := Vector2.ZERO
var _home: float
var _clock := 0.0
var _trail: Array[Vector2] = []
var _flash := 0.0
var _bow := 0.0
var _target_height := 0.0


func _ready() -> void:
	_home = position.x
	texture_filter = TEXTURE_FILTER_LINEAR
	health.died.connect(_die)
	health.damaged.connect(func(_n: int, _from: Vector2): _flash = 0.09)
	tray.draw.connect(_draw_tray)
	tray.position = palm()


func palm() -> Vector2:
	var hand: Vector2 = HAND[pose]
	return Vector2(hand.x * facing, hand.y + _bow)


func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	_clock += delta
	_flash = maxf(_flash - delta, 0.0)
	elapsed += delta
	match phase:
		Phase.SERVE:
			var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
			if player and not player.get_health().is_dead():
				var diff := player.global_position - global_position
				if absf(diff.x) > 4:
					facing = 1 if diff.x > 0 else -1
				var here := player.global_position.x
				if here >= lane.x and here <= lane.y and absf(diff.x) <= notice \
						and absf(diff.y) < 92 and elapsed >= delay:
					_target_height = clampf(diff.y - 34.0, -76.0, -32.0)
					_change(Phase.WINDUP)
				elif absf(diff.x) > notice:
					position.x = move_toward(position.x, _home + sin(_clock * 1.35) * 11.0, delta * 16.0)
		Phase.WINDUP:
			var f := minf(elapsed / WINDUP, 1.0)
			pose = roundi(8 - 5 * smoothstep(0.0, 0.67, f) + 13 * smoothstep(0.67, 1.0, f))
			_bow = 3.0 * sin(PI * f)
			if f >= 1.0:
				var guest := get_tree().get_first_node_in_group(Player.GROUP) as Player
				if guest and guest.global_position.x >= lane.x and guest.global_position.x <= lane.y:
					_launch()
				else:
					_change(Phase.RECOVER)
		Phase.OUT:
			var f := minf(elapsed / OUT_TIME, 1.0)
			pose = roundi(16 - 8 * smoothstep(0.07, 0.85, f))
			tray.global_position = launch.lerp(turn, sin(f * PI * 0.5))
			if f >= 1.0:
				if get_viewport_rect().has_point(tray.get_global_transform_with_canvas().origin):
					Audio.play(&"tray_return", tray.global_position)
				_change(Phase.BACK)
		Phase.BACK:
			var f := minf(elapsed / BACK_TIME, 1.0)
			pose = roundi(8 + 6 * smoothstep(0.5, 1.0, f))
			tray.global_position = turn.lerp(to_global(palm()), 1.0 - cos(f * PI * 0.5))
			tray.position.y += 21.0 * sin(f * PI)
			_clear_floor()
			if f >= 1.0:
				_change(Phase.RECOVER)
		Phase.RECOVER:
			pose = roundi(14 - 6 * smoothstep(0.0, 0.34, elapsed))
			if elapsed >= RECOVERY:
				_change(Phase.SERVE)
	tray.active = phase == Phase.OUT or phase == Phase.BACK
	if tray.active:
		_trail.push_front(tray.global_position)
		if _trail.size() > 6:
			_trail.pop_back()
	else:
		tray.position = palm()
		_trail.clear()
	tray.queue_redraw()
	queue_redraw()


func _clear_floor() -> void:
	# Um degrau pode entrar sob o aro durante a descida do arco.
	var space := get_world_2d().direct_space_state
	for dx in [-14.0, 0.0, 14.0]:
		var tip := tray.global_position + Vector2(dx, 3)
		var ray := PhysicsRayQueryParameters2D.create(tip - Vector2(0, 26), tip, 1)
		var floor_hit := space.intersect_ray(ray)
		if not floor_hit.is_empty():
			tray.global_position.y = floor_hit.position.y - 3.0


func _launch() -> void:
	Audio.play(&"slash", to_global(palm()))
	launch = to_global(palm())
	turn = Vector2(launch.x + reach * facing, global_position.y + _target_height)
	# Reserve espaço para o aro e o arco de volta junto às paredes.
	var query := PhysicsRayQueryParameters2D.create(launch, turn, 1)
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		var hit: Vector2 = wall.position
		turn = launch.move_toward(hit, maxf(0, launch.distance_to(hit) - 16.0))
	tray.reset_hits()
	tray.global_position = launch
	_change(Phase.OUT)


func _change(next: Phase) -> void:
	phase = next
	elapsed = 0.0


func _die() -> void:
	tray.active = false
	if phase == Phase.OUT or phase == Phase.BACK:
		var scrap := Sprite2D.new()
		scrap.texture = DISC
		scrap.scale = Vector2.ONE * 0.25
		get_parent().add_child(scrap)
		scrap.global_position = tray.global_position
		var fall := scrap.create_tween().set_parallel()
		fall.tween_property(scrap, "position:y", position.y, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(scrap, "rotation", PI, 0.28)
		fall.tween_property(scrap, "modulate:a", 0.0, 0.25)
		fall.chain().tween_callback(scrap.queue_free)
	var effect := EXPLOSION.instantiate() as Node2D
	effect.position = position + Vector2(0, -35)
	get_parent().add_child.call_deferred(effect)
	queue_free()


func _draw_tray() -> void:
	for i in _trail.size():
		var local := tray.to_local(_trail[i])
		tray.draw_rect(Rect2(local.x - 10, local.y - 2, 20, 2), Color("54ffff", 0.48 - i * 0.08))
	if phase == Phase.WINDUP:
		var radius := 4.0 + 13.0 * (1.0 - elapsed / WINDUP)
		tray.draw_arc(Vector2.ZERO, radius, 0, TAU, 24, Color("ffdd78"), 1.4)
	tray.draw_texture_rect(DISC, Rect2(-16, -17.6, 32, 32), false)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.16))
	draw_circle(Vector2.ZERO, 18, Color("03141f", 0.68))
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
	var frame := Rect2((pose % 5) * 328, int(pose / 5) * 328, 328, 328)
	var tint := Color.WHITE * (1.75 if _flash > 0 else 1.0)
	var bob := _bow if phase != Phase.SERVE else 0.55 * sin(_clock * 3.5)
	draw_texture_rect_region(BODY, Rect2(-36, -79 + bob, 82, 82 - bob), frame, tint)
	if phase == Phase.WINDUP:
		draw_line(Vector2(3, -66 + bob), Vector2(7, -68 + bob), Color("ffb530"), 2.5)
