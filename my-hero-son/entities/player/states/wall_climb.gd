class_name PlayerWallClimbState
extends PlayerState

## Escalada com as garras cravadas na parede (Forma com
## `FormData.climb_speed` > 0 e a tag `&"wall_climb"`, ex.: Tigre).
## - Segurando o especial encostado na parede, o herói para de deslizar.
## - Cima/baixo sobem e descem (`climb_speed`, `climb_down_speed`).
## - Soltar o especial volta ao wall-slide (ou cai, se a parede for lisa
##   ou se ele não segura na direção dela). Pular = wall-jump normal.
## - Empurrar para longe da parede solta as garras.
## - No topo, se houver chão, ele sobe para cima da borda ("mantle"):
##   primeiro sobe reto até os pés passarem da borda, depois anda para
##   cima dela.
## Funciona até em parede lisa (SmoothWall): as garras seguram onde as
## mãos escorregam. Como no wall-slide, ele olha para fora da parede.

## Distância (px) usada para detectar parede ao lado (a mesma do Player).
const WALL_CHECK: float = Player.WALL_CHECK_DISTANCE
## Pequeno empurrão contra a parede para manter o contato.
const WALL_STICK_SPEED: float = 20.0
## Folga (px) para os pés ficarem acima da borda ao subir nela.
const MANTLE_CLEARANCE: float = 1.0
## Quanto (px) o herói entra em cima da borda além da própria largura.
const MANTLE_INSET: float = 2.0
## Distância (px) usada para conferir se há chão em cima da borda.
const MANTLE_FLOOR_PROBE: float = 4.0

## Antes de a parede acabar, a partir de quantos px abaixo da borda (dos
## pés para cima) o herói já começa a subir nela. Maior = sobe na borda
## mais cedo (a mão alcança a quina).
@export var mantle_reach: float = 36.0
## Velocidade (px/s) subindo na borda.
@export var mantle_speed: float = 220.0
## Tempo máximo (s) do "mantle" (segurança, se algo bloquear).
@export var mantle_max_time: float = 0.5

var _wall_side: int = 0
var _mantling: bool = false
var _mantle_target: Vector2 = Vector2.ZERO
var _mantle_timer: float = 0.0


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_wall_side = data.get("side", 0)
	if _wall_side == 0:
		_wall_side = player.get_adjacent_wall()
	player.set_facing(-_wall_side)
	player.is_dash_jumping = false
	player.air_dashes_left = player.form.max_air_dashes
	player.velocity = Vector2.ZERO
	player.mark_wall_contact(_wall_side)
	_mantling = false


func physics_update(delta: float) -> void:
	if _mantling:
		_update_mantle(delta)
		return
	if player.wants_jump():
		change_state(WALL_JUMP)
		return
	if not Input.is_action_pressed(&"special") or not player.can_wall_climb():
		_let_go()
		return
	if player.get_input_direction() == -_wall_side:
		change_state(FALL)
		return

	var vertical: int = int(signf(Input.get_axis(&"move_up", &"move_down")))
	if vertical > 0 and player.is_on_floor():
		change_state(get_ground_state())
		return
	if vertical < 0 and _try_start_mantle():
		return
	if not player.is_touching_wall(_wall_side):
		# A parede acabou (no topo sem chão, ou embaixo dela).
		change_state(FALL)
		return

	player.mark_wall_contact(_wall_side)
	player.velocity.x = _wall_side * WALL_STICK_SPEED
	if vertical < 0:
		player.velocity.y = -player.form.climb_speed
	elif vertical > 0:
		player.velocity.y = player.form.climb_down_speed
	else:
		player.velocity.y = 0.0


## Subindo na borda agora?
func is_mantling() -> bool:
	return _mantling


## Soltou o especial: desliza se ainda segura na direção de uma parede
## comum; senão cai.
func _let_go() -> void:
	if player.is_on_floor():
		change_state(get_ground_state())
	elif player.get_input_direction() == _wall_side and player.can_grip_wall(_wall_side):
		change_state(WALL_SLIDE)
	else:
		change_state(FALL)


## A borda da parede está a até `mantle_reach` px acima dos pés e há chão
## em cima dela? Então começa a subir na borda.
func _try_start_mantle() -> bool:
	var start: Transform2D = player.global_transform
	var side_step: Vector2 = Vector2(_wall_side * WALL_CHECK, 0.0)
	if player.test_move(start.translated(Vector2(0.0, -mantle_reach)), side_step):
		return false  # a parede ainda continua acima
	# Acha a altura exata da borda (o primeiro ponto sem parede ao lado).
	var rise: float = 0.0
	while rise < mantle_reach and player.test_move(start.translated(Vector2(0.0, -rise)), side_step):
		rise += 1.0
	if rise <= 0.0:
		return false  # a parede já acabou: não tem borda para segurar
	rise += MANTLE_CLEARANCE
	var top: Transform2D = start.translated(Vector2(0.0, -rise))
	var forward: Vector2 = Vector2(_wall_side * (player.form.body_size.x + MANTLE_INSET), 0.0)
	if player.test_move(start, Vector2(0.0, -rise)) or player.test_move(top, forward):
		return false  # teto ou algo em cima da borda: não cabe
	if not player.test_move(top.translated(forward), Vector2(0.0, MANTLE_FLOOR_PROBE)):
		return false  # sem chão em cima da borda
	_mantling = true
	_mantle_timer = 0.0
	_mantle_target = player.global_position + Vector2(forward.x, -rise)
	_update_mantle(0.0)
	return true


## Primeiro sobe reto até a altura da borda, depois anda para cima dela.
func _update_mantle(delta: float) -> void:
	_mantle_timer += delta
	var to_target: Vector2 = _mantle_target - player.global_position
	if to_target.length() < 0.5 or _mantle_timer >= mantle_max_time:
		player.velocity = Vector2.ZERO
		change_state(get_ground_state() if player.is_on_floor() else FALL)
		return
	# Velocidade que chega exatamente ao alvo, sem passar dele.
	var frame_time: float = maxf(delta, 1.0 / Engine.physics_ticks_per_second)
	if to_target.y < -0.5:
		player.velocity = Vector2(0.0, -minf(mantle_speed, -to_target.y / frame_time))
	else:
		player.velocity = Vector2(signf(to_target.x) * minf(mantle_speed, absf(to_target.x) / frame_time), 0.0)

