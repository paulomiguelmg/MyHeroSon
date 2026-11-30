extends Node
## Controla o fluxo do jogo: tela de título -> fase -> título.

const TitleScreen := preload("res://scripts/title_screen.gd")
const Level := preload("res://scripts/level.gd")

var current: Node


func _ready() -> void:
	show_title()


func _swap(node: Node) -> void:
	if current:
		current.queue_free()
	current = node
	add_child(node)


func show_title() -> void:
	var title := TitleScreen.new()
	title.start_requested.connect(start_level, CONNECT_DEFERRED)
	_swap(title)


func start_level() -> void:
	var level := Level.new()
	level.level_finished.connect(show_title, CONNECT_DEFERRED)
	level.player_died.connect(start_level, CONNECT_DEFERRED)
	_swap(level)
