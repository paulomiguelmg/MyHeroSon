extends BossRhinoState

## Bateu na parede: quica para trás, escorrega até parar e fica tonto com o
## corpo baixo, balançando de leve com estrelinhas sobre a cabeça. É a janela
## de ataque do herói. Depois levanta (transição) e volta ao parado.

## Uma estrelinha de tontura a cada tantos segundos.
const STAR_INTERVAL: float = 0.25
const STAR_COLOR: Color = Color(1.0, 0.95, 0.6)
## Espalhamento (px) das estrelinhas em volta de `stun_star_point`.
const STAR_JITTER: Vector2 = Vector2(24.0, 12.0)
## Desaceleração do quique, em múltiplos da velocidade do quique por segundo.
const BOUNCE_FRICTION: float = 4.0

var _timer: float = 0.0
var _star_timer: float = 0.0
var _elapsed: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.stun_time
	_star_timer = 0.0
	_elapsed = 0.0
	boss.set_charging(false)
	boss.velocity.x = -boss.facing * boss.stun_bounce_speed
	boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_STUNNED, 0.12)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	if boss.is_on_floor():
		boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.stun_bounce_speed * delta * BOUNCE_FRICTION)
	_timer -= delta
	_elapsed += delta
	var wobble: float = sin(_elapsed * TAU / boss.stun_wobble_period) * boss.stun_wobble_distance
	boss.set_sprite_offset(Vector2(wobble, 0.0))
	_star_timer -= delta
	if _star_timer <= 0.0:
		_star_timer = STAR_INTERVAL
		var jitter := Vector2(randf_range(-STAR_JITTER.x, STAR_JITTER.x), randf_range(-STAR_JITTER.y, 0.0))
		boss.spawn_glint(boss.stun_star_point + jitter, STAR_COLOR, false)
	if _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.set_sprite_offset(Vector2.ZERO)
