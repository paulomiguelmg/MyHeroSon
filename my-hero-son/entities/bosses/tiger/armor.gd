extends Node2D
## Atlas desenhado a 3×. Cada placa gira no próprio pivô, sem esticar a arte.
## Coordenadas locais com o chão em y=0 e o focinho à direita.
const ATLAS := preload("res://entities/bosses/tiger/ferro.svg")
const SHADE := Color(.66, .64, .74)
const WHITE := Color.WHITE
const CLAW := Color("ffe791")
const ZERO := Vector2.ZERO

var time := 0.0
var stride := 0.0
var low := 0.0
var lift := 0.0
var weight := 0.0
var angle := 0.0
var hip := Vector2(-6, -53)
var chest := Vector2(0, -86)
var head := Vector2(12, -97)
var feet: Array[Vector2] = [Vector2(17, -9), Vector2(-22, -9)]
var wrists: Array[Vector2] = [Vector2(28, -51), Vector2(-15, -48)]
var claws: Array[float] = [0.9, 1.1]
var near_wall := 0.0
var tuck := 0.0
var link := 0.0
var flight := 0.0
var touchdown := 0.0
var floor_probe := KinematicCollision2D.new()
var running := 0.0
var brace_time := 0.0
var wall_fold := 0.0
var wall_tail := 0.0
var paw_angle: Array[float] = [0., 0.]
var trails: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
var flare := 0.0
var barrel := 0.0
var warn := 0.0
var tilt := 0.0
var swing := 0.0
var cross := false
var leading := 1
var landing := 0.0
var was_air := false

@onready var boss: BossTiger = get_parent().get_parent()
@onready var clock: AnimatedSprite2D = $"../Sprite"


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# O SpriteFrames fornece o relógio das transições antigas e a prévia no editor.
	clock.self_modulate.a = 0.0


