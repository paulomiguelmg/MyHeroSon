class_name BossSamuraiPigState
extends State

## Base dos estados do Porco samurai.

const INTRO: StringName = &"Intro"
const IDLE: StringName = &"Idle"
const GUARD: StringName = &"Guard"
const IAI: StringName = &"Iai"
const OVERHEAD: StringName = &"Overhead"
const COMBO: StringName = &"Combo"
const SPIN: StringName = &"Spin"
const THROW: StringName = &"Throw"
const DEAD: StringName = &"Dead"
## Estados de ataque (`BossSamuraiPig.is_attacking`).
const ATTACK_STATES: Array[StringName] = [IAI, OVERHEAD, COMBO, SPIN, THROW]

## Preenchido pelo BossSamuraiPig no _ready.
var boss: BossSamuraiPig


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)


## Um ataque pode começar com ele no ar (pulinho, salto por cima): até pousar
## ele só cai, mantendo o embalo, e o aviso ainda não conta. Devolve true
## enquanto estiver no ar.
func wait_landing(delta: float) -> bool:
	if boss.is_on_floor():
		return false
	boss.apply_gravity(delta)
	return true
