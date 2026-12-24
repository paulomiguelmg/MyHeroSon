class_name PauseMenu
extends Control

## Menu de pausa (fica dentro da HUD, então vale para todas as salas).
## A ação `pause` (Esc/P/Start) abre e fecha. Enquanto aberto, a árvore
## fica pausada; este nó roda mesmo assim (process_mode = Always).
## Opções: Continuar, Recomeçar sala, volume de Efeitos e de Música (0 a 10:
## esquerda/direita mudam, confirmar dá a volta) e Voltar ao título. Mostra
## também a lista de controles.

## Abriu ou fechou (a HUD esconde o aviso de controles, por exemplo).
signal toggled(is_open: bool)

## Controles mostrados no menu: ação, teclado, controle.
const CONTROLS: Array[Array] = [
	["Mover", "Setas / WASD", "Direcional"],
	["Pular", "Z / Espaço", "A"],
	["Dash", "X / Shift", "B / RB"],
	["Tiro (segure)", "J / V", "X"],
	["Golpe", "K / F", "RT"],
	["Especial", "L / G", "LT"],
	["Trocar Forma", "C / Q", "Y / LB"],
	["Pausa", "Esc / P", "Start"],
]
## Linha do especial na lista: o texto muda com a Forma atual.
const SPECIAL_ROW: String = "Especial"
const HQ_PATH: String = "res://levels/rooms/room_hq.tscn"
const HEADER_COLOR: Color = Color(1, 0.55, 0.45)
const ACTION_COLOR: Color = Color(0.72, 0.74, 0.88)
## Sons de abrir e fechar a pausa.
const OPEN_SOUND: StringName = &"pause"
const CLOSE_SOUND: StringName = &"menu_back"
## Som de teste ao mudar o volume dos efeitos (já no volume novo).
const VOLUME_SOUND: StringName = &"menu_move"
## Ações que diminuem/aumentam o volume da opção em foco.
const LEFT_ACTIONS: Array[StringName] = [&"ui_left", &"move_left"]
const RIGHT_ACTIONS: Array[StringName] = [&"ui_right", &"move_right"]
## Texto das opções de volume (nome e valor de 0 a 10).
const SFX_VOLUME_TEXT: String = "EFEITOS  < %d >"
const MUSIC_VOLUME_TEXT: String = "MUSICA   < %d >"

## Tela de título (Voltar ao título).
@export_file("*.tscn") var title_scene: String = "res://ui/menus/title_screen.tscn"
## Espera (s) antes de soltar o jogo ao continuar: assim o botão que
## confirmou (Z = pulo) não vira um pulo do herói.
@export var resume_delay: float = 0.08

@onready var _menu: MenuList = $Center/Panel/Content/Menu
@onready var _continue_button: Button = $Center/Panel/Content/Menu/Continue
@onready var _restart_button: Button = $Center/Panel/Content/Menu/Restart
@onready var _hq_button: Button = $Center/Panel/Content/Menu/Headquarters
@onready var _sfx_button: Button = $Center/Panel/Content/Menu/SfxVolume
@onready var _music_button: Button = $Center/Panel/Content/Menu/MusicVolume
@onready var _title_button: Button = $Center/Panel/Content/Menu/Title
@onready var _controls: GridContainer = $Center/Panel/Content/Controls

## Rótulo do especial (mostra o que ele faz na Forma atual).
var _special_label: Label


func _ready() -> void:
	visible = false
	# uma sala nova nunca começa pausada (ex.: recomeçou com o menu aberto)
	get_tree().paused = false
	_continue_button.pressed.connect(close)
	_restart_button.pressed.connect(_on_restart_pressed)
	_hq_button.pressed.connect(_on_hq_pressed)
	_title_button.pressed.connect(_on_title_pressed)
	_sfx_button.pressed.connect(_step_volume.bind(Audio.SFX_BUS, 1, true))
	_music_button.pressed.connect(_step_volume.bind(Audio.MUSIC_BUS, 1, true))
	_update_volume_texts()
	_fill_controls()


