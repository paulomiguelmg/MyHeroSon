extends BossBatState

## Pousado no chão depois de um rasante, em quatro tempos:
##   1. pouso: o corpo desce até o chão e assenta (pose `land`: da pose em pé
##      até agachada), com poeira e tremor;
##   2. parado, ofegante e fácil de acertar;
##   3. aviso: pisca vermelho e agacha mais um pouco (vai pular);
##   4. decolagem: empurra o chão com as pernas (poeira) e abre as asas
##      (pose `takeoff`), depois solta do chão com um impulso para cima.

enum Phase { LAND, REST, WARN, TAKEOFF }

const WARN_TIME: float = 0.3
## Gravidade enquanto pousado (para encostar no chão).
const LANDED_FALL_SPEED: float = 300.0

var _phase: Phase = Phase.LAND
var _timer: float = 0.0
var _pushed: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.LAND
	_timer = boss.land_time
	_pushed = false
	# A pose do pouso usa a origem agachada (tronco a 15 px do chão); a
	# pose em pé do 1º quadro fica onde o corpo estava.
	var crouch_y: float = boss.floor_y - _get_half_height()
	boss.global_position.y = crouch_y
	boss.velocity = Vector2(0.0, LANDED_FALL_SPEED)
	boss.play_pose(BossBat.POSE_LAND, boss.land_time)
	boss.spawn_dust(boss.global_position.x)
	boss.heavy_impact()


func physics_update(delta: float) -> void:
	boss.velocity = Vector2(0.0, LANDED_FALL_SPEED)
	_timer -= delta
	match _phase:
		Phase.LAND:
			if _timer <= 0.0:
				_phase = Phase.REST
				_timer = boss.landed_time - WARN_TIME
				boss.play_pose(BossBat.POSE_LANDED)
		Phase.REST:
			if _timer <= 0.0:
				_phase = Phase.WARN
				_timer = WARN_TIME
				boss.set_telegraph(true)
				boss.sink = boss.takeoff_crouch
		Phase.WARN:
			if _timer <= 0.0:
				_phase = Phase.TAKEOFF
				_timer = boss.takeoff_time
				boss.set_telegraph(false)
				boss.sink = 0.0
				boss.face_target()
				boss.play_pose(BossBat.POSE_TAKEOFF, boss.takeoff_time)
		Phase.TAKEOFF:
			if not _pushed and boss.get_pose_frame() >= boss.takeoff_push_frame:
				_pushed = true
				boss.spawn_dust(boss.global_position.x)
				boss.shake(1.0, 0.12)
			if _timer <= 0.0:
				# A pose em pé do fim da decolagem tem o tronco mais alto:
				# o corpo sobe junto e sai voando.
				boss.global_position.y -= BossBat.STAND_TORSO_RISE
				boss.velocity = Vector2(0.0, -boss.takeoff_impulse)
				boss.play_pose(BossBat.POSE_HOVER)
				change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.sink = 0.0
	if boss.get_pose() != BossBat.POSE_HOVER:
		boss.play_pose(BossBat.POSE_HOVER)


func _get_half_height() -> float:
	var shape: RectangleShape2D = (boss.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	return shape.size.y / 2.0