func advance(delta: float) -> void:
	time += delta
	var pose := clock.animation
	var phase := (clock.frame + clock.frame_progress) / clock.sprite_frames.get_frame_count(pose)
	var run := pose == &"run"
	var air := pose == &"leap"
	var wall := boss.braced
	if run and running == 0.:
		stride = .065
	running = move_toward(running, float(run), delta * 9.)
	touchdown = 0.
	if air and not wall and boss.velocity.y >= 0.:
		# Antecipar o chão só na descida. test_move não desloca a colisão.
		if boss.test_move(boss.global_transform, Vector2(0., 78.), floor_probe):
			touchdown = 1. - smoothstep(5., 78., floor_probe.get_travel().y)
	flight = move_toward(flight, float(air) - touchdown, delta * 14.)
	brace_time = brace_time + delta if wall else 0.
	# O corpo encolhe até o eixo da virada, comprime e então se abre.
	wall_fold = 1. - smoothstep(.0, .12, brace_time) if wall else tuck
	wall_tail = move_toward(wall_tail, maxf(tuck, float(wall)), delta * 11.)
	if run:
		stride = fposmod(stride + absf(boss.get_position_delta().x) / boss.run_stride, 1.0)
	if was_air and not air:
		landing = 1.0
	was_air = air
	landing = move_toward(landing, 0.0, delta * 6.5)
	flare = move_toward(flare, 0.0, delta * 10.0)
	warn = move_toward(warn, float(boss.warning), delta * 9.0)
	barrel = move_toward(barrel, float(boss.aiming), delta * 5.0)
	near_wall = move_toward(near_wall, float(wall), delta * 10.)
	var fold := 0.0
	match pose:
		&"drop", &"collapse":
			fold = smoothstep(0., .92, phase)
		&"recover", &"stand_up":
			fold = 1.0 - smoothstep(.05, 1., phase)
		&"stomp_slam":
			fold = smoothstep(0., 1., phase)
		&"turn":
			fold = sin(phase * PI) * .48
		&"run", &"leap", &"crouch":
			fold = 1.0
	low = move_toward(low, fold, delta * 10.0)
	var raise_arms := 0.
	match pose:
		&"stomp_rise":
			raise_arms = smoothstep(0., 1., phase)
		&"stomp_hold":
			raise_arms = 1.0
		&"stomp_slam":
			raise_arms = 1.0 - phase
	lift = move_toward(lift, raise_arms, delta * 10.)
	var wind := 0.0
	swing = boss.cut_progress
	leading = boss.cut_hand
	cross = boss.cross_cut
	if swing < 0.0:
		if pose == &"claw_windup":
			wind = smoothstep(0., 1., phase)
		elif pose == &"claw_strike":
			swing = phase
		elif pose == &"claw_recover":
			swing = 1.0 + phase
	var stroke := clampf(swing, 0., 1.)
	var slash := sin(stroke * PI)
	var finish := smoothstep(.5, 1., stroke) * (1. - smoothstep(1., 1.8, swing))
	# A primeira garra desce, a outra ergue o peito, as duas fecham em X.
	var windup := wind
	var push := 0.
	var sink := 0.
	if swing >= 0.:
		if cross:
			var drive := smoothstep(0., 1., stroke)
			windup = 1. - drive
			sink = 5. * windup + 7. * finish
			push = .58 * drive * (1. - smoothstep(1., 1.85, swing))
			slash = drive * (1. - smoothstep(1., 1.85, swing))
		elif leading == 1:
			windup = 1. - smoothstep(0., .5, stroke)
			sink = 8. * finish
			push = .41 * slash + finish * lerpf(.32, .13, link)
		else:
			sink = 8. * (1. - smoothstep(0., .72, stroke)) + 5. * link
			windup = link
			push = .13 * (1. - stroke) + .32 * slash - .17 * finish * (1. - link)
	var breath := sin(time * 4.4)
	var cycle := stride * TAU
	var flex := sin(cycle - .65) * running
	var recoil := flare * barrel
	var back := 1.0 - near_wall
	var crouch := low * back
	var target := Vector2(
		-6 - 12 * crouch + 8 * slash - 4 * windup - 3 * flex,
		-53 + 12 * crouch + 7 * barrel + 4 * flex + breath - 5 * lift + 6 * landing + sink
	)
	var vertical := clampf(boss.velocity.y / 1150., -.42, .45)
	var coil := maxf(near_wall, wall_fold)
	var airborne_hip := Vector2(-15, -32 - vertical * 13.).lerp(Vector2(-10, -23), coil)
	target = target.lerp(airborne_hip, flight)
	hip = hip.lerp(target, minf(delta * 28, 1.0))
	var lean := .21 + 1.08 * crouch + push - .24 * windup - .27 * lift + .07 * barrel
	lean += .16 * cos(cycle - .4) * running + landing * .16
	var leap := lerpf(1.53 + vertical, .5, near_wall)
	angle = lerpf(lean, lerpf(leap, .03, wall_fold), flight)
	chest = hip + Vector2(0, -34).rotated(angle) + Vector2(-recoil * 3, breath + 2 * flex)
	tilt = lerpf(.04 + .24 * push - lift * .39 + crouch * .09 + flex * .08, vertical * (1. - coil), flight)
	head = chest + Vector2(11 + 5 * crouch, -16 + 7 * crouch - 3 * lift + breath * .6)
	head.x = lerpf(head.x, 0., wall_fold)
	weight = flex
	for i in 2:
		_solve_paws(i, wind, run, air, delta)
		_record_tip(i)
	position = clock.position - boss._sprite_base_position
	queue_redraw()


## A pata apoiada viaja para trás exatamente a distância percorrida pelo corpo.
func _gait(t: float, center: float, height: float) -> Vector2:
	const STANCE := .28
	var reach := boss.run_stride * STANCE * .5
	t = fposmod(t, 1.0)
	if t < STANCE:
		return Vector2(center + reach - boss.run_stride * t, -9)
	var u := (t - STANCE) / (1. - STANCE)
	return Vector2(center - reach * cos(u * PI), -9 - height * sin(u * PI))


