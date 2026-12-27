class_name SanctuaryWater
extends AudioStreamPlayer

## A água começa depois do limite da última patrulha e recua durante o duelo.
const APPROACH := Vector2(4980.0, 5450.0)
const DOOR := Vector2(5620.0, 5700.0)
const GARDEN_GAIN := 0.30
const DUEL_GAIN := 0.09
const FADE_SECONDS := 0.45
const COUNTDOWN_GAIN := 0.33

@onready var _room: Room = get_parent() as Room
@onready var _arena: BossArena = _room as BossArena


func _ready() -> void:
	bus = Audio.SFX_BUS
	volume_linear = 0.0


func _physics_process(delta: float) -> void:
	var target := GARDEN_GAIN
	if _arena:
		if not _arena.exit_door.active:
			target = DUEL_GAIN
	elif is_instance_valid(_room.player):
		var x := _room.player.position.x
		target *= smoothstep(APPROACH.x, APPROACH.y, x) * (1.0 - smoothstep(DOOR.x, DOOR.y, x))
		if target > 0.0 and get_tree().has_group(&"casino_countdown"):
			target *= COUNTDOWN_GAIN
	else:
		target = 0.0
	if target == 0.0 and not playing:
		return
	volume_linear = move_toward(volume_linear, target, delta * GARDEN_GAIN / FADE_SECONDS)
	if target > 0.0 and not playing:
		play()
	elif volume_linear <= 0.0 and playing:
		stop()
