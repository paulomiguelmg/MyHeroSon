class_name Hostage
extends Node2D

## Refém da Central da Polícia: um policial numa cela trancada. A tranca é
## uma HurtboxComponent na camada 7 (`enemy_hurtbox`), então só os ataques
## do herói (tiro e golpe, camada `player_hitbox`) a acertam: tiros de
## inimigos e chefes, kunais e ondas do porco passam reto.
## Quebrada a tranca: grava a marca (`GameState.rescue_hostage`, que salva),
## o policial agradece na HUD e sai correndo para a direita até sumir.
## Com a marca já gravada, a cela nasce aberta e vazia.
## A origem fica no chão, no meio da cela. Placeholder desenhado por
## retângulos até a arte.

## Avisa quem quiser (ex.: uma porta, a contagem na HUD) que o refém saiu.
signal rescued

const BREAK_SOUND: StringName = &"block_break"
const HIT_FLASH_COLOR: Color = Color(1.0, 0.55, 0.45)

## Id único do refém no jogo (marca no GameState, ex.: `&"hostage_lobby"`;
## sem o prefixo `hostage_`, ele é posto: `GameState.hostage_flag`).
## Vazio = não configurado: a tranca abre, mas o refém não conta.
@export var hostage_id: StringName = &""
## Frase curta do policial ao ser salvo (HUD).
@export var thanks_text: String = "OBRIGADO, MIGUEL!"
## Espera (s) antes de sair correndo, para a frase aparecer com ele na tela.
@export var thanks_delay: float = 0.35
## Corrida de saída: velocidade (px/s) e duração (s); some aos poucos no fim.
@export var run_speed: float = 150.0
@export var run_time: float = 1.4
@export var fade_time: float = 0.4
## Piscada (s) da tranca ao levar um golpe.
@export var hit_flash_time: float = 0.08

var _rescued: bool = false

@onready var _door: Node2D = $Door
@onready var _lock: Node2D = $Lock
@onready var _lock_hurtbox: HurtboxComponent = $Lock/Hurtbox
@onready var _lock_health: HealthComponent = $Lock/HealthComponent
@onready var _officer: PoliceOfficer = $Officer


func _ready() -> void:
	var flag: StringName = GameState.hostage_flag(hostage_id)
	if flag.is_empty():
		push_warning("Hostage '%s': hostage_id não configurado (o refém não conta)." % name)
	elif GameState.has_flag(flag):
		_open(false)
		return
	_lock_health.damaged.connect(_on_lock_damaged)
	_lock_health.died.connect(_on_lock_broken)


func is_rescued() -> bool:
	return _rescued


## Tranca que recebe os golpes (null depois de aberta).
func get_lock_hurtbox() -> HurtboxComponent:
	return _lock_hurtbox if is_instance_valid(_lock_hurtbox) and not _rescued else null


func get_lock_health() -> HealthComponent:
	return _lock_health if is_instance_valid(_lock_health) else null


## O policial (null depois que ele foi embora).
func get_officer() -> PoliceOfficer:
	return _officer if is_instance_valid(_officer) else null


func has_officer() -> bool:
	return get_officer() != null


func _on_lock_damaged(_amount: int, _from_position: Vector2) -> void:
	var tween: Tween = create_tween()
	_lock.modulate = HIT_FLASH_COLOR
	tween.tween_property(_lock, "modulate", Color.WHITE, hit_flash_time)


func _on_lock_broken() -> void:
	if _rescued:
		return
	GameState.rescue_hostage(hostage_id)
	Audio.play(BREAK_SOUND, _lock.global_position)
	EventBus.hud_message.emit(thanks_text)
	_open(true)
	rescued.emit()


## Abre a cela. `with_officer` = o policial sai correndo (senão a cela fica vazia).
func _open(with_officer: bool) -> void:
	_rescued = true
	_door.visible = false
	# a tranca sai no fim do quadro (pode estar no meio de um golpe)
	_lock.queue_free()
	if not with_officer:
		_officer.queue_free()
		return
	var officer: PoliceOfficer = _officer
	officer.z_index = 1
	var run: Tween = create_tween()
	run.tween_interval(thanks_delay)
	run.tween_property(officer, "position:x", officer.position.x + run_speed * run_time, run_time)
	run.parallel().tween_property(officer, "modulate:a", 0.0, fade_time).set_delay(run_time - fade_time)
	run.tween_callback(officer.queue_free)
