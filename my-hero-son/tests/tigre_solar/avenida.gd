extends Room
## Ensaio isolado na Avenida das Torres. Nenhum recurso da campanha é alterado.
const TIGER: FormData = preload("res://data/forms/tiger_form.tres")
const SHEET: Texture2D = preload("res://tests/tigre_solar/solar.png")
const BRACE: Texture2D = preload("res://tests/tigre_solar/apoio.png")
const CELL := Vector2i(256, 176)
const FPS := 60.0
const CUT_FPS := 70.0

var solar: FormData
@onready var forms: FormComponent = $Player/FormComponent
@onready var melee: MeleeComponent = $Player/Melee


func _ready() -> void:
	super()
	solar = _solar_form()
	forms.forms = [solar, TIGER]
	forms.require_unlocks = false
	forms.switch_to(solar)
	for door: SceneDoor in [$DoorToCity01, $ExitRight, $DoorToPolice]:
		door.active = false


func _physics_process(_delta: float) -> void:
	# Um toque dispara os dois tempos. O componente continua responsável
	# por dano, interrupção, hit-stop e limite de um acerto por alvo.
	if player.form == solar and melee.is_locking_ground() and melee.get_combo_index() == 0:
		melee._buffer_timer = melee.input_buffer_time


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_R:
		get_tree().reload_current_scene()
	elif event.keycode == KEY_T and player.is_physics_processing() and not melee.is_swinging() and player.is_on_floor():
		forms.switch_to(TIGER if player.form == solar else solar)


func _solar_form() -> FormData:
	var form := TIGER.duplicate() as FormData
	form.display_name = "Tigre Solar"
	form.buster = TIGER.buster.duplicate() as BusterData
	form.buster.shot_scene = preload("res://tests/tigre_solar/rugido.tscn")
	form.buster.charge_level_2_time = 3.0
	form.buster.shot_damage = [1, 2, 9]
	form.buster.shot_size = [Vector2(12, 20), Vector2(22, 22), Vector2(48, 44)]
	form.buster.shot_speed = [340.0, 360.0, 540.0]
	form.sprite_density = 2
	form.run_cycle_distance = 70.7
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add(frames, &"idle", 63, 13, 11.0, true)
	_add(frames, &"run", 76, 24, FPS, true)
	_add(frames, &"claw_1", 0, 21, CUT_FPS)
	_add(frames, &"claw_3", 21, 42, FPS)
	_add(frames, &"jump", 84, 1, FPS)
	_add(frames, &"fall", 86, 1, FPS)
	_add(frames, &"dash", 80, 1, FPS)
	_add(frames, &"hurt", 48, 1, FPS)
	_add(frames, &"wall_slide", 27, 1, FPS)
	_add(frames, &"claw_air", 10, 11, 30.0)
	_add(frames, &"brace", 0, 45, FPS, false, BRACE)
	form.sprite_frames = frames

	var cut := TIGER.melee_combo[0].duplicate() as MeleeAttackData
	cut.startup_time = 13.5 / CUT_FPS
	cut.active_time = 5.0 / CUT_FPS
	cut.duration = 21.0 / CUT_FPS
	cut.locks_hero = true
	cut.hitbox_size = Vector2(22, 22)
	cut.hitbox_path = PackedVector2Array([Vector2(16, -43), Vector2(28, -37),
			Vector2(33, -29), Vector2(33, -21), Vector2(30, -17)])
	cut.hit_shake = Vector2(1.6, 0.08)
	cut.hit_stop = 0.055
	cut.step_speed = 245.0
	cut.step_time = 0.16
	cut.knockback = Vector2(96, 0)

	var finisher := TIGER.melee_combo[2].duplicate() as MeleeAttackData
	finisher.startup_time = 17.5 / FPS
	finisher.active_time = 5.0 / FPS
	finisher.duration = 42.0 / FPS
	finisher.hitbox_size = Vector2(28, 25)
	finisher.hitbox_path = PackedVector2Array([Vector2(27, -41), Vector2(30, -36),
			Vector2(30, -31), Vector2(28, -22), Vector2(24, -18), Vector2(21, -14)])
	finisher.hit_shake = Vector2(4.0, 0.16)
	finisher.hit_stop = 0.09
	finisher.knockback = Vector2(355, -150)
	finisher.step_speed = 206.0
	finisher.step_time = 0.15
	form.melee_combo = [cut, finisher]
	# O Tigre normal gira no ar. A pose Solar usa a mesma diagonal da entrada.
	var aerial := cut.duplicate() as MeleeAttackData
	aerial.animation = &"claw_air"
	aerial.startup_time = 0.11
	aerial.active_time = 0.16
	aerial.duration = 11.0 / 30.0
	aerial.locks_hero = false
	aerial.step_speed = 0.0
	aerial.step_time = 0.0
	form.melee_air_attack = aerial
	return form


func _add(frames: SpriteFrames, clip: StringName, start: int, count: int,
		rate: float, repeat: bool = false, sheet: Texture2D = SHEET) -> void:
	frames.add_animation(clip)
	frames.set_animation_speed(clip, rate)
	frames.set_animation_loop(clip, repeat)
	for i: int in range(start, start + count):
		var cell := AtlasTexture.new()
		cell.atlas = sheet
		cell.region = Rect2i(Vector2i(i % 10, i / 10) * CELL, CELL)
		frames.add_frame(clip, cell)