func _solve_paws(i: int, wind: float, run: bool, air: bool, dt: float) -> void:
	var side := 1.0 if i == 0 else -1.0
	var foot := Vector2(20 * side - 2, -9)
	var hand := chest + Vector2(6 + side * 23, 35 + side * 2 * sin(time * 4.4))
	var curl := 1.15 - side * .17
	var blend := low
	if clock.animation == &"turn":
		blend = 0.
	foot.x = lerpf(foot.x, -24 + side * 10, blend)
	hand = hand.lerp(Vector2(21 + side * 9, -9), blend)
	curl = lerpf(curl, .52, blend)
	if run:
		# A arrancada já tem as traseiras apoiadas. Interpolar essas patas
		# deslocaria o ponto de contato enquanto o corpo acelera.
		foot = _gait(stride + i * .17, -24 + side * 4., 14.)
		hand = hand.lerp(_gait(stride + .51 + i * .16, 20 + side * 5., 15.), running)
	elif air:
		var reach := Vector2(-39 + side * 9, 10 + side * 8).rotated(tilt)
		foot = foot.lerp(hip + reach, flight)
		hand = hand.lerp(chest + Vector2(38 + side * 7, 14 + side * 6).rotated(tilt), flight)
		curl = lerpf(curl, lerpf(tilt + .14, .9, near_wall), flight)
		foot = foot.lerp(Vector2(-19, -24 + side * 11), near_wall)
		hand = hand.lerp(chest + Vector2(22 + side * 7, 23 + side * 8), near_wall)
		foot = foot.lerp(Vector2(-3, -18 + side * 10), wall_fold)
		hand = hand.lerp(Vector2(1 + side * 2, -30 + side * 6), wall_fold)
		curl = lerpf(curl, 1.43, wall_fold)
	elif lift > 0.:
		hand = hand.lerp(chest + Vector2(18 + side * 22, -40), lift)
		hand.x += (16. if i == 0 else 30.) * sin(lift * PI)
		curl = lerpf(curl, -1.35 + side * .18, lift)
	elif wind > 0. or swing >= 0.:
		var t := smoothstep(0., 1., swing)
		var recovery := smoothstep(1., 2., swing)
		var cut := 2 if cross else (1 - leading)
		var pose := _cut_pose(i, cut, t)
		if link > 0.:
			pose = pose.lerp(_cut_pose(i, cut + 1, 0.), link)
		var amount := wind if swing < 0. else 1. - recovery
		hand = hand.lerp(chest + Vector2(pose.x, pose.y), amount)
		if i == 1 and (wind > 0. or cross):
			# Contorna o ombro ao erguer a garra e ao baixar a guarda.
			hand.x += 28. * sin(amount * PI)
		curl = lerp_angle(curl, pose.z, amount)
		foot.x += side * 5 * amount
	if barrel > 0.:
		hand = hand.lerp(Vector2(15 - 4 * flare, -39 + 4 * side), barrel)
		curl = lerpf(curl, 0., barrel)
		foot.x += 5 * side * barrel
	# Não deixar a ponta da garra atravessar o piso durante a recuperação.
	if not air and not run and blend < .65:
		hand.y = minf(hand.y, -10. - 30. * maxf(0., sin(curl)))
	var rate := 1.0 if run else minf(1., dt * (40. if swing >= 0. or air else 24.))
	feet[i] = feet[i].lerp(foot, rate)
	wrists[i] = wrists[i].lerp(hand, rate)
	if touchdown > .98:
		feet[i].y = -9.
		wrists[i].y = -9.
	claws[i] = lerp_angle(claws[i], curl, rate)
	var pitch := minf(.72, maxf(0., -feet[i].y - 9) * .028)
	paw_angle[i] = lerpf(pitch, PI * .5, near_wall)


