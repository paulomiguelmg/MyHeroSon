extends BossMotherState

## Dormindo (parece só uma planta grande) até a sala ligar a luta
## (`boss.target`). Então treme, abre meio bulbo e ruge com tremor de tela;
## depois a luta começa. Enquanto isso não leva dano.

var _timer: float = 0.0
var _awake: bool = false
var _roaring: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	_awake = false
	_roaring = false
	boss.set_pose(BossJungleMother.Pose.CLOSED)


func physics_update(delta: float) -> void:
	if not _awake:
		if boss.target == null:
			return
		_awake = true
		_timer = boss.intro_time
		boss.face_target()
		boss.shake(1.0, boss.intro_time * 0.5)
		return
	_timer -= delta
	if _timer <= boss.intro_time * 0.5 and not _roaring:
		_roaring = true
		boss.telegraph(boss.intro_time * 0.5)
		boss.request_screen_shake(boss.roar_shake_strength, boss.intro_time * 0.5)
	if _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.set_pose(BossJungleMother.Pose.CLOSED)
	boss.health.invulnerable = false
	boss.contact_hitbox.active = true
	boss.begin_fight()
