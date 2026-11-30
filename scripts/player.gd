extends CharacterBody2D
## O herói: o filho reconstruído pelo cientista.

signal died
signal health_changed(hp: int, max_hp: int)

const Bullet := preload("res://scripts/bullet.gd")
const Pop := preload("res://scripts/pop.gd")

const SPEED := 110.0
const JUMP_VELOCITY := -330.0
const GRAVITY := 900.0
const MAX_FALL := 400.0
const SHOT_COOLDOWN := 0.18
const MAX_BULLETS := 3
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12

var max_hp := 10
var hp := 10
var facing := 1
var fall_limit := 10000.0
var dead := false

var _shot_timer := 0.0
var _invuln := 0.0
var _knockback := 0.0
var _shoot_pose := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _anim := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	add_to_group("player")
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 22)
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if dead:
		return
	_shot_timer = maxf(_shot_timer - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_shoot_pose = maxf(_shoot_pose - delta, 0.0)

	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER
	else:
		_jump_buffer = maxf(_jump_buffer - delta, 0.0)

	if _knockback > 0.0:
		_knockback -= delta
		velocity.x = -facing * 60.0
	else:
		var dir := Input.get_axis("move_left", "move_right")
		velocity.x = dir * SPEED
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
		if _jump_buffer > 0.0 and _coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			_jump_buffer = 0.0
			_coyote = 0.0
		# Soltar o botão cedo = pulo mais baixo
		if Input.is_action_just_released("jump") and velocity.y < -100.0:
			velocity.y = -100.0
		if Input.is_action_just_pressed("shoot"):
			_shoot()

	move_and_slide()

	if absf(velocity.x) > 1.0 and is_on_floor():
		_anim += delta * 10.0
	if position.y > fall_limit:
		die()
	queue_redraw()


func _shoot() -> void:
	if _shot_timer > 0.0:
		return
	if get_tree().get_nodes_in_group("player_bullet").size() >= MAX_BULLETS:
		return
	_shot_timer = SHOT_COOLDOWN
	_shoot_pose = 0.25
	var b := Bullet.new()
	b.from_player = true
	b.direction = Vector2(facing, 0)
	b.position = position + Vector2(facing * 12, -1)
	get_parent().add_child(b)


func take_damage(amount: int, from_x: float) -> void:
	if dead or _invuln > 0.0:
		return
	hp = maxi(hp - amount, 0)
	health_changed.emit(hp, max_hp)
	if hp <= 0:
		die()
		return
	_invuln = 1.0
	_knockback = 0.25
	facing = 1 if from_x > global_position.x else -1
	velocity.y = -120.0


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0
	health_changed.emit(hp, max_hp)
	var p := Pop.new()
	p.position = position
	p.color = Color("3fa9f5")
	p.max_radius = 40.0
	get_parent().add_child(p)
	visible = false
	died.emit()


func _draw() -> void:
	# Pisca enquanto está invencível depois de levar dano
	if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0:
		return
	var f := float(facing)
	var body := Color("3fa9f5")
	var dark := Color("1d5f9e")
	var skin := Color("ffd7b0")

	# Pernas (alternam quando corre)
	var step := 0.0
	if is_on_floor() and absf(velocity.x) > 1.0:
		step = 2.0 if int(_anim) % 2 == 0 else -2.0
	if not is_on_floor():
		draw_rect(Rect2(-6, 3, 5, 6), dark)
		draw_rect(Rect2(1, 4, 5, 7), dark)
	else:
		draw_rect(Rect2(-6 + step, 4, 5, 7), dark)
		draw_rect(Rect2(1 - step, 4, 5, 7), dark)
	# Tronco
	draw_rect(Rect2(-6, -4, 12, 9), body)
	draw_rect(Rect2(-2, -2, 4, 3), Color("ffd166"))  # núcleo de energia
	# Cabeça
	draw_rect(Rect2(-6, -11, 12, 8), body)
	draw_rect(Rect2(-3.0 + f * 1.5, -9, 6, 5), skin)
	draw_rect(Rect2(f * 2.0 - 0.5, -8, 1.5, 2), Color("121626"))
	# Braço / canhão
	if _shoot_pose > 0.0:
		draw_rect(Rect2(3 if f > 0.0 else -11, -3, 8, 4), dark)
		draw_rect(Rect2(10 if f > 0.0 else -12, -2, 2, 2), Color("ffd166"))
	else:
		draw_rect(Rect2(f * 6.0 - (0.0 if f > 0.0 else 3.0), -3, 3, 7), dark)
