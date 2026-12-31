extends CanvasLayer

## HUD: vida do herói (esquerda), vida do chefe (direita, só na luta),
## mensagens rápidas no centro, aviso de controles (some sozinho), os
## controles de toque (só em tela de toque) e o menu de pausa. Só escuta o EventBus.

const TABLET := preload("res://ui/tablet_layout.gd")

## Teclas mostradas no aviso de controles: tecla, ação.
const HINT_KEYS: Array[Array] = [
	["Z", "Pular"], ["X", "Dash"], ["J", "Tiro"], ["K", "Golpe"], ["C", "Forma"], ["Esc", "Pausa"],
]
const KEYCAP_COLOR: Color = Color(0.85, 0.87, 1)
const KEYCAP_BG: Color = Color(0.2, 0.2, 0.34, 0.95)
const KEYCAP_BORDER: Color = Color(0.55, 0.58, 0.8)
const HINT_TEXT_COLOR: Color = Color(0.75, 0.77, 0.9)

## Em arenas com ataques pelas paredes, reserve as duas laterais para o combate.
@export var clear_walls := false
## Na Central, dois chefes de 32 PV dividem o canto superior direito.
@export var stack_boss_bars := false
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
## Barras de chefe em uso: boss_id -> posição (0 = de cima, 1 = de baixo).
var _boss_slots: Dictionary = {}

@onready var _player_bar: SegmentBar = $PlayerBar
@onready var _boss_bar: SegmentBar = $BossBar
@onready var _boss_name: Label = $BossName
@onready var _boss_bar_2: SegmentBar = $BossBar2
@onready var _boss_name_2: Label = $BossName2
@onready var _message: Label = $Message
@onready var _controls_hint: PanelContainer = $ControlsHint
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _touch_controls: TouchControls = $TouchControls


func _ready() -> void:
	if TABLET.enabled():
		_controls_hint.hide()
	else:
		_setup_controls_hint()
	if clear_walls:
		_player_bar.horizontal = true
		_boss_bar.horizontal = true
	if stack_boss_bars:
		_boss_bar.horizontal = true
		_boss_bar_2.horizontal = true
		_boss_bar_2.fill_color = Color("ff7052")
	if TABLET.enabled() or clear_walls or stack_boss_bars:
		get_viewport().size_changed.connect(_fit_bars)
		_fit_bars()
	_pause_menu.toggled.connect(_on_pause_toggled)
	_touch_controls.touch_mode_changed.connect(_on_touch_mode_changed)
	_hide_boss_slot(0)
	_hide_boss_slot(1)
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


func _on_boss_fight_started(boss_id: StringName, display_name: String, max_health: int) -> void:
	var slot: int = _boss_slots.get(boss_id, _free_boss_slot())
	_boss_slots[boss_id] = slot
	var name_label: Label = _boss_name_for(slot)
	var bar: SegmentBar = _boss_bar_for(slot)
	name_label.text = display_name
	bar.max_value = max_health
	bar.value = max_health
	if clear_walls or stack_boss_bars:
		_fit_bars()
	bar.visible = true
	name_label.visible = true


func _on_boss_health_changed(boss_id: StringName, current: int, maximum: int) -> void:
	if not _boss_slots.has(boss_id):
		return
	var bar: SegmentBar = _boss_bar_for(_boss_slots[boss_id])
	bar.max_value = maximum
	bar.value = current


func _on_boss_defeated(boss_id: StringName) -> void:
	if not _boss_slots.has(boss_id):
		return
	_hide_boss_slot(_boss_slots[boss_id])
	_boss_slots.erase(boss_id)


## Primeira posição de barra livre (a 2ª só entra se a 1ª estiver ocupada).
func _free_boss_slot() -> int:
	return 0 if not _boss_slots.values().has(0) else 1


func _boss_bar_for(slot: int) -> SegmentBar:
	return _boss_bar if slot == 0 else _boss_bar_2


func _boss_name_for(slot: int) -> Label:
	return _boss_name if slot == 0 else _boss_name_2


func _hide_boss_slot(slot: int) -> void:
	_boss_bar_for(slot).visible = false
	_boss_name_for(slot).visible = false


func _on_form_unlocked(form: FormData) -> void:
	show_message("FORMA %s OBTIDA!\nC / Q: trocar de Forma" % form.display_name.to_upper())


func _fit_bars() -> void:
	var safe := TABLET.safe_rect(get_viewport())
	if clear_walls:
		_player_bar.position = safe.position + Vector2(68 if TABLET.enabled() else 8, 4)
		_boss_bar.position = Vector2(safe.end.x - 8 - _boss_bar.size.x, safe.position.y + 4)
		_boss_name.position = _boss_bar.position - Vector2(_boss_name.size.x + 5, 0)
		return
	_player_bar.position = safe.position + Vector2(8, 32)
	if stack_boss_bars:
		for slot in 2:
			var bar := _boss_bar_for(slot)
			var title := _boss_name_for(slot)
			var edge := Vector2(safe.end.x - 8, safe.position.y + 7 + slot * 27)
			title.position = edge - Vector2(title.size.x, 0)
			bar.position = edge + Vector2(-bar.size.x, 11)
		return
	_boss_name.position = Vector2(safe.end.x - 80, safe.position.y + 16)
	_boss_name_2.position = Vector2(safe.end.x - 80, safe.position.y + 84)
	_boss_bar.position = Vector2(safe.end.x - 18, safe.position.y + 28)
	_boss_bar_2.position = Vector2(safe.end.x - 18, safe.position.y + 96)
