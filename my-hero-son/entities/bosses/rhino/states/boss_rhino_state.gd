class_name BossRhinoState
extends State

## Base dos estados do chefe Rinoceronte.

const INTRO: StringName = &"Intro"
const IDLE: StringName = &"Idle"
const CHARGE: StringName = &"Charge"
const STUNNED: StringName = &"Stunned"
const LEAP: StringName = &"Leap"
const ROCKS: StringName = &"Rocks"
const BURROW: StringName = &"Burrow"
const DEAD: StringName = &"Dead"

## Preenchido pelo BossRhino no _ready.
var boss: BossRhino


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
