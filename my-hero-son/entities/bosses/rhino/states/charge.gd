extends BossRhinoState

## Investida com o chifre-broca:
## 1. Aviso: abaixa a cabeça com a broca para a frente, raspa a pata (poeira
##    atrás) e a broca gira e brilha.
## 2. Corrida: arranca acelerando, com a animação casada com a velocidade
##    (pés presos ao chão). O corpo fica mais baixo, mas ainda alto demais
##    para pular: escape subindo no degrau de cima de um andaime.
##    Pedras caídas no caminho são arrebentadas.
## 3. Bate na parede: tremor, pedras caem do teto e fica tonto (Stunned).
## Furioso: depois da 1ª batida, vira e faz uma 2ª investida (aviso mais curto).

enum Phase { TELEGRAPH, RUN, TURN }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _run_timer: float = 0.0
var _dust_timer: float = 0.0
var _charges_left: int = 1


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_charges_left = 2 if boss.is_enraged() else 1
	_start_telegraph(boss.enraged_charge_telegraph_time if boss.is_enraged() else boss.charge_telegraph_time)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			_timer -= delta
			_dust_timer -= delta
			if _dust_timer <= 0.0:
				_dust_timer = boss.scrape_dust_interval
				boss.spawn_dust(boss.to_world_point(Vector2(-BossRhino.SCRAPE_DUST_OFFSET, 0.0)), -boss.facing)
			if _timer <= 0.0:
				_phase = Phase.RUN
				_run_timer = boss.charge_max_time
				boss.set_telegraph(false)
				boss.set_pose(BossRhino.POSE_RUN)
				boss.spawn_dust(boss.to_world_point(Vector2(-BossRhino.LAUNCH_DUST_OFFSET, 0.0)), boss.facing)
		Phase.RUN:
			_run_timer -= delta
			# só conta como parede depois de arrancar (no 1º quadro a velocidade é 0)
			if (boss.is_on_wall() and boss.velocity.x != 0.0) or _run_timer <= 0.0:
				_hit_wall()
				return
			var top_speed: float = boss.charge_speed * boss.get_speed_multiplier()
			var accel: float = top_speed / maxf(boss.charge_accel_time, 0.01)
			boss.velocity.x = move_toward(boss.velocity.x, boss.facing * top_speed, accel * delta)
			boss.sync_run_animation(boss.velocity.x)
			boss.smash_rocks_in_path()
		Phase.TURN:
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.stun_bounce_speed * 4.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_start_telegraph(boss.charge_followup_telegraph_time)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_charging(false)


## Quantas investidas ainda faltam (o teste usa).
func get_charges_left() -> int:
	return _charges_left


func _start_telegraph(time: float) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = time
	_dust_timer = 0.0
	boss.velocity.x = 0.0
	boss.set_charging(true)
	boss.set_telegraph(true)
	boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_CHARGE, minf(time * 0.3, 0.15))
	boss.spawn_glint(boss.drill_tip_point, BossRhino.GLINT_COLOR)


func _hit_wall() -> void:
	boss.wall_impact()
	_charges_left -= 1
	if _charges_left > 0:
		# furioso: quica um pouco, vira e prepara a 2ª investida
		_phase = Phase.TURN
		_timer = boss.charge_turn_time
		boss.velocity.x = -boss.facing * boss.stun_bounce_speed
		boss.play_pose(BossRhino.POSE_TURN, BossRhino.POSE_CHARGE, boss.charge_turn_time * 0.5)
		return
	change_state(STUNNED)
