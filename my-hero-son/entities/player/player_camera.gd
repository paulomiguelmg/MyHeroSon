class_name PlayerCamera
extends Camera2D

## Câmera do herói (filha do Player):
## - olha um pouco à frente, para o lado em que o Miguel está virado;
## - folga vertical: não sobe a cada pulo; só acompanha ao pousar, ao cair
##   abaixo do último chão ou ao subir além da folga (ex.: escalando parede);
## - tremor de tela pedido por `EventBus.screen_shake_requested`.
## Tudo isso mexe só na `position` (em relação ao herói). O `offset` fica
## livre para o periscópio da Girafa e para a BossArena. Os limites da
## câmera (Room.camera_limits, BossArena) continuam valendo normalmente.

@export var player: Player
@export_group("Olhar à frente")
@export var look_ahead_enabled: bool = true
## Quanto (px) a câmera fica à frente do herói.
@export var look_ahead_distance: float = 40.0
## Rapidez com que a câmera troca de lado ao virar (maior = mais rápido).
@export var look_ahead_speed: float = 2.5
@export_group("Folga vertical")
@export var vertical_slack_enabled: bool = true
## Quanto (px) o herói pode subir acima do último chão sem a câmera subir.
@export var up_slack: float = 56.0
## Rapidez com que a câmera sobe/desce até o herói (maior = mais rápido).
@export var vertical_speed: float = 5.0
## Rapidez ao cair abaixo do último chão (mais rápido para ver onde vai cair).
@export var fall_follow_speed: float = 10.0
## A câmera nunca fica mais longe que isso (px) da altura do herói.
@export var max_vertical_lag: float = 80.0
## Se o herói "pular" mais que isso de uma vez (teletransporte), a câmera vai junto.
@export var teleport_distance: float = 240.0
@export_group("Tremor")
@export var shake_enabled: bool = true
## Tremor máximo (px), mesmo que peçam mais.
@export var max_shake: float = 8.0

## Ponto do herói que a câmera segue (posição inicial do nó, ex.: o peito).
var _base_position: Vector2 = Vector2.ZERO
var _look_ahead: float = 0.0
## Altura (y no mundo) que a câmera segue; pode ficar atrás do herói.
var _focus_y: float = 0.0
var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_time_left: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	_base_position = position
	EventBus.screen_shake_requested.connect(_on_screen_shake_requested)
	snap_to_player()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_update_look_ahead(delta)
	_update_vertical(delta)
	_update_shake(delta)
	# Câmera em pixel inteiro no mundo: o cenário não "tremelica" ao rolar.
	var hero: Vector2 = player.global_position
	var desired: Vector2 = Vector2(hero.x + _base_position.x + _look_ahead, _focus_y + _base_position.y)
	position = (desired + _shake_offset).round() - hero


## Ponto que a câmera segue sem o "olhar à frente", a folga e o tremor
## (o periscópio usa para o herói nunca sair da tela).
func get_hero_focus() -> Vector2:
	return player.global_position + _base_position if player else global_position


## Coloca a câmera direto no herói, sem suavizar (ao entrar na sala).
func snap_to_player() -> void:
	if player == null:
		return
	_look_ahead = player.facing * look_ahead_distance if look_ahead_enabled else 0.0
	_focus_y = player.global_position.y
	# Já no lugar certo neste quadro (a sala nova começa pausada no fade).
	var hero: Vector2 = player.global_position
	position = (Vector2(hero.x + _base_position.x + _look_ahead, _focus_y + _base_position.y)).round() - hero
	reset_smoothing()


## Tremor atual (px) da câmera; 0 = parada.
func get_shake_strength() -> float:
	return _shake_strength * (_shake_time_left / _shake_duration) if _shake_time_left > 0.0 else 0.0


func _update_look_ahead(delta: float) -> void:
	var goal: float = player.facing * look_ahead_distance if look_ahead_enabled else 0.0
	# No periscópio quem leva a câmera para a frente é ele (pelo `offset`).
	if player.is_periscope_active():
		goal = 0.0
	_look_ahead = lerpf(_look_ahead, goal, 1.0 - exp(-look_ahead_speed * delta))


func _update_vertical(delta: float) -> void:
	var hero_y: float = player.global_position.y
	if not vertical_slack_enabled or absf(hero_y - _focus_y) > teleport_distance:
		_focus_y = hero_y
		return
	var goal: float = _focus_y
	var speed: float = vertical_speed
	if hero_y > _focus_y and not player.is_on_floor():
		goal = hero_y
		speed = fall_follow_speed
	elif player.is_on_floor():
		goal = hero_y
	elif hero_y < _focus_y - up_slack:
		goal = hero_y + up_slack
	_focus_y = lerpf(_focus_y, goal, 1.0 - exp(-speed * delta))
	_focus_y = clampf(_focus_y, hero_y - max_vertical_lag, hero_y + max_vertical_lag)


func _update_shake(delta: float) -> void:
	_shake_time_left = maxf(_shake_time_left - delta, 0.0)
	var strength: float = get_shake_strength()
	if strength <= 0.0:
		_shake_offset = Vector2.ZERO
		return
	_shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength


func _on_screen_shake_requested(strength: float, duration: float) -> void:
	if not shake_enabled or duration <= 0.0:
		return
	var new_strength: float = minf(strength, max_shake)
	# Um tremor fraco não apaga um forte que ainda está acontecendo.
	if new_strength < get_shake_strength():
		return
	_shake_strength = new_strength
	_shake_duration = duration
	_shake_time_left = duration
