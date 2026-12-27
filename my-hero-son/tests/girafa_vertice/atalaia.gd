extends BossGiraffe

## A prévia estende a máquina de estados da campanha com o salto de demolição.
## O cano gira no ombro. Medidas em pixels lógicos, antes do espelhamento.
const POSES := preload("res://tests/girafa_vertice/poses.gd")
const RIFLE := preload("res://tests/girafa_vertice/rifle.png")
const BARREL := 63.0
const KICK_TIME := 0.16
const REST := deg_to_rad(14.0)
const CENTER := Vector2(6, 0)
const SALVO := &"Salvo"
const POUNCE := &"Pounce"
const LEAP_ATTACK := preload("res://tests/girafa_vertice/pounce.gd")
const THROW := preload("res://tests/girafa_vertice/throw.gd")
const CHARGE := preload("res://tests/girafa_vertice/charge.tscn")

signal support_hit(index: int)
signal armed(index: int)
signal intercepted

var supports: Array[Vector2] = []
var broken: Array[int] = []
var _cooldown := 0.0
var _jump_cooldown := 0.0
var _opened := false
var _charge: Node2D

var _rifle := Sprite2D.new()
var _kick := 0.0
var _angle := 0.96
var _shoulder := Vector2(4, -94)
var _landing := 0.0


func _enter_tree() -> void:
	# A máquina indexa estados no _ready, antes do _ready do chefe.
	var salvo := THROW.new()
	salvo.name = SALVO
	salvo.launch.connect(_launch)
	$StateMachine.add_child(salvo)
	var leap := LEAP_ATTACK.new()
	leap.name = POUNCE
	$StateMachine.add_child(leap)


func _ready() -> void:
	idle_time = 0.37
	enraged_idle_time = 0.22
	aim_time = 0.62
	enraged_aim_time = 0.43
	lock_time = 0.29
	perch_aim_time = 0.40
	burst_aim_time = 0.27
	shot_recover_time = 0.32
	_sprite.sprite_frames = POSES.make_frames()
	_sprite.position = Vector2(0, -72) + CENTER
	_sprite_base = _sprite.position
	_sprite.scale = Vector2.ONE / 3.0
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.play(POSE_IDLE)
	turn_time = 0.0
	trot_clearance = BARREL + CENTER.x + 9.0
	stomp_glint_point = Vector2(42, -23)
	_rifle.name = "Rifle"
	_rifle.texture = RIFLE
	_rifle.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_rifle.scale = Vector2.ONE / 4.0
	_rifle.offset.x = (BARREL - 33.0) * 4.0
	_visual.add_child(_rifle)
	_sprite.frame_changed.connect(_fit_weapon)
	_sprite.animation_changed.connect(_fit_weapon)
	_fit_weapon()
	super()
	shake_target = _sprite


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0, _cooldown - delta)
	_jump_cooldown = maxf(0, _jump_cooldown - delta)
	_kick = maxf(0, _kick - delta)
	super(delta)
	if _laser.visible:
		return
	var rest := REST
	match _state_machine.current_state.name:
		BossGiraffeState.INTRO:
			# Destrava o cano depois que as patas amortecem a chegada.
			if is_on_floor():
				_landing += delta
			rest = lerpf(0.96, REST, smoothstep(0.16, 0.85, _landing))
		BossGiraffeState.STOMP:
			rest = 0.02
		SALVO:
			rest = -0.40 if get_pose() == POSE_CROUCH else REST
		BossGiraffeState.SNIPE:
			rest = _angle
		_:
			if get_pose() == POSE_LEAP:
				rest = -0.22
	_angle = rotate_toward(_angle, rest, delta * 5.0)
	_fit_weapon()


