extends Control

const TABLET := preload("res://ui/tablet_layout.gd")

const TITLE_SCREEN := "res://ui/menus/title_screen.tscn"

var _opening_menu := false

@onready var _video: VideoStreamPlayer = $Video
@onready var _skip_button: Button = $Skip


func _enter_tree() -> void:
	TABLET.configure(get_window())


func _ready() -> void:
	if TABLET.enabled():
		resized.connect(_fit_video)
		_fit_video()
	_video.finished.connect(_open_menu)
	_skip_button.pressed.connect(_open_menu)
	if _video.stream == null:
		_open_menu()
		return
	_video.play()
	if not _video.is_playing():
		_open_menu()


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		_open_menu()


func _open_menu() -> void:
	if _opening_menu:
		return
	_opening_menu = true
	_video.stop()
	get_tree().change_scene_to_file.call_deferred(TITLE_SCREEN)


func _fit_video() -> void:
	# Abertura 16:9 centralizada. Recorte lateral sem deformar o rosto.
	var scale_factor := maxf(size.x / 640., size.y / 360.)
	_video.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_video.size = Vector2(640, 360) * scale_factor
	_video.position = (size - _video.size) * .5
	var safe := TABLET.safe_rect(get_viewport())
	_skip_button.position = safe.end - _skip_button.size - Vector2(12, 12)
