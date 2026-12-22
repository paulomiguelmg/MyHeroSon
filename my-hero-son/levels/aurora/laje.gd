extends StaticBody2D
## O apoio não oscila durante o aviso. Só os pedaços desenhados caem.
enum Phase { INTACT, CRACKING, FALLING, ABSENT, REBUILDING }
const HERO_PLATFORM := 256
const FALL_TIME := 0.85
const RESET_DELAY := 3.5
const BUILD_TIME := 0.4
const DEPTH := 26.0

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
			if _hero.is_on_floor() and absf(foot.y) < 1. and foot.x >= -_width * .5 and foot.x < _width * .5:
				_start(Phase.CRACKING)
			return
		Phase.CRACKING:
			if _time >= _delay:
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


func _start(next: Phase) -> void:
	phase = next
	_time = 0.
	queue_redraw()


func _draw() -> void:
	if phase == Phase.ABSENT:
		return
	var half := _width * .5
	if phase == Phase.REBUILDING:
		var progress := minf(_time / BUILD_TIME, 1.)
		draw_rect(Rect2(-half, 0, _width, DEPTH), Color(.35,.9,1.,.25), false, 1.)
		draw_rect(Rect2(-half, 0, _width*progress, 3), Color("74dcff"))
		return
	var warning := phase == Phase.CRACKING
	var falling := phase == Phase.FALLING
	var blink := warning and sin(_time*35.) > 0.
	var accent := Color("ff6238") if warning else Color("ffbd58")
	if blink:
		accent = Color("fff4bb")
	# Dois cacos com centros de massa separados. A rachadura abre antes do giro.
	for side: int in [-1,1]:
		var motion := Vector2.ZERO
		var angle := 0.
		if warning:
			motion.y = roundf(sin(_time*54.) * side)
			angle = side * _time * .09
		elif falling:
			motion = Vector2(side*29.*_time, (680.+side*_tilt*95.)*_time*_time)
			angle = (side*2.8 + _tilt)*_time
		var center := Vector2(side*half*.5, DEPTH*.5)
		draw_set_transform(center+motion-center.rotated(angle),angle)
		var edge := side*(half-1.)
		var block := PackedVector2Array([Vector2(edge,0),Vector2(-3,0),Vector2(3,8),
			Vector2(-2,13),Vector2(4,20),Vector2(1,DEPTH),Vector2(edge,DEPTH)])
		draw_colored_polygon(block, Color("252e44"))
		draw_polyline(block, Color("0a0e21"), 2.)
		draw_line(Vector2(edge,2),Vector2(-3,2),accent,3.)
		draw_line(Vector2(edge,6),Vector2(-2,6),Color("747486"),2.)
		draw_line(Vector2(edge,21),Vector2(4,21),Color("4a5365"),3.)
		draw_rect(Rect2(edge*.8-2, 13, 3, 3),Color("8f99aa"))
		draw_polyline(PackedVector2Array([Vector2(edge*.55,10),Vector2(edge*.36,15),
			Vector2(edge*.19,10)]),accent,2.)
	if warning or falling:
		draw_set_transform(Vector2.ZERO)
		for i in 8:
			var t := _time if falling else fposmod(_time + i*.061,.44)
			var point := Vector2(sin(19.*i)*(half+42.*t), 23.+(350.+i*65.)*t*t)
			draw_rect(Rect2(point,Vector2(2+i%3,3)),accent if i%3==0 else Color("556b89"))
