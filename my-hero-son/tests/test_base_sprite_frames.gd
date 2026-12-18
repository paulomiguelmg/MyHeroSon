extends Node

const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const ORIGINAL_FRAMES: SpriteFrames = preload("res://data/forms/base_frames.tres")
const IDLE_HEIGHT_GAIN: int = 1
const IDLE_HEIGHT_TOLERANCE: int = 1
const RUN_SHOOT_HEIGHT_TOLERANCE: int = 1
const SOLE_BAND_HEIGHT: int = 4
const MAX_SLASH_STRIDE_GAIN: int = 8
const GROUND_SLASHES: Array[MeleeAttackData] = [
	preload("res://data/attacks/slash_1.tres"),
	preload("res://data/attacks/slash_2.tres"),
	preload("res://data/attacks/slash_3.tres"),
]
## Corresponde ao offset vertical do AnimatedSprite2D em player.tscn.
const SPRITE_Y_OFFSET: int = 32
const REQUIRED: Array[StringName] = [
	&"idle", &"run", &"jump", &"fall", &"dash", &"wall_jump", &"wall_slide", &"hurt",
	&"shoot", &"shoot_run", &"shoot_air", &"shoot_wall", &"slash_1", &"slash_2",
	&"slash_3", &"slash_air",
]

var _failures: int = 0


func _ready() -> void:
	var frames: SpriteFrames = BASE_FORM.sprite_frames
	if frames == null:
		_check(false, "Forma Base precisa de um recurso SpriteFrames")
		get_tree().quit(1)
		return
	for animation: StringName in REQUIRED:
		_check(frames.has_animation(animation), "animação disponível: %s" % animation)
	for animation: StringName in frames.get_animation_names():
		var count: int = frames.get_frame_count(animation)
		_check(count > 0, "%s contém quadros" % animation)
		_check(frames.get_animation_speed(animation) > 0.0, "%s tem FPS positivo" % animation)
		for index: int in count:
			_check_frame(frames, animation, index)
	_check(frames.get_frame_count(&"run") == frames.get_frame_count(&"shoot_run"),
		"corrida e tiro correndo mantêm o índice do passo")
	if frames.has_animation(&"run") and frames.has_animation(&"shoot_run"):
		_check(is_equal_approx(frames.get_animation_speed(&"run"),
			frames.get_animation_speed(&"shoot_run")), "corrida e tiro correndo mantêm o ritmo")
		_check_run_shoot_scale(frames)
	_check_idle_scale(frames)
	_check_slash_recovery(frames)
	print("RESULTADO SpriteFrames Base: %d falha(s)" % _failures)
	get_tree().quit(1 if _failures else 0)


func _check_frame(frames: SpriteFrames, animation: StringName, index: int) -> void:
	var context: String = "%s quadro %d" % [animation, index]
	_check(frames.get_frame_duration(animation, index) > 0.0, context + " tem duração positiva")
	var frame: AtlasTexture = frames.get_frame_texture(animation, index) as AtlasTexture
	if frame == null or frame.atlas == null:
		_check(false, context + " precisa de uma textura de atlas")
		return
	var bounds := Rect2(Vector2.ZERO, frame.atlas.get_size())
	var region: Rect2 = frame.region
	var valid: bool = region.has_area() and bounds.encloses(region)
	_check(valid, context + " está dentro do atlas")
	if valid:
		var pixels: Image = frame.atlas.get_image()
		_check(pixels != null and pixels.get_region(Rect2i(region)).get_used_rect().has_area(),
			context + " contém pixels visíveis")


