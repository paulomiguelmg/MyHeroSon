extends CasinoUnit

const ART = preload("res://assets/sprites/jungle_royale/crupie.png")
const SHOT = preload("res://entities/enemies/casino/vip_shot.gd")
const SHUFFLE := 0.96
const FAN := 0.34
const QUEEN := 0.80
const RAYS := 16
# Centros das duas mãos nas poses do atlas, em relação aos pés.
const LEFT := [Vector2(-10,-60), Vector2(-9,-58), Vector2(-8,-56), Vector2(-7,-54),
	Vector2(-6,-52), Vector2(-5,-50), Vector2(-5,-49), Vector2(-4,-47),
	Vector2(-4,-45), Vector2(-3,-44), Vector2(-3,-43), Vector2(-3,-42)]
const RIGHT := [Vector2(16,-41), Vector2(17,-42), Vector2(17,-44), Vector2(17,-46),
	Vector2(17,-48), Vector2(17,-49), Vector2(17,-51), Vector2(16,-53),
	Vector2(16,-55), Vector2(16,-56), Vector2(16,-58), Vector2(15,-59)]
enum Phase { IDLE, SHUFFLING, SHOW, REST }
@export var balcony := false
var phase := Phase.IDLE
var queen := false
var facing := -1
var timer := 0.0
var deals := 0
var pose := 5
var font := SystemFont.new()

func _ready() -> void:
	super._ready()
	font.font_names = PackedStringArray(["Georgia"])
	font.font_weight = 700

func _change(next: Phase) -> void:
	phase = next
	timer = 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	match phase:
		Phase.IDLE:
			if not can_start(271, 164 if balcony else 94):
				return
			facing = 1 if hero.global_position.x > global_position.x else -1
			# Na varanda a primeira mão já cobre a rota elevada.
			queen = deals % 3 == (0 if balcony else 2)
			_change(Phase.SHUFFLING)
		Phase.SHUFFLING:
			var progress := minf(timer/SHUFFLE, 1.0)
			pose = roundi(5.0 + 5.0*sin(progress * TAU * 1.5))
			if progress >= 1:
				_change(Phase.SHOW)
		Phase.SHOW:
			pose = roundi(lerpf(5,11 if queen else 0,smoothstep(0,0.23,timer)))
			if timer >= (QUEEN if queen else FAN):
				if in_view() and is_instance_valid(hero) and not hero.get_health().is_dead():
					_deal()
					deals += 1
				_change(Phase.REST)
		Phase.REST:
			pose = roundi(lerpf(11 if queen else 0,5,smoothstep(0.06,0.54,timer)))
			if timer >= 0.8:
				_change(Phase.IDLE)
	queue_redraw()

func _deal() -> void:
	var hand: Vector2 = RIGHT[pose]
	var release := Vector2(facing * hand.x, hand.y)
	Audio.play(&"card_snap", to_global(release))
	for i in (RAYS if queen else 3):
		var card := SHOT.new()
		var angle := TAU*i/RAYS if queen else (i-1)*0.19
		card.velocity = Vector2.from_angle(angle) * (208.0 if queen else 268.0)
		card.velocity.x *= facing
		card.heart = queen
		card.position = position + release
		get_parent().add_child(card)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, 21, Color("050e22c0"))
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
	var cell := Vector2(pose % 4, floori(pose / 4.0))
	draw_texture_rect_region(ART, Rect2(-48,-87,96,96), Rect2(cell*384,Vector2(384,384)))
	var a: Vector2 = LEFT[pose]
	var b: Vector2 = RIGHT[pose]
	if phase == Phase.SHUFFLING:
		# Cascata entre as mãos. Cada carta sai um pouco depois da anterior.
		for i in 7:
			var t_card := clampf(timer/SHUFFLE*3.54 - i*.09, 0, 3)
			var p := 1.0 - absf(fmod(t_card,2.0)-1.0)
			var at := a.lerp(b,p) + Vector2(0,-sin(PI*p)*8 - i*.36)
			_card(at,PI*t_card,0.72,t_card < 2)
	elif phase == Phase.SHOW:
		var open := smoothstep(0,0.23,timer)
		if queen:
			_card(b+Vector2(8,-7)*open,0,lerpf(.75,1.0,open),false,true)
		else:
			for i in [-1,0,1]:
				_card(b+Vector2(i*7,-4+absf(i)*2)*open,i*0.46*open,.92,false)
	elif phase == Phase.IDLE or timer > 0.32:
		for i in 3:
			_card(a+Vector2(0,-i*1.2),-.21,.74,true)

func _card(at: Vector2, angle: float, size: float, back: bool, royal := false) -> void:
	draw_set_transform(Vector2(at.x*facing,at.y),angle*facing,Vector2.ONE*size)
	var half := Vector2(13,18) if royal else Vector2(5,7)
	var rect := Rect2(-half,half*2)
	draw_rect(rect.grow(1),Color("28112a"))
	draw_rect(rect,Color("fff6d5"))
	if back:
		draw_rect(rect.grow(-1),Color("971838"))
		draw_rect(Rect2(-2,-4,4,8),Color("ffc574"),false,.8)
	elif royal:
		draw_rect(rect.grow(-1),Color("c89546"),false,1)
		draw_string(font,Vector2(-11,-4),"Q",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("b2113a"))
		for side in [-1,1]:
			draw_circle(Vector2(side*3,1),4,Color("ca1134"))
		draw_colored_polygon([Vector2(-7,1),Vector2(7,1),Vector2(0,10)],Color("ca1134"))
		draw_colored_polygon([Vector2(0,-11),Vector2(4,-8),Vector2(6,-13),Vector2(8,-8),Vector2(10,-11),Vector2(9,-5),Vector2(1,-5)],Color("d49322"))
	else:
		draw_colored_polygon([Vector2(-3,0),Vector2(0,-4),Vector2(3,0),Vector2(0,4)],Color("c21336"))
