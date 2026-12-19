extends BossMotherState

## Fechada, respirando, olhando para o herói. Depois de `idle_time`
## escolhe o próximo ataque (furiosa: invoca cuspidoras quando há vaga).

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.set_exposed(false)
	boss.set_pose(BossJungleMother.Pose.CLOSED)
	_timer = boss.scaled_time(boss.idle_time)


func physics_update(delta: float) -> void:
	boss.face_target()
	_timer -= delta
	if _timer > 0.0:
		return
	if boss.wants_summon():
		change_state(SUMMON)
		return
	boss.attacks_since_summon += 1
	var options: Array[StringName] = [SWEEP, DROP, SEEDS]
	change_state(boss.pick_attack(options, boss.max_repeats))
