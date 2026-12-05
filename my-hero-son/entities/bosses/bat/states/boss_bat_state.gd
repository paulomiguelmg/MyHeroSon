class_name BossBatState
extends State

## Base dos estados do chefe Morcego.

const INTRO: StringName = &"Intro"
const HOVER: StringName = &"Hover"
const SONIC: StringName = &"Sonic"
const DIVE: StringName = &"Dive"
const LANDED: StringName = &"Landed"
const SWARM: StringName = &"Swarm"
const DEAD: StringName = &"Dead"

## Preenchido pelo BossBat no _ready.
var boss: BossBat


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
