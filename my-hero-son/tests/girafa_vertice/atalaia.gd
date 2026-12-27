extends BossGiraffe

## A máquina de estados, os tempos e as colisões são os da campanha.
## O cano gira no ombro. Medidas em pixels lógicos, antes do espelhamento.
const POSES := preload("res://tests/girafa_vertice/poses.gd")
const RIFLE := preload("res://tests/girafa_vertice/rifle.png")
const BARREL := 63.0
const KICK_TIME := 0.16
const REST := deg_to_rad(14.0)
const CENTER := Vector2(6, 0)

var _rifle := Sprite2D.new()
var _kick := 0.0
var _angle := 0.96
var _shoulder := Vector2(4, -94)
var _landing := 0.0


func _ready() -> void:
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
