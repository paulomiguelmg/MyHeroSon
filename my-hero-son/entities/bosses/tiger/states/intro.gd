extends BossTigerState

## Cai do teto esticado (pose de salto), pousa batendo as garras no chão,
## levanta e ruge com as garras no alto (pisca) antes de a luta começar.
## Enquanto isso não leva dano nem machuca por contato (pode cair perto
## do herói sem ser injusto).

const BLINK_TIME: float = 0.1

var _timer: float = 0.0
var _landed: bool = false
var _roaring: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	_timer = boss.intro_time
	_landed = false
	_roaring = false
	boss.set_pose(BossTiger.POSE_LEAP)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if not _landed:
		if boss.is_on_floor() and boss.target != null:
			_landed = true
			boss.face_target()
			boss.land_impact()
			var stand_time: float = maxf(boss.intro_time - boss.intro_roar_time, 0.1)
			boss.play_pose(BossTiger.POSE_RECOVER, &"", stand_time)
		return
	_timer -= delta
	if not _roaring and _timer <= boss.intro_roar_time:
		_roaring = true
		boss.play_pose(BossTiger.POSE_STOMP_RISE, BossTiger.POSE_STOMP_HOLD, boss.intro_roar_time * 0.5)
		boss.request_screen_shake(boss.pounce_shake_strength, boss.intro_roar_time)
	if _roaring:
		boss.set_telegraph(fmod(_timer, BLINK_TIME * 2.0) > BLINK_TIME)
	if _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_pose(BossTiger.POSE_IDLE)
	boss.health.invulnerable = false
	boss.contact_hitbox.active = true
	boss.begin_fight()