## Posição em relação ao peito e rotação da garra. O braço livre prepara
## o próximo corte enquanto o outro ainda conclui o seu.
func _cut_pose(i: int, cut: int, t: float) -> Vector3:
	var side := 1. if i == 0 else -1.
	if cut == 2:
		var sweep := side * (2. * t - 1.)
		return Vector3(23. + 13. * t, 5. + sweep * 28., .07 + sweep * .69)
	if i == cut:
		if cut == 0:
			return Vector3(32., 18., .34).lerp(Vector3(18., 36., 1.1), t)
		return Vector3(8., 34., 1.23).lerp(Vector3(17., 30., .87), t)
	var arc := lerpf(-1.26, 1.21, t) if cut == 0 else lerpf(1.21, -1.0, t)
	return Vector3(cos(arc) * 43., sin(arc) * 40., arc)


## Junta de dois ossos. O joelho dobra para a frente e o cotovelo para trás.
func _joint(a: Vector2, b: Vector2, length: float, bend: float) -> Vector2:
	var axis := b - a
	var h := sqrt(maxf(0., length * length - axis.length_squared() * .25))
	return (a + b) * .5 + axis.normalized().orthogonal() * h * bend


func _plate(src: Rect2, pivot: Vector2, at: Vector2, rot: float, tint := WHITE, size := 1.) -> void:
	draw_set_transform(at, rot, Vector2.ONE * size)
	draw_texture_rect_region(
		ATLAS, Rect2(-pivot, src.size), Rect2(src.position * 3, src.size * 3), tint
	)


func _bone(x: int, a: Vector2, b: Vector2, tint: Color) -> void:
	var w := 26 if x == 64 else 30
	_plate(
		Rect2(x, 68, w, 48), Vector2(w * .5, 10 + int(x == 0)), a, (b - a).angle() - PI * .5, tint
	)


func _leg(i: int, tint: Color) -> void:
	var root := hip + Vector2(6 if i == 0 else -6, 0)
	var end: Vector2 = feet[i]
	var knee := _joint(root, end, 28., 1.)
	if boss.is_on_floor():
		knee.y = minf(knee.y, -15.)
	_bone(32, knee, end, tint)
	_bone(0, root, knee, tint)
	_plate(
		Rect2(125, 68, 38, 32),
		Vector2(12, 18),
		end,
		paw_angle[i],
		tint
	)


func _arm(i: int, tint: Color) -> void:
	var shoulder := chest + Vector2(8 if i == 0 else -8, 2)
	var end: Vector2 = wrists[i]
	var elbow := _joint(shoulder, end, 26., -1.)
	if boss.is_on_floor():
		elbow.y = minf(elbow.y, -15.)
	_bone(64, shoulder, elbow, tint)
	_bone(92, elbow, end, tint)
	if i == 1 and barrel > .4:
		_plate(Rect2(0, 120, 85, 44), Vector2(16, 24), end, claws[i], WHITE, .64 + .36 * barrel)
	elif low > .65 and (clock.animation != &"leap" or touchdown > .52):
		_plate(Rect2(125, 68, 38, 32), Vector2(12, 18), end, 0., tint)
	else:
		_plate(
			Rect2(165, 68, 50, 36),
			Vector2(11, 16),
			end,
			claws[i],
			tint,
			.80 if swing < 0. and wind_is_low() else 1.
		)
	_plate(Rect2(185, 0, 38, 38), Vector2(19, 19), shoulder, angle * .42 - .23, tint, .96)


func wind_is_low() -> bool:
	return clock.animation != &"claw_windup" and lift == 0.


func _tail() -> void:
	var p := hip - Vector2(6, 0)
	var end := p
	var a := PI
	for i in 12:
		var t := (i + 1) / 12.
		a = PI - .78 + low * .84 + t * 1.34 + .58 * sin(t * 4. - time * 5.) + weight * .22
		a = lerpf(a, PI + .16 + sin(time * 11. - t * 4.) * .36, maxf(running, flight))
		a = lerpf(a, 1.42 - t * 1.8 * (1. - wall_fold), wall_tail)
		end = p + Vector2.from_angle(a) * 5.1
		if boss.is_on_floor():
			end.y = minf(-10., end.y)
		draw_line(p, end, Color("0d0f23"), 8. - 3 * t, true)
		draw_line(p, end, Color("52637d") if i % 3 else Color("ed6c1d"), 4. - 2 * t, true)
		p = end
	_plate(Rect2(90, 120, 45, 40), Vector2(5, 20), end, a, WHITE, .72)


