extends BusterComponent
## Variante local da Avenida. A Forma antiga continua usando o Buster original.
const BARREL := preload("res://tests/tigre_solar/canhao.svg")
const BRACE_START := 1.5
const READY_POSE := 13
const PLANT := 26
const FIRE := 30
const REST := 44
const DEPLOY_TIME := 0.18
# A arte de 132 × 34 tem o pivô em (17, 17) e a saída em x = 130.
const BARREL_RECT := Rect2(-4.25, -4.25, 33, 8.5)
const REACH := 28.25
const SLIDE_TIME := 0.21
const PAWS := [-20.0, -4.0, 3.0, 15.0]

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
	if not solar_active or _charging or pending >= 0 or bracing or melee.is_swinging():
		return
	if event.is_pressed() and not event.is_echo() and event.keycode in [KEY_1, KEY_2]:
		elevated = event.keycode == KEY_2
		# Pré-visualiza a articulação escolhida sem gastar um tiro.
		deploy = 0.0
		linger = 1.0


func _on_form(form: FormData) -> void:
	_reset()
	show_behind_parent = false
	modulate.a = 1.0
	solar_active = form.sprite_frames != null and form.sprite_frames.has_animation(&"brace")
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


func _physics_process(delta: float) -> void:
	if not solar_active:
		super(delta)
		return
	clock += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	kick = maxf(0.0, kick - delta)
	smoke = maxf(0.0, smoke - delta)
	linger = maxf(0.0, linger - delta)
	queue_redraw()
	show_behind_parent = elevated or (pose > 14 and pose < 21)
	modulate.a = sprite.modulate.a
	if not player.can_attack() or player.is_attack_locked() or (bracing and not player.is_on_floor()):
		_reset()
		return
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
		if _charge_time >= BRACE_START and not bracing:
			if player.is_on_floor() and not player.is_dashing() and not melee.is_swinging():
				_lock()
			else:
				_charge_time = BRACE_START - delta
		if bracing:
			pose = READY_POSE * clampf((_charge_time - BRACE_START) / 1.0, 0.0, 1.0)
			_show_frame()
		_update_charge_sound()
		if not Input.is_action_pressed(&"shoot"):
			pending = get_charge_level()
			_stop_charge()
			if pending == MAX_CHARGE_LEVEL:
				launching = true
				pending = -1
				return

	var aiming := _charging or pending >= 0 or linger > 0.0
	deploy = move_toward(deploy, 1.0 if aiming else 0.0, delta / (DEPLOY_TIME if aiming else 0.32))
	if pending >= 0 and deploy >= 1.0:
		_fire(pending)
		pending = -1
		linger = 0.62
		if bracing:
			recovery = true
			_show_frame()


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
		pose = move_toward(pose, 0.0, 58.0 * delta)
		if pose == 0.0:
			_unlock()
			sprite.play(&"idle")
			return
	else:
		var before := pose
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


# Pontos projetados do ombro no modelo. A arma acompanha o corpo
# mesmo quando o jogador interrompe a mira para usar as garras.
func _shoulder() -> Vector2:
	if bracing:
		var lower := smoothstep(14.0, 25.0, pose)
		var lean := smoothstep(0.0, 15.0, pose)
		var compress := smoothstep(30.0, 34.0, pose) * (1.0 - smoothstep(35.0, 41.0, pose))
		return Vector2(-6 + 4*lean - 3*lower, -42 + 6*lean + 12*lower) + Vector2(-2, 2)*compress
	if sprite.animation == &"run":
		var phase := TAU * sprite.frame / 24.0
		return Vector2(-2.5 - 1.5*cos(phase), -42 - 1.4*cos(2.0*phase + 1.1))
	if sprite.animation in [&"claw_1", &"claw_3", &"claw_air", &"hurt"]:
		var frame := sprite.frame
		if sprite.animation == &"claw_3":
			frame += 21
		elif sprite.animation == &"claw_air":
			frame += 10
		elif sprite.animation == &"hurt":
			frame = 48
		var reach := smoothstep(10, 18, frame) * (1.0 - smoothstep(20, 29, frame))
		reach += smoothstep(34, 42, frame) * (1.0 - smoothstep(47, 62, frame))
		return Vector2(-7, -41) + Vector2(10, 7) * reach
	return Vector2(-6, -42)


func _pivot() -> Vector2:
	var forward := smoothstep(0.30, 1.0, deploy)
	if elevated:
		var lift := smoothstep(0.18, 0.85, deploy)
		var low := smoothstep(13.0, 24.0, pose)
		return _shoulder() + Vector2(-4.5 + 5.5 * forward, -7.0 - lift * (17.5 - 5.5 * low))
	var arc := 2.0 * smoothstep(0.0, 0.65, deploy) * (1.0 - forward)
	return _shoulder() + Vector2(-5.0 + 4.75 * forward, -4.1 - 15.0 * smoothstep(13.0, 22.0, pose) - arc)


func _angle() -> float:
	var aim := lerpf(8.0, 0.0, smoothstep(12.0, 24.0, pose)) if elevated else 0.0
	return deg_to_rad(lerpf(-106.0, aim, smoothstep(0.18, 1.0, deploy)))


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
	var joint := Vector2(base.x - 4.0, lerpf(base.y, pivot.y, 0.54))
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	_strut(base, joint)
	_strut(joint, pivot)
	for point: Vector2 in [base, joint]:
		draw_circle(point, 2.9, Color("#0b1021"))
		draw_circle(point, 2.0, Color("#b1bed1"))
		draw_circle(point, 1.4, Color("#2b3046"))
		draw_circle(point, 0.85, Color("#ffa537"))
	draw_set_transform(pivot * mirror, _angle() * player.facing, mirror)
	var rect := BARREL_RECT
	rect.position.x -= _slide()
	draw_texture_rect(BARREL, rect, false)
	var charge := clampf(_charge_time / get_data().charge_level_2_time, 0.0, 1.0)
	if deploy == 1.0 and charge > 0.08:
		for j in 3:
			var pos := Vector2(9.0 + j * 2.15, 0.75)
			draw_line(pos, pos + Vector2(1.15, -0.8), Color("#fff9d4") if charge > (j+1)/3.1 else Color("#ff7812"), 0.9)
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
		for i in 3:
			var p := Vector2(x + i*1.5, 0.0)
			draw_line(p + Vector2(-0.25, -2.8), p, Color("#ffae33"), 0.85)
		if travel > 0.0:
			draw_line(Vector2(x, 0), Vector2(x+travel, 0), Color("#5b261d"), 1.6)
			draw_line(Vector2(x, 0), Vector2(x+travel, 0), Color(1, 0.57, 0.1, 0.7), 0.65)
		if launching:
			for j in 5:
				var t := fposmod((pose-PLANT)*0.093 + j*0.23, 1.0)
				var spark := Vector2(x+t*(6+j*2), -sin(t*PI)*(2+j))
				draw_line(spark, spark+Vector2(1.6, -0.6), Color(1, 0.78, 0.25, 1.0-t), 0.95)
