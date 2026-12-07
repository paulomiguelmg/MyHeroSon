extends BossBatState

## Enxame (só furioso), com antecipação e recuperação:
##   1. freia, sobe um pouco batendo as asas rápido (vermelha) e no fim puxa
##      as asas (pose `scream_windup`);
##   2. grita (pose `scream`) e solta os morceguinhos, com faíscas rosa;
##   3. fecha as asas voltando a pairar (`scream_recover`).

enum Phase { CALL, RELEASE, RECOVER }

## Subida (px/s) enquanto chama o enxame.
const RISE_SPEED: float = 35.0
## Parte final do aviso (fração) puxando as asas.
const WINDUP_RATIO: float = 0.4

var _phase: Phase = Phase.CALL
var _timer: float = 0.0
var _windup: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.CALL
	_timer = boss.swarm_telegraph_time
	_windup = false
	boss.velocity.y = -RISE_SPEED
	boss.face_target()
	boss.play_pose(BossBat.POSE_HOVER)
	boss.set_fast_flap(true)
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.CALL:
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.attack_brake * delta)
			boss.velocity.y = move_toward(boss.velocity.y, 0.0, RISE_SPEED * delta)
			var windup_time: float = boss.swarm_telegraph_time * WINDUP_RATIO
			if not _windup and _timer <= windup_time:
				_windup = true
				boss.play_pose(BossBat.POSE_SCREAM_WINDUP, windup_time)
			if _timer <= 0.0:
				_phase = Phase.RELEASE
				_timer = boss.wave_recover_time * 0.5
				boss.set_telegraph(false)
				boss.play_pose(BossBat.POSE_SCREAM)
				boss.spawn_swarm()
				boss.spawn_sparks(boss.global_position, Vector2.UP, BossBat.SPARK_COLOR, 12)
				boss.shake(1.5, 0.15)
		Phase.RELEASE:
			boss.brake(delta)
			if _timer <= 0.0:
				_phase = Phase.RECOVER
				_timer = boss.wave_recover_time * 0.5
				boss.play_pose(BossBat.POSE_SCREAM_RECOVER, _timer)
		Phase.RECOVER:
			boss.brake(delta)
			if _timer <= 0.0:
				change_state(HOVER)


func exit() -> void:
	boss.set_fast_flap(false)
	boss.set_telegraph(false)
	boss.play_pose(BossBat.POSE_HOVER)
