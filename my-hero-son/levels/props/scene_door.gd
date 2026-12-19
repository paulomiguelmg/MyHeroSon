class_name SceneDoor
extends Area2D

## Saída da sala (porta ou borda): quando o herói encosta, leva para a
## entrada `target_entry` (uma RoomEntry) da cena `target_scene`, com fade,
## mantendo a Forma, a vida e o movimento (RoomTransition + RoomArrival).
##
## - Porta: a cena `scene_door.tscn` como está (16×48, com o retângulo).
## - Borda: mesma cena com `show_frame` desligado e `size` alto (ex.: 16×360),
##   encostada na parede invisível do fim da sala; a entrada do outro lado
##   usa `keep_air_motion` para quem sai pulando entrar no ar.
## Desligada (`active = false`), fica invisível e não leva a lugar nenhum;
## a BossArena liga as portas da arena quando o chefe é derrotado.

## Som da porta abrindo (toca mesmo com o jogo pausado na troca de sala).
const DOOR_SOUND: StringName = &"door"

@export_file("*.tscn") var target_scene: String = ""
## Id da RoomEntry na sala de destino. Vazio = onde a cena põe o herói.
@export var target_entry: StringName = &""
## Tamanho da área (px). A origem fica no meio da borda de baixo (no chão).
@export var size: Vector2 = Vector2(16, 48)
## Mostra o retângulo da porta (desligue nas saídas de borda).
@export var show_frame: bool = true
@export var active: bool = true:
	set(value):
		active = value
		visible = value

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _frame: ColorRect = $Visual


func _ready() -> void:
	visible = active
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0.0, -size.y / 2.0)
	_frame.visible = show_frame
	_frame.position = Vector2(-size.x / 2.0, -size.y)
	_frame.size = size
	body_entered.connect(_on_body_entered)


## Leva o herói para o destino (também chamado pelos testes).
func enter(player: Player) -> bool:
	if not active or target_scene.is_empty() or player.get_health().is_dead():
		return false
	var started: bool = RoomTransition.go(get_tree(), RoomArrival.from_player(player, target_scene, target_entry))
	# Porta de verdade faz som; sair pela borda da tela, não.
	if started and show_frame:
		Audio.play(DOOR_SOUND)
	return started


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player:
		# fora do passo de física (o sinal vem no meio dele)
		enter.call_deferred(player)
