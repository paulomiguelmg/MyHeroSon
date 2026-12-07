class_name TitleScreen
extends Node2D

## Tela de título: fundo da cidade andando devagar, o Max no telhado e o
## menu (Jogar / Sair). "Jogar" escurece a tela e abre a primeira sala.

## Primeira sala do jogo.
@export_file("*.tscn") var first_scene: String = "res://levels/rooms/room_city_01.tscn"
## Tempo (s) do escurecer/clarear da tela.
@export var fade_time: float = 0.5

var _leaving: bool = false

@onready var _fade: ColorRect = $UI/Fade
@onready var _menu: MenuList = $UI/Menu
@onready var _play_button: Button = $UI/Menu/Play
@onready var _quit_button: Button = $UI/Menu/Quit


func _ready() -> void:
	# o jogo pode ter voltado do menu de pausa: garante que nada fica pausado
	get_tree().paused = false
	# no navegador não existe "sair do jogo"
	_quit_button.visible = not OS.has_feature("web")
	_play_button.pressed.connect(_on_play_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_fade.color.a = 1.0
	_fade.visible = true
	create_tween().tween_property(_fade, "color:a", 0.0, fade_time)


func _on_play_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	_menu.process_mode = Node.PROCESS_MODE_DISABLED
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0, fade_time)
	tween.tween_callback(get_tree().change_scene_to_file.bind(first_scene))


func _on_quit_pressed() -> void:
	get_tree().quit()
