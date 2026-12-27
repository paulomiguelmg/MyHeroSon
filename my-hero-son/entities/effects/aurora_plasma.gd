class_name AuroraPlasma
extends Node2D

## Camadas visuais exclusivas do canhão da Forma Base. A parte brilhante
## pode ultrapassar a colisão. Só o Projectile determina se houve impacto.
enum Phase { CHARGE, FLASH, FLIGHT, IMPACT }

const PLASMA := preload("res://entities/effects/aurora_plasma.gdshader")
const HEAT := [Color("fff692"), Color("fff8b5"), Color("a4fbff")]
const FLARE := [Color("ff9920"), Color("ffb51d"), Color("23dfff")]
const DEEP := [Color("e8380d"), Color("db490f"), Color("1234cb")]
const TRAIL_LENGTH := [23.0, 36.0, 64.0]
const CORE_HEIGHT := [4.0, 9.0, 16.0]
const BEAM_SIZE := Vector2(144, 84)
const W := Color.WHITE
const FRAMES_PER_SECOND := 60.0

static var _glow: GradientTexture2D

var phase: Phase
var level: int
var _age: float = 0.0
var _material: ShaderMaterial
var _held: float
var _full_at: float
var _delay: float


func _init(mode: Phase = Phase.CHARGE, strength: int = 0, direction: int = 1) -> void:
	phase = mode
	level = strength
	scale.x = direction
	z_index = 12
	set_process(mode != Phase.CHARGE)
	if _glow == null:
		_glow = _make_glow()
	if mode == Phase.FLIGHT:
		_make_core()


func focus(muzzle: Vector2, facing: int, strength: int, held: float, delay: float, full: float) -> void:
	position = muzzle
	scale = Vector2(facing, 1)
	_held = held
	_delay = delay
	_full_at = full
	level = strength
	queue_redraw()


## O impacto fica na sala após a passagem ou remoção do projétil.
func hit(point: Vector2) -> void:
	var shot := get_parent() as Projectile
	var spark := AuroraPlasma.new(Phase.IMPACT, level, shot.direction)
	spark.top_level = true
	spark.position = point
	shot.get_parent().add_child.call_deferred(spark)


func _process(delta: float) -> void:
	_age += delta * FRAMES_PER_SECOND
	match phase:
		Phase.FLIGHT:
			_material.set_shader_parameter("tick", _age)
			_material.set_shader_parameter("growth", lerpf(0.37, 1.0, smoothstep(0.0, 2.0 + 1.8 * level, _age)))
		Phase.FLASH:
			if _age >= 8 + level * 3:
				queue_free()
		Phase.IMPACT:
			if _age >= 12 + level * 4:
				queue_free()
	queue_redraw()


func _draw() -> void:
	match phase:
		Phase.CHARGE:
			_charge(level, _held)
		Phase.FLASH:
			_release(level, _age)
		Phase.FLIGHT:
			_trail(level, _age)
		Phase.IMPACT:
			_impact(level, _age)


func _make_core() -> void:
	_material = ShaderMaterial.new()
	_material.shader = PLASMA
	_material.set_shader_parameter("level", float(level))
	_material.set_shader_parameter("growth", 0.48)
	_material.set_shader_parameter("heat", HEAT[level])
	_material.set_shader_parameter("flare", FLARE[level])
	_material.set_shader_parameter("deep", DEEP[level])
	var core := ColorRect.new()
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core.size = BEAM_SIZE
	core.position = -BEAM_SIZE * 0.5
	core.material = _material
	core.show_behind_parent = true
	add_child(core)


