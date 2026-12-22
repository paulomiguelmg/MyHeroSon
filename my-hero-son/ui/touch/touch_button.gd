class_name TouchButton
extends Node2D

## Um botão de toque redondo. Apertar e soltar dispara a mesma ação de
## input do teclado/controle (por `TouchControls.send_action`), então o
## resto do jogo não sabe de onde veio o aperto.
## Quem decide qual dedo está em qual botão é o `TouchControls`.

## Tamanho (px) de cada ícone na faixa `icons`.
const ICON_SIZE: int = 20
## Quanto (px) o ícone desce quando o botão está apertado (parece afundar).
const PRESS_SINK: int = 1

## Ação de input que o botão aperta (ex.: &"jump").
@export var action: StringName = &"jump"
## Posição do ícone na faixa `icons` (0 = primeiro).
@export var icon_index: int = 0
## Raio (px) da área que aceita o dedo. Um pouco maior que o desenho,
## porque o dedo não é preciso.
@export var hit_radius: float = 26.0
@export var normal_texture: Texture2D
@export var lit_texture: Texture2D
## Faixa horizontal de ícones de ICON_SIZE × ICON_SIZE.
@export var icons: Texture2D

## Verdadeiro enquanto algum dedo segura o botão.
var is_pressed: bool = false
## Atenua somente o fundo sobre perigos da fase. Preserva o ícone e a resposta ao toque.
var background_alpha := 1.0:
	set(value):
		if not is_equal_approx(background_alpha, value):
			background_alpha = value
			queue_redraw()


func contains(point: Vector2) -> bool:
	return global_position.distance_to(point) <= hit_radius


func set_pressed(value: bool) -> void:
	if value == is_pressed:
		return
	is_pressed = value
	TouchControls.send_action(action, value)
	queue_redraw()


func _draw() -> void:
	var base: Texture2D = lit_texture if is_pressed else normal_texture
	if base:
		var tint := Color(1.,1.,1.,1. if is_pressed else background_alpha)
		draw_texture(base, -(base.get_size() / 2.0).floor(), tint)
	if icons:
		var half: int = ICON_SIZE / 2
		var sink: int = PRESS_SINK if is_pressed else 0
		draw_texture_rect_region(icons,
			Rect2(-half, -half + sink, ICON_SIZE, ICON_SIZE),
			Rect2(icon_index * ICON_SIZE, 0, ICON_SIZE, ICON_SIZE))
