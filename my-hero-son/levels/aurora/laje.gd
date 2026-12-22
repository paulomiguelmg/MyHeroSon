extends StaticBody2D
## O apoio não oscila durante o aviso. Só os pedaços desenhados caem.
enum Phase { INTACT, CRACKING, FALLING, ABSENT, REBUILDING }
const ROAD := preload("pista.gd")
const DUST := preload("res://entities/effects/dust_puff_frames.tres")
const HERO_PLATFORM := 256
const FALL_TIME := 0.85
const RESET_DELAY := 3.5
const BUILD_TIME := 0.4
const DEPTH := 26.0

var vehicle_only := false
var phase := Phase.INTACT
var _width: float
var _delay: float
var _tilt: float
var _time := 0.0
var _hero: Player
var _shape := CollisionShape2D.new()


func setup(hero: Player, width: float, delay: float, index: int) -> void:
	_hero = hero
	_width = width
	_delay = delay
	_tilt = -1. if index % 2 else 1.
	collision_layer = HERO_PLATFORM
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, DEPTH)
	_shape.shape = rect
	_shape.position.y = DEPTH / 2.
	_shape.one_way_collision = true
	add_child(_shape)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_hero):
		return
	var foot := to_local(_hero.global_position)
	_time += delta
	match phase:
		Phase.INTACT:
			if not vehicle_only and _hero.is_on_floor() and absf(foot.y) < 1. and foot.x >= -_width * .5 and foot.x < _width * .5:
				_start(Phase.CRACKING)
			return
		Phase.CRACKING:
			if _time >= _delay or is_equal_approx(_time, _delay):
				_shape.disabled = true
				Audio.play(&"block_break", global_position)
				_start(Phase.FALLING)
		Phase.FALLING:
			if _time >= FALL_TIME:
				_start(Phase.ABSENT)
		Phase.ABSENT:
			if _time >= RESET_DELAY:
				_start(Phase.REBUILDING)
			return
		Phase.REBUILDING:
			# Só restaurar a colisão quando o corpo estiver fora da peça.
			if _time >= BUILD_TIME and (absf(foot.x) > _width/2. + _hero.form.body_size.x/2.
					or foot.y < -1. or foot.y > DEPTH + _hero.form.body_size.y):
				_shape.disabled = false
				_start(Phase.INTACT)
	queue_redraw()


func buckle() -> void:
	if phase == Phase.INTACT:
		_start(Phase.CRACKING)


func _start(next: Phase) -> void:
	phase = next
	_time = 0.
	queue_redraw()


func _draw() -> void:
	if phase == Phase.ABSENT:
		return
	var x := roundi(position.x - _width * .5)
	var length := roundi(position.x + _width * .5) - x
	var origin := Vector2(x-position.x, 0.)
	draw_set_transform(origin)
	if phase == Phase.REBUILDING:
		var progress := minf(_time / BUILD_TIME, 1.)
		draw_rect(Rect2(0, 0, length, DEPTH), Color(.35,.9,1.,.25), false, 1.)
		draw_rect(Rect2(0, 0, length*progress, 3), Color("74dcff"))
		return
	# Uma fissura irregular por peça. A mesma fratura determina a separação.
	var split := roundi(length * .5) + posmod(x*13,19) - 9
	var growth := clampf(_time / _delay, 0., 1.) if phase == Phase.CRACKING else 0.
	if phase == Phase.FALLING:
		_fragments(origin, x, length, split)
	else:
		ROAD.draw_section(self, x, length)
		_crack(split, growth)
	if phase == Phase.CRACKING or phase == Phase.FALLING:
		draw_set_transform(origin)
		_dust(split, growth)


