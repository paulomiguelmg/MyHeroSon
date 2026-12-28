extends Node2D

## As duas grades usam o mesmo acionamento. O farol vem depois do
## destravamento definitivo. O refém também pode abrir as duas por dentro.
const FLAG := &"police_cells_unlocked"
const POSTS := [Vector2(256, 256), Vector2(754, 288)]
const GATES := [Vector2(496, 288), Vector2(856, 240)]
const TOP := 64.0
const SPEED := 326.0
const METAL := Color("8399b4")
const INK := Color("10182c")
const COPPER := Color("ffc375")
const FREE := Color("6df7cf")
@onready var font := ThemeDB.fallback_font
enum Phase { ARRIVAL, INSIDE, EXIT, RELEASED }

class LeverTarget extends HostageLockHurtbox:
	signal pulled

	func receive_hit(hitbox: HitboxComponent) -> bool:
		var shot := hitbox.get_parent()
		if shot.scene_file_path != "res://entities/projectiles/sniper_shot.tscn" or not hero_sees_lock():
			return false
		pulled.emit()
		return true


var phase := Phase.ARRIVAL
var _bars: Array[CollisionShape2D] = []
var _drop := [224.0, 0.0]
var _near := -1
@onready var hero: Player = $"../Player"


func _ready() -> void:
	z_index = -1
	for i in POSTS.size():
		var target := LeverTarget.new()
		target.position = POSTS[i] - Vector2(0, 29)
		target.collision_layer = 64
		target.collision_mask = 0
		var area := CollisionShape2D.new()
		area.shape = RectangleShape2D.new()
		area.shape.size = Vector2(24, 22)
		target.add_child(area)
		target.pulled.connect(_switch.bind(i, true))
		add_child(target)
	for gate: Vector2 in GATES:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_to_group(SmoothWall.GROUP)
		var col := CollisionShape2D.new()
		col.shape = RectangleShape2D.new()
		body.add_child(col)
		add_child(body)
		_bars.append(col)
	if GameState.has_flag(FLAG) or GameState.has_flag(GameState.hostage_flag(&"hostage_cells")):
		phase = Phase.RELEASED
		_drop[0] = 0.0
	for i in 2:
		_fit(i)


func _fit(i: int) -> void:
	var col := _bars[i]
	col.disabled = _drop[i] < 1.0
	col.position = Vector2(GATES[i].x, TOP + _drop[i] * .5)
	(col.shape as RectangleShape2D).size = Vector2(22, maxf(1., _drop[i]))


func _finish() -> void:
	phase = Phase.RELEASED
	GameState.set_flag(FLAG)
	GameState.autosave()
	Audio.play(&"door", hero.global_position)
	queue_redraw()


func _switch(station: int, remote := false) -> void:
	if phase == Phase.RELEASED:
		return
	# O rifle abre a grade do posto. Só a alavanca interna inverte
	# o percurso, para tiros de combate não desfazerem a escolha.
	var next := Phase.INSIDE
	if station == 1 and (remote or phase == Phase.INSIDE):
		next = Phase.EXIT
	if next == phase:
		return
	phase = next
	Audio.play(&"reel_stop", hero.global_position)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero):
		return
	var foot := to_local(hero.global_position)
	if phase != Phase.RELEASED and (foot.x > 896 or GameState.has_flag(GameState.hostage_flag(&"hostage_cells"))):
		_finish()
	var station := -1
	if phase != Phase.RELEASED and hero.is_on_floor() and not hero.is_movement_locked() and hero.can_attack():
		for i in POSTS.size():
			var offset: Vector2 = foot - POSTS[i]
			if absf(offset.x) <= 33 and absf(offset.y) < 6:
				station = i
	if station != _near:
		_near = station
		queue_redraw()
	if station >= 0 and Input.is_action_just_pressed(&"move_down"):
		_switch(station)
	for i in 2:
		var shut := (phase == Phase.ARRIVAL or phase == Phase.EXIT) if i == 0 else phase == Phase.INSIDE
		var target: float = GATES[i].y - TOP if shut else 0.
		if target > _drop[i] and absf(foot.x - GATES[i].x) < 18 + hero.form.body_size.x * .5:
			target = 0.
		var h := move_toward(float(_drop[i]), target, SPEED * delta)
		if h != _drop[i]:
			_drop[i] = h
			_fit(i)
			queue_redraw()
	if phase == Phase.RELEASED and _drop[0] == 0.0 and _drop[1] == 0.0:
		set_physics_process(false)


