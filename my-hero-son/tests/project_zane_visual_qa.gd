extends Node2D

## Percorre ações reais do Player para registrar as poses escolhidas pelo jogo.
const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const FLOOR_Y: float = 300.0
const WALL_X: float = 600.0
const START_X: float = 300.0
const FPS: float = 60.0
const BLOCKS: Array[Rect2] = [
	Rect2(0, FLOOR_Y, WALL_X, 48),
	Rect2(-32, -360, 32, 708),
	Rect2(WALL_X, -360, 32, 708),
]

var _player: Player
var _sprite: AnimatedSprite2D
var _seen: Dictionary[StringName, int] = {}
var _failures: int = 0

@onready var _status: Label = $Caption/Status


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	await get_tree().physics_frame
	for direction: int in [1, -1]:
		await _exercise(direction)
	_check_coverage()
	print("RESULTADO QA VISUAL: %d falha(s)" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _exercise(direction: int) -> void:
	var move: StringName = &"move_right" if direction > 0 else &"move_left"
	await _spawn(START_X)
	await _hold(move, 3)
	await _observe("Parado e tiro", 24)
	await _hold(&"shoot", 3)
	await _observe("Recuo e recuperação", 21)
	Input.action_press(move)
	await _observe("Corrida", 22)
	await _hold(&"shoot", 4)
	await _observe("Corrida após tiro", 14)
	Input.action_release(move)
	await _observe("Parada", 8)

	await _spawn(START_X)
	await _hold(move, 3)
	_status.text = "Dash terrestre"
	await _hold(&"dash", 4)
	await _observe("Dash terrestre e recuperação", 35)

	await _spawn(START_X)
	await _hold(move, 3)
	Input.action_press(&"jump")
	await _observe("Subida", 8)
	await _hold(&"shoot", 4)
	await _observe("Tiro aéreo", 6)
	Input.action_release(&"jump")
	await _observe("Queda e pouso", 34)
	await _hold(&"jump", 10)
	_status.text = "Dash aéreo"
	await _hold(&"dash", 4)
	await _observe("Dash aéreo e pouso", 45)

	var wall_start: float = 30.0 if direction > 0 else WALL_X - 30.0
	var toward_wall: StringName = &"move_left" if direction > 0 else &"move_right"
	await _spawn(wall_start)
	Input.action_press(&"jump")
	Input.action_press(toward_wall)
	await _observe("Entrada na parede", 15)
	Input.action_release(&"jump")
	await _observe("Deslizamento", 5)
	await _hold(&"shoot", 3)
	await _observe("Tiro na parede", 12)
	Input.action_release(toward_wall)
	_status.text = "Salto da parede"
	await _hold(&"jump", 9)
	await _observe("Salto da parede e pouso", 42)

	await _spawn(START_X)
	await _hold(move, 3)
	var melee: MeleeComponent = _player.get_node("Melee") as MeleeComponent
	for index: int in melee.ground_combo.size():
		var attack: MeleeAttackData = melee.ground_combo[index]
		_status.text = "Combo — golpe %d" % (index + 1)
		await _hold(&"melee", 2)
		await _sample(int((attack.startup_time + attack.active_time) * FPS))
	await _observe("Recuperação após o combo", 30)
	await _hold(&"jump", 9)
	_status.text = "Mortal aéreo"
	await _hold(&"melee", 2)
	await _observe("Mortal aéreo e pouso", 42)

	await _spawn(START_X)
	await _hold(move, 3)
	var health: HealthComponent = _player.get_node("HealthComponent") as HealthComponent
	health.take_damage(1, _player.global_position + Vector2(direction * 24, 0))
	await _observe("Dano e invencibilidade", 61)
	var forms: FormComponent = _player.get_node("FormComponent") as FormComponent
	for form: FormData in forms.forms:
		if form == _player.form:
			continue
		var feet_y: float = _player.global_position.y
		_check(forms.switch_to(form), "troca para %s" % form.id)
		_check(is_equal_approx(_player.global_position.y, feet_y), "pivô fixo na troca")
		_check(_sprite.sprite_frames == form.sprite_frames, "SpriteFrames de %s" % form.id)
		await _observe("Forma %s" % form.display_name, 15)
	await _hold(&"form_next", 2)
	_check(_player.form.id == &"base", "retorno à Forma Base")
	await _observe("Retorno à Forma Base", 20)
	health.take_damage(health.max_health, _player.global_position)
	await _observe("Morte — desaparecimento do sprite", 20)
	_check(not _sprite.visible, "sprite oculto após morte")


func _spawn(x: float) -> void:
	if is_instance_valid(_player):
		_player.queue_free()
		await get_tree().process_frame
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(x, FLOOR_Y)
	add_child(_player)
	_sprite = _player.get_node("Sprite") as AnimatedSprite2D
	await _sample(8)


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _sample(frames)
	Input.action_release(action)


func _observe(caption: String, frames: int) -> void:
	_status.text = caption
	await _sample(frames)


func _sample(frames: int) -> void:
	for tick: int in frames:
		await get_tree().physics_frame
		if _player.form.id == &"base" and _sprite.visible:
			var side: int = 2 if _sprite.flip_h else 1
			_seen[_sprite.animation] = _seen.get(_sprite.animation, 0) | side


func _check_coverage() -> void:
	var forms: FormComponent = _player.get_node("FormComponent") as FormComponent
	for animation: StringName in forms.forms[0].sprite_frames.get_animation_names():
		_check(_seen.get(animation, 0) == 3, "%s em ambas as direções" % animation)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASSOU: ", message)
	else:
		_failures += 1
		push_error("FALHOU: " + message)
