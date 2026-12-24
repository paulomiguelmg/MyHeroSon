class_name CasinoUnit
extends Node2D

const BURST = preload("res://entities/effects/explosion.tscn")
@onready var health: HealthComponent = $HealthComponent
@onready var hurt: HurtboxComponent = $Hurtbox
@onready var hero: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	health.died.connect(_die)
	health.damaged.connect(_flash)

func _flash(_amount: int, _at: Vector2) -> void:
	modulate = Color(1.85, 1.65, 1.4)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.1)

func _die() -> void:
	set_physics_process(false)
	var effect := BURST.instantiate() as Node2D
	effect.position = position + hurt.position
	get_parent().add_child.call_deferred(effect)
	queue_free()

func in_view() -> bool:
	var center := get_global_transform_with_canvas() * hurt.position
	return get_viewport_rect().grow(-28).has_point(center)

func can_start(range_x: float, range_y: float) -> bool:
	if not is_instance_valid(hero) or hero.get_health().is_dead():
		return false
	var gap := hero.global_position - global_position
	return absf(gap.x) <= range_x and absf(gap.y) < range_y and in_view()

func strike(amount: int) -> void:
	if is_instance_valid(hero) and not health.is_dead():
		hero.get_health().take_damage(amount, global_position)

func blast(_relayed: bool) -> void:
	health.take_damage(5, global_position)
