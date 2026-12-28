extends BossTigerState
## Aproximação de quatro patas, dois cortes alternados e um X pesado.
## A direção é comprometida no aviso. Saltar por cima deixa as costas expostas.
enum Step { DROP, CHASE, BRANDISH, CUT, RESET, OPEN }
var step := Step.DROP
var index := 0
var _base_damage := 0
var _time := 0.0
var _duration := 1.0
var _stop_x := 0.0


func progress() -> float:
	return clampf(1. - _time / _duration, 0., 1.)


func _begin(next: Step, duration: float) -> void:
	step = next
	_duration = duration
	_time = duration


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	index = 0
	_base_damage = boss.claw_hitbox.damage
	boss.parrying = true
	_begin(Step.DROP, .2)
	boss.face_target()
	boss.set_on_all_fours(true)
	boss.play_pose(BossTiger.POSE_DROP, BossTiger.POSE_CROUCH, _time)
	boss.velocity.x = 0.


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_time -= delta
	match step:
		Step.DROP:
			if _time <= 0.:
				_begin(Step.CHASE, .88)
				boss.set_pose(BossTiger.POSE_RUN)
		Step.CHASE:
			var speed := 360. * boss.get_speed_multiplier()
			boss.velocity.x = move_toward(boss.velocity.x, boss.facing * speed, delta * 2800.)
			boss.sync_run_animation(boss.velocity.x)
			var gap := (boss.target.global_position.x - boss.global_position.x) * boss.facing
			if gap < 118. or _time <= 0. or boss.is_on_wall():
				_begin(Step.BRANDISH, .44)
				# O bote fica comprometido no aviso. Se Miguel cruzar,
				# o Tigre não acompanha a esquiva nem vira o X.
				_stop_x = boss.target.global_position.x - 42.0 * boss.facing
				boss.set_on_all_fours(false)
				boss.spawn_dust(boss.global_position, -boss.facing)
				boss.set_telegraph(true)
				boss.play_pose(BossTiger.POSE_CLAW_WINDUP, &"", .35)
				boss.warn_claw()
		Step.BRANDISH, Step.RESET:
			boss.velocity.x = move_toward(boss.velocity.x, 0., delta * 3000.)
			if _time <= 0.:
				_start_cut()
		Step.CUT:
			var u := progress()
			var reach := maxf(0., (_stop_x - boss.global_position.x) * boss.facing)
			var speed: float = sin(u * PI) * [245., 380., 360.][index]
			boss.velocity.x = boss.facing * minf(speed, reach / delta)
			boss.claw_hitbox.active = u >= .25 and u <= .90
			if _time <= 0.:
				boss.velocity.x = 0.
				boss.set_claw_active(false)
				index += 1
				if index == 3:
					_begin(Step.OPEN, .65)
					boss.play_pose(BossTiger.POSE_CLAW_RECOVER, BossTiger.POSE_IDLE, .38)
					boss.spawn_dust(boss.global_position)
				else:
					_begin(Step.RESET, .18 if index == 2 else .09)
					if index == 2:
						boss.set_telegraph(true)
		Step.OPEN:
			if _time <= 0.:
				change_state(IDLE)


func _start_cut() -> void:
	# A manopla livre defende até o golpe com as duas garras.
	boss.parrying = index < 2
	_begin(Step.CUT, [.17, .15, .22][index])
	boss.set_telegraph(false)
	boss.claw_hitbox.reset_hits()
	boss.claw_hitbox.damage = _base_damage if index == 2 else 2
	Audio.play(&"slash", boss.global_position)


func exit() -> void:
	boss.parrying = false
	boss.set_claw_active(false)
	boss.claw_hitbox.damage = _base_damage
	boss.set_pose_speed(1.)
	boss.set_telegraph(false)
	boss.set_on_all_fours(false)
	boss.velocity.x = 0.
