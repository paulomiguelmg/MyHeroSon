@tool
extends GreyboxLayout
## As mesmas lajes definem o desenho e a colisão. Apenas Miguel pisa nos apoios.
const INK := Color("04121f")
const SLATE := Color("123342")
const JADE := Color("337271")
const BRASS := Color("ac6931")
const GOLD := Color("ffcf70")
const LIGHT := Color("afffe5")


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 735
	for block in blocks:
		draw_set_transform(block.position)
		if one_way:
			_ledge(block.size.x, rng)
		elif block.size.y > block.size.x:
			# As juntas continuam acima da janela larga no tablet.
			var right := block.position.x > 0
			draw_set_transform(Vector2(block.end.x if right else block.position.x, block.end.y),
				0, Vector2(-1 if right else 1, 1))
			_column(block.size.x, rng)
		elif block.size.y > TILE:
			_floor(block.size.x, block.size.y, rng)


func _stone(x: int, y: int, w: int, h: int, rng: RandomNumberGenerator) -> void:
	var face := SLATE.lightened(rng.randf_range(0.0, 0.08))
	draw_rect(Rect2(x, y, w, h), INK)
	draw_rect(Rect2(x + 1, y + 1, w - 2, h - 3), face)
	draw_rect(Rect2(x + 2, y + 1, w - 4, 2), JADE)
	draw_rect(Rect2(x + 1, y + h - 5, w - 2, 3), SLATE.darkened(.38))
	for i in 8:
		draw_rect(Rect2(rng.randi_range(x + 2, x + w - 7), rng.randi_range(y + 3, y + h - 5),
			rng.randi_range(1, 5), 1), face.darkened(.28) if i % 3 else face.lightened(.11))


func _seal(x: int, y: int) -> void:
	for r in [10, 8, 6, 3]:
		var tint: Color = {10: INK, 8: BRASS, 6: SLATE, 3: GOLD}[r]
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - r, y), Vector2(x, y - r), Vector2(x + r, y), Vector2(x, y + r)
		]), tint)
	draw_rect(Rect2(x - 1, y - 2, 2, 4), Color.WHITE)


func _ivy(x: int, y: int, length: int, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(x, y, 1, length), Color("1c5743"))
	for i in range(0, length, 4):
		var dx := rng.randi_range(-2, 1)
		draw_rect(Rect2(x + dx, y + i, 3, 4), Color("06362d"))
		draw_rect(Rect2(x + dx, y + i, 3, 2), Color("248663") if i < 8 else Color("105340"))


func _ledge(w: int, rng: RandomNumberGenerator) -> void:
	var mid := w >> 1
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 2), Vector2(w, 2), Vector2(w - 13, 15), Vector2(mid + 18, 15),
		Vector2(mid + 12, 20), Vector2(mid - 12, 20), Vector2(mid - 18, 15), Vector2(13, 15)
	]), INK)
	draw_rect(Rect2(11, 10, w - 22, 2), BRASS)
	draw_rect(Rect2(22, 11, w - 44, 1), GOLD)
	for x in [0, mid]:
		_stone(x, 0, mid, 10, rng)
		for i in 4:
			_ivy(x + rng.randi_range(12, mid - 12), 10, rng.randi_range(4, 19), rng)
	draw_rect(Rect2(0, 0, w, 2), LIGHT)
	draw_rect(Rect2(1, 2, w - 2, 1), Color("3fd5b4"))
	for x in [3, w - 8]:
		draw_rect(Rect2(x, 0, 5, 10), BRASS)
		draw_rect(Rect2(x, 0, 4, 4), GOLD)
	_seal(mid, 11)


func _column(w: int, rng: RandomNumberGenerator) -> void:
	for y in range(-600, 0, 40):
		_stone(0, y, w, 40, rng)
		draw_rect(Rect2(w - 3, y + 1, 3, 38), JADE)
		draw_rect(Rect2(w - 1, y + 1, 1, 38), Color("88c9a7"))
		draw_rect(Rect2(4, y + 3, 6, 34), INK)
		draw_rect(Rect2(6, y + 3, 1, 34), BRASS)
		if y % 120 == 0:
			_seal(10, y + 22)
			_ivy(w - 11, y + 35, rng.randi_range(18, 58), rng)
	# Nicho de pedra atrás da porta.
	draw_rect(Rect2(w, -58, 23, 58), INK)
	_stone(w + 18, -60, 12, 60, rng)
	_stone(w - 3, -67, 36, 12, rng)
	draw_rect(Rect2(w + 19, -55, 1, 55), BRASS)
	draw_rect(Rect2(w + 6, -49, 6, 49), SLATE)
	_seal(w + 10, -32)
	_ivy(w + 24, -58, 17, rng)


func _floor(w: int, h: int, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(0, 0, w, h), INK)
	for y in range(16, h, 24):
		for x in range(-32 if y % 48 == 16 else 0, w, 64):
			_stone(x, y, 64, 24, rng)
		draw_rect(Rect2(0, y, w, 24), Color(0, .03, .09, .53))
	for x in range(0, w, 40):
		_stone(x, 0, 40, 14, rng)
		draw_rect(Rect2(x + 1, 0, 38, 2), LIGHT)
		draw_rect(Rect2(x + 2, 3, 36, 1), JADE)
		draw_rect(Rect2(x + 1, 14, 38, 1), BRASS)
		for i in 4:
			_ivy(x + rng.randi_range(0, 38), 7, rng.randi_range(3, 27), rng)
	for x in range(0, w + 1, 80):
		draw_rect(Rect2(x - 13, 8, 26, 19), INK)
		draw_rect(Rect2(x - 12, 8, 24, 17), SLATE)
		_seal(x, 17)
