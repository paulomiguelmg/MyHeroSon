extends BusterComponent
## O Tigre Solar articula a arma sobre o ombro. As demais Formas usam o Buster padrão.
const BARREL := preload("res://entities/player/tigre_solar/canhao.png")
const TRACK := preload("res://entities/player/tigre_solar/coluna.gd")
# Tempos a partir da soltura. O atlas preserva a compressão após o tiro.
const DROP_TIME := 6.0 / 60.0
const GRIP_TIME := 2.0 / 60.0
const RISE_TIME := 0.22
const AIR_TIME := 0.18
const AIR_RECOIL := [24.0, 42.0, 72.0]
const PLANT := 26
const FIRE := 30
const REST := 44
const DEPLOY_TIME := 0.18
# Margens transparentes do atlas incluídas. O pivô fica 11,5 px atrás do centro.
const BARREL_RECT := Rect2(-6.99, -6.525, 36.98, 13.05)
const REACH := 28.25
const SLIDE_TIME := 0.21
const PAWS := [-22.0, -5.0, 10.0, 22.0]

@export var compare_mounts := false
var elevated := false
var solar_active := false
var deploy := 0.0
var linger := 0.0
var pending := -1
var pose := 0.0
var bracing := false
var launching := false
var recovery := false
var kick := 0.0
var skid := 0.0
var travel := 0.0
var air_time := 0.0
var air_distance := 0.0
var smoke := 0.0
var clock := 0.0
@onready var hurt_shape: CollisionShape2D = $"../Hurtbox/CollisionShape2D"
@onready var sprite: AnimatedSprite2D = $"../Sprite"
@onready var melee: MeleeComponent = $"../Melee"


func _ready() -> void:
	super()
	$"../FormComponent".form_changed.connect(_on_form)
	fired.connect(_on_shot)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _unhandled_key_input(event: InputEvent) -> void:
	if not compare_mounts or not solar_active or _charging or pending >= 0 or bracing or melee.is_swinging():
		return
	if event.is_pressed() and not event.is_echo() and event.keycode in [KEY_1, KEY_2]:
		elevated = event.keycode == KEY_2
		# Pré-visualiza a articulação escolhida sem gastar um tiro.
		deploy = 0.0
		linger = 1.0


func _on_form(form: FormData) -> void:
	var next_solar := form.id == &"tiger" and form.sprite_frames != null and form.sprite_frames.has_animation(&"brace")
	if not solar_active and not next_solar:
		return
	_reset()
	show_behind_parent = false
	modulate.a = 1.0
	solar_active = next_solar
	_cooldown = 0.0
	queue_redraw()


func _reset() -> void:
	_stop_charge()
	_unlock()
	deploy = 0.0
	linger = 0.0
	pending = -1
	kick = 0.0
	smoke = 0.0
	air_time = 0.0


func _physics_process(delta: float) -> void:
	if not solar_active:
		super(delta)
		return
	clock += delta
	if sprite.animation == &"wall_climb":
		_climb()
	_cooldown = maxf(0.0, _cooldown - delta)
	kick = maxf(0.0, kick - delta)
	smoke = maxf(0.0, smoke - delta)
	linger = maxf(0.0, linger - delta)
	queue_redraw()
	show_behind_parent = elevated or deploy < 0.38 or (pose > 14 and pose < 21)
	modulate.a = sprite.modulate.a
	if not player.can_attack() or player.is_attack_locked() or (bracing and not player.is_on_floor()):
		_reset()
		return
	if air_time > 0.0:
		_recoil_in_air(delta)
	if launching or recovery:
		_advance(delta)
		return

	# Um toque curto fica pendente até a articulação alinhar com a mira.
	# Segurar não gasta um disparo pequeno antes do carregado.
	if Input.is_action_just_pressed(&"shoot") and pending < 0:
		_charging = true
		_charge_time = 0.0
	if _charging:
		_charge_time += delta
		_update_charge_sound()
		if not Input.is_action_pressed(&"shoot"):
			pending = get_charge_level()
			_stop_charge()
			if pending == MAX_CHARGE_LEVEL and player.is_on_floor():
				_lock()
				launching = true
				pending = -1
				_advance(delta)
				return

	var aiming := _charging or pending >= 0 or linger > 0.0
	deploy = move_toward(deploy, 1.0 if aiming else 0.0, delta / (DEPLOY_TIME if aiming else 0.32))
	if pending >= 0 and deploy >= 1.0:
		_fire(pending)
		pending = -1
		linger = 0.62


