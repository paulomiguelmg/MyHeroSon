extends BossTigerState

## Investida de 4 patas (ataque raro):
## 1. Antecipação: inclina e cai sobre as 4 patas (transição `drop`), avisando.
## 2. Ação: arranca (acelera em `dash_accel_time`, poeira atrás) e corre com a
##    animação casada com a velocidade (patas presas ao chão).
## 3. Bateu na parede: fica tonto (Stunned). Se a corrida acabar sem bater,
##    freia escorregando e soltando poeira.
## Ele só volta a ficar em pé no Idle (com a transição `stand_up`).

enum Phase { TELEGRAPH, RUN, BRAKE }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _run_timer: float = 0.0
## Distância (px) desde a última nuvem de poeira da frenagem.
var _skid_distance: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.enraged_dash_telegraph_time if boss.is_enraged() else boss.dash_telegraph_time
	_run_timer = boss.dash_max_time
	boss.set_on_all_fours(true)
	boss.play_pose(BossTiger.POSE_DROP, BossTiger.POSE_CROUCH, _timer * 0.7)
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.RUN
				boss.set_telegraph(false)
				boss.set_pose(BossTiger.POSE_RUN)
				boss.set_dash_damage(true)
				boss.spawn_dust(boss.to_world_point(Vector2(-24.0, 0.0)), boss.facing)
		Phase.RUN:
			_run_timer -= delta
			if boss.is_on_wall():
				boss.wall_impact()
				change_state(STUNNED)
				return
			if _run_timer <= 0.0:
				_phase = Phase.BRAKE
				_skid_distance = boss.skid_dust_spacing
				boss.set_dash_damage(false)
				boss.set_pose(BossTiger.POSE_CROUCH)
				return
			var top_speed: float = boss.dash_speed * boss.get_speed_multiplier()
			var accel: float = top_speed / maxf(boss.dash_accel_time, 0.01)
			boss.velocity.x = move_toward(boss.velocity.x, boss.facing * top_speed, accel * delta)
			boss.sync_run_animation(boss.velocity.x)
		Phase.BRAKE:
			var speed_before: float = absf(boss.velocity.x)
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.dash_brake_decel * delta)
			_skid_distance += speed_before * delta
			if _skid_distance >= boss.skid_dust_spacing and speed_before > 0.0:
				_skid_distance = 0.0
				boss.spawn_dust(boss.global_position, -boss.facing)
			if boss.velocity.x == 0.0 or boss.is_on_wall():
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_dash_damage(false)
	boss.set_pose_speed(1.0)
