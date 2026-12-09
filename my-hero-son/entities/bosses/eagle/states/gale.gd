extends BossEagleState

## Ventania, em quatro tempos:
##   1. voa para o lado da arena mais longe do herói (`gale_y`);
##   2. aviso: ergue as asas, fica avermelhada e as pontas das asas brilham;
##   3. bate as asas sem parar (pose `gust`): um vento do tamanho da arena
##      (WindZone) empurra o herói para a borda do outro lado, e penas caem do
##      alto na faixa dessa borda (em cima do herói, se ele estiver nela).
##      Andando contra o vento ele fica fora da faixa;
##   4. recuperação: abaixa as asas e volta a pairar.
## Furiosa: a ventania dura mais, as penas caem mais rápido e no fim ela
## emenda um mergulho de garras em quem foi empurrado.

enum Phase { MOVE, TELEGRAPH, BLOW, RECOVER }

## Chegou perto o bastante do lugar da ventania (px).
const MOVE_REACH: float = 12.0

var _phase: Phase = Phase.MOVE
var _timer: float = 0.0
var _spot: Vector2 = Vector2.ZERO
## Para onde o vento empurra (1 = direita, -1 = esquerda).
var _push: int = -1
var _feather_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.MOVE
	_timer = boss.gale_move_max_time
	var center: float = (boss.arena_min_x + boss.arena_max_x) / 2.0
	var hero_x: float = boss.get_target_x()
	# Ela fica do lado oposto ao do herói e sopra na direção dele.
	var side: float = -1.0 if hero_x >= center else 1.0
	var x: float = boss.arena_max_x - boss.gale_wall_margin if side > 0.0 else boss.arena_min_x + boss.gale_wall_margin
	_spot = Vector2(x, boss.gale_y)
	_push = -int(side)


func physics_update(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.MOVE:
			boss.steer_toward(_spot, boss.hover_speed * 1.6 * boss.get_speed_multiplier(), delta)
			boss.face_target_lazy()
			boss.update_flight_pose()
			if boss.global_position.distance_to(_spot) < MOVE_REACH or _timer <= 0.0:
				_phase = Phase.TELEGRAPH
				_timer = boss.gale_telegraph_time / boss.get_speed_multiplier()
				boss.set_facing(_push)
				boss.set_telegraph(true)
				boss.play_pose(BossEagle.POSE_WINGS_UP, _timer)
				boss.glint_wing_tips()
		Phase.TELEGRAPH:
			boss.brake(delta)
			if _timer <= 0.0:
				_start_blow()
		Phase.BLOW:
			boss.steer_toward(_spot, boss.hover_speed, delta)
			_feather_timer -= delta
			if _feather_timer <= 0.0:
				_feather_timer = boss.enraged_gale_feather_interval if boss.is_enraged() else boss.gale_feather_interval
				boss.drop_feather(_pick_feather_x())
			if _timer <= 0.0:
				boss.stop_wind()
				_phase = Phase.RECOVER
				_timer = boss.gale_recover_time
				boss.play_pose(BossEagle.POSE_BEAT, _timer)
		Phase.RECOVER:
			boss.brake(delta)
			if _timer <= 0.0:
				if boss.is_enraged():
					change_state(TALON_DIVE, {"chain": 1})
				else:
					change_state(HOVER)


func exit() -> void:
	boss.stop_wind()
	boss.set_telegraph(false)
	if boss.get_pose() != BossEagle.POSE_HOVER:
		boss.play_pose(BossEagle.POSE_HOVER)


## Para onde o vento empurra agora (0 = sem ventania).
func get_push() -> int:
	return _push if _phase == Phase.BLOW else 0


## Faixa (x inicial e final) da borda para onde o vento empurra.
func get_zone() -> Vector2:
	if _push < 0:
		var left: float = boss.arena_min_x - boss.gale_wall_margin
		return Vector2(left, left + boss.gale_zone_width)
	var right: float = boss.arena_max_x + boss.gale_wall_margin
	return Vector2(right - boss.gale_zone_width, right)


func _start_blow() -> void:
	_phase = Phase.BLOW
	_timer = boss.enraged_gale_time if boss.is_enraged() else boss.gale_time
	_feather_timer = 0.0
	boss.set_telegraph(false)
	boss.play_pose(BossEagle.POSE_GUST)
	boss.start_wind(_push, _timer)
	boss.shake(1.0, 0.2)


## Onde cai a próxima pena: em cima do herói se ele está na faixa da borda;
## senão, num ponto qualquer da faixa.
func _pick_feather_x() -> float:
	var zone: Vector2 = get_zone()
	if boss.target != null:
		var hero_x: float = boss.target.global_position.x
		if hero_x >= zone.x and hero_x <= zone.y:
			return hero_x
	return randf_range(zone.x, zone.y)
