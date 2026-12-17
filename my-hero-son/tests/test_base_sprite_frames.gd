extends Node

const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const ORIGINAL_FRAMES: SpriteFrames = preload("res://data/forms/base_frames.tres")
const IDLE_HEIGHT_TOLERANCE: int = 1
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
	_check_idle_scale(frames)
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
	for index: int in frames.get_frame_count(&"idle"):
		var frame: AtlasTexture = frames.get_frame_texture(&"idle", index) as AtlasTexture
		var bounds: Rect2i = _opaque_bounds(frame)
		_check(absi(bounds.size.y - original_bounds.size.y) <= IDLE_HEIGHT_TOLERANCE,
			"idle quadro %d mantém a altura do Miguel original" % index)
		_check(bounds.end.y == original_bounds.end.y,
			"idle quadro %d mantém a sola no nível original" % index)


func _opaque_bounds(frame: AtlasTexture) -> Rect2i:
	if frame == null or frame.atlas == null:
		return Rect2i()
	var pixels: Image = frame.atlas.get_image()
	if pixels == null:
		return Rect2i()
	return pixels.get_region(Rect2i(frame.region)).get_used_rect()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FALHOU: " + message)
