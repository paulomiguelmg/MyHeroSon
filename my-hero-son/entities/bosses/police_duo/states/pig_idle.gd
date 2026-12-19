extends BossSamuraiPigState

## Janela depois de cada ataque: parado, de guarda aberta, por
## `guard_open_time` (mais curta com duas katanas; se terminou o ataque no ar, cai primeiro). Depois volta
## à guarda.

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.set_guard_stance(false)
	boss.set_telegraph(false)
	_timer = boss.get_open_time()
	boss.set_pose(BossSamuraiPig.POSE_IDLE)


func physics_update(delta: float) -> void:
	boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.walk_accel * delta)
	boss.apply_gravity(delta)
	# depois da pose curtinha de dano, volta à pose parada
	if not boss.is_hurt_pose_playing():
		boss.set_pose(BossSamuraiPig.POSE_IDLE)
	_timer -= delta
	if _timer <= 0.0:
		change_state(GUARD)
