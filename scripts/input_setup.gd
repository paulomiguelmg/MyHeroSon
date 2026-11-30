extends Node
## Cria os controles (teclado, controle Bluetooth) quando o jogo abre.

func _ready() -> void:
	_add("move_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_add("move_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_add("jump", [KEY_Z, KEY_SPACE, KEY_K, KEY_UP, KEY_W], [JOY_BUTTON_A])
	_add("shoot", [KEY_X, KEY_J], [JOY_BUTTON_X, JOY_BUTTON_B])
	_add("start", [KEY_ENTER], [JOY_BUTTON_START])


func _add(action: String, keys: Array, buttons: Array, axis: int = -1, axis_dir: float = 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.35)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	if axis >= 0:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axis
		jm.axis_value = axis_dir
		InputMap.action_add_event(action, jm)
