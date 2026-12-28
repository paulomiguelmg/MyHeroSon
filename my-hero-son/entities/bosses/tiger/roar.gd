extends Node2D
## Preso à parede, o Tigre fixa uma faixa do piso ao inspirar.
## O núcleo branco e a área de dano seguem o mesmo segmento.
const CHARGE := .62
const COOL := .18
const CORE := 8.0
var hitbox := HitboxComponent.new()
var _shape := RectangleShape2D.new()
var mouth := Vector2.ZERO
var impact := Vector2.ZERO
var aperture := 0.0
var _start := Vector2.ZERO
var _end := Vector2.ZERO
var _sweep := 0.0
var _time := 0.0


func _ready() -> void:
	hide()
	z_index = 2
	hitbox.active = false
	hitbox.collision_layer = 16
	hitbox.collision_mask = 32
	hitbox.damage = 2
	var collider := CollisionShape2D.new()
	collider.shape = _shape
	hitbox.add_child(collider)
	add_child(hitbox)


func prepare(boss: BossTiger, floor_y: float, span: float, short: bool) -> float:
	var width := minf(228.0 if short else 300.0, span - 150.0)
	# O começo fica a um dash do herói. A faixa restante fecha o caminho oposto.
	var lead := 68.0 if short else width - 72.0
	var near := clampf(boss.distance_to_target() - lead, 110.0, span - width - 30.0)
	_start = Vector2(near * boss.facing, floor_y - global_position.y)
	_end = _start + Vector2(width * boss.facing, 0)
	if not short:
		var far := _end
		_end = _start
		_start = far
	_sweep = .48 if short else .64
	hitbox.reset_hits()
	show()
	advance(0.0)
	Audio.play(&"boss_roar", global_position)
	return CHARGE + _sweep + COOL


func advance(time: float) -> void:
	_time = time
	var u := clampf((time - CHARGE) / _sweep, 0.0, 1.0)
	impact = _start.lerp(_end, u)
	aperture = smoothstep(0.0, CHARGE * .78, time) * (1.0 - smoothstep(0.0, COOL, time - CHARGE - _sweep))
	var firing := time >= CHARGE and time < CHARGE + _sweep
	if firing and not hitbox.active:
		Audio.play(&"scream_large", to_global(mouth))
	hitbox.active = firing


func align(motion: Node2D) -> void:
	mouth = to_local(motion.to_global(motion.muzzle_point()))
	var axis := impact - mouth
	hitbox.position = mouth + axis * .5
	hitbox.rotation = axis.angle()
	_shape.size = Vector2(axis.length(), CORE)
	queue_redraw()


func stop() -> void:
	hide()
	hitbox.active = false
	aperture = 0.0


func _draw() -> void:
	var fire := Color("ff8423")
	var hot := Color("fff3ae")
	var pulse := sin(_time * 73.0)
	if hitbox.active:
		var flare := mouth + mouth.direction_to(impact) * 10.0
		draw_line(flare, impact, Color(1, .22, .04, .22), 26 + pulse * 3, true)
		draw_line(mouth.lerp(flare, .6), impact, Color("f44716"), 14 + pulse, true)
		draw_line(mouth.lerp(flare, .4), impact, Color("ffb928"), 11, true)
		draw_line(mouth, impact, hot, CORE, true)
		draw_line(mouth, impact, Color.WHITE, 4, true)
		for i in 9:
			var t := fposmod(_time * 5.0 + i * .27, 1.0)
			var ray := Vector2.from_angle(-.22 - i * .34) * (22 + i % 3 * 7)
			draw_line(impact + ray * t * .6, impact + ray * t, hot if i % 2 else fire, 2.4 * (1 - t), true)
		draw_circle(impact, 7 + pulse, Color.WHITE)
	elif _time < CHARGE:
		for i in 6:
			var angle := i * TAU / 6 + _time * 3
			var spark := Vector2.from_angle(angle) * (25.0 - aperture * 14)
			draw_line(mouth + spark, mouth + spark * .76, hot, aperture * 1.6, true)
	draw_circle(mouth, (8 + pulse) * aperture, Color(1, .29, .01, .36))
	if not hitbox.active:
		draw_circle(mouth, 4 * aperture, fire)
		draw_circle(mouth, 2.8 * aperture, Color.WHITE)
