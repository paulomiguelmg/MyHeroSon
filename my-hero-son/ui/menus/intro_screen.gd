extends Control

const TITLE_SCREEN := "res://ui/menus/title_screen.tscn"

var _opening_menu := false

@onready var _video: VideoStreamPlayer = $Video
@onready var _skip_button: Button = $Skip


func _ready() -> void:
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
