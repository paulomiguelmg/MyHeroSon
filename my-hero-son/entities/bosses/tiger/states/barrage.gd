extends BossTigerState
## Aproximação de quatro patas, dois cortes alternados e um X pesado.
## A direção é comprometida no aviso. Saltar por cima deixa as costas expostas.
enum Step { DROP, CHASE, BRANDISH, CUT, RESET, OPEN }
var step := Step.DROP
var index := 0
var _base_damage := 0
var _time := 0.0
var _duration := 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	index = 0
	_base_damage = boss.claw_hitbox.damage
	step = Step.DROP
	_time = .2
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
				step = Step.CHASE
				_time = .88
				boss.set_pose(BossTiger.POSE_RUN)
		Step.CHASE:
			var speed := 360. * boss.get_speed_multiplier()
			boss.velocity.x = move_toward(boss.velocity.x, boss.facing * speed, delta * 2800.)
			boss.sync_run_animation(boss.velocity.x)
			var gap := (boss.target.global_position.x - boss.global_position.x) * boss.facing
			if gap < 118. or _time <= 0. or boss.is_on_wall():
				step = Step.BRANDISH
				_time = .44
				boss.set_on_all_fours(false)
				boss.spawn_dust(boss.global_position, -boss.facing)
				boss.set_telegraph(true)
				boss.play_pose(BossTiger.POSE_CLAW_WINDUP, &"", .35)
				boss.warn_claw()
		Step.BRANDISH, Step.RESET:
			boss.velocity.x = move_toward(boss.velocity.x, 0., delta * 3000.)
			if step == Step.RESET:
				boss.armor.link = smoothstep(0., _duration, _duration - _time)
			else:
				boss.armor.anticipation = boss.armor.FIRST_LEAD * (1. - smoothstep(0., .08, _time))
			if _time <= 0.:
				_start_cut()
		Step.CUT:
			var u := clampf(1. - _time / _duration, 0., 1.)
			boss.cut_progress = u
			boss.velocity.x = boss.facing * sin(u * PI) * (360. if index == 2 else 245.)
			# Mantém espaço para fechar o X quando Miguel está contra a parede.
			if (boss.target.global_position.x - boss.global_position.x) * boss.facing < 42.:
				boss.velocity.x = 0.
			boss.claw_hitbox.active = u >= .25 and u <= .90
			if _time <= 0.:
				boss.velocity.x = 0.
				boss.set_claw_active(false)
				index += 1
				if index == 3:
					step = Step.OPEN
					_time = .65
					boss.cut_progress = -1.
					boss.play_pose(BossTiger.POSE_CLAW_RECOVER, BossTiger.POSE_IDLE, .38)
					boss.spawn_dust(boss.global_position)
				else:
					step = Step.RESET
					_duration = .18 if index == 2 else .09
					_time = _duration
					boss.cut_progress = 1.01
					if index == 2:
						boss.set_telegraph(true)
		Step.OPEN:
			if _time <= 0.:
				change_state(IDLE)


func _start_cut() -> void:
	boss.armor.anticipation = 0.
	boss.armor.link = 0.
	step = Step.CUT
	_duration = [.17, .15, .22][index]
	_time = _duration
	boss.set_telegraph(false)
	boss.cut_progress = 0.
	boss.cut_hand = 0 if index == 1 else 1
	boss.cross_cut = index == 2
	boss.claw_hitbox.reset_hits()
	boss.claw_hitbox.damage = _base_damage if index == 2 else 2
	Audio.play(&"slash", boss.global_position)


func exit() -> void:
	boss.armor.anticipation = 0.
	boss.armor.link = 0.
	boss.set_claw_active(false)
	boss.claw_hitbox.damage = _base_damage
	boss.cut_hand = 1
	boss.cut_progress = -1.
	boss.cross_cut = false
	boss.set_pose_speed(1.)
	boss.set_telegraph(false)
	boss.set_on_all_fours(false)
	boss.velocity.x = 0.
