extends BusterComponent
## Variante local da Avenida. A Forma antiga continua usando o Buster original.
const BARREL := preload("res://tests/tigre_solar/canhao.svg")
const BRACE_START := 1.5
const READY_POSE := 13
const PLANT := 26
const FIRE := 30
const REST := 44
const DEPLOY_TIME := 0.14
const SLIDE_TIME := 0.21
const PAWS := [-20.0, -4.0, 3.0, 15.0]

@onready var hurt_shape: CollisionShape2D = $"../Hurtbox/CollisionShape2D"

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
@onready var sprite: AnimatedSprite2D = $"../Sprite"
@onready var melee: MeleeComponent = $"../Melee"


func _ready() -> void:
	super()
	$"../FormComponent".form_changed.connect(_on_form)
	fired.connect(_on_shot)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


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
	show_behind_parent = pose > 5 and pose < 20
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


func _pivot() -> Vector2:
	var low := smoothstep(7.0, 20.0, pose)
	var step := 0.0
	if sprite.animation == &"run":
		step = 1.4 * cos(TAU * (sprite.frame / 24.0 - 0.16) * 2.0)
	if sprite.animation in [&"claw_1", &"claw_3", &"claw_air", &"hurt"]:
		return Vector2(-11, -37)
	var compression := 3.0 * smoothstep(30.0, 34.0, pose) * (1.0 - smoothstep(35.0, 41.0, pose))
	return Vector2(lerpf(-13, -7, low) - compression, lerpf(-40 + step, -43, low) + compression)


func get_muzzle_position() -> Vector2:
	if not solar_active:
		return super()
	return (_pivot() + Vector2(36.5, 0)) * Vector2(player.facing, 1)


func _draw() -> void:
	if not solar_active:
		super()
		return
	if not sprite.visible or player.get_health().is_dead():
		return
	var mirror := Vector2(player.facing, 1)
	var pivot := _pivot()
	var amount := smoothstep(0.0, 1.0, deploy)
	var scale_x := lerpf(0.67, 1.0, amount)
	var angle := lerpf(deg_to_rad(-108.0), 0.0, amount)
	var slide := kick * 27.0
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	var base := Vector2(-7, lerpf(-35, -24, smoothstep(0.0, 21.0, pose)))
	draw_line(base, pivot, Color("#090e20"), 8.0)
	draw_line(base, pivot, Color("#7e8ba8"), 5.0)
	draw_line(base, pivot, Color("#252b42"), 2.5)
	draw_line(base + Vector2(-2, 0), pivot + Vector2(-1, 0), Color("#f58019"), 1.6)
	draw_line(base + Vector2(2, 0), pivot + Vector2(2, 0), Color("#e0e7ff"), 1.0)
	draw_circle(base, 3.6, Color("#171931"))
	draw_circle(base, 2.5, Color("#ba4b08"))
	draw_circle(base, 1.2, Color("#ffce62"))
	var axis := Vector2.from_angle(angle)
	var tip := pivot + axis * (36.5 * scale_x - slide)
	draw_set_transform(pivot * mirror, angle * player.facing, mirror)
	draw_texture_rect(BARREL, Rect2(-6.75 * scale_x - slide, -6.5, 44 * scale_x, 13), false)
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	if deploy == 1.0:
		_draw_energy(tip)
	if roundi(pose) >= PLANT:
		_draw_contact()
	draw_set_transform(Vector2.ZERO)


func _draw_energy(tip: Vector2) -> void:
	var charge := clampf(_charge_time / get_data().charge_level_2_time, 0.0, 1.0)
	if launching and pose < FIRE:
		charge = 1.0
	if charge > 0.08:
		var radius := 1.5 + 5.0 * charge + 0.55 * sin(clock * 22.0)
		var orange := Color("#ff8311")
		var white := Color("#fff7bd")
		for j in 3:
			draw_line(tip - Vector2(14 + 3*j, -2), tip - Vector2(13 + 3*j, -1),
					white if charge > (j+1)/3.1 else orange, 1.3)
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
