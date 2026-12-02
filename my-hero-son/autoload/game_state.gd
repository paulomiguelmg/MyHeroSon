extends Node

## GameState (autoload): progresso do jogo que sobrevive à troca de sala
## e ao recomeço da sala (Formas desbloqueadas, chefes derrotados).
## Ainda não salva em disco; o save em `user://` vem numa tarefa futura.

var _unlocked_form_ids: Array[StringName] = []
var _defeated_bosses: Array[StringName] = []


func unlock_form(form: FormData) -> void:
	if form == null or is_form_unlocked(form):
		return
	_unlocked_form_ids.append(form.id)
	EventBus.form_unlocked.emit(form)


func is_form_unlocked(form: FormData) -> bool:
	return form != null and _unlocked_form_ids.has(form.id)


func mark_boss_defeated(boss_id: StringName) -> void:
	if not _defeated_bosses.has(boss_id):
		_defeated_bosses.append(boss_id)


func is_boss_defeated(boss_id: StringName) -> bool:
	return _defeated_bosses.has(boss_id)


## Volta tudo ao começo (usado pelos testes automáticos).
func reset() -> void:
	_unlocked_form_ids.clear()
	_defeated_bosses.clear()
