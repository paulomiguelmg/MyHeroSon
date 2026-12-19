class_name SniperComponent
extends Node2D

## Rifle de precisão (usado quando a Forma atual tem `FormData.sniper`).
## - Segurar `shoot`: aparece a mira laser e o herói fica parado no chão
##   (esquerda/direita só viram o corpo).
## - `move_up`/`move_down`: gira a mira até `max_aim_angle`.
## - Soltar: um tiro rápido que atravessa inimigos, na direção da mira.
## O tiro entra no grupo `long_shot` (alvos distantes podem checar isso).
## A mira anda em passos de `aim_step` graus. Se a Forma tiver `rifle_texture`,
## o rifle se materializa na mão (o Player liga com `show_rifle`) e gira
## junto com a mira; a boca do tiro gira com ele.

## Saiu um tiro (o Player mostra a pose de tiro).
signal fired(level: int)

const LONG_SHOT_GROUP: StringName = &"long_shot"
## Som do tiro do rifle.
const SHOT_SOUND: StringName = &"sniper_shot"
## Camada do cenário (a mira para na primeira parede).
const WORLD_MASK: int = 1
const WALL_BACKOFF: float = 1.0
const MATERIALIZE_SHADER: Shader = preload("res://entities/player/rifle_materialize.gdshader")
## Desenhado na frente do corpo e atrás da mira laser.
const RIFLE_Z_INDEX: int = 1

@export var player: Player

var _aiming: bool = false
## Ângulo da mira em graus (negativo = para cima), olhando para a direita.
var _aim_angle: float = 0.0
var _cooldown_timer: float = 0.0
var _hold_timer: float = 0.0
## O rifle está sumindo (o Miguel segura a pose até ele sumir).
var _vanish_timer: float = 0.0
var _laser: Line2D
var _rifle: Sprite2D
var _rifle_material: ShaderMaterial
var _rifle_shown: bool = false
var _rifle_tween: Tween


func _ready() -> void:
	_laser = Line2D.new()
	_laser.visible = false
	_laser.z_index = 3
	add_child(_laser)
	_rifle_material = ShaderMaterial.new()
	_rifle_material.shader = MATERIALIZE_SHADER
	_rifle = Sprite2D.new()
	_rifle.visible = false
	_rifle.z_index = RIFLE_Z_INDEX
	_rifle.material = _rifle_material
	add_child(_rifle)