# A garra apoiada não desliza. Inverter o deslocamento inverte a passada.
func _climb() -> void:
	sprite.speed_scale = 0.0
	var advance := -player.get_position_delta().y * 24.0 / 23.0
	var phase := fposmod(sprite.frame + sprite.frame_progress + advance, 24.0)
	sprite.set_frame_and_progress(floori(phase), phase - floorf(phase))


func _lock() -> void:
	bracing = true
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	melee.set_physics_process(false)
	travel = 0.0


func _unlock() -> void:
	if bracing:
		_resize_hurtbox(0.0)
		player.set_physics_process(true)
		melee.set_physics_process(true)
	bracing = false
	launching = false
	recovery = false
	pose = 0.0
	skid = 0.0


func _resize_hurtbox(low: float) -> void:
	var size := player.form.hurtbox_size.lerp(Vector2(39, 32), low)
	(hurt_shape.shape as RectangleShape2D).size = size
	hurt_shape.position = Vector2(0, -size.y/2.0)


func _show_frame() -> void:
	_resize_hurtbox(smoothstep(3.0, 22.0, pose))
	sprite.animation = &"brace"
	sprite.pause()
	sprite.frame = roundi(pose)


func _advance(delta: float) -> void:
	if recovery:
		pose = move_toward(pose, 0.0, FIRE * delta / RISE_TIME)
		if pose == 0.0:
			_unlock()
			sprite.play(&"idle")
			return
	else:
		var before := pose
		if pose < PLANT:
			pose = move_toward(pose, PLANT, PLANT * delta / DROP_TIME)
			if is_equal_approx(pose, PLANT):
				pose = PLANT
		elif pose < FIRE:
			pose = move_toward(pose, FIRE, (FIRE - PLANT) * delta / GRIP_TIME)
			if is_equal_approx(pose, FIRE):
				pose = FIRE
		else:
			pose = minf(REST, pose + delta * 60.0)
		if before < PLANT and pose >= PLANT:
			EventBus.screen_shake_requested.emit(1.6, 0.065)
		if before < FIRE and pose >= FIRE:
			_fire(MAX_CHARGE_LEVEL)
			linger = 1.0
		elif pose > FIRE:
			var speed := 295.0 * pow(maxf(0.0, 1.0 - skid / SLIDE_TIME), 1.4)
			var x := player.position.x
			player.velocity = Vector2(-player.facing * speed, 48.0)
			player.move_and_slide()
			player.velocity = Vector2.ZERO
			travel += absf(player.position.x - x)
			skid += delta
		if pose >= REST:
			launching = false
			recovery = true
			pose = FIRE
	_show_frame()


func _on_shot(level: int) -> void:
	if solar_active:
		kick = 0.17 if level == MAX_CHARGE_LEVEL else 0.085
		if level == MAX_CHARGE_LEVEL:
			smoke = 0.72
		if not player.is_on_floor():
			air_distance = -player.facing * AIR_RECOIL[level]
			air_time = AIR_TIME


func _recoil_in_air(delta: float) -> void:
	# O Player já aplicou o pulo e a gravidade. Somamos só o recuo lateral,
	# com a direção do disparo, mesmo que o jogador vire no ar.
	if player.is_on_floor():
		air_time = 0.0
		return
	var previous := air_time / AIR_TIME
	air_time = maxf(air_time - delta, 0.0)
	var remaining := air_time / AIR_TIME
	var dx := air_distance * (previous * previous - remaining * remaining)
	if player.move_and_collide(Vector2(dx, 0.0)):
		air_time = 0.0


