class_name BossMotherState
extends State

## Base dos estados da Planta-mãe.

const INTRO: StringName = &"Intro"
const IDLE: StringName = &"Idle"
const SWEEP: StringName = &"Sweep"
const DROP: StringName = &"Drop"
const SEEDS: StringName = &"Seeds"
const SUMMON: StringName = &"Summon"
const OPEN: StringName = &"Open"
const DEAD: StringName = &"Dead"

## Preenchido pela BossJungleMother no _ready.
var boss: BossJungleMother


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
