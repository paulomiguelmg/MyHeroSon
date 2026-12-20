class_name MovementFxComponent
extends Node2D

## Efeitos visuais do movimento do herói ("juice"): poeira ao pousar, ao
## arrancar, ao virar correndo e ao dar dash no chão; faíscas no
## wall-slide; rastro (afterimage) no dash e no rasante.
## O Player chama `physics_update()` todo frame e `on_landed()` ao pousar.
## Os efeitos nascem no mundo (irmãos do herói), então ficam onde nasceram.

const DUST_LAND_SCENE: PackedScene = preload("res://entities/effects/dust_land.tscn")
const DUST_PUFF_SCENE: PackedScene = preload("res://entities/effects/dust_puff.tscn")
const WALL_SPARK_SCENE: PackedScene = preload("res://entities/effects/wall_spark.tscn")
const AFTERIMAGE_SCRIPT: GDScript = preload("res://entities/effects/afterimage.gd")
## Meia largura da arte das faíscas (px).
const WALL_SPARK_HALF_WIDTH: float = 6.0
## Estados que deixam rastro.
const TRAIL_STATES: Array[StringName] = [PlayerState.DASH, PlayerState.SWOOP]

## Liga/desliga todos os efeitos de movimento.
@export var enabled: bool = true
@export_group("Poeira")
## Velocidade de queda mínima (px/s) para o pouso levantar poeira.
@export var land_dust_min_speed: float = 200.0
## Distância (px) atrás dos pés onde nasce a poeira da arrancada.
@export var puff_back_offset: float = 6.0
@export_group("Faíscas na parede")
## Intervalo (s) entre faíscas deslizando na parede.
@export var wall_spark_interval: float = 0.09
## Altura (px, acima dos pés) onde o herói raspa na parede.
@export var wall_spark_height: float = 8.0
## Escalando: intervalo (s) e altura (px, acima dos pés) das faíscas onde
## as garras cravam. Elas saem na cor de energia da Forma (`trail_color`).
@export var climb_spark_interval: float = 0.12
@export var climb_spark_height: float = 44.0
@export_group("Rastro")
## Intervalo (s) entre as cópias do rastro.
@export var afterimage_interval: float = 0.06

## Preenchidos pelo Player no _ready.
var player: Player
var sprite: AnimatedSprite2D

var _contact_width := 0.0
var _last_state: StringName = &""
var _last_facing: int = 1
var _spark_timer: float = 0.0
var _afterimage_timer: float = 0.0


func _ready() -> void:
	show_behind_parent = true


func _draw() -> void:
	if _contact_width <= 0.0:
		return
	# Sombra de contato estreita, sem projetar sombra no vazio durante o salto.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_contact_width, 2.5))
	draw_circle(Vector2.ZERO, 1.0, Color(.02,.025,.09,.32))
	draw_circle(Vector2.ZERO, .68, Color(.02,.025,.09,.45))


func physics_update(delta: float) -> void:
	var width := 0.0
	if enabled and player and sprite.visible and player.form.id == &"base" and player.is_on_floor():
		width = 22.0 if player.is_dashing() else 16.0
	if width != _contact_width:
		_contact_width = width
		queue_redraw()
	if not enabled or player == null:
		return
	var state: StringName = player.get_state_name()
	var on_floor: bool = player.is_on_floor()
	# Arrancada (parado -> correndo) e dash no chão: nuvenzinha atrás dos pés.
	if state != _last_state and on_floor:
		if state == PlayerState.DASH or (state == PlayerState.RUN and _last_state == PlayerState.IDLE):
			spawn_puff()
	# Virou correndo: poeira do lado de onde vinha.
	elif state == PlayerState.RUN and on_floor and player.facing != _last_facing:
		spawn_puff()
	_update_wall_sparks(state, delta)
	_update_trail(state, delta)
	_last_state = state
	_last_facing = player.facing


## O herói tocou o chão vindo de uma queda a `fall_speed` px/s.
func on_landed(fall_speed: float) -> void:
	if enabled and fall_speed >= land_dust_min_speed:
		# Na frente do herói: atrás, os pés esconderiam a poeira.
		_spawn_effect(DUST_LAND_SCENE, player.global_position, 1, false)


## Nuvenzinha atrás dos pés (a arte vai para trás de quem olha para a direita).
func spawn_puff() -> void:
	var position_behind: Vector2 = player.global_position + Vector2(-player.facing * puff_back_offset, 0.0)
	_spawn_effect(DUST_PUFF_SCENE, position_behind, player.facing, true)


func _update_wall_sparks(state: StringName, delta: float) -> void:
	var climbing: bool = state == PlayerState.WALL_CLIMB and not is_zero_approx(player.velocity.y)
	if not climbing and (state != PlayerState.WALL_SLIDE or player.velocity.y <= 0.0):
		_spark_timer = 0.0
		return
	_spark_timer -= delta
	if _spark_timer > 0.0:
		return
	_spark_timer = climb_spark_interval if climbing else wall_spark_interval
	# No wall-slide o herói olha para fora da parede: a parede fica atrás.
	var wall_side: int = -player.facing
	# A arte (12 px) tem a parede na borda esquerda: o centro fica meio quadro
	# para fora da parede, e ela vira quando a parede está à direita.
	var contact: Vector2 = player.global_position + Vector2(
		wall_side * (player.form.body_size.x / 2.0 - WALL_SPARK_HALF_WIDTH),
		-(climb_spark_height if climbing else wall_spark_height))
	var spark: OneShotEffect = _spawn_effect(WALL_SPARK_SCENE, contact, -wall_side, false)
	if climbing and spark:
		spark.modulate = player.form.trail_color


func _update_trail(state: StringName, delta: float) -> void:
	if not TRAIL_STATES.has(state) or not sprite.visible or sprite.sprite_frames == null:
		_afterimage_timer = 0.0
		return
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = afterimage_interval
	var afterimage: Afterimage = AFTERIMAGE_SCRIPT.new() as Afterimage
	if player.form.id == &"base":
		# Não duplicar o brilho das duas turbinas ao longo de todo o rastro.
		afterimage.start_alpha = .27
		afterimage.lifetime = .13
	afterimage.setup(sprite, player.form.trail_color)
	_add_to_world(afterimage, sprite.global_position, true)


func _spawn_effect(scene: PackedScene, world_position: Vector2, direction: int, behind: bool) -> OneShotEffect:
	var effect: OneShotEffect = scene.instantiate() as OneShotEffect
	effect.face(direction)
	_add_to_world(effect, world_position, behind)
	return effect if is_instance_valid(effect) else null


## Põe o efeito no mundo, ao lado do herói. `behind`: desenha atrás dele.
func _add_to_world(effect: Node2D, world_position: Vector2, behind: bool) -> void:
	var world: Node = player.get_parent()
	if world == null:
		effect.free()
		return
	world.add_child(effect)
	effect.global_position = world_position
	if behind:
		world.move_child(effect, player.get_index())