func _fit_weapon() -> void:
	var row: Array = POSES.CLIPS[_sprite.animation][2][_sprite.frame]
	_shoulder = Vector2(row[1], row[2]) + CENTER
	var tilt := deg_to_rad(float(row[3]))
	if _sprite.animation == &"aim_in" or _sprite.animation == POSE_AIM:
		_shoulder = Vector2(4, -94) + CENTER
		tilt = 0.0
	var recoil := _kick / KICK_TIME
	_rifle.rotation = _angle + tilt
	_rifle.position = _shoulder - Vector2.RIGHT.rotated(_rifle.rotation) * 8.0 * recoil * recoil
	muzzle_offset = _rifle.position + Vector2.RIGHT.rotated(_rifle.rotation) * BARREL


func get_aim_origin() -> Vector2:
	return to_world_point(_shoulder)


func show_laser(direction: Vector2, locked: bool, bright: bool = false) -> void:
	_angle = Vector2(direction.x * facing, direction.y).angle()
	_fit_weapon()
	super(direction, locked, bright)


func fire_shot(direction: Vector2) -> void:
	super(direction)
	Audio.play(&"sniper_shot", get_muzzle_position())
	hide_laser()
	spawn_sparks(get_muzzle_position(), direction, Color(1, 0.53, 0.12), 7)
	_kick = KICK_TIME
	_fit_weapon()


func set_telegraph(on: bool) -> void:
	# Na chegada, a própria arma destrava. O aviso do pisão fica no casco.
	if on and get_pose() == POSE_STOMP:
		_sprite.self_modulate = Color(1.25, 0.8, 0.66)
	else:
		_sprite.self_modulate = Color.WHITE


func add_projectile(projectile: Node2D) -> void:
	if projectile is Projectile and projectile.aim_direction != Vector2.ZERO:
		projectile.speed = 740.0 if is_enraged() else 650.0
	super(projectile)


func pick_attack(options: Array[StringName], max_repeats: int) -> StringName:
	# O pisão de perto continua prioritário no Idle. Primeiro, ensine a esquiva.
	if not _opened:
		_opened = true
		return super([BossGiraffeState.SNIPE], 1)
	if is_enraged() and _jump_cooldown <= 0 and global_position.x >= 166 and global_position.x <= 602:
		_jump_cooldown = 6.0
		return super([POUNCE], 1)
	if _cooldown <= 0.0 and not is_instance_valid(_charge):
		var index := next_support()
		if index >= 0:
			# Se só sobrou o apoio sob o cano, abra espaço antes do lançamento.
			if absf(supports[index].x - global_position.x) < 114.0:
				return super([BossGiraffeState.TROT], 1)
			return super([SALVO], 1)
	if last_attack == SALVO:
		return super([BossGiraffeState.SNIPE], 1)
	var limit := 1 if last_attack == BossGiraffeState.TROT else max_repeats
	return super(options, limit)


func next_support() -> int:
	var best := -1
	var cost := INF
	if not is_instance_valid(target):
		return best
	for i in supports.size():
		if i in broken:
			continue
		# Prefere o apoio do Miguel e evita jogar a carga sob o próprio casco.
		var score := absf(supports[i].x - target.global_position.x)
		if absf(supports[i].x - global_position.x) < 114.0:
			score += 800.0
		if score < cost:
			best = i
			cost = score
	return best


func _launch(index: int) -> void:
	var charge := CHARGE.instantiate()
	_charge = charge
	charge.position = get_muzzle_position()
	charge.destination = supports[index]
	charge.disarmed.connect(intercepted.emit)
	charge.exploded.connect(_breach.bind(index))
	add_projectile(charge)
	armed.emit(index)
	Audio.play(&"boss_warn", charge.position)
	spawn_sparks(charge.position, Vector2(facing, -0.45), GLINT_COLOR, 9)
	_kick = KICK_TIME
	_cooldown = 5.8 if is_enraged() else 7.0


func _breach(index: int) -> void:
	if health.is_dead() or index in broken:
		return
	broken.append(index)
	support_hit.emit(index)
