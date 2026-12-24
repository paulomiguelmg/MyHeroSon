extends Node2D

const QUEEN := preload("res://assets/sprites/jungle_royale/rainha.png")
const COUNTER := preload("res://assets/sprites/jungle_royale/balcao.png")
const CORE := Vector2(-5, -78)
const GOLD := Color("ffd982")
const SCALE := 0.295
# Contorno em torno da coroa, no PNG de 512 px.
const CUT := [Vector2(196,40),Vector2(302,40),Vector2(302,85),Vector2(282,113),
	Vector2(279,121),Vector2(225,121),Vector2(217,99),Vector2(196,84)]
var _elapsed := 0.0
var _state := &""
var _opened := 0.0
var _rise := 0.0
@onready var _boss := get_node("../../..") as BossJungleMother
@onready var _machine := _boss.get_node("StateMachine") as StateMachine

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_machine.state_changed.connect(_changed)

func _changed(state: StringName) -> void:
	_state = state
	_elapsed = 0.0

func _process(delta: float) -> void:
	if _boss.target or _state != BossMotherState.INTRO:
		_elapsed += delta
	_rise = smoothstep(0.12,1.04,_elapsed) if _state == BossMotherState.INTRO else 1.0
	if _state == BossMotherState.OPEN and not _boss.is_exposed() and _elapsed < _boss.half_open_time:
		_opened = smoothstep(0.0,_boss.half_open_time,_elapsed)
	else:
		_opened = move_toward(_opened,1.0 if _boss.is_exposed() or _boss.health.is_dead() else 0.0,delta*10)
	queue_redraw()

func _draw() -> void:
	var center := CORE + Vector2(0,53*(1-_rise))
	# O tampo do cassino se parte e as raízes o empurram para os lados.
	for s: int in [-1,1]:
		draw_set_transform(Vector2(s*(33+9*_rise),-26+12*_rise),s*0.29*_rise,Vector2(s,1))
		draw_texture_rect_region(COUNTER,Rect2(-34,-8,68,12),Rect2(372,398,278,49))
	draw_set_transform(Vector2.ZERO)
	if _rise > 0.0:
		var body := PackedVector2Array([Vector2(0,0),Vector2(196,0)])
		for i in [0,7,6,5,4,3,2,1]:
			body.append(CUT[i])
		body.append_array(PackedVector2Array([Vector2(302,0),Vector2(512,0),Vector2(512,512),Vector2(0,512)]))
		var stretch := Vector2(SCALE, SCALE * (0.32 + 0.68*_rise))
		draw_set_transform(center-Vector2(256,201)*stretch,0,stretch)
		_piece(body)
		var pivot := Vector2(253,121)
		var turn := 0.0
		var top := center+Vector2(-1,-24-10*_opened)
		if _boss.health.is_dead():
			var f := minf(_elapsed/0.85,1)
			top += Vector2(39*f,132*f*f-30*f)
			turn = -f*2.2
		draw_set_transform(top - (pivot*SCALE).rotated(turn),turn,Vector2.ONE*SCALE)
		_piece(PackedVector2Array(CUT))
	if _state == BossMotherState.SEEDS:
		var fan := smoothstep(0,0.33,_elapsed)*(1-smoothstep(0.52,0.91,_elapsed))
		for i in range(-2,3):
			var angle := i*0.37*fan
			draw_set_transform(center+Vector2(0,-46).rotated(angle),angle,Vector2.ONE*fan)
			draw_rect(Rect2(-6,-10,12,20),Color("fff2cc"))
			draw_rect(Rect2(-6,-10,12,20),Color("8f4b24"),false,1.3)
			for side in [-1,1]:
				draw_circle(Vector2(side*1.7,-1.5),2.1,Color("ba1834"))
			draw_colored_polygon([Vector2(-3.8,-1),Vector2(3.8,-1),Vector2(0,4)],Color("ba1834"))
	_shield(center)
	draw_set_transform(Vector2.ZERO)
	if _state == BossMotherState.SWEEP:
		var f := clampf(_elapsed/_boss.scaled_time(_boss.sweep_warn_time),0,1)
		for i in 6:
			var lifted := sin(clampf((f-i*0.1)*2.0,0,1)*PI)
			if lifted>0:
				draw_set_transform(Vector2(36+i*14,-3*lifted),lifted*0.16)
				draw_rect(Rect2(0,-1,14,5),Color("782539"))
				draw_line(Vector2.ZERO,Vector2(14,0),GOLD,1.6)
				draw_circle(Vector2(10,-5*lifted),1.5,Color("e4c89c"))
	if _state == BossMotherState.SUMMON:
		_cracks()

func _piece(polygon: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for p in polygon:
		uv.append(p/Vector2(QUEEN.get_size()))
	draw_colored_polygon(polygon,Color.WHITE,uv,QUEEN)

func _shield(center: Vector2) -> void:
	# As seis pétalas de metal se afastam do coração no início da janela de dano.
	var gap := _opened*24
	for i in 6:
		var angle := TAU*i/6
		draw_set_transform(center+Vector2.from_angle(angle)*gap,angle,Vector2(1-0.79*_opened,1-0.68*_opened))
		var edge := PackedVector2Array([Vector2(-1,0),Vector2(21,-13),Vector2(29,-7),
			Vector2(31,1),Vector2(24,13),Vector2(-1,0)])
		draw_polygon(edge.slice(0,5),[Color("0d2830"),Color("287367"),Color("18524b"),Color("123343"),Color("081e31")])
		draw_polyline(edge,Color("512a18"),2.6,true)
		draw_polyline(edge,GOLD,1.1,true)
		draw_colored_polygon([Vector2(7,0),Vector2(25,-4),Vector2(29,0),Vector2(25,4)],Color("3b9788"))
		draw_line(Vector2(7,0),Vector2(28,0),GOLD,1,true)
	if _opened < 0.9:
		draw_set_transform(center,0,Vector2.ONE*(1-_opened))
		draw_circle(Vector2.ZERO,10,Color("4b2232"))
		draw_arc(Vector2.ZERO,9,0,TAU,28,GOLD,1.6,true)
		draw_circle(Vector2(0,-2),3,GOLD)
		draw_colored_polygon([Vector2(0,-2),Vector2(-3,5),Vector2(3,5)],GOLD)

func _cracks() -> void:
	draw_set_transform(Vector2.ZERO)
	var f := clampf(_elapsed/_boss.scaled_time(_boss.summon_warn_time),0,1)
	for distance in _boss.spitter_spawn_distances:
		var stem := _boss.to_world_point(Vector2(distance,0))
		if _boss._is_spot_taken(stem) or _boss.get_spitter_count() >= _boss.max_spitters:
			continue
		var at := to_local(stem)
		for s: int in [-1,1]:
			draw_set_transform(at+Vector2(s*f*3,0),s*f*0.12,Vector2(s,1))
			draw_texture_rect_region(COUNTER,Rect2(0,-10,16,10),Rect2(403,438,172,141))
			draw_line(Vector2(0,-10),Vector2(16,-10),GOLD,2)
			draw_circle(Vector2(4,-13-f*7),1.7,Color("dbb372"))
