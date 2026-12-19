extends BossSamuraiPigState

## Golpe de cima (salto com mergulho):
## 1. Aviso: agacha erguendo a katana, avermelhado, com a lâmina brilhando.
## 2. Salta alto em arco na direção do herói; no alto para um instante
##    (`overhead_hang_time`) e mergulha cravando a katana (o corpo machuca
##    descendo).
## 3. Crava a espada no chão: tremor e duas ondas, uma para cada lado
##    (pule por cima). Fica um tempo com a espada cravada e vai para a janela.

enum Phase { TELEGRAPH, RISE, HANG, DIVE, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _air_timer: float = 0.0
var _started: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.TELEGRAPH
	_timer = boss.overhead_telegraph_time / boss.get_speed_multiplier()
	_started = false


func physics_update(delta: float) -> void:
	if _phase == Phase.TELEGRAPH and not _started:
		if wait_landing(delta):
			return
		_begin_telegraph()
	_timer -= delta
	_air_timer -= delta
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			if _timer <= 0.0:
				_jump()
		Phase.RISE:
			boss.apply_gravity(delta)
			# chegou ao alto (ou bateu no teto): para no ar
			if boss.velocity.y >= 0.0 or _air_timer <= 0.0:
				_phase = Phase.HANG
				_timer = boss.overhead_hang_time
				boss.velocity = Vector2.ZERO
				boss.face_target()
				boss.blade_glint()
				boss.set_pose(BossSamuraiPig.POSE_FALL)
		Phase.HANG:
			boss.velocity = Vector2.ZERO
			if _timer <= 0.0:
				_phase = Phase.DIVE
				boss.set_body_attack(boss.overhead_damage)
				boss.play_pose(BossSamuraiPig.POSE_DIVE)
		Phase.DIVE:
			boss.velocity = Vector2(0.0, boss.overhead_dive_speed)
			if boss.is_on_floor() or _air_timer <= 0.0:
				_land()
		Phase.RECOVER:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_body_attack(0)


func _begin_telegraph() -> void:
	_started = true
	boss.face_target()
	boss.velocity.x = 0.0
	boss.set_telegraph(true)
	boss.blade_glint()
	boss.play_pose(BossSamuraiPig.POSE_OVERHEAD_RAISE, &"", _timer)


func _jump() -> void:
	_phase = Phase.RISE
	_air_timer = boss.overhead_max_time
	boss.set_telegraph(false)
	boss.face_target()
	# tempo de subida: até o alto do salto, onde ele para e mergulha
	var rise_time: float = boss.overhead_jump_velocity / boss.gravity
	var target_x: float = boss.target.global_position.x if boss.target else boss.global_position.x
	var max_speed: float = boss.overhead_max_horizontal_speed * boss.get_speed_multiplier()
	boss.velocity = Vector2(
		clampf((target_x - boss.global_position.x) / rise_time, -max_speed, max_speed),
		-boss.overhead_jump_velocity
	)
	boss.kick_dust(0, 10)
	boss.play_pose(BossSamuraiPig.POSE_JUMP)


func _land() -> void:
	_phase = Phase.RECOVER
	_timer = boss.overhead_recover_time
	boss.set_body_attack(0)
	boss.velocity = Vector2.ZERO
	boss.land_impact()
	boss.play_pose(BossSamuraiPig.POSE_OVERHEAD_SLAM)
	for side: int in [-1, 1]:
		boss.spawn_wave(side)
