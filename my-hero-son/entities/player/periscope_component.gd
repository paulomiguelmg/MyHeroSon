class_name PeriscopeComponent
extends Node

## "Pescoço periscópio": segurando `special` (com a Forma que tem
## `FormData.periscope_distance`), o herói fica parado e a câmera desliza
## para a frente (ou para cima, segurando `move_up`). Soltar volta a câmera.
## A tela nunca passa dos limites da câmera da sala.

@export var player: Player
@export var camera: Camera2D
## Velocidade (px/s) com que a câmera desliza.
@export var slide_speed: float = 320.0
## O herói sempre fica pelo menos esta distância (px) da borda da tela.
@export var player_margin: float = 56.0
## Quanto da distância vale ao olhar para cima (a tela é mais baixa que larga).
@export_range(0.0, 1.0) var vertical_ratio: float = 0.55

func _physics_process(delta: float) -> void:
	var distance: float = _get_distance()
	var goal: Vector2 = Vector2.ZERO
	if is_active():
		if Input.is_action_pressed(&"move_up"):
			goal = Vector2(0.0, -distance * vertical_ratio)
		else:
			goal = Vector2(distance * player.facing, 0.0)
		goal = _clamp_to_limits(goal)
	camera.offset = camera.offset.move_toward(goal, slide_speed * delta)


## Olhando pelo periscópio agora? (calculado na hora, para o Player já
## travar o andar no mesmo frame em que o botão é apertado)
func is_active() -> bool:
	return _get_distance() > 0.0 and player.can_attack() and player.is_on_floor() \
		and Input.is_action_pressed(&"special")


func _get_distance() -> float:
	return player.form.periscope_distance if player.form else 0.0


## O `offset` da câmera não respeita os limites dela: a conta é feita aqui
## para a tela não mostrar o lado de fora da sala. Também não deixa o herói
## sair da tela (perto da parede a câmera já começa longe dele).
func _clamp_to_limits(goal: Vector2) -> Vector2:
	var half: Vector2 = camera.get_viewport_rect().size / camera.zoom / 2.0
	var low: Vector2 = Vector2(camera.limit_left, camera.limit_top) + half
	var high: Vector2 = Vector2(camera.limit_right, camera.limit_bottom) - half
	if low.x > high.x or low.y > high.y:
		return Vector2.ZERO
	var base: Vector2 = camera.global_position.clamp(low, high)
	var reach: Vector2 = half - Vector2.ONE * player_margin
	# O herói de verdade (sem o "olhar à frente" e a folga da PlayerCamera).
	var hero: Vector2 = (camera as PlayerCamera).get_hero_focus() if camera is PlayerCamera \
		else camera.global_position
	var center: Vector2 = (base + goal).clamp(hero - reach, hero + reach)
	return center.clamp(low, high) - base
