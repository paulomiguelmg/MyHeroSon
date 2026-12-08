class_name RoomTransition
extends CanvasLayer

## Troca de sala com fade: escurece a tela, troca a cena, a sala nova põe o
## herói na entrada certa (lendo a RoomArrival do GameState) e a tela clareia.
## O jogo fica pausado do começo ao fim: ninguém age no meio da troca.
## Vive na raiz da árvore (fora da sala), então sobrevive à troca de cena.
##
## Uso: `RoomTransition.go(get_tree(), arrival)`.

const SCENE_PATH: String = "res://levels/room_transition.tscn"

## Tempo (s) para escurecer a tela.
@export var fade_out_time: float = 0.2
## Tela preta parada (s) depois que a sala nova carregou.
@export var black_hold_time: float = 0.05
## Tempo (s) para clarear na sala nova.
@export var fade_in_time: float = 0.25

## A troca que está acontecendo agora (só uma por vez).
static var _active: RoomTransition

@onready var _fade: ColorRect = $Fade


## Começa a troca para `arrival.scene_path`. Retorna false se já havia uma
## troca em andamento ou a cena não existe.
static func go(tree: SceneTree, arrival: RoomArrival) -> bool:
	if is_active():
		return false
	if not ResourceLoader.exists(arrival.scene_path):
		push_error("RoomTransition: a cena '%s' não existe." % arrival.scene_path)
		return false
	var transition: RoomTransition = (load(SCENE_PATH) as PackedScene).instantiate() as RoomTransition
	_active = transition
	tree.root.add_child(transition)
	transition._run(arrival)
	return true


## Há uma troca de sala acontecendo agora?
static func is_active() -> bool:
	return is_instance_valid(_active)


func _input(_event: InputEvent) -> void:
	# Durante a troca nenhum aperto chega ao jogo nem ao menu de pausa.
	get_viewport().set_input_as_handled()


func _run(arrival: RoomArrival) -> void:
	var tree: SceneTree = get_tree()
	tree.paused = true
	await _fade_to(1.0, fade_out_time)
	GameState.pending_arrival = arrival
	var error: Error = tree.change_scene_to_file(arrival.scene_path)
	if error == OK:
		await tree.scene_changed
		# A sala nova despausa no _ready (menu de pausa): pausa de novo até clarear.
		tree.paused = true
		await tree.create_timer(black_hold_time, true).timeout
	else:
		GameState.pending_arrival = null
		push_error("RoomTransition: erro %d ao abrir '%s'." % [error, arrival.scene_path])
	await _fade_to(0.0, fade_in_time)
	tree.paused = false
	_active = null
	queue_free()


func _fade_to(alpha: float, duration: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", alpha, duration)
	await tween.finished
