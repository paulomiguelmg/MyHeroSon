extends "res://entities/bosses/tiger/feline.gd"
## Coreografia em espaço local. Os alvos das extremidades são independentes
## do tronco para que a carga e o impulso não arrastem as patas.
const Crossing := preload("res://entities/bosses/tiger/states/crossing.gd")
const Pounce := preload("res://entities/bosses/tiger/states/pounce.gd")

# Quadril, linha dos ombros, punho, tornozelo, deslocamento da outra mão e pé,
# ângulos (garra, pé, olhar), curva da cauda, direção da cabeça e perfil.
const READY := [
	Vector2(6, -97), Vector2(19, -158), Vector2(20, -98), Vector2(-34, -12),
	Vector2(62, 6), Vector2(68, -10), Vector3(28, 0, 0), Vector3(170, 108, 186), 1.0, 1.0
]
const LOAD := [
	Vector2(-44, -58), Vector2(26, -60), Vector2(65, -25), Vector2(-55, -13),
	Vector2(22, -13), Vector2(35, -8), Vector3(-10, 0, 5), Vector3(175, 164, 224), 1.0, 0.12
]
const LIFT := [
	Vector2(-38, -62), Vector2(25, -101), Vector2(91, -103), Vector2(-90, -11),
	Vector2(20, -16), Vector2(22, 1), Vector3(-12, -25, -16), Vector3(178, 146, 180), 1.0, 0.35
]
const SOAR := [
	Vector2(-45, -74), Vector2(31, -80), Vector2(114, -82), Vector2(-125, -41),
	Vector2(14, -21), Vector2(24, 13), Vector3(-5, -45, -8), Vector3(215, 175, 145), 1.0, 0.3
]
const FALL := [
	Vector2(-50, -116), Vector2(19, -83), Vector2(81, -32), Vector2(-119, -64),
	Vector2(18, -18), Vector2(26, 9), Vector3(9, -20, 11), Vector3(200, 202, 140), 1.0, 0.18
]
const TOUCH := [
	Vector2(-49, -102), Vector2(19, -80), Vector2(68, -26), Vector2(-80, -21),
	Vector2(18, -13), Vector2(30, -6), Vector3(-9, -9, 9), Vector3(165, 233, 240), 1.0, 0.12
]
const RECOIL := [
	Vector2(-28, -88), Vector2(14, -129), Vector2(72, -82), Vector2(-68, -51),
	Vector2(13, -20), Vector2(22, 15), Vector3(18, 22, 9), Vector3(210, 125, 68), 1.0, 0.6
]

# Aproximação expressa no sentido da próxima saída. A cabeça vira antes dos ombros.
const REACH := [
	Vector2(-29, -63), Vector2(-4, -128), Vector2(94, -140), Vector2(-1, -18),
	Vector2(-115, 78), Vector2(-18, -15), Vector3(0, -38, 0), Vector3(157, 102, 38), 0.0, 0.7
]
const CATCH := [
	Vector2(29, -63), Vector2(4, -128), Vector2(-94, -140), Vector2(-17, -33),
	Vector2(115, 78), Vector2(16, 15), Vector3(0, 55, 0), Vector3(23, 78, 142), 0.0, 0.7
]
const GRIP := [
	Vector2(29, -61), Vector2(25, -126), Vector2(-42, -139), Vector2(-42, -10),
	Vector2(122, 70), Vector2(0, -30), Vector3(0, 90, -4), Vector3(47, 67, 123), 1.0, 0.8
]
const COIL := [
	Vector2(-3, -46), Vector2(16, -105), Vector2(-42, -139), Vector2(-42, -10),
	Vector2(113, 80), Vector2(0, -30), Vector3(0, 90, -14), Vector3(69, 72, 15), 1.0, 0.74
]
const KICK := [
	Vector2(12, -74), Vector2(66, -121), Vector2(-42, -139), Vector2(-42, -10),
	Vector2(188, 8), Vector2(0, -30), Vector3(90, 90, -16), Vector3(92, 65, 10), 1.0, 0.28
]
const MARK := [
	Vector2(0, -47), Vector2(23, -109), Vector2(-42, -139), Vector2(-42, -10),
	Vector2(110, 84), Vector2(0, -30), Vector3(0, 90, 16), Vector3(67, 35, 122), 1.0, 0.75
]

