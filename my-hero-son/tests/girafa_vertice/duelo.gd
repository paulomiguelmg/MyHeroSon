extends "res://levels/full_width_arena.gd"

const BEAM := preload("res://assets/sprites/vertice/viga.png")
const RUBBLE := preload("res://assets/sprites/props/rubble.png")
const BURST := preload("res://entities/effects/charged_burst.tscn")
const DUST := preload("res://entities/effects/rhino_slam_impact.tscn")
const RADIUS := 66.0
const FLOOR := 248.0
const CHARGE_Y := FLOOR - 30.0
const COLUMNS := [236.0, 384.0, 532.0]

var collapsing := false
var _fall_time := 0.0
var _message := Label.new()
var _timeout := 0.0
var _frames: Array[Node2D] = []
@onready var _shooter = $BossGiraffe


## A prévia roda com progresso próprio, inclusive em uma nova tentativa.
func _enter_tree() -> void:
	super()
	GameState.save_path = "user://girafa_vertice_teste.json"
	GameState.reset()


func _ready() -> void:
	super()
	for x: float in COLUMNS:
		_shooter.supports.append(Vector2(x, CHARGE_Y))
		var pylon := Node2D.new()
		pylon.position = Vector2(x, FLOOR)
		pylon.z_index = -2
		$Decor.add_child(pylon)
		_frames.append(pylon)
		for side in [-1, 1]:
			var brace := Sprite2D.new()
			brace.texture = BEAM
			brace.scale = Vector2(0.078, 0.067)
			brace.rotation = PI / 2 + side * 0.43
			brace.position = Vector2(side * 13, -23)
			pylon.add_child(brace)
	_shooter.support_hit.connect(_on_breach)
	_shooter.armed.connect(_on_armed)
	_shooter.intercepted.connect(_on_intercept)
	_shooter.health.died.connect(_message.hide)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.add_theme_font_size_override("font_size", 12)
	_message.add_theme_color_override("font_color", Color("ffe4ad"))
	_message.add_theme_constant_override("outline_size", 4)
	_message.add_theme_color_override("font_outline_color", Color("0b1527"))
	$Hud.add_child(_message)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.position.y = 35


func _say(message: String, seconds: float) -> void:
	_message.text = message
	_message.show()
	_timeout = seconds


func _on_armed(_index: int) -> void:
	var warning := "Último apoio!" if _shooter.broken.size() == 2 else "Granada no apoio!"
	_say(warning + "  Desarme com tiro ou espada.", 3.4)


func _on_intercept() -> void:
	_say("Granada desarmada", 0.85)


func _blast(point: Vector2, size: float) -> void:
	var burst := BURST.instantiate() as OneShotEffect
	burst.position = point
	burst.z_index = 4
	burst.scale = Vector2.ONE * (size / 23.0)
	add_child(burst)
	var dust := DUST.instantiate() as OneShotEffect
	dust.position = Vector2(point.x, FLOOR)
	dust.scale = Vector2(1.45, 1.6)
	add_child(dust)
	Audio.play(&"boss_explode" if size >= 45 else &"block_break", point)
	_shooter.spawn_sparks(point, Vector2.UP, Color("ffb240"), 15)


func _on_breach(index: int) -> void:
	var at: Vector2 = _shooter.supports[index]
	_blast(at, RADIUS)
	_shooter.request_screen_shake(4.0, 0.22)
	for brace: Sprite2D in _frames[index].get_children():
		var side := signf(brace.position.x)
		var break_off := create_tween().set_parallel()
		break_off.tween_property(brace, "rotation", brace.rotation + side * 4, 0.46)
		break_off.tween_property(brace, "position:x", side * 62.0, 0.46)
		break_off.tween_property(brace, "position:y", -49.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		break_off.tween_property(brace, "position:y", 14.0, 0.31).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		break_off.tween_property(brace, "modulate:a", 0.0, 0.12).set_delay(0.34)
	for side in [1, 2]:
		var strut := get_node("Decor/Strut%d%d" % [index + 1, side]) as Sprite2D
		strut.rotation = 0.23 if side == 1 else -0.23
		strut.scale.y *= 0.74
		strut.modulate = Color("ab735b")
		var debris := Sprite2D.new()
		debris.texture = RUBBLE
		debris.position = Vector2(at.x + (side * 2 - 3) * 14, FLOOR - 7)
		debris.flip_h = side == 1
		debris.z_index = -2
		$Decor.add_child(debris)
	var left: int = COLUMNS.size() - _shooter.broken.size()
	if left == 0:
		_collapse()
		return
	_say("Só resta um apoio!" if left == 1 else "Apoio destruído! Restam dois.", 1.8)
	if at.distance_to(player.global_position - Vector2(0, 24)) <= RADIUS:
		player.get_health().take_damage(2, at)


func _collapse() -> void:
	collapsing = true
	_say("A cobertura cedeu!", 2.0)
	_shooter.health.invulnerable = true
	_shooter.clear_projectiles()
	_shooter.hide_laser()
	_shooter.contact_hitbox.active = false
	_shooter.set_stomp_active(false)
	_shooter.set_physics_process(false)
	_shooter.set_pose(BossGiraffe.POSE_LEAP)
	_shooter.request_screen_shake(6, 0.65)
	for i in COLUMNS.size():
		var deck := get_node("Decor/Catwalk%d" % (i + 1)) as Sprite2D
		var shear := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		shear.tween_property(deck, "rotation", 0.85 if i != 1 else -0.65, 0.5).set_delay(i * 0.09)
		shear.tween_property(deck, "position:y", FLOOR + 64.0, 0.55).set_delay(i * 0.09)
	create_tween().tween_property($Decor/Antenna, "rotation", -0.65, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for node: Node2D in [$Decor, $RoofTiles, $BackWall, _shooter]:
		var fall := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(node, "position:y", node.position.y + 520.0, 1.2).set_delay(0.35)
	for i in COLUMNS.size():
		create_tween().tween_callback(_blast.bind(Vector2(COLUMNS[i], FLOOR), 42.0)).set_delay(i * 0.13)


func _physics_process(delta: float) -> void:
	if _timeout > 0:
		_timeout -= delta
		if _timeout <= 0:
			_message.hide()
	if not collapsing:
		return
	_fall_time += delta
	if _fall_time >= 0.35 and $Layout.collision_layer != 0:
		$Layout.collision_layer = 0
		$Steps.collision_layer = 0
	# O colapso não depende de contato e continua durante os quadros de invencibilidade.
	var health := player.get_health()
	if _fall_time >= 1.15 and not health.is_dead():
		health.take_damage(health.current_health, player.global_position)
