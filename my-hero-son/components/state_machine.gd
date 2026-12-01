class_name StateMachine
extends Node

## Máquina de estados genérica. Os estados são os nós filhos (State).
## Quem é dono da máquina chama `start()` e `physics_update()`, assim
## controla a ordem exata em relação ao movimento.

signal state_changed(state_name: StringName)

## Estado inicial. Se vazio, usa o primeiro filho.
@export var initial_state: State

var current_state: State

var _states: Dictionary[StringName, State] = {}


func _ready() -> void:
	for child: Node in get_children():
		var state: State = child as State
		if state:
			_states[state.name] = state
			state.finished.connect(transition_to)


## Entra no estado inicial. Chame depois que o dono estiver pronto.
func start() -> void:
	current_state = initial_state if initial_state else get_child(0) as State
	current_state.enter(&"", {})
	state_changed.emit(current_state.name)


func physics_update(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


func transition_to(next_state_name: StringName, data: Dictionary = {}) -> void:
	var next_state: State = _states.get(next_state_name)
	if next_state == null:
		push_error("StateMachine: estado '%s' não existe." % next_state_name)
		return
	var previous_state_name: StringName = current_state.name
	current_state.exit()
	current_state = next_state
	current_state.enter(previous_state_name, data)
	state_changed.emit(current_state.name)
