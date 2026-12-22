extends Node2D
## O eixo da frente perde apoio. A colisão gira com a carroceria até o
## impacto e depois cobre a faixa de combustível, nos dois sentidos da rua.
enum Phase { WAITING, SKID, FLIP, BURNING }
const TRAFFIC := preload("transito.gd")
const FIRE := preload("incendio.gd")
const MODEL := TRAFFIC.Model.COUPE
const WARNING_RANGE := 265.
const SKID_TIME := .62
# Contatos em coordenadas locais do cupê orientado para a esquerda.
const LIP := Vector2(42,0)
const BUMPER := Vector2(-76,16)
const DIP := -.08
const RELEASE := -.69
const ROOF := -PI + .17
const PIVOT_TIME := 10./60.
const FLIGHT := 28./60.
const SETTLE := 14./60.
const TOUCHDOWN := Vector2(18,-23)
const REST := Vector2(0,-23)
const GRAVITY := 1480.
const HALF_SIZE := Vector2(77,25)
const HEAT := Vector2(176,56)
const DAMAGE := 2

var phase := Phase.WAITING
var hazard: HitboxComponent
var _hull: CollisionPolygon2D
var _side := 1
var _clock := 0.
var _hit := false
var _angle := 0.
var _spin := 0.
@onready var _room: Room = get_parent() as Room
@onready var _bridge := $"../Viaduct"


func _ready() -> void:
	hazard = HitboxComponent.new()
	hazard.name = "Impact"
	hazard.collision_layer = 0
	hazard.collision_mask = 32
	hazard.damage = DAMAGE
	hazard.active = false
	_hull = CollisionPolygon2D.new()
	hazard.add_child(_hull)
	add_child(hazard)
	hazard.hit_landed.connect(_on_hit)
	_face(1)


func _on_hit(_target: HurtboxComponent) -> void:
	_hit = true
	set_physics_process(true)


func _face(side: int) -> void:
	_side = side
	var points := PackedVector2Array(TRAFFIC.HULLS[MODEL])
	for i in points.size():
		points[i] = (points[i] + Vector2(0,HALF_SIZE.y)) * Vector2(_side,1)
	_hull.polygon = points
	hazard.position = Vector2(226.*side,-HALF_SIZE.y)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_room.player):
		return
	_clock += delta
	match phase:
		Phase.WAITING:
			var distance := to_local(_room.player.global_position).x
			if distance*_side > 0:
				_face(-_side)
			if absf(distance) > WARNING_RANGE:
				return
			phase = Phase.SKID
			_clock = 0.
			Audio.play(&"aurora_horn", global_position)
		Phase.SKID:
			var t := minf(_clock/SKID_TIME,1.)
			var contact := LIP - BUMPER.rotated(DIP)
			var x := lerpf(226.,contact.x,t*(1.25-.25*t))
			if _clock - delta < .32 and _clock >= .32:
				_bridge.break_panel(position.x + _side*76.)
			# Assim que a placa abre sob o pneu, o para-choque engata na borda.
			var dip := smoothstep(.50,SKID_TIME,_clock)
			_pose(Vector2(x,lerpf(-HALF_SIZE.y,contact.y,dip)), DIP*dip)
			_spin = (x-226.)/12.
			if t >= 1.:
				phase = Phase.FLIP
				_clock = 0.
				hazard.active = true
		Phase.FLIP:
			_rollover(delta)
		Phase.BURNING:
			# O próprio recuo lança Miguel acima do fogo e de volta. Só rearmar
			# depois de ele sair pela lateral, para não cobrar o mesmo erro duas vezes.
			var clearance := (HEAT.x + _room.player.form.hurtbox_size.x)*.5
			if _hit and absf(to_local(_room.player.global_position).x) > clearance:
				hazard.reset_hits()
				_hit = false
			if _clock > 1.1:
				set_physics_process(_hit)
				return
	queue_redraw()


func _pose(center: Vector2, angle: float) -> void:
	_angle = angle
	hazard.position = center * Vector2(_side,1)
	hazard.rotation = angle * _side


