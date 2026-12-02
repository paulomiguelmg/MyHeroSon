extends CanvasLayer

## HUD: vida do herói (esquerda), vida do chefe (direita, só na luta)
## e mensagens rápidas no centro. Só escuta o EventBus.

## Tempo (s) que uma mensagem fica na tela.
@export var message_time: float = 3.5

var _message_timer: float = 0.0

@onready var _player_bar: SegmentBar = $PlayerBar
@onready var _boss_bar: SegmentBar = $BossBar
@onready var _boss_name: Label = $BossName
@onready var _message: Label = $Message


func _ready() -> void:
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
