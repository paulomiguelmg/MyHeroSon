extends CasinoUnit

enum State { WATCH, BRACE, RUSH, STUN }
const BODY = preload("res://assets/sprites/jungle_royale/seguranca.png")
@export var bounds: Vector2
var state := State.WATCH
var elapsed := 0.0
var facing := -1
var destination := 0.0
var struck := false

func _ready() -> void:
	super._ready()
	hurt.hit_blocked.connect(func(_hit: HitboxComponent): _flash(0, position))

func blocks(at: Vector2) -> bool:
	return state != State.STUN and (at.x - global_position.x) * facing > 0

func blast(_relayed: bool) -> void:
	state = State.STUN
	elapsed = 0
	_flash(0, position)

func _physics_process(delta: float) -> void:
	elapsed += delta
	match state:
		State.WATCH:
			if not can_start(222, 84):
				return
			facing = 1 if hero.global_position.x > global_position.x else -1
			destination = clampf(hero.position.x + facing * 52, bounds.x, bounds.y)
			state = State.BRACE
			elapsed = 0
		State.BRACE:
			if elapsed >= 0.8:
				state = State.RUSH
				struck = false
				elapsed = 0
		State.RUSH:
			position.x = move_toward(position.x, destination, 380.0 * delta)
			var gap := hero.global_position - global_position
			if not struck and absf(gap.x - facing*24) <= 21 and gap.y > -57 and gap.y < 37:
				struck = true
				strike(2)
			if is_equal_approx(position.x, destination):
				state = State.STUN
				elapsed = 0
		State.STUN:
			if elapsed >= 1.0:
				state = State.WATCH
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.14))
	draw_circle(Vector2.ZERO, 34, Color("06111fb5"))
	var lean := 0.0
	if state == State.BRACE:
		lean = -0.16 * smoothstep(0.0, 0.7, elapsed)
	elif state == State.RUSH:
		lean = 0.22
		for i in 4:
			draw_line(Vector2(-facing*53, -5-i*6), Vector2(-facing*24, -5-i*6), Color("fce29999"), 1.5)
	elif state == State.STUN:
		lean = 0.24 * (1.0 - smoothstep(0.72, 1.0, elapsed))
	draw_set_transform(Vector2.ZERO, facing*lean, Vector2(facing, 1))
	draw_texture_rect(BODY, Rect2(-46,-82,92,92), false, Color("b5c5cb") if state == State.STUN else Color.WHITE)
