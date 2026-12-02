class_name BusterComponent
extends Node2D

## Canhão do braço do herói.
## - Apertar `shoot`: tiro normal na hora (limite de tiros na tela).
## - Segurar: carrega (anel piscando em volta do herói).
## - Soltar carregado: tiro médio (nível 1) ou grande (nível 2).
## Funciona em qualquer estado, menos tomando dano.

const SMALL_SHOT_GROUP: StringName = &"player_small_shot"

@export var player: Player
@export var shot_scene: PackedScene
@export var max_small_shots: int = 3
@export_group("Carga")
## Tempo segurando (s) para chegar em cada nível de carga.
@export var charge_level_1_time: float = 0.45
@export var charge_level_2_time: float = 1.2
@export var charge_level_1_color: Color = Color(0.4, 0.9, 1.0)
@export var charge_level_2_color: Color = Color(1.0, 0.45, 0.9)
@export var charge_ring_radius: float = 22.0
## Intervalo (s) do pisca do anel de carga.
@export var charge_blink_time: float = 0.06
@export_group("Tiros por nível (0 = normal, 1 = médio, 2 = grande)")
@export var shot_damage: Array[int] = [1, 2, 4]
@export var shot_size: Array[Vector2] = [Vector2(8, 6), Vector2(14, 10), Vector2(24, 18)]
@export var shot_speed: Array[float] = [360.0, 380.0, 400.0]
@export var shot_color: Array[Color] = [Color(1, 0.95, 0.5), Color(0.4, 0.9, 1.0), Color(1.0, 0.45, 0.9)]
@export_group("")
## Saída do tiro em relação aos pés do herói (olhando para a direita).
@export var muzzle_offset: Vector2 = Vector2(16.0, -28.0)

var _charging: bool = false
var _charge_time: float = 0.0
var _blink_timer: float = 0.0
var _ring_visible: bool = false


func _physics_process(delta: float) -> void:
	if not player.can_attack():
		_stop_charge()
		return
	if Input.is_action_just_pressed(&"shoot"):
		_fire(0)
		_charging = true
		_charge_time = 0.0
	elif _charging and Input.is_action_pressed(&"shoot"):
		_charge_time += delta
	elif _charging:
		var level: int = get_charge_level()
		if level > 0:
			_fire(level)
		_stop_charge()
	_update_ring(delta)


## Nível de carga atual: 0 (nada), 1 ou 2.
func get_charge_level() -> int:
	if not _charging:
		return 0
	if _charge_time >= charge_level_2_time:
		return 2
	if _charge_time >= charge_level_1_time:
		return 1
	return 0


func _fire(level: int) -> void:
	if level == 0 and get_tree().get_nodes_in_group(SMALL_SHOT_GROUP).size() >= max_small_shots:
		return
	var shot: Projectile = shot_scene.instantiate() as Projectile
	shot.direction = player.facing
	shot.speed = shot_speed[level]
	shot.pierce = level == 2
	shot.global_position = player.global_position + Vector2(muzzle_offset.x * player.facing, muzzle_offset.y)
	if level == 0:
		shot.add_to_group(SMALL_SHOT_GROUP)
	player.get_parent().add_child(shot)
	shot.hitbox.damage = shot_damage[level]
	var hit_shape: RectangleShape2D = RectangleShape2D.new()
	hit_shape.size = shot_size[level]
	(shot.hitbox.get_node("CollisionShape2D") as CollisionShape2D).shape = hit_shape
	var visual: ColorRect = shot.get_node("Visual") as ColorRect
	visual.size = shot_size[level]
	visual.position = -shot_size[level] / 2.0
	visual.color = shot_color[level]


func _stop_charge() -> void:
	_charging = false
	_charge_time = 0.0
	if _ring_visible:
		_ring_visible = false
		queue_redraw()


## Anel piscando em volta do herói mostra o nível de carga.
func _update_ring(delta: float) -> void:
	var level: int = get_charge_level()
	if level == 0:
		if _ring_visible:
			_ring_visible = false
			queue_redraw()
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = charge_blink_time
		_ring_visible = not _ring_visible
		queue_redraw()


func _draw() -> void:
	if not _ring_visible:
		return
	var color: Color = charge_level_2_color if get_charge_level() == 2 else charge_level_1_color
	draw_arc(Vector2(0.0, muzzle_offset.y + 4.0), charge_ring_radius, 0.0, TAU, 24, color, 2.0)
