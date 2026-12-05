class_name Boss
extends CharacterBody2D

## Base de todos os chefes: o que todo chefe tem igual (vida, alvo, lado
## para onde olha, fúria, apresentação na HUD e vitória). Cada chefe
## (BossTiger, BossGiraffe...) herda daqui e cuida do próprio corpo e ataques.
## A BossArena só conversa com esta parte comum.

## Derrotado (depois da animação de morte).
signal defeated

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08

@export var boss_id: StringName = &""
@export var display_name: String = ""
## Forma que o herói ganha ao vencer (vazio = nenhuma ainda).
@export var reward_form: FormData

@export_group("Física")
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 600.0

@export_group("Fúria")
## Abaixo desta fração da vida, fica furioso.
@export_range(0.0, 1.0) var enrage_health_ratio: float = 0.5
@export var enraged_speed_multiplier: float = 1.25

## 1 = direita, -1 = esquerda.
var facing: int = -1
## Quem o chefe persegue (a arena preenche).
var target: Player
## Último ataque e quantas vezes seguidas foi usado (evita repetir demais).
var last_attack: StringName = &""
var repeat_count: int = 0
## O que pisca branco ao levar dano (o chefe filho preenche).
var flash_target: CanvasItem

@onready var health: HealthComponent = $HealthComponent


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func is_enraged() -> bool:
	return health.current_health <= int(health.max_health * enrage_health_ratio)


func get_speed_multiplier() -> float:
	return enraged_speed_multiplier if is_enraged() else 1.0


## Vira o chefe. Os filhos sobrescrevem para espelhar o visual (chamando super).
func set_facing(direction: int) -> void:
	if direction != 0:
		facing = direction


func face_target() -> void:
	if target:
		set_facing(int(signf(target.global_position.x - global_position.x)))


func distance_to_target() -> float:
	if target == null:
		return INF
	return absf(target.global_position.x - global_position.x)


## Sorteia o próximo ataque sem repetir o mesmo mais que `max_repeats` vezes.
func pick_attack(options: Array[StringName], max_repeats: int) -> StringName:
	var choice: StringName = options.pick_random()
	if choice == last_attack and repeat_count >= max_repeats:
		var others: Array[StringName] = options.filter(func(o: StringName) -> bool: return o != choice)
		if not others.is_empty():
			choice = others.pick_random()
	if choice == last_attack:
		repeat_count += 1
	else:
		last_attack = choice
		repeat_count = 1
	return choice


func begin_fight() -> void:
	EventBus.boss_fight_started.emit(display_name, health.max_health)


## Chamado pelo estado de morte ao fim da animação.
func finish_defeat() -> void:
	GameState.mark_boss_defeated(boss_id)
	GameState.unlock_form(reward_form)
	EventBus.boss_defeated.emit(boss_id)
	defeated.emit()
	queue_free()


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	if flash_target == null:
		return
	flash_target.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(flash_target, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.boss_health_changed.emit(current, maximum)


## Os filhos sobrescrevem para entrar no estado de morte.
func _on_died() -> void:
	pass
