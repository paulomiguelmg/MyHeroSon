extends BossEagleState

## Rajada de penas-lâmina, em quatro tempos:
##   1. sobe para o alto, um pouco ao lado do herói (`feather_y`);
##   2. aviso: ergue as asas (pose `wings_up`), fica avermelhada e as pontas
##      das asas brilham;
##   3. batida (pose `beat`): solta o leque de penas na direção do herói, com
##      tremor e um coice para cima. As penas descem em diagonal e ficam
##      cravadas no chão; entre elas há vão para o herói;
##   4. recuperação: volta a pairar.
## Furiosa: depois de `feather_volley_gap` ergue as asas de novo e solta uma
## segunda rajada mirada de novo no herói (quem ficou parado no vão é pego).

enum Phase { RISE, TELEGRAPH, RELEASE, RECOVER }

## Chegou perto o bastante do ponto de onde atira (px).
const RISE_REACH: float = 14.0

var _phase: Phase = Phase.RISE
var _timer: float = 0.0
var _volleys: int = 1


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_volleys = data.get("volleys", 2 if boss.is_enraged() else 1)
	_phase = Phase.RISE
	_timer = boss.feather_rise_max_time


func physics_update(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.RISE:
			var goal := Vector2(_get_goal_x(), boss.feather_y)
			boss.steer_toward(goal, boss.hover_speed * 1.4 * boss.get_speed_multiplier(), delta)
			boss.face_target_lazy()
			boss.update_flight_pose()
			if boss.global_position.distance_to(goal) < RISE_REACH or _timer <= 0.0:
				_start_telegraph(boss.enraged_feather_telegraph_time if boss.is_enraged() else boss.feather_telegraph_time)
		Phase.TELEGRAPH:
			boss.brake(delta)
			if _timer <= 0.0:
				_release()
		Phase.RELEASE:
			boss.brake(delta, boss.attack_brake * 0.3)
			if _timer <= 0.0:
				if _volleys > 0:
					_start_telegraph(boss.feather_volley_gap)
				else:
					_phase = Phase.RECOVER
					_timer = boss.feather_recover_time * 0.5
					boss.play_pose(BossEagle.POSE_HOVER)
		Phase.RECOVER:
			boss.brake(delta)
			boss.update_flight_pose()
			if _timer <= 0.0:
				change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	if boss.get_pose() != BossEagle.POSE_HOVER:
		boss.play_pose(BossEagle.POSE_HOVER)


## Fica do lado em que já está, a `feather_offset` do herói (dentro da arena).
func _get_goal_x() -> float:
	var x: float = boss.get_target_x() + boss.get_side() * boss.feather_offset
	if x < boss.arena_min_x or x > boss.arena_max_x:
		x = boss.get_target_x() - boss.get_side() * boss.feather_offset
	return clampf(x, boss.arena_min_x, boss.arena_max_x)


func _start_telegraph(time: float) -> void:
	_phase = Phase.TELEGRAPH
	_timer = time
	boss.face_target()
	boss.set_telegraph(true)
	boss.play_pose(BossEagle.POSE_WINGS_UP, time)
	boss.glint_wing_tips()


func _release() -> void:
	_phase = Phase.RELEASE
	_volleys -= 1
	_timer = boss.feather_recover_time * 0.5
	boss.set_telegraph(false)
	boss.face_target()
	boss.play_pose(BossEagle.POSE_BEAT, _timer)
	boss.throw_feathers()
	boss.shake(1.5, 0.15)
	boss.velocity = Vector2(0.0, -boss.feather_recoil_speed)