func _process(_delta: float) -> void:
	if not visible:
		return
	var step: int = 0
	if _just_pressed(LEFT_ACTIONS):
		step = -1
	elif _just_pressed(RIGHT_ACTIONS):
		step = 1
	if step == 0:
		return
	if _sfx_button.has_focus():
		_step_volume(Audio.SFX_BUS, step, false)
	elif _music_button.has_focus():
		_step_volume(Audio.MUSIC_BUS, step, false)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if visible:
			Audio.play(CLOSE_SOUND)
			close()
		else:
			Audio.play(OPEN_SOUND)
			open()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	var room: Room = get_tree().current_scene as Room
	_hq_button.visible = room != null and room.scene_file_path != HQ_PATH
	visible = true
	get_tree().paused = true
	_menu.focus_first()
	_update_special_label()
	_update_volume_texts()
	toggled.emit(true)


func close() -> void:
	if not visible:
		return
	visible = false
	toggled.emit(false)
	await get_tree().create_timer(resume_delay, true).timeout
	if not visible:  # não reabriu nesse meio-tempo
		get_tree().paused = false


func _on_restart_pressed() -> void:
	get_tree().paused = false
	# Numa sala de verdade, recomeça do jeito de quem morreu: volta ao último
	# checkpoint (na arena, à entrada da luta) com a mesma Forma.
	var room: Room = get_tree().current_scene as Room
	if room and RoomTransition.go(get_tree(), room.get_respawn_arrival()):
		return
	get_tree().reload_current_scene()


func _on_hq_pressed() -> void:
	var room: Room = get_tree().current_scene as Room
	if room == null or not is_instance_valid(room.player) or RoomTransition.is_active():
		return
	var arrival := RoomArrival.to_entry(HQ_PATH, &"start")
	arrival.form_id = room.player.form.id
	RoomTransition.go(get_tree(), arrival)


func _on_title_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(title_scene)


## Muda o volume de um bus em `step`. `wrap`: passou de 10, volta a 0 (o
## botão confirmado pelo toque/clique dá a volta).
func _step_volume(bus: StringName, step: int, wrap: bool) -> void:
	var level: int = Audio.get_volume(bus) + step
	if wrap:
		level = wrapi(level, 0, Audio.MAX_VOLUME + 1)
	Audio.set_volume(bus, clampi(level, 0, Audio.MAX_VOLUME))
	_update_volume_texts()
	if bus == Audio.SFX_BUS and not wrap:
		Audio.play(VOLUME_SOUND)


func _update_volume_texts() -> void:
	_sfx_button.text = SFX_VOLUME_TEXT % Audio.get_volume(Audio.SFX_BUS)
	_music_button.text = MUSIC_VOLUME_TEXT % Audio.get_volume(Audio.MUSIC_BUS)


func _just_pressed(actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			return true
	return false


func _fill_controls() -> void:
	for header: String in ["", "Teclado", "Controle"]:
		_controls.add_child(_make_label(header, HEADER_COLOR))
	for row: Array in CONTROLS:
		var action_label: Label = _make_label(str(row[0]), ACTION_COLOR)
		if row[0] == SPECIAL_ROW:
			_special_label = action_label
		_controls.add_child(action_label)
		_controls.add_child(_make_label(str(row[1]), Color.WHITE))
		_controls.add_child(_make_label(str(row[2]), Color.WHITE))


## "Especial: Escalar (na parede)" com a Forma atual do herói.
func _update_special_label() -> void:
	if _special_label == null:
		return
	_special_label.text = SPECIAL_ROW
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player and player.form and not player.form.special_hint.is_empty():
		_special_label.text = "%s: %s" % [SPECIAL_ROW, player.form.special_hint]


func _make_label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	return label
