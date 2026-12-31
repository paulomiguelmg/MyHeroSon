extends RefCounted

## Poses em coordenadas do chão, antes do espelhamento de Visual.
## O AnimatedSprite2D continua dono do tempo, inclusive no recuo e na fúria.
var waist := Vector2(0, -39)
var lean := 0.0
var expression := 0
var front := Vector2(17, 0)
var back := Vector2(-20, 0)
var grip := Vector2(17, -40)
var angle := 0.0
var spare := Vector2(31, -52)
var spare_angle := -1.18
var arc := 0.0
var drawing := false

# Progresso, x e y da mão, graus contínuos da lâmina.
const CUTS := [
	[Vector4(0, 17, -40, -15), Vector4(.48, -24, -80, -152),
	 Vector4(.54, -21, -82, -148), Vector4(.67, 29, -46, -17),
	 Vector4(.86, 28, -28, 32), Vector4(1, 22, -27, 29)],
	[Vector4(0, 22, -27, 29), Vector4(.27, 2, -26, 42),
	 Vector4(.50, 29, -36, 6), Vector4(.79, 24, -61, -62),
	 Vector4(1, 19, -59, -72)],
	[Vector4(0, 19, -59, -72), Vector4(.20, -8, -42, 1),
	 Vector4(.235, -4, -40, 2), Vector4(.32, 37, -35, 1),
	 Vector4(.6, 37, -35, 1), Vector4(1, 17, -40, -15)]
]


func sample(boss: Node, pose: StringName, t: float) -> void:
	var cycle := t * TAU
	var breath := sin(cycle)
	waist.y += breath * 1.4
	grip.y += breath * 2.3
	angle = deg_to_rad(-15 + breath * 4)
	match pose:
		&"guard":
			waist.y += 3
			grip = Vector2(25, -35 + breath)
			angle = -1.24 + .055 * breath
			spare = Vector2(25, -49)
		&"walk", &"run":
			var fast := pose == &"run"
			var stride: float = boss.run_stride_per_frame if fast else boss.walk_stride_per_frame
			front = _foot(t, stride, fast)
			back = _foot(fposmod(t + .5, 1.0), stride, fast)
			waist.y = (-34 if fast else -38) + cos(cycle * 2) * (4 if fast else 2)
			lean = .32 if fast else .09
			expression = 1
			grip = Vector2(15 - cos(cycle) * 12, waist.y - 3 + 4 * breath)
			angle = .19 * breath - .18
			spare.x += cos(cycle) * 6
		&"cut_1", &"cut_2", &"cut_3":
			_combo(boss, boss.POSE_CUTS.find(pose), t)
		&"iai_ready":
			var draw := smoothstep(0, .85, t)
			waist += Vector2(-6, 11) * draw
			lean = draw * .26
			grip = grip.lerp(Vector2(-10, -33), draw)
			angle = lerpf(angle, -3.33, draw)
			front.x += 9 * draw
		&"iai_dash":
			waist = Vector2(4, -28)
			lean = .51
			expression = 1
			front.x = 27
			back = Vector2(-36, -4)
			grip = Vector2(34, -33)
			angle = -.09
			spare = Vector2(-22, -50)
			spare_angle = -2.85
		&"overhead_raise":
			waist.y += 9 * t
			lean = -.16 * t
			_blade(t, [Vector4(0, 17, -40, -15), Vector4(.5, 29, -69, -86),
				Vector4(.92, -14, -86, -154)])
		&"jump", &"fall":
			front = Vector2(14, -18)
			back = Vector2(-23, -5)
			lean = -.1
			grip = Vector2(-14, -91)
			angle = -2.68 + t * .28
			spare = Vector2(32, -66)
		&"dive":
			var drop := smoothstep(0, .19, t)
			lean = .32 * drop
			expression = 2
			_blade(t, [Vector4(0, -14, -91, -138), Vector4(.10, 33, -61, -22),
				Vector4(.19, 28, -36, 83)])
			arc = 1.7 * sin(drop * PI)
			back = Vector2(-27, -10)
		&"overhead_slam":
			var impact := 1.0 - smoothstep(.34, 1.0, t)
			waist.y += impact * 14
			lean = .42 * impact
			expression = 2 if impact > .6 else 0
			front.x = 24
			back.x = -28
			grip = grip.lerp(Vector2(29, -31), impact)
			angle = lerpf(angle, 1.45, impact)
		&"spin":
			expression = 2 if boss.spin_hitbox.active else 0
			waist.y = -34
			lean = .24
			grip = boss.spin_blade_offset
			angle = cycle
			arc = 2.6 if boss.spin_hitbox.active else .9
			front.x = 24
			back.x = -27
		&"throw", &"catch":
			drawing = true
			var out := smoothstep(.4, 1.0, minf(1, t * boss.throw_pose_stretch))
			if pose == &"catch":
				out = 1.0 - smoothstep(0, 1, t)
			elif boss.is_katana_thrown():
				out = 1.0
			lean = lerpf(-.13, .26, out)
			var hilt: Vector2 = boss.back_katana_point
			spare = hilt.lerp(boss.throw_hand_point, out)
			spare.y -= 12 * sin(out * PI)
			spare_angle = lerpf(-2.9, -.52, out)
			grip = Vector2(-6, -36)
			angle = -3.31
			expression = 1 if out > .7 else 0
		&"hurt":
			var recoil := sin(t * PI)
			lean = -.3 * recoil
			waist.y += 6 * recoil
			angle += recoil * .7
			expression = 2


func _foot(t: float, stride: float, fast: bool) -> Vector2:
	# 8 quadros por ciclo. O pé plantado compensa o deslocamento do corpo.
	var x := stride * 2.0
	if t <= .5:
		return Vector2(x - t * 4 * x, 0)
	var swing := (t - .5) * 2
	return Vector2(lerpf(-x, x, smoothstep(0, 1, swing)), -sin(swing * PI) * (17 if fast else 10))


func _combo(boss: Node, index: int, t: float) -> void:
	# Recalcula preparação e contato se a duração for afinada no Inspector.
	var wind: float = boss.combo_windup_times[index]
	var hit: float = boss.combo_active_time
	var follow: float = boss.combo_follow_times[index]
	var elapsed := t * (wind + hit + follow)
	var strike := clampf((elapsed - wind) / maxf(.001, hit), 0, 1)
	var load_up := clampf(elapsed / maxf(.001, wind), 0, 1)
	var recovery := clampf((elapsed - wind - hit) / maxf(.001, follow), 0, 1)
	var start: float = [.65, .455, .306][index]
	var end: float = [.855, .773, .47][index]
	_blade(load_up * start + strike * (end - start) + recovery * (1 - end), CUTS[index])
	var push := smoothstep(0, .48, strike) * (1.0 - smoothstep(.2, 1, recovery))
	waist = Vector2(9 * push - 4 * sin(load_up * PI), -39 + 6 * push)
	lean = push * .32 - .14 * sin(load_up * PI)
	front.x += 12 * push
	back.x -= 6 * push
	expression = 2 if push > .35 else 0
	if index < 2:
		var sweep := clampf((elapsed - wind + .05) / (hit + .05), 0, 1)
		arc = sin(PI * sweep) * (1.9 if index == 0 else -1.4)


func _blade(t: float, keys: Array) -> void:
	var a: Vector4 = keys[0]
	for i in range(1, keys.size()):
		var b: Vector4 = keys[i]
		var v := a.lerp(b, smoothstep(a.x, b.x, t))
		grip = Vector2(v.y, v.z)
		angle = deg_to_rad(v.w)
		if t <= b.x:
			break
		a = b
