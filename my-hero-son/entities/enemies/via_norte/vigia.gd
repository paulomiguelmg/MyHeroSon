extends SoldierWalker
## Guarda o posto, vira para quem se aproxima e se compromete com um único avanço.
const ALERT_RANGE := 140.
const RETURN_TIME := .32
const REAR_JET := Color(.29,.84,1.,.72)
@export var sector: Vector2
var _post: Vector2
var _returning := false


func _ready() -> void:
	super()
	_post = position


func _walk() -> void:
	if _knockback.is_active() or not is_on_floor():
		return
	velocity.x = 0.
	# Se o empurrão o tirou de uma viga, ele defende o piso onde pousou.
	# O salto de retorno não alcança a plataforma de origem.
	if position.y > _post.y + attack_height_tolerance:
		_post = position
		sector = Vector2(position.x - attack_range, position.x + attack_range)
	var hero := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if hero and not hero.get_health().is_dead():
		var dx := hero.global_position.x-global_position.x
		if absf(dx) < ALERT_RANGE and absf(dx) > 3.:
			direction = 1 if dx > 0. else -1
			_update_facing()
		var on_deck := hero.global_position.x >= sector.x and hero.global_position.x <= sector.y
		if on_deck and _cooldown <= 0. and hero.is_on_floor() and _hero_in_reach():
			_start_windup()
			return
	if absf(_post.x-position.x) > 6.:
		# Volta ao posto em um salto curto. O impulso do sabre tem prioridade.
		_returning = true
		velocity.y = -gravity*RETURN_TIME*.5
		velocity.x = (_post.x-position.x)/RETURN_TIME
		_sprite.play(&"brace")
		_sprite.offset = Vector2(-54,-98)


func _physics_process(delta: float) -> void:
	super(delta)
	if _returning and is_on_floor():
		_returning = false
		_sprite.play(&"walk")
		_sprite.offset = Vector2(-36,-116)
	if _phase == Phase.LUNGE and _should_turn():
		_start_recover()
	queue_redraw()


func _back_to_walk() -> void:
	super()
	_sprite.offset = Vector2(-36,-116)


func _start_windup() -> void:
	super()
	_sprite.play(&"brace")
	_sprite.offset = Vector2(-54,-98)
	_visual.modulate = Color(1.25,.91,.76)


func _start_lunge() -> void:
	super()
	_sprite.play(&"punch")
	_sprite.offset = Vector2(-54,-102)


func _start_recover() -> void:
	super()
	_sprite.play(&"brace")
	_sprite.offset = Vector2(-54,-98)


func _draw() -> void:
	if _phase == Phase.WINDUP:
		var charge := 1.-_phase_timer/windup_time
		var hand := Vector2(-17*direction,-29)
		draw_circle(hand, 4.+5.*charge, Color(1.,.36,.06,.5))
	elif _phase == Phase.LUNGE:
		var fist := Vector2(39*direction,-35)
		draw_line(fist-Vector2(23*direction,0),fist,Color(1.,.42,.1,.72),7.)
		draw_circle(fist,4.,Color("fff6aa"))
		draw_line(Vector2(-17*direction,-3),Vector2(-40*direction,-3),REAR_JET,3.)
