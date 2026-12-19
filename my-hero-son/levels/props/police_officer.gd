class_name PoliceOfficer
extends Node2D

## Policial (placeholder desenhado por código até a arte): retângulo azul de
## farda, cabeça e quepe. A origem fica nos pés. Só enfeite: não tem
## colisão, não machuca e ninguém consegue machucar.
## O refém (Hostage) e o apoio da arena (PoliceSupport) usam.

const UNIFORM_COLOR: Color = Color(0.18, 0.36, 0.78)
const PANTS_COLOR: Color = Color(0.1, 0.16, 0.34)
const SKIN_COLOR: Color = Color(0.93, 0.74, 0.58)
const CAP_COLOR: Color = Color(0.08, 0.12, 0.3)
const BADGE_COLOR: Color = Color(1.0, 0.85, 0.3)
## Tamanho (px) das partes do corpo.
const BODY_SIZE: Vector2 = Vector2(14, 18)
const LEGS_SIZE: Vector2 = Vector2(12, 14)
const HEAD_SIZE: Vector2 = Vector2(10, 10)
const CAP_SIZE: Vector2 = Vector2(12, 4)
const BADGE_SIZE: Vector2 = Vector2(3, 3)

## Pulinho de comemoração: altura (px) e duração (s) de cada pulo.
@export var hop_height: float = 6.0
@export var hop_time: float = 0.3

var _cheer_tween: Tween
var _hop_tween: Tween
## Altura dos pés parado (os pulinhos voltam para cá).
var _base_y: float = 0.0


func _ready() -> void:
	_base_y = position.y


func _draw() -> void:
	var legs_top: float = -LEGS_SIZE.y
	draw_rect(Rect2(Vector2(-LEGS_SIZE.x / 2.0, legs_top), LEGS_SIZE), PANTS_COLOR)
	var body_top: float = legs_top - BODY_SIZE.y
	draw_rect(Rect2(Vector2(-BODY_SIZE.x / 2.0, body_top), BODY_SIZE), UNIFORM_COLOR)
	draw_rect(Rect2(Vector2(2.0, body_top + 4.0), BADGE_SIZE), BADGE_COLOR)
	var head_top: float = body_top - HEAD_SIZE.y
	draw_rect(Rect2(Vector2(-HEAD_SIZE.x / 2.0, head_top), HEAD_SIZE), SKIN_COLOR)
	draw_rect(Rect2(Vector2(-CAP_SIZE.x / 2.0, head_top - 1.0), CAP_SIZE), CAP_COLOR)


## Um pulinho (ex.: ao jogar a cura ou atirar).
func hop() -> void:
	if is_cheering():
		return
	if _hop_tween and _hop_tween.is_valid():
		return
	_hop_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_hop_tween.tween_property(self, "position:y", _base_y - hop_height, hop_time / 2.0)
	_hop_tween.tween_property(self, "position:y", _base_y, hop_time / 2.0)


## Comemora sem parar (pulinhos) depois da vitória.
func set_cheering(on: bool) -> void:
	if on == is_cheering():
		return
	if not on:
		_cheer_tween.kill()
		_cheer_tween = null
		position.y = _base_y
		return
	if _hop_tween and _hop_tween.is_valid():
		_hop_tween.kill()
	position.y = _base_y
	_cheer_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_cheer_tween.tween_property(self, "position:y", _base_y - hop_height, hop_time / 2.0)
	_cheer_tween.tween_property(self, "position:y", _base_y, hop_time / 2.0)


func is_cheering() -> bool:
	return _cheer_tween != null and _cheer_tween.is_valid()
