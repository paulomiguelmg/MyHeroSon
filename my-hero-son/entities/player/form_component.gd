class_name FormComponent
extends Node

## Guarda as Formas do herói e faz a troca entre elas.
## Antes de trocar, testa se o novo corpo cabe no lugar (com os pés fixos).
## Se encostar numa parede só por ficar mais largo, tenta empurrar o corpo
## um pouco para o lado. Se mesmo assim não couber, a troca é negada.
##
## Com `require_unlocks`, só a primeira Forma vem liberada; as outras
## aparecem quando o GameState as desbloqueia (ex.: chefe derrotado).

## A troca foi feita. Quem ouve (o Player) aplica a nova Forma.
signal form_changed(form: FormData)
## Não havia espaço para a Forma pedida.
signal form_change_denied(form: FormData)

## Folga (px) para o teste não acusar o próprio chão como colisão.
const FLOOR_MARGIN: float = 1.0
## Sons da troca pelo jogador (a troca ao entrar numa sala é silenciosa).
const CHANGE_SOUND: StringName = &"form_change"
const DENIED_SOUND: StringName = &"form_denied"

## Corpo usado no teste de espaço (normalmente o Player).
@export var body: CharacterBody2D
## Todas as Formas possíveis, na ordem do ciclo. A primeira é a inicial.
@export var forms: Array[FormData] = []
## Se verdadeiro, só usa Formas desbloqueadas no GameState (e a primeira).
@export var require_unlocks: bool = false

var _current_form: FormData


func _ready() -> void:
	_current_form = forms[0]


func get_current_form() -> FormData:
	return _current_form


## Formas que podem ser usadas agora, na ordem do ciclo.
func get_available_forms() -> Array[FormData]:
	var available: Array[FormData] = []
	for form: FormData in forms:
		if not require_unlocks or form == forms[0] or GameState.is_form_unlocked(form):
			available.append(form)
	return available


## Troca para a Forma seguinte (step = 1) ou anterior (step = -1).
## Retorna true se trocou.
func cycle(step: int) -> bool:
	var available: Array[FormData] = get_available_forms()
	if available.size() < 2:
		return false
	var index: int = maxi(available.find(_current_form), 0)
	var changed: bool = switch_to(available[wrapi(index + step, 0, available.size())])
	Audio.play(CHANGE_SOUND if changed else DENIED_SOUND)
	return changed


## Tenta trocar para uma Forma específica. Retorna true se trocou.
func switch_to(next_form: FormData) -> bool:
	if next_form == _current_form:
		return false
	var push: float = maxf(next_form.body_size.x - _current_form.body_size.x, 0.0) / 2.0 + 1.0
	var candidates: Array[Vector2] = [Vector2.ZERO, Vector2(push, 0.0), Vector2(-push, 0.0)]
	for offset: Vector2 in candidates:
		if _fits(next_form, body.global_position + offset):
			body.global_position += offset
			_current_form = next_form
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
