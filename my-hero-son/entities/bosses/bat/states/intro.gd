extends BossBatState

## Desce voando do alto até a altura de voo e pisca antes de a luta
## começar. Enquanto isso não leva dano.

const BLINK_TIME: float = 0.1

var _timer: float = 0.0
var _arrived: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	_timer = boss.intro_time
	_arrived = false


func physics_update(delta: float) -> void:
	if not _arrived:
		var point: Vector2 = Vector2(boss.global_position.x, boss.hover_y)
		boss.fly_toward(point, boss.hover_speed * 1.5, delta)
		if boss.global_position.distance_to(point) < 2.0 and boss.target != null:
			_arrived = true
			boss.face_target()
		return
	boss.velocity = Vector2.ZERO
	_timer -= delta
	boss.set_telegraph(fmod(_timer, BLINK_TIME * 2.0) > BLINK_TIME)
	if _timer <= 0.0:
		change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.health.invulnerable = false
	boss.begin_fight()
