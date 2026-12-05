class_name BossGiraffeState
extends State

## Base dos estados da chefe Girafa.

const INTRO: StringName = &"Intro"
const IDLE: StringName = &"Idle"
const SNIPE: StringName = &"Snipe"
const STOMP: StringName = &"Stomp"
const TROT: StringName = &"Trot"
const PERCH: StringName = &"Perch"
const DESCEND: StringName = &"Descend"
const DEAD: StringName = &"Dead"

## Preenchido pela BossGiraffe no _ready.
var boss: BossGiraffe


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)
