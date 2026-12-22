extends Node

## Teste automático da tela de título e do menu de pausa:
##   godot --headless --path my-hero-son res://tests/test_menus.tscn
## Confere: título com Jogar em foco e navegação; pausa abre/fecha com a
## ação `pause`, congela o jogo, navega com cima/baixo, "Continuar" com o
## botão de pulo não faz o herói pular, e o aviso de controles some.

const TITLE_SCENE: PackedScene = preload("res://ui/menus/title_screen.tscn")
const ROOM_SCENE: PackedScene = preload("res://levels/rooms/room_city_01.tscn")
## Save só deste teste (nunca o do dono).
const TEST_SAVE_PATH: String = "user://test_menus_save.json"
## Quadros de física para tudo assentar no chão.
const SETTLE_FRAMES: int = 30

var _failures: int = 0


func _ready() -> void:
	# o teste roda mesmo com o jogo pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _test_title()
	await _test_pause()
	# Com passo fixo, o mixer continua no relógio real. Libere as vozes antes de sair.
	Audio.stop_music(0.)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	await _frames(3)
	OS.delay_msec(250)
	await _frames(2)
	get_tree().paused = false
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_title() -> void:
	# Save só do teste: o save do dono não muda o que o título mostra.
	GameState.save_path = TEST_SAVE_PATH
	GameState.delete_save()
	var title: TitleScreen = TITLE_SCENE.instantiate() as TitleScreen
	add_child(title)
	await _frames(3)
	var play: Button = title.get_node("UI/Menu/Play") as Button
	var quit: Button = title.get_node("UI/Menu/Quit") as Button
	_check(not (title.get_node("UI/Menu/Continue") as Button).visible, "título: sem save, sem CONTINUAR")
	_check(play.has_focus(), "título: JOGAR começa em foco")
	await _press(&"move_down")
	_check(quit.has_focus(), "título: baixo vai para SAIR")
	await _press(&"move_down")
	_check(play.has_focus(), "título: a lista dá a volta")
	_check(ResourceLoader.exists(title.first_scene), "título: JOGAR leva a uma sala que existe")
	_check(Audio.is_music_playing(), "título: a música de abertura toca")
	var ogg: AudioStreamOggVorbis = title.music as AudioStreamOggVorbis
	_check(ogg != null and ogg.loop and ogg.loop_offset > 0.0
		and ogg.loop_offset < ogg.get_length(), "título: a música repete depois da intro")
	Audio.stop_music(0.0)
	title.queue_free()
	await _frames(2)

	# Com save: CONTINUAR aparece em primeiro e em foco.
	GameState.save_game()
	title = TITLE_SCENE.instantiate() as TitleScreen
	add_child(title)
	await _frames(3)
	var continue_button: Button = title.get_node("UI/Menu/Continue") as Button
	_check(continue_button.visible and continue_button.has_focus(), "título: com save, CONTINUAR em foco")
	title.queue_free()
	await _frames(2)
	GameState.delete_save()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH


func _test_pause() -> void:
	var room: Room = ROOM_SCENE.instantiate() as Room
	# como sala principal do jogo: para quando o jogo pausa (o teste não)
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	await _physics_frames(SETTLE_FRAMES)
	var menu: PauseMenu = room.get_node("Hud/PauseMenu") as PauseMenu
	var hint: Control = room.get_node("Hud/ControlsHint") as Control
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	var drone := room.get_node("NorthDrone1") as PatrolDrone
	_check(not menu.visible and not get_tree().paused, "pausa: começa fechada")

	await _press(&"pause")
	_check(menu.visible and get_tree().paused, "pausa: a ação pause abre e pausa o jogo")
	_check(not hint.visible, "pausa: o aviso de controles some")
	var continue_button: Button = menu.get_node("Center/Panel/Content/Menu/Continue") as Button
	var restart_button: Button = menu.get_node("Center/Panel/Content/Menu/Restart") as Button
	var title_button: Button = menu.get_node("Center/Panel/Content/Menu/Title") as Button
	_check(continue_button.has_focus(), "pausa: CONTINUAR começa em foco")
	var frozen_x: float = drone.global_position.x
	await _physics_frames(20)
	_check(is_equal_approx(drone.global_position.x, frozen_x), "pausa: o drone para")

	await _press(&"move_down")
	_check(restart_button.has_focus(), "pausa: baixo vai para RECOMEÇAR")
	await _press(&"move_up")
	await _press(&"move_up")
	_check(title_button.has_focus(), "pausa: cima no primeiro dá a volta")

	await _press(&"pause")
	_check(not menu.visible, "pausa: a ação pause fecha")
	await _physics_frames(10)
	_check(not get_tree().paused, "pausa: o jogo volta")
	await _physics_frames(10)
	_check(not is_equal_approx(drone.global_position.x, frozen_x), "pausa: o drone retoma a patrulha")

	# Continuar com o botão de pulo: fecha sem o herói pular.
	await _press(&"pause")
	_check(continue_button.has_focus(), "pausa: reabre com CONTINUAR em foco")
	await _press(&"jump")
	await _physics_frames(10)
	_check(not menu.visible and not get_tree().paused, "pausa: pulo/confirmar em CONTINUAR fecha")
	_check(player.is_on_floor(), "pausa: confirmar não vira pulo do herói")
	_check(ResourceLoader.exists(menu.title_scene), "pausa: o título existe")
	room.queue_free()
	await _frames(2)


## Aperta e solta uma ação (como um toque de tecla).
func _press(action: StringName) -> void:
	var down: InputEventAction = InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(2)
	var up: InputEventAction = InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
