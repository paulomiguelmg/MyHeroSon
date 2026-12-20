class_name TitleScreen
extends Node2D

## Tela de título: fundo da cidade andando devagar, o Miguel no telhado e o
## menu (Continuar / Jogar / Sair). "Continuar" só aparece se houver save e
## leva ao último checkpoint; "Jogar" começa do zero. As duas escurecem a
## tela antes de abrir a sala.

const TABLET := preload("res://ui/tablet_layout.gd")

## Primeira sala do jogo.
@export_file("*.tscn") var first_scene: String = "res://levels/rooms/room_city_01.tscn"
## Tempo (s) do escurecer/clarear da tela.
@export var fade_time: float = 0.5
## Música de abertura (gerada por tools/gen_music.py). Toca a intro uma vez e
## depois repete a partir de `music_loop_start`.
@export var music: AudioStream = preload("res://assets/audio/music/title_theme.ogg")
## Onde o loop recomeça (s): fim da intro, impresso pelo gen_music.py.
@export var music_loop_start: float = 6.0

var _leaving: bool = false

@onready var _fade: ColorRect = $UI/Fade
@onready var _menu: MenuList = $UI/Menu
@onready var _continue_button: Button = $UI/Menu/Continue
@onready var _play_button: Button = $UI/Menu/Play
@onready var _quit_button: Button = $UI/Menu/Quit


func _enter_tree() -> void:
	TABLET.configure(get_window())


func _ready() -> void:
	# o jogo pode ter voltado do menu de pausa: garante que nada fica pausado
	get_tree().paused = false
	if TABLET.enabled():
		get_viewport().size_changed.connect(_fit_title)
		_fit_title()
	_continue_button.visible = GameState.has_save()
	# no navegador não existe "sair do jogo"
	_quit_button.visible = not OS.has_feature("web")
	_continue_button.pressed.connect(_on_continue_pressed)
	_play_button.pressed.connect(_on_play_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_fade.color.a = 1.0
	_fade.visible = true
	create_tween().tween_property(_fade, "color:a", 0.0, fade_time)
	_start_music()


func _on_continue_pressed() -> void:
	if _leaving:
		return
	var scene: String = GameState.continue_game()
	if scene.is_empty() or not ResourceLoader.exists(scene):
		# save estragado ou de outra versão: começa do zero
		_on_play_pressed()
		return
	_leave_to(scene)


func _on_play_pressed() -> void:
	if _leaving:
		return
	GameState.new_game(first_scene)
	_leave_to(first_scene)


func _leave_to(scene: String) -> void:
	if _leaving:
		return
	_leaving = true
	_menu.process_mode = Node.PROCESS_MODE_DISABLED
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0, fade_time)
	tween.tween_callback(get_tree().change_scene_to_file.bind(scene))
	# a música some junto com a tela
	Audio.stop_music(fade_time)


func _start_music() -> void:
	var ogg: AudioStreamOggVorbis = music as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
		ogg.loop_offset = music_loop_start
	if music != null:
		Audio.play_music(music, 0.0)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _fit_title() -> void:
	var area := get_viewport_rect().size
	var extra := area.y - TABLET.BASE.y
	$Sky.size = area
	_fade.size = area
	$UI/SideShade.size.y = area.y
	$FarCity/Sprite2D.position.y = 40. + extra * .55
	$MidRuins/Sprite2D.position.y = 136. + extra
	$Rooftop.position.y = extra
	$Lamp.position.y = 272. + extra
	$Miguel.position.y = 272. + extra
	$UI/Title.position.y = 48. + extra * .3
	_menu.position.y = 160. + extra * .55
	$UI/Hint.hide()
