class_name TouchDpad
extends Node2D

## Direcional de toque (lado esquerdo da tela).
## Fica parado num canto (posição de casa), mas segue o polegar:
## - tocando perto dele, o centro é o da casa (dá para apertar direto uma
##   direção, como um d-pad de verdade);
## - tocando longe, ele pula para baixo do dedo (não precisa mirar o canto);
## - se o dedo passa de `follow_radius`, o centro é arrastado junto, então
##   para inverter a direção basta voltar um pouco o dedo (não precisa
##   cruzar a cruz inteira de volta).
## A direção vira as ações move_left/right/up/down. Deslizar o dedo troca a
## direção sem levantar. Diagonais valem (ex.: direita + baixo).

const ACTIONS: Dictionary = {
	Vector2i.LEFT: &"move_left",
	Vector2i.RIGHT: &"move_right",
	Vector2i.UP: &"move_up",
	Vector2i.DOWN: &"move_down",
}

## Distância (px) mínima do centro para valer alguma direção.
@export var deadzone: float = 8.0
## Distância (px) máxima entre o dedo e o centro; além disso o centro segue o dedo.
@export var follow_radius: float = 20.0
## Tocando mais longe que isso da casa, o direcional pula para o dedo.
@export var recenter_radius: float = 48.0
## |direção.x| a partir do qual vale esquerda/direita (0,38 ≈ até 68° da
## horizontal). Alto demais = difícil correr na diagonal.
@export_range(0.0, 1.0) var horizontal_threshold: float = 0.38
## |direção.y| a partir do qual vale cima/baixo (0,6 ≈ mais de 37° da
## horizontal). Mais alto que o horizontal: baixo/cima sem querer atrapalham
## (queda rápida, mira, periscópio).
@export_range(0.0, 1.0) var vertical_threshold: float = 0.6
@export var dpad_texture: Texture2D
@export var arm_lit_texture: Texture2D
@export var knob_texture: Texture2D

var is_active: bool = false

var _home_local: Vector2 = Vector2.ZERO
var _finger: Vector2 = Vector2.ZERO
var _held: Dictionary = {}  # Vector2i → bool


func _ready() -> void:
	_home_local = position
	for dir: Vector2i in ACTIONS:
		_held[dir] = false


## Um dedo começou no lado esquerdo.
func begin(point: Vector2) -> void:
	is_active = true
	if point.distance_to(get_home()) > recenter_radius:
		global_position = point.round()
	else:
		position = _home_local
	drag(point)


## O dedo se moveu.
func drag(point: Vector2) -> void:
	_finger = point
	var offset: Vector2 = point - global_position
	if offset.length() > follow_radius:
		global_position = (point - offset.normalized() * follow_radius).round()
	_update_directions()
	queue_redraw()


## O dedo saiu: solta tudo e volta para casa.
func end() -> void:
	is_active = false
	position = _home_local
	_finger = global_position
	_update_directions()
	queue_redraw()


## Posição de casa (onde ele fica parado), em coordenadas da tela.
func get_home() -> Vector2:
	return (get_parent() as CanvasItem).get_global_transform() * _home_local


## Direção atual (-1, 0 ou 1 em cada eixo).
func get_direction() -> Vector2i:
	var dir: Vector2i = Vector2i.ZERO
	for d: Vector2i in ACTIONS:
		if _held[d]:
			dir += d
	return dir


func _update_directions() -> void:
	var wanted: Vector2i = Vector2i.ZERO
	var offset: Vector2 = _finger - global_position
	if is_active and offset.length() >= deadzone:
		var n: Vector2 = offset.normalized()
		if absf(n.x) >= horizontal_threshold:
			wanted.x = int(signf(n.x))
		if absf(n.y) >= vertical_threshold:
			wanted.y = int(signf(n.y))
	for d: Vector2i in ACTIONS:
		var on: bool = (d.x != 0 and d.x == wanted.x) or (d.y != 0 and d.y == wanted.y)
		if on != _held[d]:
			_held[d] = on
			TouchControls.send_action(ACTIONS[d], on)


func _draw() -> void:
	if dpad_texture:
		draw_texture(dpad_texture, -(dpad_texture.get_size() / 2.0).floor())
	if arm_lit_texture:
		var half: Vector2 = (arm_lit_texture.get_size() / 2.0).floor()
		for d: Vector2i in ACTIONS:
			if not _held[d]:
				continue
			# a arte é o braço da direita; gira em passos de 90° (sem estragar o pixel)
			draw_set_transform(Vector2.ZERO, Vector2(d).angle(), Vector2.ONE)
			draw_texture(arm_lit_texture, -half)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if is_active and knob_texture:
		var offset: Vector2 = (_finger - global_position).limit_length(follow_radius).round()
		draw_texture(knob_texture, offset - (knob_texture.get_size() / 2.0).floor())
