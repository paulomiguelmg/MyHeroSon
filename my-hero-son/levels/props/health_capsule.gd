class_name HealthCapsule
extends Area2D

## Cápsula de energia (recompensa de segredo): ao encostar, aumenta a vida
## máxima do herói em `health_bonus`, enche a vida e some para sempre
## (`GameState.collect_capsule`, que salva). Cada cápsula tem um id único
## no jogo; já coletada, nem aparece. A origem fica no centro da cápsula.

## Som da coleta.
const COLLECT_SOUND: StringName = &"capsule"

## Id único da cápsula no jogo inteiro (marca no GameState).
@export var capsule_id: StringName = &"capsule"
## Quanto a vida máxima aumenta.
@export var health_bonus: int = 4
## Mensagem na HUD ao coletar.
@export var message: String = "VIDA MAXIMA AUMENTOU"
## Flutuar: altura (px) e duração (s) de uma ida e volta.
@export var bob_height: float = 3.0
@export var bob_time: float = 1.2
## Pisca (s) entre o quadro normal e o brilhante.
@export var blink_time: float = 0.25

var _blink_timer: float = 0.0
var _collected: bool = false

@onready var _sprite: Sprite2D = $Sprite
@onready var _glow: Sprite2D = $Glow


func _ready() -> void:
	if GameState.has_flag(capsule_id):
		queue_free()
		return
	body_entered.connect(_on_body_entered)
	var bob: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(_sprite, "position:y", -bob_height, bob_time / 2.0)
	bob.tween_property(_sprite, "position:y", 0.0, bob_time / 2.0)


func _process(delta: float) -> void:
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = blink_time
		_sprite.frame = 1 - _sprite.frame
	_glow.position.y = _sprite.position.y


## Coleta pela mão do herói. Retorna true se a vida máxima aumentou agora.
func collect(player: Player) -> bool:
	if _collected or not GameState.collect_capsule(capsule_id, health_bonus):
		return false
	_collected = true
	var health: HealthComponent = player.get_health()
	health.max_health += health_bonus
	health.set_current(health.max_health)
	EventBus.hud_message.emit(message)
	Audio.play(COLLECT_SOUND)
	queue_free()
	return true


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player and not player.get_health().is_dead():
		collect(player)
