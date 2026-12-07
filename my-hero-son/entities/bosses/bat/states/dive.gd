extends BossBatState

## Rasante em "V":
##   1. aviso: para no ar, vermelho, olhos brilhando, e uma linha de mira
##      acompanha o herói; no fim do aviso a linha trava (fica clara);
##   2. mergulha em linha reta na mira travada, deixando rastro;
##   3. sobe espelhado até a altura de voo (ou, se for a vez, pousa).
## Quem sai da linha depois da trava escapa.
## Data opcional: {"land": true/false} força pousar ou não (testes).

enum Phase { TELEGRAPH, DOWN, UP }

## Folga (px) entre o corpo e o chão para considerar que chegou embaixo.
const FLOOR_MARGIN: float = 4.0

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _direction: Vector2 = Vector2.ZERO
var _bottom_y: float = 0.0
var _land: bool = false
var _aim_point: Vector2 = Vector2.ZERO
var _locked: bool = false


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_phase = Phase.TELEGRAPH
	_timer = boss.dive_telegraph_time
	boss.velocity = Vector2.ZERO
	boss.set_telegraph(true)
	boss.spawn_glint(boss.eyes_point, BossBat.GLINT_COLOR)
	_locked = false
	if data.has("land"):
		_land = data["land"]
	else:
		boss.dives_until_landing -= 1
		_land = boss.dives_until_landing <= 0
	if _land:
		boss.dives_until_landing = boss.dives_per_landing


func physics_update(delta: float) -> void:
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity = Vector2.ZERO
			_timer -= delta
			if not _locked:
				boss.face_target()
				_aim_point = _get_aim_point()
				_locked = _timer <= boss.dive_lock_time
			boss.show_dive_sight(_aim_point, _locked)
			if _timer <= 0.0:
				_start_dive()
		Phase.DOWN:
			boss.velocity = _direction * boss.dive_speed * boss.get_speed_multiplier()
			boss.update_afterimages(delta)
			_timer -= delta
			if boss.global_position.y >= _bottom_y or boss.is_on_floor() or boss.is_on_wall() \
					or _timer <= 0.0:
				if _land:
					boss.heavy_impact()
					change_state(LANDED)
				else:
					_phase = Phase.UP
					boss.play_pose(BossBat.POSE_HOVER)
					_direction.y = -_direction.y
					_timer = boss.dive_max_time
		Phase.UP:
			boss.velocity = _direction * boss.dive_speed * boss.get_speed_multiplier()
			_timer -= delta
			if boss.global_position.y <= boss.hover_y or boss.is_on_wall() or _timer <= 0.0:
				change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	boss.play_pose(BossBat.POSE_HOVER)


## Para onde o rasante vai: o peito do herói. Indo pousar, o chão aos pés dele.
func _get_aim_point() -> Vector2:
	var aim: Vector2 = boss.get_target_point()
	var lowest: float = boss.floor_y - _get_half_height() - FLOOR_MARGIN
	if _land:
		aim.y = lowest
	return Vector2(aim.x, minf(aim.y, lowest))


## Mergulha na mira travada.
func _start_dive() -> void:
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	var aim: Vector2 = _aim_point
	_bottom_y = aim.y
	_direction = (aim - boss.global_position).normalized()
	if _direction.y < 0.2:
		# herói mais alto que o Morcego: mergulho raso, só para a frente
		_direction = Vector2(signf(_direction.x) if _direction.x != 0.0 else float(boss.facing), 0.4).normalized()
	boss.set_facing(int(signf(_direction.x)))
	_phase = Phase.DOWN
	_timer = boss.dive_max_time
	boss.play_pose(BossBat.POSE_DIVE)


func _get_half_height() -> float:
	var shape: RectangleShape2D = (boss.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	return shape.size.y / 2.0
