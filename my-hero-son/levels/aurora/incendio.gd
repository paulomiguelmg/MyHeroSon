extends Node2D
## A cratera reúne os dois motores em uma zona de dano. Os tambores têm zonas próprias.
enum Source { BARREL, SCENERY, ENGINE }
const FIRE := preload("fogo.gdshader")
var hero: Player
var source := Source.BARREL
var fired := false
var age := 0.0
var burst := 0.0
var glow: Sprite2D
var fire: ShaderMaterial

func _ready() -> void:
	age = fposmod(position.x*.13,10.)
	fire = ShaderMaterial.new()
	fire.shader = FIRE
	fire.set_shader_parameter("phase",age)
	var flame := ColorRect.new()
	flame.material = fire
	flame.size = Vector2(112,144)
	flame.position = Vector2(-56,-124)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if source == Source.SCENERY:
		flame.scale = Vector2(.78,.72)
		flame.position *= flame.scale
		flame.modulate = Color(.88,.68,.58,.86)
	add_child(flame)
	if source == Source.BARREL:
		var damage := HitboxComponent.new()
		damage.name = "Heat"
		damage.collision_layer = 0
		damage.collision_mask = 32
		damage.continuous = true
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(28,36)
		shape.shape = rect
		shape.position.y = 3
		damage.add_child(shape)
		add_child(damage)

func explode() -> void:
	fired = true
	burst = 1.
	Audio.play(&"enemy_explode",global_position)


func _process(delta: float) -> void:
	age += delta
	if source == Source.SCENERY and not fired and is_instance_valid(hero) and absf(hero.global_position.x-global_position.x)<166.:
		explode()
	if burst>0.:
		burst = maxf(0.,burst-delta*1.52)
		fire.set_shader_parameter("burst",burst)
	if glow:
		glow.modulate.a = .75+.12*sin(17.*age)+.09*sin(29.*age)
		glow.scale = Vector2.ONE*(156.+220.*burst)/glow.texture.get_width()
	queue_redraw()

func _draw() -> void:
	if source == Source.BARREL:
		# Faixa de risco na chapa dos tambores.
		draw_rect(Rect2(-15,8,30,7),Color("2b1622"))
		for stripe in 5:
			var base := Vector2(-14+stripe*6,13)
			draw_line(base,base+Vector2(3,-4),Color("ffa736"),2.)
		draw_line(Vector2(-15,19),Vector2(15,19),Color("ff5424"),2.)
	for i in 15:
		var t := fposmod(age*(.61+.13*(i%5))+i*.39,1.)
		var x := sin(i*4.33+age*2.)*(8.+13.*t)-t*21.
		var pos := Vector2(x,-t*(52.+5.*(i%8))).floor()
		draw_rect(Rect2(pos,Vector2(1,2)),Color(1.,.59,.11,1.-t))
	if burst<=0.: return
	var elapsed := 1.-burst
	for i in 26:
		var ray := Vector2.from_angle(-.12-fmod(i*2.4,2.9))
		var point := Vector2(0,-16+56*elapsed*elapsed)+ray*(16.+elapsed*(66.+i%7*9.))
		draw_line(point.floor(),(point+ray*burst*11.).floor(),Color(1.,.79,.32,burst),2.)
