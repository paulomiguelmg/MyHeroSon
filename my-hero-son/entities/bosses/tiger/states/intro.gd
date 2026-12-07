extends BossTigerState

## Cai do teto, pousa e "ruge" (pisca) antes de a luta começar.
## Enquanto isso não leva dano nem machuca por contato (pode cair perto
## do herói sem ser injusto).

const BLINK_TIME: float = 0.1

var _timer: float = 0.0
var _landed: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	_timer = boss.intro_time
	_landed = false


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if not _landed:
		if boss.is_on_floor() and boss.target != null:
			_landed = true
			boss.face_target()
			boss.land_impact()
		return
	_timer -= delta
	boss.set_telegraph(fmod(_timer, BLINK_TIME * 2.0) > BLINK_TIME)
	if _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.health.invulnerable = false
	boss.contact_hitbox.active = true
	boss.begin_fight()
