extends BossGiraffeState

## Derrotada: para tudo, pisca por um tempo e avisa a vitória.

@export var death_time: float = 1.6
@export var blink_time: float = 0.08

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = death_time
	boss.velocity = Vector2.ZERO
	boss.contact_hitbox.active = false
	boss.set_stomp_active(false)
	boss.set_telegraph(false)
	boss.hide_laser()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	boss.set_visual_visible(fmod(_timer, blink_time * 2.0) > blink_time)
	if _timer <= 0.0:
		boss.finish_defeat()