static func _make_glow() -> GradientTexture2D:
	var col := Gradient.new()
	col.offsets = PackedFloat32Array([0.0, 0.2, 0.46, 0.75, 1.0])
	col.colors = PackedColorArray([W, Color(W, 0.68), Color(W, 0.24), Color(W, 0.058), Color(W, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = col
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 96
	glow.height = 96
	return glow


func _halo(p: Vector2, w: float, h: float, c: Color) -> void:
	draw_texture_rect(_glow, Rect2(p - Vector2(w, h), Vector2(w * 2, h * 2)), false, c)


func _arc(p: Vector2, rx: float, ry: float, a: float, b: float, c: Color, thick: float) -> void:
	var pts := PackedVector2Array()
	for i in 43:
		var phi := lerpf(a, b, float(i) / 42.0)
		pts.append(p + Vector2(rx * cos(phi), ry * sin(phi)))
	draw_polyline(pts, c, thick, true)


func _shard(p: Vector2, d: Vector2, w: float, c: Color) -> void:
	var n := d.normalized().orthogonal() * w
	draw_colored_polygon(PackedVector2Array([p - d * 0.25, p + n, p + d, p - n]), c)


func _trail(k: int, v: float) -> void:
	var length := minf(v * 5.0, TRAIL_LENGTH[k])
	var h: float = CORE_HEIGHT[k]
	if v <= 2.0:
		return
	var back := Vector2(-length * 0.52, 0.0)
	_halo(back, length * 0.61, h * 0.73, Color(FLARE[k], 0.47))
	_shard(Vector2(-h * 0.98, 0), Vector2(-length * 0.88, 0), h * 0.20, Color(HEAT[k], 0.82))
	for n in 6:
		var f := fposmod(v * 0.089 + 0.381966 * n, 1.0)
		var p := Vector2(-(length * 0.74 * f + h * 0.94), sin(n * 4.0 + 1.0) * h * (0.53 + 0.77 * f))
		_shard(p, Vector2(-length * (0.19 + 0.089 * cos(n)), 0.26), 0.51 + 0.2 * k, Color(HEAT[k], sin(f * PI) * 0.96))


func _charge(k: int, t: float) -> void:
	var timer := t * FRAMES_PER_SECOND
	var amount := clampf((t - _delay) / maxf(0.001, _full_at - _delay), 0.0, 1.0)
	var start := smoothstep(_delay - 0.01, _delay + 0.17, t)
	var r := (2.0 + amount * 5.0 + k * 1.1) * (0.98 + 0.07 * cos(timer * 0.67))
	var p := Vector2(r * 0.51, 0)
	var color: Color = FLARE[k]
	var hot: Color = HEAT[k]
	_halo(p, 24.0 + r, 15.0 + r, Color(DEEP[k], 0.48 * start))
	_halo(p, r * 2.5, r * 2.4, Color(color, 0.86 * start))
	for n in (7 + 3 * k):
		var q := fposmod(t * (1.76 + 0.16 * (n%4)) + 0.381966 * n, 1.0)
		var a := 2.3999 * n + 0.67 * q + 0.48 * t
		var distance := (1.0 - q) * (22.0 + (n%3) * 6.0 + amount * 8.0) + r * 0.66
		var delta := Vector2(cos(a), sin(a) * 0.88)
		if delta.x < 0 and delta.y < -0.02:
			delta.x *= 0.34
		var point := p + delta * distance
		var alpha := start * pow(sin(q * PI), 0.65)
		_shard(point, delta.rotated(-0.2) * (3.0 + 3.0 * q), 0.5 + 0.48 * q, Color(hot, alpha))
		draw_circle(point, 0.73, Color(W, alpha), true, -1, true)
	for n in 2:
		var cycle := fposmod(t * (2.3 + amount) + 0.5 * n, 1.0)
		var width := r + 13.0 * (1.0 - cycle)
		var alpha := sin(PI * cycle) * start
		var center := p + Vector2((1.0 - cycle) * 8.0, 0)
		_arc(center, width * 0.42, width, -1.8, 1.8, Color(hot, 0.95 * alpha), 1.3)
		_arc(center, width * 0.42, width, 1.92, 4.36, Color(color, 0.8 * alpha), 0.9)
	if k > 0:
		for n in 2:
			var side := 1 if n==0 else -1
			var points := PackedVector2Array()
			for j in 9:
				var x := j / 8.0
				var noise := sin(j * 2.4 + floorf(timer * 0.55) * 4.136 + n)
				points.append(p + Vector2((x - 0.66) * r * 2.9, (sin(x * PI) * 1.29 + 0.22 * noise) * r * side))
			draw_polyline(points, Color(color, 0.69), 1.6, true)
			draw_polyline(points, Color(W, 0.9), 0.5, true)
	draw_circle(p, r * 0.87, Color(hot, 0.89 * start), true, -1, true)
	draw_circle(p, r * 0.61, Color(W, start), true, -1, true)
	_shard(p, Vector2(1.78 * r, 0), 1.42, Color(W, start))
	if k == 2:
		var f := 0.5 + 0.5 * sin(12.0 * t)
		var elapsed := t - _full_at
		var flash := 1.0 - smoothstep(0.0, 0.20, elapsed)
		_halo(p, 37.0, 24.0, Color(FLARE[2], 0.42 * flash))
		for sign_y: int in [1, -1]:
			_shard(p, Vector2(0.0, sign_y * (r * 1.56 + 15.0 * flash)), 1.34, Color(W, 0.67 + 0.33 * flash))
			var a := (0.1 + 0.23 * f) * sign_y
			_arc(p, r * 1.62 + 9.0 * (1.0 - flash), r * 1.62 + 9.0 * (1.0 - flash), a, a + 1.8 * sign_y, Color(W, flash), 1.1)
			var z := Vector2(3.0, sign_y * (12.0 + f * 2.0))
			_shard(z, Vector2(9.0, -0.85 * sign_y), 0.87, Color("ffe395"))
		_shard(p, Vector2(15.0 + f * 19.0, 0), 0.86, W)
		_arc(p, r * 1.04, r * 1.04, 0, TAU, Color(W, 0.80), 0.72)

func _release(k: int, i: float) -> void:
	var t := clampf((i - 0.8) / (7.0 + k * 3.0), 0.012, 1.0)
	if t >= 1:
		return
	var fade := (1.0 - t)
	var h := (9.0 + k * 11.0) * sqrt(t)
	var tip := Vector2(7.0 * t, 0.0)
	var p := Vector2(-1, 0.0)
	_halo(p, 23.0 + k * 9.0, h * 1.7, Color(FLARE[k], 0.83 * fade))
	var amp := pow(fade, 1.7)
	for j in 9:
		var a := (j - 4) * 0.34
		var d := Vector2.from_angle(a)
		var length := (14.0 + 9.0 * k) * (1.0 - absf(a) * 0.23) * (0.62 + 0.35 * (j % 2))
		_shard(tip + d * length * t * 0.72, d * length * amp, amp * (1.8 + k), Color(HEAT[k], fade))
	draw_circle(tip, fade * (4.0 + k * 3.0), Color(W, fade), true, -1, true)
	for j in 2:
		var b := tip - Vector2(j * 6.0 * t, 0.0)
		var v := h * (1.0 - 0.25 * j)
		_arc(b, v * 0.36, v, -2.17, 2.17, Color(FLARE[k], fade), 3.4 * fade + 0.22)
		_arc(b, v * 0.36, v, -1.86, 1.86, Color(W, sqrt(fade)), 1.42 * fade + 0.24)
	_shard(tip, Vector2(0, h * 1.4), 1.65 * fade, Color(W, fade))
	_shard(tip, Vector2(0, -h * 1.4), 1.65 * fade, Color(W, fade))
	if k == 2:
		for side: int in [-1, 1]:
			_shard(Vector2(-7, 33.0) + Vector2(-10 * t, 0), Vector2(-23 * t, -side * 0.8), 1.0, Color(HEAT[k], 0.82 * fade))


func _impact(k: int, i: float) -> void:
	var t := clampf(i / (12.0 + 4.0 * k), 0.01, 1.0)
	if t >= 1:
		return
	var fade := 1.0 - t
	var strength := 11.0 + k * 13.0
	var dist := strength * (1.0 - fade * fade * fade)
	_halo(Vector2.ZERO, strength * 1.5, strength * 1.66, Color(FLARE[k], fade * 0.77))
	for j in (11 + 4 * k):
		var dir := Vector2.from_angle(j * 2.39996)
		var p := dir * dist * (0.93 + 0.32 * sin(32.0 * j))
		p.y += t * t * 8.0
		var c: Color = HEAT[k] if j % 3 == 0 else Color("ffb352")
		_shard(p, dir * (fade * (0.24 * strength + 4.0) + 0.05), 0.24 + 1.14 * fade, Color(c, sqrt(fade)))
		if j % 3 == 0:
			draw_circle(p, 0.4 + fade, Color(W, fade), true, -1, true)
	var r := strength * 0.86 * sqrt(t)
	for j in 3:
		var a := j * TAU / 3.0 + t * 0.63
		_arc(Vector2.ZERO, r * 0.76, r, a, a + 1.84 * fade, Color(HEAT[k], fade), 0.43 + 2.7 * fade * fade)
	var v := pow(fade, 4.0) * strength
	draw_circle(Vector2.ZERO, v * 0.72, Color(W, fade), true, -1, true)
	for j in 6:
		_shard(Vector2.ZERO, Vector2.from_angle(0.31 + j * PI / 3.0) * (1.7 * v + 0.001), 0.02 + 0.22 * v, Color(W, fade))