# Pontos projetados do ombro no modelo. A arma acompanha o corpo
# mesmo quando o jogador interrompe a mira para usar as garras.
func _shoulder() -> Vector2:
	if bracing:
		var lower := smoothstep(14.0, 25.0, pose)
		var lean := smoothstep(0.0, 15.0, pose)
		var compress := smoothstep(30.0, 34.0, pose) * (1.0 - smoothstep(35.0, 41.0, pose))
		return Vector2(-6 + 4*lean - 3*lower, -42 + 6*lean + 12*lower) + Vector2(-2, 2)*compress
	if sprite.animation in [&"run", &"wall_slide", &"wall_climb", &"wall_jump",
			&"claw_2", &"claw_air", &"jump", &"fall", &"dash"]:
		var spine := TRACK.sample(sprite)
		return Vector2(spine.x, spine.y) + Vector2.from_angle(deg_to_rad(spine.z)) * 16.0
	if sprite.animation in [&"claw_1", &"claw_3", &"hurt"]:
		var frame := sprite.frame
		if sprite.animation == &"claw_3":
			frame += 21
		elif sprite.animation == &"hurt":
			frame = 48
		var reach := smoothstep(10, 18, frame) * (1.0 - smoothstep(20, 29, frame))
		reach += smoothstep(34, 42, frame) * (1.0 - smoothstep(47, 62, frame))
		return Vector2(-7, -41) + Vector2(10, 7) * reach
	return Vector2(-6, -42)


func _rest() -> Transform2D:
	var spine := TRACK.sample(sprite)
	var axis := Transform2D(deg_to_rad(spine.z), Vector2(spine.x, spine.y))
	# Deslocamento no espaço do tronco, não na vertical da tela.
	return axis.translated_local(Vector2(5.0, 10.75 if _on_wall() else -10.75))


func _on_wall() -> bool:
	return sprite.animation in [&"wall_climb", &"wall_slide"]


func _pivot() -> Vector2:
	var back := _rest()
	# O carro sobe pelo trilho nas costas antes de girar para o ombro.
	var lift := smoothstep(0.0, 0.50, deploy)
	var swing := smoothstep(0.28, 1.0, deploy)
	var raised := back.origin + back.x * (15.0 * lift)
	var socket := _shoulder()
	if elevated:
		var low := smoothstep(13.0, 24.0, pose)
		return raised.lerp(socket + Vector2(1.0, -24.5 + 5.5 * low), smoothstep(0.18, 0.81, deploy))
	var rise := 15.0 * smoothstep(13.0, 22.0, pose)
	return raised.lerp(socket + Vector2(-0.25, -4.1 - rise), swing)


func _angle() -> float:
	var aim := lerpf(8.0, 0.0, smoothstep(12.0, 24.0, pose)) if elevated else 0.0
	return lerp_angle(_rest().get_rotation(), deg_to_rad(aim), smoothstep(0.32, 1.0, deploy))


func _slide() -> float:
	return kick * 15.0


func _tip() -> Vector2:
	return _pivot() + Vector2.from_angle(_angle()) * (REACH - _slide())


func get_muzzle_position() -> Vector2:
	if not solar_active:
		return super()
	return _tip() * Vector2(player.facing, 1)


func _spawn_shot(data: BusterData, level: int, muzzle: Vector2, angle: float = 0.0) -> void:
	super(data, level, muzzle, angle + rad_to_deg(_angle()) if solar_active else angle)


func _strut(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, Color("#0c0f21"), 5.2)
	draw_line(a, b, Color("#75879c"), 3.3)
	draw_line(a, b, Color("#252b43"), 1.7)
	draw_line(a, a.lerp(b, 0.58), Color("#f47a18"), 1.0)