func _draw() -> void:
	var speed := boss.velocity.length()
	if speed > 480. and not boss.braced:
		var trail := -boss.velocity.normalized() * Vector2(boss.facing, 1)
		for offset in [-12, 0, 12]:
			var p := chest + Vector2(0, offset)
			var length := minf(120., speed * .1) - absf(offset) * 3.
			draw_line(p, p + trail * length, Color(1, .36, .06, .35), 2.2, true)
			draw_line(p, p + trail * length * .6, Color(1, .78, .29, .7), .9, true)
	_tail()
	_leg(0, SHADE)
	_arm(0, SHADE)
	_plate(Rect2(138, 119, 42, 41), Vector2(20, 19), hip, angle * .56)
	_leg(1, WHITE)
	_plate(Rect2(126, 0, 58, 63), Vector2(29, 25), chest, angle)
	_plate(
		Rect2(60, 0, 64, 60),
		Vector2(50, 30),
		head - Vector2(7, 1),
		tilt + .14 * weight + .06 * sin(time * 6)
	)
	_arm(1, WHITE)
	_plate(Rect2(0, 0, 59, 48), Vector2(30, 29), head, tilt)
	draw_set_transform(ZERO)
	var eye := head + Vector2(9, -4).rotated(tilt)
	var power := maxf(warn, .65 if boss.is_enraged() else .12)
	for r in [9., 6., 4.]:
		draw_circle(eye, r, Color(1, .26, 0, .14 * power))
	draw_line(eye - Vector2(4, 1), eye + Vector2(3, 0), Color(1., 1., .68), 1.7, true)
	if warn > 0. and not boss.aiming:
		for i in 2:
			var tip: Vector2 = wrists[i] + Vector2.from_angle(claws[i]) * 26.
			draw_circle(tip, 11., Color(1, .3, 0, .2 * warn))
			draw_circle(tip, 4., Color(1, .83, .26, .76 * warn))
	if barrel > .95:
		var tip: Vector2 = wrists[1] + Vector2(64, 0)
		draw_circle(tip, 10 + flare * 7, Color(1, .38, .03, .23))
		draw_circle(tip, 3 + flare * 4, CLAW)
		if flare > 0.:
			draw_line(tip, tip + Vector2(27 * flare, 0), WHITE, 5 * flare, true)
	for i in 2:
		if trails[i].size() > 1:
			_draw_trail(trails[i])


## Guarda a ponta já resolvida, inclusive durante o avanço do tronco.
## Um arco calculado só pelo relógio se separava da garra nos cortes rápidos.
func _record_tip(i: int) -> void:
	if swing < 0. or swing > 1. or (not cross and leading != i):
		trails[i].clear()
		return
	var point := wrists[i] + Vector2.from_angle(claws[i]) * 32.
	point.y = minf(point.y, -4.)
	trails[i].append(point)
	if trails[i].size() > (14 if cross else 6):
		trails[i].remove_at(0)


func _draw_trail(path: PackedVector2Array) -> void:
	var curve := PackedVector2Array()
	for j in range(path.size() - 1):
		curve.append(path[j])
		curve.append(path[j].cubic_interpolate(
			path[j + 1], path[maxi(j - 1, 0)], path[mini(j + 2, path.size() - 1)], .5
		))
	curve.append(path[-1])
	for stripe in range(-1, 2):
		var prev: Vector2
		for j in range(curve.size()):
			var t := float(j) / (curve.size() - 1)
			var axis := (curve[j] - chest).normalized()
			var offset := Vector2.UP if cross else axis
			var point := curve[j] + offset * (stripe * 5.)
			point.y = minf(point.y, -3.)
			if j > 0:
				draw_line(prev, point, Color(1, .31, .03, t * .6), 6. * t, true)
				draw_line(prev, point, CLAW.lerp(WHITE, t), 2.4 * t, true)
			prev = point
