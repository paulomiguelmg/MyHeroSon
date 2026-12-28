extends RefCounted

## Rajada horizontal do antebraço, usada só no chão.
const PULSE := preload("res://entities/bosses/tiger/pulse.tscn")
const LENGTH := 64.0
const GAP := 0.083
const RETRACT := 0.18
const WINDUP := 0.40
const COUNT := 3
var shots := 0
var _time := 0.0


func prepare(boss: BossTiger) -> void:
	shots = 0
	_time = WINDUP
	boss.aiming = true
	boss.set_telegraph(true)


func advance(boss: BossTiger, delta: float) -> bool:
	_time -= delta
	if shots == 0 and _time + delta > .22 and _time <= .22:
		boss.spawn_glint(BossTiger.MUZZLE, BossTiger.GLINT_COLOR)
	if shots == COUNT and _time <= RETRACT:
		boss.aiming = false
	if _time > 0.0:
		return false
	if shots == COUNT:
		return true
	boss.set_telegraph(false)
	shots += 1
	_fire(boss)
	_time += GAP if shots < COUNT else .34
	return false


func _fire(boss: BossTiger) -> void:
	var direction := Vector2(boss.facing, 0)
	var pulse := PULSE.instantiate() as Projectile
	pulse.direction = boss.facing
	pulse.aim_direction = direction
	pulse.rotation = direction.angle()
	pulse.global_position = boss.to_world_point(BossTiger.MUZZLE)
	var core := AuroraPlasma.new(AuroraPlasma.Phase.FLIGHT, 1)
	core.modulate = Color(1.0, .77, .54)
	pulse.add_child(core)
	boss.add_projectile(pulse)
	var flash := AuroraPlasma.new(AuroraPlasma.Phase.FLASH, 1)
	boss.get_parent().add_child(flash)
	flash.global_position = pulse.global_position
	flash.rotation = direction.angle()
	boss.armor.flare = 1.0
	boss.spawn_sparks(pulse.global_position, direction, BossTiger.SPARK_COLOR, 4)
	Audio.play(&"claw_shot_large" if shots == COUNT else &"claw_shot_medium", pulse.global_position)


func cancel(boss: BossTiger) -> void:
	boss.aiming = false
	boss.set_telegraph(false)
	boss.armor.barrel = 0.0
	boss.armor.flare = 0.0
