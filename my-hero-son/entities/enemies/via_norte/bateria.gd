extends Turret
## Bateria da Via Norte. A mira congela antes da rajada, inclusive no segundo tiro.
const PULSE_SPEED := 252.
const BURST_GAP := .17
const VENT_TIME := .09
const SOCKET_X := 5.
const SIGHT_COLOR := Color(1.,.47,.12,.98)

@export var sector: Vector2
@export_range(1, 2) var rounds := 2
var _remaining := 0
var _flash := 0.
var _locked := Vector2.LEFT
@onready var _base: Sprite2D = $Visual/Base


func _ready() -> void:
	super()
	_cooldown = 0.
	_aim_angle = -180.
	_point()


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash-delta,0.)
	_barrel.offset.x = -13. - 6.*_flash/VENT_TIME
	queue_redraw()
	_cooldown = maxf(0.,_cooldown-delta)
	var hero := _find_target()
	if not hero or hero.global_position.x < sector.x or hero.global_position.x > sector.y:
		_remaining = 0
		_warn_timer = 0.
		return
	if _remaining > 0:
		_warn_timer -= delta
		if _warn_timer <= 0.:
			_pulse()
			_remaining -= 1
			_warn_timer = BURST_GAP if _remaining > 0 else 0.
			_cooldown = fire_interval
		return
	var target := hero.global_position - Vector2(0,TARGET_CHEST_HEIGHT)
	var wanted := _limit_angle(rad_to_deg((target-_barrel.global_position).angle()))
	_aim_angle = wrapf(move_toward(_unwrap_aim(_aim_angle), _unwrap_aim(wanted),
			turn_speed*delta), -180.,180.)
	_point()
	# Não iniciar uma salva sobre alguém que ainda está resolvendo o salto.
	if _cooldown > 0. or not hero.is_on_floor() or absf(_unwrap_aim(wanted)-_unwrap_aim(_aim_angle)) > 3.:
		return
	if absf(hero.global_position.x-global_position.x) < muzzle_distance:
		return
	_locked = Vector2.from_angle(_barrel.rotation)
	_remaining = rounds
	_warn_timer = warn_time


func _point() -> void:
	_update_barrel()
	var left := cos(_barrel.rotation) < 0.
	_base.flip_h = left
	_barrel.flip_v = left
	_barrel.position.x = -SOCKET_X if left else SOCKET_X


func _reach() -> float:
	var edge := sector.x if _locked.x < 0. else sector.y
	return absf(edge-_barrel.global_position.x) / maxf(.01,absf(_locked.x))


func _pulse() -> void:
	var shot := shot_scene.instantiate() as Projectile
	shot.aim_direction = _locked
	shot.speed = PULSE_SPEED
	# O projétil se dissipa antes de chegar ao farol ou às lajes.
	shot.lifetime = (_reach()-muzzle_distance-6.)/PULSE_SPEED
	shot.global_position = _barrel.global_position + _locked*muzzle_distance
	get_parent().add_child(shot)
	_flash = VENT_TIME
	Audio.play(SHOT_SOUND, shot.global_position)


func _draw() -> void:
	var muzzle := _visual.position+_barrel.position+_locked*muzzle_distance
	if _remaining > 0:
		var charge := 1.-_warn_timer/warn_time
		var end := muzzle + _locked*(_reach()-muzzle_distance)
		draw_line(muzzle, end, Color(.68,.06,.09,.48), 3.)
		draw_dashed_line(muzzle, end, SIGHT_COLOR, 1., 6.)
		draw_circle(muzzle,4.+charge*6.,Color(1.,.22,.02,.37))
		draw_circle(muzzle,1.+charge*2.,Color("ffed91"))
	if _flash > 0.:
		var length := _flash/VENT_TIME*16.
		draw_line(muzzle-_locked*3.,muzzle+_locked*length,Color("f97320"),6.)
		draw_line(muzzle,muzzle+_locked*length,Color("fff9bb"),3.)
