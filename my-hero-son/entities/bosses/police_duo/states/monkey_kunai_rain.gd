extends BossNinjaMonkeyState

## Chuva de kunais (o ataque em dupla: força o herói a sair dos degraus):
## 1. Preparação: avermelhado, joga as kunais para cima (`rain_windup_time`).
## 2. Marcas em cima dos dois degraus (`rain_mark_time`).
## 3. As kunais caem do teto nas marcas; fica `rain_recover_time` e volta à viga.

enum Phase { WINDUP, MARK, RECOVER }

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _points: Array[Vector2] = []


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity = Vector2.ZERO
	_phase = Phase.WINDUP
	_timer = boss.rain_windup_time
	boss.set_telegraph(true)
	boss.spawn_glint(boss.hand_point, BossNinjaMonkey.GLINT_COLOR)


func physics_update(delta: float) -> void:
	boss.velocity = Vector2.ZERO
	_timer -= delta
	match _phase:
		Phase.WINDUP:
			if _timer <= 0.0:
				_phase = Phase.MARK
				_timer = boss.rain_mark_time
				_points = boss.get_rain_points()
				for point: Vector2 in _points:
					boss.spawn_rain_mark(point)
		Phase.MARK:
			if _timer <= 0.0:
				for point: Vector2 in _points:
					boss.drop_rain_kunai(point.x)
				boss.set_telegraph(false)
				_phase = Phase.RECOVER
				_timer = boss.rain_recover_time
		Phase.RECOVER:
			if _timer <= 0.0:
				change_state(PERCH)


func exit() -> void:
	boss.set_telegraph(false)