func _rollover(delta: float) -> void:
	var air := _clock - PIVOT_TIME
	var impact := air - FLIGHT
	_spin -= delta * 9. * (1. - smoothstep(0.,SETTLE,impact))
	if air < 0.:
		# O nariz fica preso enquanto a inércia levanta o eixo traseiro.
		var u := _clock / PIVOT_TIME
		var angle := lerpf(DIP,RELEASE,u*u*(1.7-.7*u))
		_pose(LIP - BUMPER.rotated(angle),angle)
	elif impact < 0.:
		# Corpo livre. A rotação continua e só a gravidade curva a trajetória.
		var launch := LIP - BUMPER.rotated(RELEASE)
		var center := launch.lerp(TOUCHDOWN,air/FLIGHT)
		center.y -= .5 * GRAVITY * air * (FLIGHT-air)
		_pose(center,lerpf(RELEASE,ROOF,air/FLIGHT))
	elif impact < SETTLE:
		var t := impact / SETTLE
		var center := TOUCHDOWN.lerp(REST,1.-(1.-t)*(1.-t))
		center.y -= 4.*7.*t*(1.-t)
		var rocking := lerpf(ROOF,-PI,t) - .14*sin(PI*t)
		_pose(center,rocking)
	else:
		_pose(REST,-PI)
		_ignite()


func _ignite() -> void:
	phase = Phase.BURNING
	_clock = 0.
	hazard.rotation = 0.
	hazard.position = Vector2(0,-HEAT.y*.5)
	var half := HEAT*.5
	_hull.polygon = PackedVector2Array([-half,Vector2(half.x,-half.y),half,Vector2(-half.x,half.y)])
	Audio.play(&"enemy_explode",global_position)
	for x: int in [-72,-47,-23,6,29,52,72]:
		var flame := FIRE.new()
		flame.source = FIRE.Source.ENGINE
		flame.position = Vector2(x,-7 if x*_side < -60 else -20)
		flame.scale = Vector2(1.45,1.32) if x == 6 else Vector2(1.,.88 if absi(x)>45 else 1.)
		flame.burst = 1. if x == 6 else (.75 if absi(x) < 45 else .36)
		add_child(flame)
		if x == 6:
			flame.glow = _room._light(flame,Vector2(0,-10),Color("ff691c"),190.)


func _draw() -> void:
	var mirror := Vector2(_side,1)
	var burning := phase == Phase.BURNING
	var center := REST if burning else hazard.position
	if phase != Phase.WAITING:
		draw_set_transform(Vector2.ZERO,0,mirror)
		draw_rect(Rect2(124,-2,150,3),Color("11162c"))
		for x in [-130,130]:
			for i in 3:
				var at := Vector2(x+i*5,-2)
				draw_line(at,at+Vector2(3,-3),Color("ffb751"),2.)
		if phase == Phase.FLIP:
			_sparks(LIP,_clock,1.)
			_sparks(Vector2(13,0),_clock-PIVOT_TIME-FLIGHT,.8)
		if burning:
			_debris()
	var paint := Color("664252") if burning else Color.WHITE
	draw_set_transform(center,_angle*_side,mirror)
	draw_texture_rect(TRAFFIC.BODIES[MODEL],Rect2(-HALF_SIZE,HALF_SIZE*2.),false,paint)
	if phase in [Phase.SKID,Phase.FLIP]:
		var lamp := Vector2(-67,2)
		var power := 1. if phase == Phase.SKID else 1.-smoothstep(.02,.25,_clock)
		draw_colored_polygon(PackedVector2Array([lamp, Vector2(-213,18), Vector2(-150,23)]),
				Color(1.,.90,.59,.42*power))
		for i in 5:
			draw_circle(lamp,5.+i*5.,Color(1.,.87,.52,.13*power))
		if phase == Phase.SKID:
			for i in 12:
				var t := fposmod(_clock*3.+i*.13,1.)
				var spark := Vector2(51+t*67,23.-t*(1.-t)*(25.+i*3.))
				draw_line(spark,spark+Vector2(5,1),Color(1.,.65,.22,1.-t),1.5)
	for x in [-47,49]:
		var hub := Vector2(x,13).rotated(_angle)
		draw_set_transform(center+hub*mirror,(_angle+_spin)*_side,mirror)
		draw_texture_rect(TRAFFIC.WHEEL,Rect2(-12,-12,24,24),false,paint)


func _sparks(contact: Vector2, age: float, strength: float) -> void:
	if age < 0. or age > .3:
		return
	for i in 14:
		var v := Vector2(-145.+i*21.,-60.-fmod(i*53.,126.)) * strength
		var at := contact + v * age + Vector2.DOWN * 550. * age * age
		if at.y <= 0:
			draw_line(at,at-v*.03,Color(1.,.78,.31,1.-age/.3),1.6)


func _debris() -> void:
	for i in 22:
		var v := Vector2(160.*cos(i*2.4),-110.-fmod(i*73.,210.))
		var point := Vector2(0,-31)+v*_clock+Vector2(0,420.*_clock*_clock)
		if point.y < 0:
			draw_line(point,point+Vector2.from_angle(i+_clock*11.)*(4+i%6),
					Color("ffbe55") if i%3 else Color("506482"),2.)
