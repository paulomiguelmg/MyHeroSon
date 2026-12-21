class_name PlayerSfxComponent
extends Node

## Sons do movimento do herói: pulo, wall-jump, dash, pouso (leve ou
## pesado), passos na corrida e o raspar na parede (loop no wall-slide e na
## escalada). O Player chama `physics_update()` todo frame e `on_landed()`
## ao tocar o chão. Tiro, golpe, dano e troca de Forma tocam nos próprios
## componentes (BusterComponent, MeleeComponent, Player, FormComponent).

const JUMP_SOUND: StringName = &"jump"
const WALL_JUMP_SOUND: StringName = &"wall_jump"
const DASH_SOUND: StringName = &"dash"
const LAND_SOUND: StringName = &"land"
const LAND_HEAVY_SOUND: StringName = &"land_heavy"
const WALL_SLIDE_SOUND: StringName = &"wall_slide"
## Passos padrão (leves); a Forma pode trocar por `FormData.footstep_sounds`.
const FOOTSTEP_SOUNDS: Array[StringName] = [&"footstep_1", &"footstep_2"]
## Som ao entrar em cada estado.
const STATE_SOUNDS: Dictionary[StringName, StringName] = {
	PlayerState.JUMP: JUMP_SOUND,
	PlayerState.WALL_JUMP: WALL_JUMP_SOUND,
	PlayerState.DASH: DASH_SOUND,
	PlayerState.SWOOP: DASH_SOUND,
	PlayerState.CHARGE: DASH_SOUND,
}
## Animações de corrida (os passos seguem os quadros delas).
const RUN_ANIMATIONS: Array[StringName] = [&"run", &"shoot_run"]
## Tag das Formas pesadas (Rinoceronte): todo pouso soa pesado.
const HEAVY_ABILITY: StringName = &"heavy"

## Liga/desliga os sons de movimento.
@export var enabled: bool = true
## Velocidade de queda (px/s) mínima para o pouso fazer som.
@export var land_min_speed: float = 120.0
## A partir desta velocidade de queda (px/s) o pouso é pesado.
@export var heavy_land_speed: float = 560.0
## Passos: um a cada meia volta da corrida (quadro 0 e o do meio).
@export var footsteps_enabled: bool = true
## Velocidade (px/s) do raspar na parede abaixo da qual ele não toca.
@export var wall_slide_min_speed: float = 10.0

## Preenchidos pelo Player no _ready.
var player: Player
var sprite: AnimatedSprite2D

var _last_state: StringName = &""
var _last_frame: int = -1
var _footstep_index: int = 0


func physics_update(_delta: float) -> void:
	if not enabled or player == null:
		return
	var state: StringName = player.get_state_name()
	if state != _last_state and STATE_SOUNDS.has(state):
		var jet := state == PlayerState.DASH and player.form.id == &"base"
		Audio.play(&"aurora_jet" if jet else STATE_SOUNDS[state])
	_update_wall_loop(state)
	_update_footsteps(state)
	_last_state = state


## O herói tocou o chão vindo de uma queda a `fall_speed` px/s.
func on_landed(fall_speed: float) -> void:
	if not enabled or fall_speed < land_min_speed:
		return
	var heavy: bool = fall_speed >= heavy_land_speed or player.has_ability(HEAVY_ABILITY)
	Audio.play(LAND_HEAVY_SOUND if heavy else LAND_SOUND)


## Sons dos passos da Forma atual (os leves padrão se ela não tiver).
func get_footstep_sounds() -> Array[StringName]:
	if player != null and player.form != null and not player.form.footstep_sounds.is_empty():
		return player.form.footstep_sounds
	return FOOTSTEP_SOUNDS


## Para os sons contínuos (morte, por exemplo).
func stop_loops() -> void:
	Audio.stop_loop(WALL_SLIDE_SOUND, self)


func _update_wall_loop(state: StringName) -> void:
	var sliding: bool = state == PlayerState.WALL_SLIDE and player.velocity.y > wall_slide_min_speed
	var climbing: bool = state == PlayerState.WALL_CLIMB and absf(player.velocity.y) > wall_slide_min_speed
	if sliding or climbing:
		# Subindo com as garras, o raspar fica mais agudo.
		var pitch: float = 1.15 if climbing and player.velocity.y < 0.0 else 1.0
		Audio.start_loop(WALL_SLIDE_SOUND, self, pitch)
	else:
		Audio.stop_loop(WALL_SLIDE_SOUND, self)


## Um passo quando a corrida chega no quadro 0 e no do meio.
func _update_footsteps(state: StringName) -> void:
	if not footsteps_enabled or state != PlayerState.RUN or not player.is_on_floor() \
			or sprite == null or not sprite.visible or not RUN_ANIMATIONS.has(sprite.animation):
		_last_frame = -1
		return
	var frame: int = sprite.frame
	if frame == _last_frame:
		return
	var half: int = maxi(sprite.sprite_frames.get_frame_count(sprite.animation) / 2, 1)
	var contact := frame % half == 0
	if player.form.run_cycle_distance > 0.0:
		# Em uma passada por distância, o próximo tick pode saltar o quadro
		# exato de contato. Tocar ao mudar o pé de apoio, inclusive na volta.
		contact = (_last_frame < 0 or (frame < half) != (_last_frame < half)) \
				and not is_zero_approx(player.get_position_delta().x)
	if contact:
		var steps: Array[StringName] = get_footstep_sounds()
		_footstep_index = _footstep_index % steps.size()
		Audio.play(steps[_footstep_index])
		_footstep_index = (_footstep_index + 1) % steps.size()
	_last_frame = frame
