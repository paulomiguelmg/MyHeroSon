class_name BossNinjaMonkeyState
extends State

## Base dos estados do Macaco ninja.

const INTRO: StringName = &"Intro"
const PERCH: StringName = &"Perch"
const SWING: StringName = &"Swing"
const KUNAI: StringName = &"Kunai"
const DIVE: StringName = &"Dive"
const LANDED: StringName = &"Landed"
const KUNAI_RAIN: StringName = &"KunaiRain"
const DEAD: StringName = &"Dead"

## Preenchido pelo BossNinjaMonkey no _ready.
var boss: BossNinjaMonkey


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