func _crack(split: int, growth: float) -> void:
	var start := Vector2(split, 0)
	var skew := _tilt * (3. + posmod(split,4))
	var crack := PackedVector2Array([start, start + Vector2(skew,5), start + Vector2(-2,10),
			start + Vector2(skew,13), start + Vector2(-skew,20), start + Vector2(1,27)])
	var count := 3 + mini(3, int(growth * 5.))
	var rim := Color("77869d").lerp(Color("b4c4d6"),growth)
	var dark := Color("070c19")
	for i in range(1,count):
		var offset := Vector2(1. + floorf(growth*2.),0)
		draw_line(crack[i-1]+offset,crack[i]+offset,rim,1.)
		draw_line(crack[i-1],crack[i],dark,1.+floorf(growth*3.))
	var branch := crack[2] + Vector2(-8*_tilt,-4)
	draw_line(crack[2],branch,dark,1.)
	if growth > 0.:
		draw_line(branch,branch+Vector2(-9*_tilt,7)*growth,dark,2.)
		draw_line(crack[1],crack[1]+Vector2(14*_tilt,6)*growth,dark,2.)
	if growth > .55:
		draw_line(crack[4],crack[4]+Vector2(14*_tilt,4),dark,2.)
		draw_line(start-Vector2(5,0),start+Vector2(5,0),dark,3.)


func _fragments(origin: Vector2, x: int, length: int, split: int) -> void:
	for side: int in [-1,1]:
		var begin := 0 if side == -1 else split
		var size := split if side == -1 else length - split
		var motion := Vector2(side*(2.+29.*_time), (680.+side*_tilt*95.)*_time*_time)
		var angle := (side*2.8 + _tilt)*_time
		var center := Vector2(size*.5, DEPTH*.5)
		draw_set_transform(origin + Vector2(begin,0) + center + motion - center.rotated(angle),angle)
		ROAD.draw_section(self, x + begin, size)
		var edge := Vector2(split-begin,0)
		draw_colored_polygon(PackedVector2Array([edge,edge+Vector2(side*4,7),
				edge+Vector2(side,13),edge+Vector2(side*4,21),edge+Vector2(0,27)]),Color("334057"))


func _dust(split: int, growth: float) -> void:
	var falling := phase == Phase.FALLING
	# A primeira nuvem atravessa a troca de fase sem recomeçar.
	var since_break := _time if falling else _time - _delay
	_puff(Vector2(split, DEPTH), since_break + _delay * .55, Vector2(_tilt * 7., 5.), 14., .38)
	if falling:
		for side: int in [-1, 1]:
			# O fragmento que cai mais rápido levanta pó primeiro.
			var faster := side == _tilt
			var delay := 0. if faster else .045
			var drift := side * (17. if faster else 12.)
			_puff(Vector2(split, 8), _time - delay, Vector2(drift, -8.), 25., .70)
			_puff(Vector2(split, 16), _time - .08 + delay, Vector2(drift * .54, 15.), 30., .53)
			var edge := Vector2(_width * (.5 + side * .46), 12)
			_puff(edge, _time - .02 - delay, Vector2(-side * 6., -5.), 15., .46)

	# Os detritos pesados continuam a cair enquanto o pó se dissipa.
	for i in 12:
		if not falling and i > 2 + growth * 9.:
			break
		var t := _time if falling else fposmod(_time + i*.061,.36)
		var spread := 7. + 36.*t if falling else 3. + 12.*growth
		var point := Vector2(split + sin(19.*i)*spread, 24.+(330.+i*52.)*t*t)
		var size := 2 + i%3 if falling else 1 + i%2
		draw_rect(Rect2(point.floor(),Vector2(size,size+1)),Color("a6b5c9") if i%3==0 else Color("4c6382"))


func _puff(source: Vector2, age: float, drift: Vector2, size: float, opacity: float) -> void:
	const LIFETIME := .46
	if age < 0. or age >= LIFETIME:
		return
	var t := age / LIFETIME
	var frame := int(t * DUST.get_frame_count(&"default"))
	var texture := DUST.get_frame_texture(&"default", frame)
	# O jato perde velocidade no ar. Manter o desenho alinhado à grade de pixels.
	var center := source + drift * (1. - (1. - t) * (1. - t))
	var rect := Rect2((center - Vector2.ONE * size * .5).round(), Vector2.ONE * size)
	var alpha := opacity * smoothstep(0., .12, t) * (1. - smoothstep(.35, 1., t))
	draw_texture_rect(texture, rect, false, Color(Color.WHITE, alpha))
