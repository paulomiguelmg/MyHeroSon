extends CasinoUnit

enum State { IDLE, COIL, AIR, PULSES, REST }
const BODY = preload("res://assets/sprites/jungle_royale/dado.png")
@export var bounds: Vector2
var state := State.IDLE
var elapsed := 0.0
var start := Vector2.ZERO
var landing := Vector2.ZERO
var face := 0
var pulses := 0

func _physics_process(delta: float) -> void:
	elapsed += delta
	match state:
		State.IDLE:
			if not can_start(220, 116):
				return
			face = face % 3 + 1
			start = position
			landing = Vector2(clampf(hero.position.x, bounds.x, bounds.y), position.y)
			state = State.COIL
			elapsed = 0
		State.COIL:
			if elapsed >= 0.6:
				state = State.AIR
				elapsed = 0
		State.AIR:
			var u := minf(1, elapsed/0.64)
			position = start.lerp(landing, u) - Vector2(0, 4*u*(1-u)*110)
			if u >= 1:
				var gap := hero.global_position - global_position
				if absf(gap.x) < 34 and absf(gap.y) < 46:
					strike(2)
				state = State.PULSES
				elapsed = 0
				pulses = 0
		State.PULSES:
			if elapsed >= 0.2 + pulses*0.58:
				for side: int in [-1,1]:
					var wave := CasinoBolt.new(side, true)
					wave.position = position - Vector2(0,7)
					get_parent().add_child(wave)
				pulses += 1
				if pulses == face:
					elapsed = 0
					state = State.REST
		State.REST:
			if elapsed >= 1.2:
				state = State.IDLE
	queue_redraw()

func _draw() -> void:
	var jump := state == State.AIR
	var target := landing - position if jump or state == State.COIL else Vector2.ZERO
	draw_set_transform(target, 0, Vector2(1,0.16))
	draw_circle(Vector2.ZERO, 30, Color("050516c8"))
	draw_circle(Vector2.ZERO, 23, Color("070919c8"))
	var spin := elapsed / 0.64 * TAU * signf(landing.x-start.x) if jump else 0.0
	var squash := 0.25*smoothstep(0.0,0.55,elapsed) if state == State.COIL else 0.0
	draw_set_transform(Vector2(0,-30+30*squash), spin, Vector2(1,1-squash))
	draw_texture_rect(BODY, Rect2(-33,-32,66,66), false)
	# A face frontal é um mostrador. A contagem acompanha os pulsos restantes.
	draw_rect(Rect2(-25,-22,26,25), Color("f2cb93"))
	for i in face - pulses:
		var offset := (i - (face - pulses - 1)*0.5) * 7.4
		var dot := Vector2(-12+offset,-10+offset)
		draw_circle(dot, 4.6, Color("774625"))
		draw_circle(dot, 3.2, Color("00f3f6"))
