extends Room
## A Avenida compara a Forma da campanha com o Tigre anterior.
const TIGER: FormData = preload("res://tests/tigre_solar/tigre_anterior.tres")
const SOLAR: FormData = preload("res://data/forms/tiger_form.tres")
@onready var forms: FormComponent = $Player/FormComponent
@onready var melee: MeleeComponent = $Player/Melee


func _ready() -> void:
	super()
	forms.forms = [SOLAR, TIGER]
	forms.require_unlocks = false
	forms.switch_to(SOLAR)
	for door: SceneDoor in [$DoorToCity01, $ExitRight, $DoorToPolice]:
		door.active = false


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_3 and player.is_physics_processing() and not melee.is_swinging():
		player.velocity = Vector2.ZERO
		player.position = Vector2(1332, 272)
		player.set_facing(1)
		$Treino/Teclas.text = "L  AGARRAR     CIMA / BAIXO  ESCALAR     Z  SALTAR     R  REINICIAR"
	elif event.keycode == KEY_R:
		get_tree().reload_current_scene()
	elif event.keycode == KEY_T and player.is_physics_processing() and not melee.is_swinging() and player.is_on_floor():
		forms.switch_to(TIGER if player.form == SOLAR else SOLAR)
