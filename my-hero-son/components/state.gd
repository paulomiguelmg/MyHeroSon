class_name State
extends Node

## Estado genérico de uma StateMachine. Cada estado é um nó filho dela.
## Para trocar de estado, emita `finished` com o nome do próximo nó.

## Emitido quando este estado quer passar o controle para outro.
signal finished(next_state: StringName, data: Dictionary)


## Chamado ao entrar no estado. `previous_state` é o nome do estado anterior.
func enter(_previous_state: StringName, _data: Dictionary) -> void:
	pass


## Chamado ao sair do estado.
func exit() -> void:
	pass


## Chamado a cada frame de física enquanto o estado estiver ativo.
func physics_update(_delta: float) -> void:
	pass
