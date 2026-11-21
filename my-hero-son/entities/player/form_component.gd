class_name FormComponent
extends Node

## Guarda as Formas disponíveis e faz a troca entre elas.
## Antes de trocar, testa se o novo corpo cabe no lugar (com os pés fixos).
## Se encostar numa parede só por ficar mais largo, tenta empurrar o corpo
## um pouco para o lado. Se mesmo assim não couber, a troca é negada.

## A troca foi feita. Quem ouve (o Player) aplica a nova Forma.
signal form_changed(form: FormData)
## Não havia espaço para a Forma pedida.
signal form_change_denied(form: FormData)

## Folga (px) para o teste não acusar o próprio chão como colisão.
const FLOOR_MARGIN: float = 1.0

## Corpo usado no teste de espaço (normalmente o Player).
@export var body: CharacterBody2D
## Formas disponíveis, na ordem do ciclo. A primeira é a inicial.
@export var forms: Array[FormData] = []

var current_index: int = 0


func get_current_form() -> FormData:
	return forms[current_index]


## Troca para a Forma seguinte (step = 1) ou anterior (step = -1).
## Retorna true se trocou.
func cycle(step: int) -> bool:
	if forms.size() < 2:
		return false
	var next_index: int = wrapi(current_index + step, 0, forms.size())
	var next_form: FormData = forms[next_index]
	var current_form: FormData = get_current_form()

	var push: float = maxf(next_form.body_size.x - current_form.body_size.x, 0.0) / 2.0 + 1.0
	var candidates: Array[Vector2] = [Vector2.ZERO, Vector2(push, 0.0), Vector2(-push, 0.0)]
	for offset: Vector2 in candidates:
		if _fits(next_form, body.global_position + offset):
			body.global_position += offset
			current_index = next_index
			form_changed.emit(next_form)
			EventBus.form_changed.emit(next_form)
			return true

	form_change_denied.emit(next_form)
	return false


## O corpo da Forma, com os pés em `feet_position`, cabe sem encostar em nada?
func _fits(form: FormData, feet_position: Vector2) -> bool:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = form.body_size
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(
		0.0, feet_position + Vector2(0.0, -form.body_size.y / 2.0 - FLOOR_MARGIN)
	)
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	return body.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
