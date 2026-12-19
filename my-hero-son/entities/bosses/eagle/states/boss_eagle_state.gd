class_name BossEagleState
extends State

## Base dos estados da chefe Águia.

const INTRO: StringName = &"Intro"
const HOVER: StringName = &"Hover"
const TALON_DIVE: StringName = &"TalonDive"
const FEATHERS: StringName = &"Feathers"
const GALE: StringName = &"Gale"
const DEAD: StringName = &"Dead"

## Preenchido pela BossEagle no _ready.
var boss: BossEagle


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