func _draw_drive() -> void:
	# Os dois motores dividem uma corrente. O curso vem das grades reais.
	var a: Vector2 = GATES[0]
	var b: Vector2 = GATES[1]
	var shift := fposmod((_drop[0] - _drop[1]) * .25, 16.0)
	for side in [-1, 1]:
		var y: float = TOP + 12 + side * 6
		draw_rect(Rect2(a.x, y - 3, b.x - a.x, 6), INK)
		draw_rect(Rect2(a.x, y - 1, b.x - a.x, 2), METAL)
		var x := a.x + 24.0 + fposmod(shift * side, 16.0)
		while x < b.x - 23:
			draw_rect(Rect2(x, y - 2, 6, 4), COPPER)
			x += 16.0


func _draw_panel(station: int) -> void:
	# A guarita fica a 600 px de B. Cada posto mostra as duas grades,
	# inclusive quando uma delas recua por segurança no meio da manobra.
	var anchor := Vector2(0, -106) if station == 0 else Vector2(0, -173)
	var center: Vector2 = POSTS[station] + anchor
	if station == 1:
		# Acima da viga, fora do balanço do macaco e da linha de tiro da cela.
		draw_rect(Rect2(center.x - 4, TOP + 21, 8, center.y - TOP - 21), INK)
		draw_rect(Rect2(center.x - 2, TOP + 21, 4, center.y - TOP - 21), METAL)
	draw_set_transform(center)
	draw_rect(Rect2(-39, -21, 78, 42), INK)
	draw_rect(Rect2(-37, -19, 74, 38), METAL, false, 1.0)
	for i in 2:
		var x := -18.0 if i == 0 else 18.0
		var y := roundf(26.0 * _drop[i] / (GATES[i].y - TOP))
		var tint := FREE if _drop[i] < 1.0 else COPPER
		draw_rect(Rect2(x - 15, -14, 30, 28), Color("233653"))
		draw_string(font, Vector2(x - 16, 5), "A" if i == 0 else "B", HORIZONTAL_ALIGNMENT_CENTER, 14, 13, tint)
		draw_rect(Rect2(x - 1, -13, 14, 26), INK)
		for k in 3:
			draw_rect(Rect2(x + k * 4, -13, 2, y), METAL)
		draw_rect(Rect2(x - 2, y - 14, 15, 3), tint)
		draw_rect(Rect2(x - 15, 15, 30, 1), tint)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_draw_drive()
	for i in 2:
		var x: float = GATES[i].x
		var h: float = _drop[i]
		for side in [-1, 1]:
			draw_rect(Rect2(x + side * 14 - 2, TOP, 4, GATES[i].y - TOP), Color("26344c"))
		if h > 1:
			for k in [-8, 0, 8]:
				draw_rect(Rect2(x+k-3, TOP, 6, h), INK)
				draw_rect(Rect2(x+k-2, TOP, 3, h), METAL)
				draw_rect(Rect2(x+k-2, TOP, 1, h), Color("e6eef9"))
			for dy in range(8, int(h), 40):
				draw_rect(Rect2(x-12, TOP+h-dy, 24, 5), INK)
				draw_rect(Rect2(x-11, TOP+h-dy, 22, 1), METAL)
			draw_rect(Rect2(x-12, TOP+h-6, 24, 6), COPPER)
			for dx in [-10,-2,6]:
				draw_line(Vector2(x+dx,TOP+h-1),Vector2(x+dx+4,TOP+h-6),INK,3.)
		draw_rect(Rect2(x-23, TOP, 46, 24), INK)
		draw_rect(Rect2(x-22, TOP+1, 44, 22), METAL, false, 1.)
		var color := FREE if h < 1 else COPPER
		draw_string(font, Vector2(x-20, TOP+16), "A" if i == 0 else "B", HORIZONTAL_ALIGNMENT_CENTER, 40, 13, color)
		draw_rect(Rect2(x-14, TOP+20, 28, 2), color)
	for i in POSTS.size():
		_draw_panel(i)
		var pos: Vector2 = POSTS[i]
		draw_set_transform(pos)
		draw_rect(Rect2(-6,-22,12,22), INK)
		draw_rect(Rect2(-12,-39,24,22), Color("243653"))
		draw_rect(Rect2(-12,-39,24,22), METAL, false, 1.)
		var tip := Vector2(6.0 - 12.0 * _drop[0] / (GATES[0].y - TOP), -36)
		draw_line(Vector2(0,-22),tip,METAL,3)
		draw_circle(tip,4,FREE if phase == Phase.RELEASED else COPPER)
		if _near == i:
			draw_rect(Rect2(-48,-81,96,18), INK)
			draw_string(font,Vector2(-46,-68),"↓  ALAVANCA",HORIZONTAL_ALIGNMENT_CENTER,92,11,COPPER)
	draw_set_transform(Vector2.ZERO)
