extends Node2D
## Fase 1: a cidade. O mapa é desenhado com texto:
##   # bloco   P herói   E robô andador   T torre   ^ espinhos   G chegada   . vazio

signal level_finished
signal player_died

const TILE := 16
const Block := preload("res://scripts/block.gd")
const Player := preload("res://scripts/player.gd")
const Walker := preload("res://scripts/enemy_walker.gd")
const Turret := preload("res://scripts/enemy_turret.gd")
const Hazard := preload("res://scripts/hazards.gd")
const Hud := preload("res://scripts/hud.gd")
const Backdrop := preload("res://scripts/backdrop.gd")

const MAP := [
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#..............................................................................................................................#",
	"#.............................................#####............................................................................#",
	"#..............................................................................................................................#",
	"#...........................................................T..............................................###.................#",
	"#.....................#####...........#####............########............................................###.................#",
	"#..P...................................................########.........................................######.................#",
	"#.................E.........................E..........########...E..................E....T.............######....E.......G....#",
	"##################################...#################################^^^#######################...#############################",
	"##################################...###########################################################...#############################",
]

var player  # herói (player.gd)
var hud  # hud.gd
var _finished := false


func _ready() -> void:
	var map_w: int = MAP[0].length()
	var map_h: int = MAP.size()

	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	var backdrop := Backdrop.new()
	backdrop.level_width = map_w * TILE
	bg_layer.add_child(backdrop)

	var spawn := Vector2(48, 200)
	for y in map_h:
		var row: String = MAP[y]
		var x := 0
		while x < row.length():
			var c := row[x]
			if c == "#":
				var start := x
				while x < row.length() and row[x] == "#":
					x += 1
				_add_block(start, y, x - start)
				continue
			var bottom := Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE)
			match c:
				"P":
					spawn = bottom - Vector2(0, 11)
				"E":
					var e := Walker.new()
					e.position = bottom - Vector2(0, 7)
					add_child(e)
				"T":
					var t := Turret.new()
					t.position = bottom - Vector2(0, 7)
					add_child(t)
				"^":
					var s := Hazard.new()
					s.kind = "spikes"
					s.position = bottom - Vector2(0, 8)
					add_child(s)
				"G":
					var g := Hazard.new()
					g.kind = "goal"
					g.position = bottom - Vector2(0, 8)
					g.reached.connect(_on_goal_reached)
					add_child(g)
			x += 1

	player = Player.new()
	player.position = spawn
	player.fall_limit = map_h * TILE + 40
	add_child(player)

	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = map_w * TILE
	cam.limit_bottom = map_h * TILE
	player.add_child(cam)
	cam.make_current()

	hud = Hud.new()
	add_child(hud)
	hud.set_health(player.hp, player.max_hp)
	player.health_changed.connect(hud.set_health)
	player.died.connect(_on_player_died)


func _add_block(start: int, y: int, width: int) -> void:
	var b := Block.new()
	b.position = Vector2(start * TILE, y * TILE)
	b.width_tiles = width
	for i in width:
		b.surface.append(y == 0 or MAP[y - 1][start + i] != "#")
	add_child(b)


func _on_player_died() -> void:
	hud.show_message("Tente de novo!")
	await get_tree().create_timer(1.5).timeout
	player_died.emit()


func _on_goal_reached() -> void:
	if _finished:
		return
	_finished = true
	player.set_physics_process(false)
	hud.show_message("Fase concluída!")
	await get_tree().create_timer(2.5).timeout
	level_finished.emit()