var _flight_time := 0.0
var _floor_probe := KinematicCollision2D.new()


func _between(a: Array, b: Array, t: float) -> void:
	var u := clampf(t, 0.0, 1.0)
	hip = a[0].lerp(b[0], u)
	shoulder = a[1].lerp(b[1], u)
	wrist = a[2].lerp(b[2], u)
	ankle = a[3].lerp(b[3], u)
	reach = a[4].lerp(b[4], u)
	stride = a[5].lerp(b[5], u)
	var angles: Vector3 = a[6].lerp(b[6], u)
	claw_angle = deg_to_rad(angles.x)
	foot_angle = deg_to_rad(angles.y)
	gaze = deg_to_rad(angles.z)
	tail = a[7].lerp(b[7], u)
	turn = lerpf(a[8], b[8], u)
	profile = lerpf(a[9], b[9], u)
	other_angle = deg_to_rad(lerpf(_far_angle(a), _far_angle(b), u))


func _far_angle(pose: Array) -> float:
	if pose in [CATCH, GRIP, COIL, MARK, REACH]:
		return 48.0
	if pose == KICK:
		return -16.0
	return pose[6].x


func animate(boss: BossTiger, state: Node, delta: float) -> void:
	jaw_open = 0.0
	visible = state is Crossing or state is Pounce
	if not visible:
		return
	scale.x = scale.y
	incoming = false
	releasing = false
	roll = 0.0
	load_arm = 0.0
	palm = false
	palm_angle = 0.0
	if state is Crossing:
		_cross(state)
	elif state.retreat and boss.get_pose() == BossTiger.POSE_LEAP:
		var u: float = state.retreat_progress()
		if u < .4:
			_between(LOAD, RECOIL, smoothstep(0., .4, u))
		else:
			_between(RECOIL, TOUCH, smoothstep(.53, 1., u))
		tail.z += 64.0 * sin(PI * u)
	else:
		_jump(boss, delta)
	queue_redraw()


func _cross(move: Crossing) -> void:
	var u := move.progress()
	match move.step:
		Crossing.Step.ROAR:
			palm = true
			roll = 1.0
			load_arm = 1.0
			var roar := move.boss.roar
			_between(GRIP, MARK, smoothstep(0.0, .40, move.elapsed()))
			jaw_open = roar.aperture
			var aim := atan2(roar.impact.y - shoulder.y * scale.y, absf(roar.impact.x))
			gaze = lerp_angle(gaze, aim - .48, jaw_open)
			shoulder.x += jaw_open * (10.0 if roar.hitbox.active else -5.0)
			reach.x -= 25.0 * jaw_open
			other_angle += .55 * jaw_open
		Crossing.Step.COIL:
			_between(READY, LOAD, smoothstep(0.0, 0.9, u))
		Crossing.Step.GRIP, Crossing.Step.AIM, Crossing.Step.SLIDE:
			palm = true
			roll = 1.0
			load_arm = 1.0
			var pose := MARK if move.step == Crossing.Step.AIM else COIL
			if move.step == Crossing.Step.SLIDE:
				_between(GRIP, COIL, u)
				tail.z += 100.0 * sin(u * PI)
			elif move.remaining() < 0.089:
				var release := 1.0 - smoothstep(0.0, 0.089, move.remaining())
				_between(pose, KICK, release)
				# O braço continua empurrando até a extensão das pernas.
				load_arm = 1.0 - release
			else:
				var start := GRIP if move.crossings != 1 else COIL
				if move.step == Crossing.Step.AIM and move.pattern != Crossing.Pattern.DIRECT:
					start = MARK
				_between(start, pose, smoothstep(0.0, 0.34, u))
				tail.z += 37.0 * sin(u * PI)
		Crossing.Step.APPROACH, Crossing.Step.CROSS:
			var eta := move.remaining()
			if eta <= 0.079:
				scale.x = -scale.y
				roll = 1.0
				palm = true
				_between(CATCH, GRIP, smoothstep(0.0, 0.079, 0.079 - eta))
				# A mão alcança a parede antes do quadril, sem atravessá-la.
				var gap := absf(move.distance_left()) / scale.y
				var x := maxf(-98.0, -42.0 - gap)
				reach.x += wrist.x - x
				wrist.x = x
				wrist.y = -139.0
				load_arm = 1.0 - smoothstep(0.0, 56.0, gap)
			elif eta < 0.174:
				incoming = true
				roll = smoothstep(0.0, 0.086, 0.174 - eta)
				palm = roll > 0.42
				palm_angle = lerpf(1.36, 0.0, roll)
				_between(SOAR, REACH, smoothstep(0.0, 0.095, 0.174 - eta))
			elif move.step == Crossing.Step.APPROACH:
				if u < 0.25:
					_between(LOAD, LIFT, smoothstep(0.0, 0.25, u))
				else:
					_between(LIFT, SOAR, smoothstep(0.25, 0.485, u))
			else:
				_launch(SOAR, move.elapsed())
		Crossing.Step.DIVE:
			if u < 0.6:
				_launch(FALL, move.elapsed())
			else:
				_between(FALL, TOUCH, smoothstep(0.62, 1.0, u))
		Crossing.Step.REST:
			_recover(u)


