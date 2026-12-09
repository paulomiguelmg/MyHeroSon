extends BossGiraffeState

## Tiro de precisão: o laser segue o herói (mirando), trava e pisca
## (aviso final) e o rifle dispara um tiro rápido na linha do laser.
## Normal: 1 tiro. Furiosa: rajada de vários tiros, cada um com nova mira.
## Quem chama pode pedir outra quantidade de tiros, outra mira entre eles e
## o estado seguinte (o poleiro usa isso): data {shots, aim_time, next}.

enum Phase { AIM, LOCK, RECOVER }

var _phase: Phase = Phase.AIM
var _timer: float = 0.0
var _shots_left: int = 0
var _aim: Vector2 = Vector2.RIGHT
var _between_aim_time: float = 0.0
var _next_state: StringName = IDLE


func enter(_previous_state: StringName, data: Dictionary) -> void:
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_AIM)
	_shots_left = data.get(&"shots", boss.enraged_shots if boss.is_enraged() else 1)
	_between_aim_time = data.get(&"aim_time", boss.burst_aim_time)
	_next_state = data.get(&"next", IDLE)
	_start_aim(boss.enraged_aim_time if boss.is_enraged() else boss.aim_time)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.AIM:
			boss.face_target()
			_aim = _current_aim()
			boss.show_laser(_aim, false)
			if _timer <= 0.0:
				_phase = Phase.LOCK
				_timer = boss.lock_time
				# estrelinha na boca do rifle: "travou, saia da linha"
				boss.spawn_glint(boss.muzzle_offset, BossGiraffe.GLINT_COLOR)
		Phase.LOCK:
			# laser travado piscando: é a hora de sair da linha
			boss.show_laser(_aim, true, int(_timer / 0.05) % 2 == 0)
			if _timer <= 0.0:
				boss.fire_shot(_aim)
				_shots_left -= 1
				if _shots_left > 0:
					_start_aim(_between_aim_time)
				else:
					boss.hide_laser()
					_phase = Phase.RECOVER
					_timer = boss.shot_recover_time
		Phase.RECOVER:
			if _timer <= 0.0:
				change_state(_next_state)


func exit() -> void:
	boss.hide_laser()


func _start_aim(time: float) -> void:
	_phase = Phase.AIM
	_timer = time


func _current_aim() -> Vector2:
	var direction: Vector2 = boss.get_target_point() - boss.get_muzzle_position()
	# o rifle não mira para trás: no máximo reto para baixo/cima do lado da frente
	if signf(direction.x) != boss.facing:
		direction.x = boss.facing * 0.01
	return direction.normalized()
