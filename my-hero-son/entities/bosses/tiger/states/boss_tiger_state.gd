class_name BossTigerState
extends State

## Base dos estados do chefe Tigre.

const INTRO: StringName = &"Intro"
const IDLE: StringName = &"Idle"
const DASH: StringName = &"Dash"
const POUNCE: StringName = &"Pounce"
const CLAW: StringName = &"Claw"
const CANNON: StringName = &"Cannon"
const STUNNED: StringName = &"Stunned"
const DEAD: StringName = &"Dead"

## Preenchido pelo BossTiger no _ready.
var boss: BossTiger


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
