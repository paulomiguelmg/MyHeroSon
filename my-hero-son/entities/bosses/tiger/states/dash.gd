extends BossTigerState

## Investida de 4 patas (ataque raro): cai sobre as 4 patas avisando,
## corre até bater na parede e fica tonto. É a janela para contra-atacar.
## Ele só volta a ficar em pé no Idle (depois de tonto).

var _telegraph_timer: float = 0.0
var _run_timer: float = 0.0
var _running: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_telegraph_timer = boss.enraged_dash_telegraph_time if boss.is_enraged() else boss.dash_telegraph_time
	_run_timer = boss.dash_max_time
	_running = false
	boss.set_on_all_fours(true)
	boss.set_pose(BossTiger.POSE_CROUCH)
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	if not _running:
		boss.velocity.x = 0.0
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_running = true
			boss.set_telegraph(false)
			boss.set_pose(BossTiger.POSE_CHARGE)
			boss.set_dash_damage(true)
		return
	_run_timer -= delta
	if boss.is_on_wall():
		boss.wall_impact()
		change_state(STUNNED)
		return
	if _run_timer <= 0.0:
		change_state(IDLE)
		return
	boss.velocity.x = boss.facing * boss.dash_speed * boss.get_speed_multiplier()


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_dash_damage(false)
