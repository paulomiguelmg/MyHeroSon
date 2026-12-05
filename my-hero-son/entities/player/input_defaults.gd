extends RefCounted

## Garante que as ações de input mais novas existam, mesmo se o
## `project.godot` de quem joga estiver desatualizado. Isso acontece no
## Xogot: o editor guarda as configurações na memória e, ao salvar, pode
## escrever a versão antiga por cima do arquivo baixado do GitHub.
## Se a ação já existir (o normal), nada muda.
## Usado com `preload` (sem class_name) para funcionar mesmo antes de o
## editor registrar classes novas.

## Ação → teclas (físicas), botões do controle e eixos (eixo, direção).
const DEFAULTS: Dictionary = {
	&"shoot": {"keys": [KEY_J, KEY_V], "buttons": [JOY_BUTTON_X], "axes": []},
	&"melee": {"keys": [KEY_K, KEY_F], "buttons": [], "axes": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]},
	&"special": {"keys": [KEY_L, KEY_G], "buttons": [], "axes": [[JOY_AXIS_TRIGGER_LEFT, 1.0]]},
	&"pause": {"keys": [KEY_ESCAPE, KEY_P], "buttons": [JOY_BUTTON_START], "axes": []},
}
const DEADZONE: float = 0.5


## Cria as ações que estiverem faltando. Devolve quantas foram criadas.
static func ensure_actions() -> int:
	var created: int = 0
	for action: StringName in DEFAULTS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, DEADZONE)
		var binding: Dictionary = DEFAULTS[action]
		for key: Key in binding["keys"]:
			var key_event: InputEventKey = InputEventKey.new()
			key_event.physical_keycode = key
			InputMap.action_add_event(action, key_event)
		for button: JoyButton in binding["buttons"]:
			var button_event: InputEventJoypadButton = InputEventJoypadButton.new()
			button_event.button_index = button
			InputMap.action_add_event(action, button_event)
		for axis: Array in binding["axes"]:
			var axis_event: InputEventJoypadMotion = InputEventJoypadMotion.new()
			axis_event.axis = axis[0]
			axis_event.axis_value = axis[1]
			InputMap.action_add_event(action, axis_event)
		push_warning("Ação de input '%s' não existia no project.godot; criada com as teclas padrão." % action)
		created += 1
	return created