func _physics_process(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
	var was_holding: bool = _aiming or _hold_timer > 0.0
	_hold_timer = maxf(_hold_timer - delta, 0.0)
	_vanish_timer = maxf(_vanish_timer - delta, 0.0)
	var data: SniperData = get_data()
	if data == null:
		_hold_timer = 0.0
		show_rifle(false)
	if data == null or not player.can_attack() or player.is_attack_locked():
		_stop_aim()
		return
	if was_holding and not _aiming and _hold_timer <= 0.0 and _rifle_shown:
		_start_vanish(data)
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
	_update_rifle(data)


## Rifle da Forma atual (null = a Forma usa o canhão normal).
func get_data() -> SniperData:
	return player.form.sniper if player.form else null


func is_aiming() -> bool:
	return _aiming


## Mirando ou logo depois do tiro: o Miguel segura o rifle (pose de mira).
func is_holding_rifle() -> bool:
	return get_data() != null and (_aiming or _hold_timer > 0.0 or _vanish_timer > 0.0)


## O Player liga quando está na pose de mira: o rifle se materializa na mão.
## Desligar (outra pose: parede, dash, dano) tira o rifle na hora.
func show_rifle(shown: bool) -> void:
	var data: SniperData = get_data()
	shown = shown and data != null and data.rifle_texture != null
	if shown == _rifle_shown:
		return
	_rifle_shown = shown
	_vanish_timer = 0.0
	if _rifle_tween:
		_rifle_tween.kill()
	if not shown:
		_rifle.visible = false
		return
	_update_rifle(data)
	_rifle.visible = true
	_set_rifle_progress(0.0)
	_rifle_tween = create_tween()
	_rifle_tween.tween_method(_set_rifle_progress, 0.0, 1.0, maxf(data.materialize_time, 0.001))


func is_rifle_shown() -> bool:
	return _rifle_shown


## Ângulo da mira (graus, negativo = para cima) já no passo de `aim_step`.
func get_aim_angle() -> float:
	var data: SniperData = get_data()
	if data == null or data.aim_step <= 0.0:
		return _aim_angle
	return snappedf(_aim_angle, data.aim_step)


## Direção da mira já virada para onde o herói olha.
func get_aim_direction() -> Vector2:
	var direction: Vector2 = Vector2.from_angle(deg_to_rad(get_aim_angle()))
	return Vector2(direction.x * player.facing, direction.y)


## Boca do rifle em relação aos pés: gira em volta da mão junto com a mira.
func get_muzzle_position() -> Vector2:
	var data: SniperData = get_data()
	var offset: Vector2 = data.muzzle_offset
	if data.rifle_texture != null:
		offset = data.rifle_pivot + (offset - data.rifle_pivot).rotated(deg_to_rad(get_aim_angle()))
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
	shot.global_position = player.global_position + _muzzle_outside_wall()
	shot.add_to_group(LONG_SHOT_GROUP)
	player.get_parent().add_child(shot)
	shot.hitbox.damage = data.damage
	_cooldown_timer = data.cooldown
	_hold_timer = data.hold_time
	Audio.play(SHOT_SOUND)
	fired.emit(0)


## Colado numa parede fina, a boca do rifle (~64 px à frente do corpo) fica
## do outro lado dela. Um raio da mão até a boca acha a parede: o tiro e o
## laser nascem encostados nela, em vez de atravessar (como no BusterComponent).
func _muzzle_outside_wall() -> Vector2:
	var muzzle: Vector2 = get_muzzle_position()
	var pivot: Vector2 = get_data().rifle_pivot
	var from: Vector2 = player.global_position + Vector2(pivot.x * player.facing, pivot.y)
	var to: Vector2 = player.global_position + muzzle
	var query := PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [player.get_rid()])
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return muzzle
	# 1 px antes da parede: o raio do laser, saindo dali, ainda acha a parede.
	var back: Vector2 = (to - from).normalized() * WALL_BACKOFF
	return (hit.position as Vector2) - back - player.global_position


func _stop_aim() -> void:
	_aiming = false
	_laser.visible = false


## A mira vai da boca do rifle até a primeira parede (ou o comprimento máximo).
func _update_laser(data: SniperData) -> void:
	if not _aiming:
		_laser.visible = false
		return
	var start: Vector2 = player.global_position + _muzzle_outside_wall()
	var end: Vector2 = start + get_aim_direction() * data.laser_length
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start, end, WORLD_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end = hit.position
	_laser.default_color = data.laser_color
	_laser.width = data.laser_width
	_laser.points = PackedVector2Array([to_local(start), to_local(end)])
	_laser.visible = true


## Escolhe o quadro do rifle girado conforme a mira e põe a mão no lugar.
func _update_rifle(data: SniperData) -> void:
	if data == null or data.rifle_texture == null:
		return
	var steps: int = roundi(data.max_aim_angle / data.aim_step) if data.aim_step > 0.0 else 0
	if _rifle.texture != data.rifle_texture:
		_rifle.texture = data.rifle_texture
		_rifle.hframes = steps * 2 + 1
		_rifle_material.set_shader_parameter(&"frame_count", float(_rifle.hframes))
		_rifle_material.set_shader_parameter(&"frame_size", float(data.rifle_texture.get_height()))
	var index: int = steps
	if data.aim_step > 0.0:
		index = clampi(roundi(get_aim_angle() / data.aim_step) + steps, 0, _rifle.hframes - 1)
	_rifle.frame = index
	_rifle.flip_h = player.facing < 0
	_rifle.position = Vector2(data.rifle_pivot.x * player.facing, data.rifle_pivot.y)


## Fim do tiro: o rifle some voltando para a mão (o Miguel segura a pose até lá).
func _start_vanish(data: SniperData) -> void:
	_vanish_timer = data.materialize_time
	if _rifle_tween:
		_rifle_tween.kill()
	_rifle_tween = create_tween()
	_rifle_tween.tween_method(_set_rifle_progress, 1.0, 0.0, maxf(data.materialize_time, 0.001))


func _set_rifle_progress(value: float) -> void:
	_rifle_material.set_shader_parameter(&"progress", value)

