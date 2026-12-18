extends BossSamuraiPigState

## Katana bumerangue:
## 1. Aviso: leva a mão à katana das costas, avermelhado, com brilho no cabo
##    (`throw_windup_time`).
## 2. Arremessa a 2ª katana girando (PigKatanaBoomerang): ela vai até perto
##    da parede ou do alcance e volta para a mão dele, acertando de novo.
## 3. Espera parado, de braço estendido, e pega a katana (pose `catch`).
##    Se ela sumir (ou demorar demais, `throw_max_wait`), segue assim mesmo.
## Depois vai para a janela (Idle).

enum Phase { WINDUP, WAIT, CATCH }

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _katana: PigKatanaBoomerang
var _caught: bool = false
var _started: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.WINDUP
	_katana = null
	_caught = false
	_started = false
	boss.set_guard_stance(false)


func physics_update(delta: float) -> void:
	if _phase == Phase.WINDUP and not _started:
		if wait_landing(delta):
			return
		_begin_windup()
	boss.apply_gravity(delta)
	boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.walk_accel * delta)
	_timer -= delta
	match _phase:
		Phase.WINDUP:
			if _timer <= 0.0:
				_release()
		Phase.WAIT:
			if _caught or not is_instance_valid(_katana) or _timer <= 0.0:
				_catch()
		Phase.CATCH:
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	if is_instance_valid(_katana):
		_katana.queue_free()
	_katana = null
	boss.set_katana_back()


func _begin_windup() -> void:
	_started = true
	_timer = boss.throw_windup_time / boss.get_speed_multiplier()
	boss.face_target()
	boss.set_telegraph(true)
	boss.back_katana_glint()
	boss.play_pose(BossSamuraiPig.POSE_THROW, &"", _timer * boss.throw_pose_stretch)


func _release() -> void:
	_phase = Phase.WAIT
	_timer = boss.throw_max_wait
	boss.set_telegraph(false)
	_katana = boss.throw_katana()
	if _katana:
		_katana.caught.connect(func() -> void: _caught = true)
	boss.kick_dust(-boss.facing, 4)


func _catch() -> void:
	_phase = Phase.CATCH
	_timer = boss.catch_time
	if is_instance_valid(_katana) and not _caught:
		_katana.queue_free()
	_katana = null
	boss.set_katana_back()
	boss.play_pose(BossSamuraiPig.POSE_CATCH, BossSamuraiPig.POSE_GUARD, boss.catch_time)
	boss.spawn_sparks(boss.to_world_point(boss.throw_hand_point), Vector2(-boss.facing, -0.5),
		BossSamuraiPig.SPARK_COLOR, 6)
