class_name SniperComponent
extends Node2D

## Rifle de precisão (usado quando a Forma atual tem `FormData.sniper`).
## - Segurar `shoot`: aparece a mira laser e o herói fica parado no chão
##   (esquerda/direita só viram o corpo).
## - `move_up`/`move_down`: gira a mira até `max_aim_angle`.
## - Soltar: um tiro rápido que atravessa inimigos, na direção da mira.
## O tiro entra no grupo `long_shot` (alvos distantes podem checar isso).

## Saiu um tiro (o Player mostra a pose de tiro).
signal fired(level: int)

const LONG_SHOT_GROUP: StringName = &"long_shot"
## Camada do cenário (a mira para na primeira parede).
const WORLD_MASK: int = 1

@export var player: Player

var _aiming: bool = false
## Ângulo da mira em graus (negativo = para cima), olhando para a direita.
var _aim_angle: float = 0.0
var _cooldown_timer: float = 0.0
var _laser: Line2D


func _ready() -> void:
	_laser = Line2D.new()
	_laser.visible = false
	_laser.z_index = 3
	add_child(_laser)


func _physics_process(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
	var data: SniperData = get_data()
	if data == null or not player.can_attack():
		_stop_aim()
		return
	if Input.is_action_just_pressed(&"shoot") and _cooldown_timer <= 0.0:
		_aiming = true
		_aim_angle = 0.0
	elif _aiming and Input.is_action_pressed(&"shoot"):
		var turn: float = Input.get_axis(&"move_up", &"move_down")
		_aim_angle = clampf(_aim_angle + turn * data.aim_turn_speed * delta,
			-data.max_aim_angle, data.max_aim_angle)
	elif _aiming:
		_fire(data)
		_stop_aim()
	_update_laser(data)


## Rifle da Forma atual (null = a Forma usa o canhão normal).
func get_data() -> SniperData:
	return player.form.sniper if player.form else null


func is_aiming() -> bool:
	return _aiming


## Direção da mira já virada para onde o herói olha.
func get_aim_direction() -> Vector2:
	var direction: Vector2 = Vector2.from_angle(deg_to_rad(_aim_angle))
	return Vector2(direction.x * player.facing, direction.y)


func get_muzzle_position() -> Vector2:
	var offset: Vector2 = get_data().muzzle_offset
	return Vector2(offset.x * player.facing, offset.y)


func _fire(data: SniperData) -> void:
	var direction: Vector2 = get_aim_direction()
	var shot: Projectile = data.shot_scene.instantiate() as Projectile
	shot.aim_direction = direction
	shot.direction = player.facing
	shot.speed = data.shot_speed
	shot.lifetime = data.shot_lifetime
	shot.pierce = true
	shot.rotation = direction.angle()
	shot.global_position = player.global_position + get_muzzle_position()
	shot.add_to_group(LONG_SHOT_GROUP)
	player.get_parent().add_child(shot)
	shot.hitbox.damage = data.damage
	_cooldown_timer = data.cooldown
	fired.emit(0)


func _stop_aim() -> void:
	_aiming = false
	_laser.visible = false


## A mira vai da boca do rifle até a primeira parede (ou o comprimento máximo).
func _update_laser(data: SniperData) -> void:
	if not _aiming:
		_laser.visible = false
		return
	var start: Vector2 = player.global_position + get_muzzle_position()
	var end: Vector2 = start + get_aim_direction() * data.laser_length
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start, end, WORLD_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end = hit.position
	_laser.default_color = data.laser_color
	_laser.width = data.laser_width
	_laser.points = PackedVector2Array([to_local(start), to_local(end)])
	_laser.visible = true