func _launch(target: Array, t: float) -> void:
	_between(KICK, target, smoothstep(0.0, 0.14, t))
	ankle = KICK[3].lerp(target[3], smoothstep(0.0, 0.06, t))
	foot_angle = deg_to_rad(lerpf(90.0, target[6].y, smoothstep(0.0, 0.095, t)))
	# A mão deixa a parede em um arco por baixo enquanto o outro braço já aponta na direção do salto.
	var u := clampf(t / 0.14, 0.0, 1.0)
	var lead := wrist + reach
	var sweep := sin(PI * u)
	wrist += Vector2(-23.0, 65.0) * sweep
	reach = lead - wrist - Vector2(0.0, 11.0 * sweep)
	palm = u < 0.33
	palm_angle = -u * 5.0
	claw_angle = lerp_angle(deg_to_rad(133.0), deg_to_rad(target[6].x), smoothstep(0.3, 1.0, u))
	roll = 1.0 - smoothstep(0.0, 0.45, u)
	releasing = true
	tail.z += 38.0 * sin(PI * clampf(t/0.33, 0.0, 1.0))


func _jump(boss: BossTiger, delta: float) -> void:
	if boss.get_pose() == BossTiger.POSE_DROP:
		_flight_time = 0.0
		_between(READY, LOAD, smoothstep(0.0, 1.0, _clock(boss)))
	elif boss.get_pose() == BossTiger.POSE_CROUCH:
		_between(READY, LOAD, 1.0)
	elif boss.get_pose() == BossTiger.POSE_LEAP:
		_flight_time += delta
		if _flight_time < 0.12:
			_between(LOAD, LIFT, smoothstep(0.0, 0.12, _flight_time))
		elif boss.velocity.y < 0.0:
			_between(LIFT, SOAR, smoothstep(0.12, 0.36, _flight_time))
		else:
			_between(SOAR, FALL, smoothstep(0.0, 336.0, boss.velocity.y))
			if boss.is_on_floor():
				_between(FALL, TOUCH, 1.0)
			elif boss.test_move(boss.global_transform, Vector2.DOWN * 44.0, _floor_probe):
				_between(FALL, TOUCH, 1.0 - smoothstep(0.0, 44.0, _floor_probe.get_travel().y))
	else:
		_recover(_clock(boss) if boss.get_pose() == BossTiger.POSE_RECOVER else 1.0)


func _clock(boss: BossTiger) -> float:
	var anim: AnimatedSprite2D = $"../../Sprite"
	return (anim.frame + anim.frame_progress) / anim.sprite_frames.get_frame_count(boss.get_pose())


func _recover(u: float) -> void:
	if u < 0.25:
		_between(TOUCH, LOAD, smoothstep(0.0, 0.25, u))
	else:
		_between(LOAD, READY, smoothstep(0.25, 1.0, u))
