extends BossSamuraiPigState

## Apresentação: de pé no chão, olha para o herói e, no fim, a lâmina brilha.
## Enquanto isso não leva dano nem machuca.

## Quanto (s) antes do fim a lâmina brilha.
const GLINT_LEAD_TIME: float = 0.4

var _timer: float = 0.0
var _glinted: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	boss.set_slash_active(false)
	boss.set_guard_stance(false)
	boss.set_pose(BossSamuraiPig.POSE_IDLE)
	_timer = boss.intro_time
	_glinted = false


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if not boss.is_on_floor() or boss.target == null:
		return
	boss.face_target()
	_timer -= delta
	if not _glinted and _timer <= GLINT_LEAD_TIME:
		_glinted = true
		boss.blade_glint()
		boss.play_pose(BossSamuraiPig.POSE_IAI_READY, BossSamuraiPig.POSE_GUARD, GLINT_LEAD_TIME)
	if _timer <= 0.0:
		change_state(GUARD)


func exit() -> void:
	boss.health.invulnerable = false
	boss.contact_hitbox.active = true
	boss.begin_fight()
