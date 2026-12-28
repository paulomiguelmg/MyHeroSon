extends Node2D

## O bloco físico aceita investida e broca. A animação só acompanha a marca
## persistente da quebra, inclusive quando a sala é recriada após uma morte.
const FLAG := &"police_vault"
const KIT := preload("res://assets/sprites/central/vault.png")
const RECORDS := preload("res://assets/sprites/central/records.png")
const METAL := preload("res://assets/sprites/central/fixtures.png")
const MACHINES := preload("res://assets/sprites/central/mechanisms.png")
const PINION := Rect2(1123, 607, 372, 373)
const DISC := Rect2(12, 5, 862, 874)
const PLATE := Rect2(1142, 9, 377, 868)
const BACK := Rect2(141, 331, 487, 304)
const SHELVES := Rect2(1267, 0, 379, 724)
const SLIDE_TIME := .58
const OPEN_TIME := .68
const COMPLETE := 1.05
var discovered := false
var slide := 0.0
var elapsed := -1.0
@onready var _hero: Player = $"../Player"
@onready var _cell: Hostage = $"../HostageVault"


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_cell.visible = GameState.has_flag(FLAG)
	if _cell.visible:
		discovered = true
		slide = 1
		elapsed = COMPLETE
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if elapsed < 0 and GameState.has_flag(FLAG):
		elapsed = 0
		discovered = true
		_cell.show()
	if not discovered:
		# Pular para a garagem não entrega o segredo. É preciso entrar no duto.
		if not is_instance_valid(_hero) or _hero.position.x < 938 or _hero.position.y < 302:
			return
		discovered = true
		Audio.play(&"reel_stop", Vector2(1152, 272))
	if slide < 1:
		slide = minf(1.0, slide + delta / SLIDE_TIME)
		queue_redraw()
	if elapsed >= 0:
		var previous := elapsed
		elapsed = minf(COMPLETE, elapsed + delta)
		if previous < OPEN_TIME and elapsed >= OPEN_TIME:
			Audio.play(&"door", Vector2(1232, 224))
		queue_redraw()
		if elapsed >= COMPLETE:
			set_physics_process(false)


func _draw() -> void:
	var lift := smoothstep(.12, OPEN_TIME, elapsed)
	var uncover := smoothstep(0, 1, slide)
	var retract := smoothstep(0, .22, elapsed)
	# A estante corre para cima nos trilhos. O recorte mantém os livros
	# na escala original enquanto desaparecem pelo vão do teto.
	var visible_height := (256.0 - 158.0 * uncover) * (1.0 - retract)
	if slide > 0:
		var offset := 109.0 * lift
		draw_texture_rect_region(METAL, Rect2(1198, 209 - offset, 114, 111), BACK)
		# As engrenagens laterais acompanham a distância percorrida nos trilhos.
		for side in [-1, 1]:
			draw_set_transform(Vector2(1232 + side * 66, 185), side * (offset + uncover * 158) / 11)
			draw_texture_rect_region(MACHINES, Rect2(-11, -11, 22, 22), PINION)
		draw_set_transform(Vector2.ZERO)
		var angle := -.18 * sin(PI * smoothstep(0, .38, elapsed))
		draw_set_transform(Vector2(1247, 252 - offset), angle)
		draw_texture_rect_region(KIT, Rect2(-61, -62, 122, 124), DISC)
		draw_set_transform(Vector2.ZERO)
		if elapsed < 0:
			draw_texture_rect_region(KIT, Rect2(1152, 224, 48, 96), PLATE)
			for i in 6:
				var size := 4.0 + i % 3 * 2.0
				draw_texture_rect_region(KIT, Rect2(1145 - i * i, 320 - size * .55, size, size * .55),
					Rect2(1300 + 13 * i, 398, 72, 58))
		elif elapsed < COMPLETE:
			_fragments()
	if visible_height > 0:
		var length := SHELVES.size.y * visible_height / 256.0
		var src := Rect2(SHELVES.position.x, SHELVES.end.y - length, SHELVES.size.x, length)
		draw_texture_rect_region(RECORDS, Rect2(1152, 64, 160, visible_height), src, Color("a8b3c6"))
		if visible_height >= 10:
			draw_texture_rect_region(MACHINES, Rect2(1152, 54 + visible_height, 160, 10), Rect2(499, 807, 577, 48), Color("8391a5"))


func _fragments() -> void:
	# Cacos da própria chapa. A velocidade inicial muda com a distância
	# ao impacto. Cada fragmento quica uma vez no piso do cofre.
	for i in 18:
		var row := floori(i / 3.0)
		var col := i % 3
		var size := PLATE.size / Vector2(3, 6)
		var src := Rect2(PLATE.position + Vector2(col, row) * size, size)
		var t := maxf(0.0, elapsed - absf(row - 3.0) * .018)
		var vx := -72.0 + (i * 37 % 167)
		var vy := -58.0 - i * 41 % 99
		var y := 232.0 + row * 16.0
		var hit := (-vy + sqrt(vy * vy + 1200 * (312.0 - y))) / 600.0
		var after := maxf(0, t - hit)
		if after > 0:
			y = minf(312.0, 312.0 - .28 * (vy + 600 * hit) * after + 300 * after * after)
		else:
			y += vy * t + 300 * t * t
		var x := 1160.0 + col * 16.0 + vx * (minf(t, hit) + minf(after, .22) * .3)
		var scale_factor := 1.0 - .55 * smoothstep(0, .23, t)
		draw_set_transform(Vector2(x, y), vx * t * .16, Vector2.ONE * scale_factor)
		draw_texture_rect_region(KIT, Rect2(-8, -8, 16, 16), src, Color(1, 1, 1, 1.0 - smoothstep(.6, 1.0, t)))
	draw_set_transform(Vector2.ZERO)
