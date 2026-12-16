class_name BossSamuraiPigState
extends State

## Base dos estados do Porco samurai.

const INTRO: StringName = &"Intro"
const IDLE: StringName = &"Idle"
const GUARD: StringName = &"Guard"
const IAI: StringName = &"Iai"
const OVERHEAD: StringName = &"Overhead"
const DEAD: StringName = &"Dead"

## Preenchido pelo BossSamuraiPig no _ready.
var boss: BossSamuraiPig


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