func _check_idle_scale(frames: SpriteFrames) -> void:
	if not frames.has_animation(&"idle"):
		return
	var original: AtlasTexture = ORIGINAL_FRAMES.get_frame_texture(&"idle", 0) as AtlasTexture
	var original_bounds: Rect2i = _opaque_bounds(original)
	var expected_height: int = original_bounds.size.y + IDLE_HEIGHT_GAIN
	for index: int in frames.get_frame_count(&"idle"):
		var frame: AtlasTexture = frames.get_frame_texture(&"idle", index) as AtlasTexture
		if frame == null or frame.atlas == null:
			continue
		var bounds: Rect2i = _opaque_bounds(frame)
		var ground_y: int = roundi(frame.get_height() / 2.0) + SPRITE_Y_OFFSET
		_check(absi(bounds.size.y - expected_height) <= IDLE_HEIGHT_TOLERANCE,
			"idle quadro %d mantém a altura revisada de %d px" % [index, expected_height])
		_check(bounds.end.y == ground_y, "idle quadro %d termina no pivô dos pés" % index)
		var image: Image = frame.atlas.get_image().get_region(Rect2i(frame.region))
		var continuous: bool = true
		for row: int in range(bounds.position.y, bounds.end.y):
			var scanline: Rect2i = Rect2i(bounds.position.x, row, bounds.size.x, 1)
			if not image.get_region(scanline).get_used_rect().has_area():
				continuous = false
				break
		_check(continuous, "idle quadro %d liga a cabeça ao tronco pela gola" % index)


func _check_run_shoot_scale(frames: SpriteFrames) -> void:
	var shared_frames: int = mini(frames.get_frame_count(&"run"),
		frames.get_frame_count(&"shoot_run"))
	for index: int in shared_frames:
		var run: AtlasTexture = frames.get_frame_texture(&"run", index) as AtlasTexture
		var shooting: AtlasTexture = frames.get_frame_texture(&"shoot_run", index) as AtlasTexture
		var run_bounds: Rect2i = _opaque_bounds(run)
		var shooting_bounds: Rect2i = _opaque_bounds(shooting)
		_check(absi(run_bounds.size.y - shooting_bounds.size.y) <= RUN_SHOOT_HEIGHT_TOLERANCE,
			"tiro em corrida preserva a altura da passada no quadro %d" % index)


func _check_slash_recovery(frames: SpriteFrames) -> void:
	if not frames.has_animation(&"idle") or frames.get_frame_count(&"idle") == 0:
		return
	var idle: AtlasTexture = frames.get_frame_texture(&"idle", 0) as AtlasTexture
	var guard: Rect2i = _opaque_bounds(idle)
	var max_stance: int = _stance_width(idle) + MAX_SLASH_STRIDE_GAIN
	for slash: MeleeAttackData in GROUND_SLASHES:
		if not frames.has_animation(slash.animation):
			continue
		var count: int = frames.get_frame_count(slash.animation)
		var fps: float = frames.get_animation_speed(slash.animation)
		if count == 0 or fps <= 0.0:
			continue
		var total_weight: float = 0.0
		for index: int in count:
			total_weight += frames.get_frame_duration(slash.animation, index)
			var frame: AtlasTexture = frames.get_frame_texture(slash.animation, index) as AtlasTexture
			var stance: int = _stance_width(frame)
			_check(stance > 0 and stance <= max_stance,
				"%s quadro %d mantém a abertura dos pés dentro da passada" % [slash.animation, index])
		_check(is_equal_approx(total_weight / fps, slash.duration),
			"%s usa a duração inteira do golpe" % slash.animation)
		var final_frame: AtlasTexture = frames.get_frame_texture(slash.animation, count - 1) as AtlasTexture
		_check(_opaque_bounds(final_frame).size.x <= guard.size.x + 1,
			"%s termina com a largura da postura de repouso" % slash.animation)


func _opaque_bounds(frame: AtlasTexture) -> Rect2i:
	if frame == null or frame.atlas == null:
		return Rect2i()
	var pixels: Image = frame.atlas.get_image()
	if pixels == null:
		return Rect2i()
	return pixels.get_region(Rect2i(frame.region)).get_used_rect()


func _stance_width(frame: AtlasTexture) -> int:
	if frame == null or frame.atlas == null:
		return 0
	var image: Image = frame.atlas.get_image()
	if image == null:
		return 0
	var region: Rect2i = Rect2i(frame.region)
	var ground_y: int = roundi(frame.get_height() / 2.0) + SPRITE_Y_OFFSET
	var sole_band := Rect2i(region.position.x, region.position.y + ground_y - SOLE_BAND_HEIGHT,
		region.size.x, SOLE_BAND_HEIGHT)
	return image.get_region(sole_band).get_used_rect().size.x


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FALHOU: " + message)
