extends CasinoUnit

enum Roll { IDLE, SPIN, FIRE, REST, ARMED, SCRAP }
const BODY = preload("res://assets/sprites/jungle_royale/jackpot.png")
const RADIUS := 88.0
const COUNTDOWN := 1.2
const PULSES := 3
const FIRST_STOP := 0.21
const SECOND_STOP := 0.40
const STOP_LEAD := 0.01
const COUNTDOWN_GROUP := &"casino_countdown"
const CENTER := Vector2(0,-32)
@export var sequence := PackedInt32Array([253,777])
var state := Roll.IDLE
var rolls := 0
var elapsed := 0.0
var result := 0
var sent := 0
var facing := -1
var chained := false
var font := SystemFont.new()
@onready var _barrier: StaticBody2D = $Barrier

func _ready() -> void:
	super._ready()
	font.font_names = PackedStringArray(["Georgia"])
	font.font_weight = 800

func _die() -> void:
	_barrier.collision_layer = 0
	super._die()

func _change(next: Roll) -> void:
	if state == Roll.ARMED:
		remove_from_group(COUNTDOWN_GROUP)
	state = next
	elapsed = 0
	if state == Roll.ARMED:
		add_to_group(COUNTDOWN_GROUP)
		_sound(&"jackpot_pulse")


func _sound(id: StringName) -> void:
	if in_view() and is_instance_valid(hero) and not hero.get_health().is_dead():
		Audio.play(id, global_position + CENTER, 0.0)


func _spin_duration() -> float:
	return 0.94 if result >= 770 and result < 780 else 0.6


func _stop_at(index: int) -> float:
	match index:
		0: return FIRST_STOP
		1: return SECOND_STOP
		_: return _spin_duration() - STOP_LEAD

func _spin(chain: bool = false) -> void:
	chained = chain
	result = 777 if chain else sequence[mini(rolls, sequence.size()-1)]
	rolls += 1
	_change(Roll.SPIN)

func _physics_process(delta: float) -> void:
	elapsed += delta
	match state:
		Roll.IDLE:
			if can_start(255, 110):
				_spin()
			else:
				return
		Roll.SPIN:
			for i in 3:
				var at := _stop_at(i)
				if elapsed - delta < at and elapsed >= at:
					_sound(&"reel_stop")
			if elapsed >= _spin_duration():
				if result == 777:
					health.invulnerable = true
					hurt.shielded = true
					_change(Roll.ARMED)
				else:
					facing = 1 if hero.global_position.x > global_position.x else -1
					sent = 0
					_change(Roll.FIRE)
		Roll.FIRE:
			if elapsed >= sent * 0.18:
				if in_view():
					var bolt := CasinoBolt.new(facing, false)
					bolt.position = position + Vector2(0, -19)
					get_parent().add_child(bolt)
				sent += 1
				if sent == 3:
					_change(Roll.REST)
		Roll.REST:
			if elapsed >= 1.0:
				_change(Roll.IDLE)
		Roll.ARMED:
			if elapsed >= COUNTDOWN:
				_explode()
			elif floori(elapsed * PULSES / COUNTDOWN) > floori((elapsed - delta) * PULSES / COUNTDOWN):
				_sound(&"jackpot_pulse")
		Roll.SCRAP:
			if elapsed > 0.48:
				set_physics_process(false)
	queue_redraw()

