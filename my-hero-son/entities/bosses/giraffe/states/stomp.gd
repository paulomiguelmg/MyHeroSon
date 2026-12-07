extends BossGiraffeState

## Pisão: firma o corpo e ergue a pata (aviso, `stomp_up`), bate a pata no
## chão (o corpo afunda com o peso e assenta, pose `land`) e depois trota
## para longe. Pega quem está na frente e embaixo da barriga.
## Furiosa: o pisão solta ondas de choque para os dois lados (pule).

enum Phase { TELEGRAPH, ACTIVE, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity.x = 0.0
	boss.face_target()
	boss.set_pose(BossGiraffe.POSE_STOMP)
	boss.set_telegraph(true)
	boss.spawn_glint(boss.stomp_glint_point, BossGiraffe.GLINT_COLOR)
	_phase = Phase.TELEGRAPH
	_timer = boss.stomp_telegraph_time


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer > 0.0:
		return
	match _phase:
		Phase.TELEGRAPH:
			boss.set_telegraph(false)
			boss.set_stomp_active(true)
			boss.ground_impact()
			if boss.is_enraged():
				boss.spawn_shockwaves()
			_phase = Phase.ACTIVE
			_timer = boss.stomp_active_time
		Phase.ACTIVE:
			boss.set_stomp_active(false)
			_phase = Phase.RECOVER
			_timer = boss.stomp_recover_time
		Phase.RECOVER:
			change_state(TROT)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_stomp_active(false)
	boss.set_pose(BossGiraffe.POSE_IDLE)
