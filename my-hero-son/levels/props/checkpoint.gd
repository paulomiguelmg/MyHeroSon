class_name Checkpoint
extends Area2D

## Checkpoint (o "farol do pai"): ao encostar, acende, mostra uma mensagem
## na HUD e vira o ponto de retorno (GameState.set_checkpoint, que salva).
## Morrer na fase volta aqui com a vida cheia. A entrada (RoomEntry filha)
## é onde o herói reaparece; o id vem de `entry_id` (único na sala).

## Som do farol acendendo.
const ACTIVATE_SOUND: StringName = &"checkpoint"
## Quadros da folha `checkpoint.png`.
const FRAME_OFF: int = 0
const FRAME_ON: int = 1
const FRAME_BRIGHT: int = 2

## Id da entrada de retorno (único na sala).
@export var entry_id: StringName = &"checkpoint"
## Para que lado o herói fica virado ao reaparecer.
@export_range(-1, 1, 2) var facing: int = 1
## Mensagem na HUD ao ativar.
@export var message: String = "PONTO DE CONTROLE"
## Pisca (s) entre o aceso e o aceso forte.
@export var blink_time: float = 0.4
## Brilho: transparência mínima e máxima do pulsar, e a duração do pulso (s).
@export var glow_alpha_range: Vector2 = Vector2(0.55, 1.0)
@export var glow_pulse_time: float = 0.8
## Flash ao ativar: brilho extra (multiplica a cor) e duração (s).
@export var activate_flash: float = 2.0
@export var activate_flash_time: float = 0.35

var _lit: bool = false
var _blink_timer: float = 0.0
var _pulse: Tween

@onready var _sprite: Sprite2D = $Sprite
@onready var _glow: Sprite2D = $Glow
@onready var _entry: RoomEntry = $Entry


func _ready() -> void:
	_entry.entry_id = entry_id
	_entry.facing = facing
	body_entered.connect(_on_body_entered)
	EventBus.checkpoint_activated.connect(_on_checkpoint_activated)
	_set_lit(GameState.is_checkpoint(_room_path(), entry_id))


func _process(delta: float) -> void:
	if not _lit:
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = blink_time
		_sprite.frame = FRAME_BRIGHT if _sprite.frame == FRAME_ON else FRAME_ON


func is_lit() -> bool:
	return _lit


## Ativa o checkpoint pelo herói. Retorna true se virou o checkpoint agora.
func activate(player: Player) -> bool:
	if not GameState.set_checkpoint(_room_path(), entry_id, player.form.id):
		return false
	_set_lit(true)
	EventBus.hud_message.emit(message)
	Audio.play(ACTIVATE_SOUND, global_position)
	modulate = Color(activate_flash, activate_flash, activate_flash)
	create_tween().tween_property(self, "modulate", Color.WHITE, activate_flash_time)
	return true


func _set_lit(value: bool) -> void:
	_lit = value
	_sprite.frame = FRAME_ON if value else FRAME_OFF
	_glow.visible = value
	if _pulse:
		_pulse.kill()
		_pulse = null
	if value:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(_glow, "modulate:a", glow_alpha_range.x, glow_pulse_time / 2.0)
		_pulse.tween_property(_glow, "modulate:a", glow_alpha_range.y, glow_pulse_time / 2.0)


## Outro checkpoint virou o atual: este apaga.
func _on_checkpoint_activated(room_path: String, activated_entry: StringName) -> void:
	if _lit and not (room_path == _room_path() and activated_entry == entry_id):
		_set_lit(false)


## Cena da sala onde o checkpoint está (a Room dona, que é a raiz da cena).
func _room_path() -> String:
	return owner.scene_file_path if owner else ""


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player and not _lit:
		activate(player)