func _inside(target: Vector2) -> bool:
	var origin := global_position + CENTER
	if origin.distance_squared_to(target) > RADIUS * RADIUS:
		return false
	var ray := PhysicsRayQueryParameters2D.create(origin, target, 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _explode() -> void:
	_change(Roll.SCRAP)
	_barrier.collision_layer = 0
	hurt.set_deferred("monitorable", false)
	_sound(&"enemy_explode")
	if is_instance_valid(hero) and in_view() and _inside(hero.global_position - Vector2(0, 28)):
		strike(3)
	# Só os participantes desta pista. Uma consulta por entidade, mesmo com várias formas.
	for unit in get_parent().get_children():
		if unit == self or unit.is_queued_for_deletion():
			continue
		if unit is CasinoUnit and _inside(unit.hurt.global_position):
			unit.blast(chained)
		elif unit is CasinoWaiter and _inside(unit.global_position - Vector2(0,36)):
			unit.health.take_damage(5, global_position)
		elif unit is JungleSpitter and _inside(unit.hurtbox.global_position):
			unit.health.take_damage(5, global_position)
	var effect := BURST.instantiate() as Node2D
	effect.position = position + CENTER
	get_parent().add_child(effect)

func blast(relayed: bool) -> void:
	if not relayed and state != Roll.ARMED and state != Roll.SCRAP and not chained and in_view():
		_spin(true)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.16))
	draw_circle(Vector2.ZERO, 31, Color("031225b0"))
	draw_set_transform(Vector2.ZERO)
	if state == Roll.SCRAP:
		draw_texture_rect_region(BODY, Rect2(-36,-14,72,15), Rect2(0,309,384,75), Color("65505a"))
		var u := clampf(elapsed / 0.48, 0, 1)
		for i in 12:
			var offset := Vector2.from_angle(i * TAU / 12) * (20 + 66*u)
			var point := CENTER + offset + Vector2(0, u*u*44)
			point.y = minf(point.y, -2)
			draw_circle(point, 4*(1-u), Color("ffc960"))
		return
	_backlight()
	var armed := state == Roll.ARMED
	if armed:
		var fraction := elapsed / COUNTDOWN
		var pulse := fmod(fraction * PULSES, 1.0)
		draw_circle(CENTER, RADIUS, Color("fc3824", 0.09 + pulse * 0.12))
		draw_arc(CENTER, RADIUS, 0, TAU, 96, Color("ffb552"), 1.5, true)
		draw_arc(CENTER, RADIUS*(1-pulse), 0, TAU, 80, Color("ffe1a0", 1-pulse), 2, true)
	var shake := sin(elapsed * 51) * 1.3 if armed else 0.0
	var tilt := sin(elapsed * 11)*0.05 if state == Roll.SPIN else 0.0
	draw_set_transform(Vector2(shake,0), tilt)
	# A manivela gira no encaixe lateral do gabinete.
	var pivot := Vector2(33,-44)
	var pull := sin(PI * minf(elapsed / 0.42, 1.0)) if state == Roll.SPIN else 0.0
	draw_set_transform(Vector2(shake,0)+pivot.rotated(tilt), tilt + pull * 1.29)
	draw_texture_rect_region(BODY, Rect2(-2,-23,19,41), Rect2(304,67,80,184))
	draw_set_transform(Vector2(shake,0), tilt)
	draw_texture_rect_region(BODY, Rect2(-36,-82,68,86), Rect2(0,0,304,384))
	_marquee(armed)
	for i in 3:
		if result == 0:
			var p := Vector2(-9+13*i,-43)
			draw_colored_polygon([p+Vector2(0,-5),p+Vector2(4,0),p+Vector2(0,5),p+Vector2(-4,0)],Color("ae2040"))
			continue
		var digit := str(result)[i]
		if state == Roll.SPIN and elapsed < _stop_at(i):
			digit = str((i*3 + int(elapsed*29))%9+1)
			if i == 2 and digit == "7" and result != 777:
				digit = "8"
		draw_string(font, Vector2(-14 + 13*i, -37), digit, HORIZONTAL_ALIGNMENT_CENTER, 11, 14,
			Color("cf1028") if digit == "7" else Color("541933"))

func _marquee(armed: bool) -> void:
	# Letreiro preso ao gabinete. A coroa e os soquetes só existem na máquina de combate.
	var trim := Color("ffedaa")
	var enamel := Color("8d1235") if armed else Color("082d32")
	for x in [-21,21]:
		draw_line(Vector2(x,-74),Vector2(x,-61),Color("542531"),4.5)
		draw_line(Vector2(x,-74),Vector2(x,-61),Color("edb657"),2.2)
	var plate := PackedVector2Array([Vector2(-39,-85),Vector2(-33,-85),Vector2(-29,-90),
		Vector2(29,-90),Vector2(33,-85),Vector2(39,-85),Vector2(39,-75),
		Vector2(33,-75),Vector2(29,-70),Vector2(-29,-70),Vector2(-33,-75),
		Vector2(-39,-75),Vector2(-39,-85)])
	draw_colored_polygon(plate, enamel)
	draw_polyline(plate,Color("220e1e"),5,true)
	draw_polyline(plate,Color("cd7631"),3,true)
	draw_polyline(plate,trim,1.1,true)
	var crown := PackedVector2Array([Vector2(-12,-91),Vector2(-15,-101),Vector2(-6,-96),
		Vector2(0,-105),Vector2(6,-96),Vector2(15,-101),Vector2(12,-91),Vector2(-12,-91)])
	draw_colored_polygon(crown,Color("ec8a1e"))
	draw_polyline(crown,Color("592129"),3,true)
	draw_polyline(crown,trim,1.4,true)
	draw_colored_polygon([Vector2(0,-101),Vector2(3,-97),Vector2(0,-93),Vector2(-3,-97)],Color("cf1540"))
	draw_string(font,Vector2(-31,-76),"JACKPOT",HORIZONTAL_ALIGNMENT_CENTER,62,11,Color("ffefab"))
	for side: int in [-1,1]:
		draw_circle(Vector2(side*35,-80),2.2,Color("fff5b4"))
		for j in 6:
			var p := Vector2(side*27.7 + 3, -57 + j*5)
			var lit := armed or state == Roll.IDLE or (j+int(elapsed*11))%3 != 0
			draw_circle(p,2.1,Color("652132"))
			draw_circle(p,1.55,Color("fff6b4") if lit else Color("aa591b"))
		draw_line(Vector2(side*21+3,-57),Vector2(side*21+3,-31),Color("ffbd53"),1.3)

func _backlight() -> void:
	draw_set_transform(Vector2(0,-52),0,Vector2(0.81,1))
	for i in 14:
		draw_circle(Vector2.ZERO,79-i*3,Color("ffb438",0.028))
	draw_set_transform(Vector2.ZERO)