func _draw() -> void:
	if not solar_active:
		super()
		return
	if not sprite.visible or player.get_health().is_dead():
		return
	var mirror := Vector2(player.facing, 1)
	var pivot := _pivot()
	var base := _shoulder()
	var joint := Vector2(base.x + (4.0 if _on_wall() else -4.0), lerpf(base.y, pivot.y, 0.54))
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	if deploy < 0.5:
		# A guia do encaixe continua encostada no dorso quando o tronco gira.
		var rest := _rest()
		_strut(rest.origin + rest.x * 3.0, rest.origin + rest.x * 3.0 + rest.y * (-9.0 if _on_wall() else 9.0))
	_strut(base, joint)
	_strut(joint, pivot)
	for point: Vector2 in [base, joint]:
		draw_circle(point, 2.5, Color("#0b1021"))
		draw_circle(point, 1.85, Color("#a8acbb"))
		draw_circle(point, 1.35, Color("#292535"))
		draw_circle(point, 0.78, Color("#f37314"))
	var angle := _angle()
	draw_set_transform(pivot * mirror, angle * player.facing, mirror)
	# A orientação é contínua. A luz sobre as placas vem do modelo 3D
	# renderizado a cada 5 graus, de -100° a +10°.
	var light_frame := clampi(roundi((rad_to_deg(angle) + 100.0) / 5.0), 0, 22)
	var region := Rect2(0, light_frame * 48, 136, 48)
	var rect := BARREL_RECT
	rect.position.x -= _slide()
	draw_texture_rect_region(BARREL, rect, region)
	if deploy == 1.0 and _charging:
		for j in 3:
			if _charge_time >= (j + 1) * get_data().charge_level_2_time / 3.0:
				draw_rect(Rect2(13.8 + j * 2.0, 1.2, 1.2, 0.95), Color("#fff7ba"))
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	if deploy == 1.0:
		_draw_energy(_tip())
	if roundi(pose) >= PLANT:
		_draw_contact()
	draw_set_transform(Vector2.ZERO)


func _draw_energy(tip: Vector2) -> void:
	var charge := clampf(_charge_time / get_data().charge_level_2_time, 0.0, 1.0)
	if launching and pose < FIRE:
		charge = 1.0
	if charge > 0.08:
		var radius := 1.0 + 4.6 * charge + 0.55 * sin(clock * 22.0)
		var orange := Color("#ff8311")
		var white := Color("#fff7bd")
		for i in 10:
			var phase := fposmod(clock * 1.9 + i * 0.31, 1.0)
			var ray := Vector2.from_angle(i * 2.4 + clock)
			var p := tip + ray * (radius + (1.0-phase) * 14.0 * charge)
			draw_line(p, p - ray * 3.0, Color(1, 0.74, 0.20, phase), 1.0)
		draw_circle(tip, radius * 1.8, Color(1, 0.33, 0.0, 0.23))
		draw_circle(tip, radius, orange)
		draw_circle(tip, radius * 0.64, white)
		if charge >= 1.0:
			draw_arc(tip, radius+2.0, 0, TAU, 28, white, 1.0)
			draw_line(tip-Vector2(0, 13), tip+Vector2(0, 13), white, 0.85)
	if kick > 0.0:
		var flash := 78.0 * kick
		draw_circle(tip, flash, Color(1, 0.52, 0.08, 0.55))
		draw_circle(tip, flash * 0.56, Color("#fffad4"))
	if smoke > 0.0:
		for i in 5:
			var t := (0.72 - smoke) * 1.9 - i * 0.073
			if t > 0.0 and t < 1.0:
				var p := tip + Vector2(4.0 * sin(i + t*4.0), -17*t)
				draw_circle(p, 1.5 + t*3.0, Color(0.82, 0.91, 1, 0.42*(1.0-t)))


func _draw_contact() -> void:
	for x: float in PAWS:
		# As unhas já estão articuladas na folha. Só o atrito deixa marcas.
		if travel > 0.0:
			draw_line(Vector2(x, 0), Vector2(x+travel, 0), Color("#5b261d"), 1.6)
			draw_line(Vector2(x, 0), Vector2(x+travel, 0), Color(1, 0.57, 0.1, 0.7), 0.65)
		if launching:
			for j in 5:
				var t := fposmod((pose-PLANT)*0.093 + j*0.23, 1.0)
				var spark := Vector2(x+t*(6+j*2), -sin(t*PI)*(2+j))
				draw_line(spark, spark+Vector2(1.6, -0.6), Color(1, 0.78, 0.25, 1.0-t), 0.95)
