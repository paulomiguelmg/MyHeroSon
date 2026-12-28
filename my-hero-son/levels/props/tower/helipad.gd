extends Node2D

## A estrutura inteira é filha do cenário que cai. Feixes e luzes ficam
## atrás de Miguel, das granadas e da linha de mira, sem colisão.
const MIST := Color("9ce7ff")
const GOLD := Color("ffb64c")
const PISTON := preload("res://assets/sprites/vertice/cobertura/pistao.png")
const SKYSHIP := preload("res://assets/sprites/vertice/cobertura/dirigivel.png")
const LIGHT := preload("res://levels/props/tower/searchlight.gdshader")

var _halo := GradientTexture2D.new()
var _add := CanvasItemMaterial.new()
var _airship: Sprite2D
var _beams: Array[Node2D] = []
var _beacon: Sprite2D
var _time := 0.0


func _ready() -> void:
	_airship = Sprite2D.new()
	_airship.texture = SKYSHIP
	_airship.scale = Vector2.ONE * 0.195
	_airship.self_modulate = Color(0.84, 0.90, 1, 0.86)
	_airship.z_index = -8
	_airship.top_level = true
	_airship.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_airship)
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0, 0.16, 0.44, 1])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.62),
		Color(1, 1, 1, 0.18), Color.TRANSPARENT])
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 128
	_halo.height = 128
	_beacon = _glow($Antenna, Vector2(0, -188) * 4, Vector2(96, 96), Color("ff5122"), 1.0)
	_glow(self, Vector2(67, 22), Vector2(32, 32), GOLD, 0.56)
	for side in 2:
		var lamp := get_node("Search%d" % side) as Sprite2D
		var center := lamp.position + Vector2(14, 12)
		_beams.append(_searchlight(center))
		_glow(self, center, Vector2(63, 58), MIST, 0.7)
		var x := 721 if side else 47
		_glow(self, Vector2(x, 211), Vector2(82, 99), Color("49eaff"), 0.22)
		_glow(self, Vector2(x, 242), Vector2(69, 16), MIST, 0.28)
	for x in range(8, 768, 64):
		_glow(self, Vector2(x, 250), Vector2(29, 16), MIST, 0.42)
	for i in range(1, 4):
		var deck := get_node("Catwalk%d" % i) as Sprite2D
		var width := deck.texture.get_width() * deck.scale.x
		for x in [4, width - 4]:
			_glow(deck, Vector2(x, 4) * 4, Vector2(83, 78), GOLD, 0.48)
		for j in range(1, 3):
			var strut := get_node("Strut%d%d" % [i, j]) as Sprite2D
			var joint := Sprite2D.new()
			joint.texture = PISTON
			joint.scale = Vector2(0.52, 1)
			joint.position = Vector2(16, 198)
			strut.add_child(joint)
	_process(0.0)


func _glow(parent: Node2D, center: Vector2, size_px: Vector2, color: Color, intensity: float) -> Sprite2D:
	var glow := Sprite2D.new()
	glow.texture = _halo
	glow.position = center
	glow.scale = size_px / _halo.get_size()
	glow.modulate = Color(color, intensity)
	glow.z_as_relative = false
	glow.z_index = -1
	glow.material = _add
	parent.add_child(glow)
	return glow


func _searchlight(origin: Vector2) -> Node2D:
	var cone := Polygon2D.new()
	cone.z_index = -7
	cone.position = origin
	cone.polygon = PackedVector2Array([Vector2(-8, 0), Vector2(-102, -556),
		Vector2(102, -556), Vector2(8, 0)])
	var shader := ShaderMaterial.new()
	shader.shader = LIGHT
	cone.material = shader
	add_child(cone)
	return cone


func _process(delta: float) -> void:
	_time += delta
	# O dirigível segue em voo mesmo quando a cobertura desaba.
	_airship.global_position = Vector2(fposmod(336.0 + _time * 7.4, 1000.0) - 116.0,
		-16.0 + 3.1 * sin(0.49 * _time))
	_beacon.modulate.a = 0.18 + 0.82 * pow(maxf(0, cos(_time * 3.2)), 9)
	for i in _beams.size():
		var angle := 0.50 + 0.32 * sin(_time * 0.39 + i * 1.4)
		_beams[i].rotation = angle if i == 0 else -angle
