extends CanvasLayer

## HUD: vida do herói (esquerda), vida do chefe (direita, só na luta),
## mensagens rápidas no centro, aviso de controles (some sozinho), os
## controles de toque (só em tela de toque) e o menu de pausa. Só escuta o EventBus.

## Teclas mostradas no aviso de controles: tecla, ação.
const HINT_KEYS: Array[Array] = [
	["Z", "Pular"], ["X", "Dash"], ["J", "Tiro"], ["K", "Golpe"], ["C", "Forma"], ["Esc", "Pausa"],
]
const KEYCAP_COLOR: Color = Color(0.85, 0.87, 1)
const KEYCAP_BG: Color = Color(0.2, 0.2, 0.34, 0.95)
const KEYCAP_BORDER: Color = Color(0.55, 0.58, 0.8)
const HINT_TEXT_COLOR: Color = Color(0.75, 0.77, 0.9)

## Tempo (s) que uma mensagem fica na tela.
@export var message_time: float = 3.5
## Tempo (s) que o aviso de controles fica na tela antes de sumir.
@export var controls_hint_time: float = 7.0
## Duração (s) do sumiço do aviso de controles.
@export var controls_hint_fade: float = 1.0

## O aviso de controles aparece só na primeira sala da sessão (ao
## recomeçar ou trocar de sala ele não volta; a lista completa fica na pausa).
static var _hint_shown: bool = false

var _message_timer: float = 0.0
var _hint_tween: Tween

@onready var _player_bar: SegmentBar = $PlayerBar
@onready var _boss_bar: SegmentBar = $BossBar
@onready var _boss_name: Label = $BossName
@onready var _message: Label = $Message
@onready var _controls_hint: PanelContainer = $ControlsHint
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _touch_controls: TouchControls = $TouchControls


func _ready() -> void:
	_setup_controls_hint()
	_pause_menu.toggled.connect(_on_pause_toggled)
	_touch_controls.touch_mode_changed.connect(_on_touch_mode_changed)
	_boss_bar.visible = false
	_boss_name.visible = false
	_message.visible = false
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.boss_fight_started.connect(_on_boss_fight_started)
	EventBus.boss_health_changed.connect(_on_boss_health_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.form_unlocked.connect(_on_form_unlocked)
	EventBus.hud_message.connect(show_message)


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message.visible = false


func show_message(text: String) -> void:
	_message.text = text
	_message.visible = true
	_message_timer = message_time


func _setup_controls_hint() -> void:
	if _hint_shown:
		_controls_hint.visible = false
		return
	_hint_shown = true
	var row: HBoxContainer = _controls_hint.get_node("Keys") as HBoxContainer
	var keycap: StyleBoxFlat = StyleBoxFlat.new()
	keycap.bg_color = KEYCAP_BG
	keycap.border_color = KEYCAP_BORDER
	keycap.set_border_width_all(1)
	keycap.border_width_bottom = 2
	keycap.set_content_margin_all(2)
	keycap.content_margin_left = 3
	keycap.content_margin_right = 3
	for pair: Array in HINT_KEYS:
		var key: Label = Label.new()
		key.text = str(pair[0])
		key.add_theme_stylebox_override(&"normal", keycap)
		key.add_theme_color_override(&"font_color", KEYCAP_COLOR)
		row.add_child(key)
		var action: Label = Label.new()
		action.text = str(pair[1])
		action.add_theme_color_override(&"font_color", HINT_TEXT_COLOR)
		row.add_child(action)
	_hint_tween = create_tween()
	_hint_tween.tween_interval(controls_hint_time)
	_hint_tween.tween_property(_controls_hint, "modulate:a", 0.0, controls_hint_fade)
	_hint_tween.tween_callback(_controls_hint.hide)


func _on_pause_toggled(is_open: bool) -> void:
	# a pausa já mostra a lista completa: o aviso sai de vez
	if is_open and _controls_hint.visible:
		if _hint_tween:
			_hint_tween.kill()
		_controls_hint.visible = false


func _on_touch_mode_changed(active: bool) -> void:
	# o aviso mostra teclas do teclado: no toque ele só atrapalha
	if active and _controls_hint.visible:
		if _hint_tween:
			_hint_tween.kill()
		_controls_hint.visible = false


func _on_player_health_changed(current: int, maximum: int) -> void:
	_player_bar.max_value = maximum
	_player_bar.value = current


func _on_boss_fight_started(display_name: String, max_health: int) -> void:
	_boss_name.text = display_name
	_boss_bar.max_value = max_health
	_boss_bar.value = max_health
	_boss_bar.visible = true
	_boss_name.visible = true


func _on_boss_health_changed(current: int, maximum: int) -> void:
	_boss_bar.max_value = maximum
	_boss_bar.value = current


func _on_boss_defeated(_boss_id: StringName) -> void:
	_boss_bar.visible = false
	_boss_name.visible = false


func _on_form_unlocked(form: FormData) -> void:
	show_message("FORMA %s OBTIDA!\nC / Q: trocar de Forma" % form.display_name.to_upper())
