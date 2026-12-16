extends BossNinjaMonkeyState

## Apresentação: pendurado na viga, olha para o herói e, no fim, o olho
## acende. Enquanto isso não leva dano nem machuca.

## Quanto (s) antes do fim o olho brilha.
const GLINT_LEAD_TIME: float = 0.4

var _timer: float = 0.0
var _glinted: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	_timer = boss.intro_time
	_glinted = false


func physics_update(delta: float) -> void:
	boss.velocity = Vector2.ZERO
	if boss.target == null:
		return
	boss.face_target()
	_timer -= delta
	if not _glinted and _timer <= GLINT_LEAD_TIME:
		_glinted = true
		boss.eye_glint()
	if _timer <= 0.0:
		change_state(PERCH)


func exit() -> void:
	boss.set_eye_lit(false)
	boss.health.invulnerable = false
	boss.contact_hitbox.active = true
	boss.begin_fight()
