extends BossSamuraiPigState

## Golpe de cima:
## 1. Aviso: agacha avermelhado, com a lâmina brilhando.
## 2. Salta em arco na direção do herói; descendo, a espada machuca.
## 3. Crava a espada no chão: tremor e duas ondas, uma para cada lado
##    (pule por cima). Fica um tempo com a espada cravada e vai para a janela.

enum Phase { TELEGRAPH, AIR, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _airborne: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.overhead_telegraph_time / boss.get_speed_multiplier()
	_airborne = false
	boss.velocity.x = 0.0
	boss.set_telegraph(true)
	boss.blade_glint()


func physics_update(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			if _timer <= 0.0:
				_jump()
		Phase.AIR:
			if not boss.is_on_floor():
				_airborne = true
				# descendo, a espada vem cravando
				boss.set_body_attack(boss.overhead_damage if boss.velocity.y > 0.0 else 0)
				if _timer <= 0.0:
					boss.velocity.x = 0.0
			elif _airborne or _timer <= 0.0:
				_land()
				return
			boss.apply_gravity(delta)
		Phase.RECOVER:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_body_attack(0)


func _jump() -> void:
	_phase = Phase.AIR
	_timer = boss.overhead_max_time
	boss.set_telegraph(false)
	boss.face_target()
	# Tempo no ar de um salto que sobe e desce até a mesma altura.
	var flight_time: float = 2.0 * boss.overhead_jump_velocity / boss.gravity
	var target_x: float = boss.target.global_position.x if boss.target else boss.global_position.x
	var max_speed: float = boss.overhead_max_horizontal_speed * boss.get_speed_multiplier()
	boss.velocity = Vector2(
		clampf((target_x - boss.global_position.x) / flight_time, -max_speed, max_speed),
		-boss.overhead_jump_velocity
	)


func _land() -> void:
	_phase = Phase.RECOVER
	_timer = boss.overhead_recover_time
	boss.set_body_attack(0)
	boss.velocity.x = 0.0
	boss.land_impact()
	for side: int in [-1, 1]:
		boss.spawn_wave(side)
