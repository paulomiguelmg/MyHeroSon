class_name RoomArrival
extends RefCounted

## Como o herói chega na próxima sala: em qual cena, em qual entrada
## (RoomEntry) e com qual estado (Forma, vida, movimento no ar).
## Quem cria: SceneDoor (troca de sala), Room (volta ao checkpoint) e
## GameState (novo jogo / continuar). Quem usa: a Room da cena nova.

## Cena da sala de destino.
var scene_path: String = ""
## Id da RoomEntry de destino. Vazio = o herói fica onde a cena o põe.
var entry_id: StringName = &""
## Forma do herói. Vazio = a Forma inicial da cena.
var form_id: StringName = &""
## Vida do herói. 0 = vida cheia.
var health: int = 0
## Velocidade na saída (só a vertical é usada, e só em entradas de borda).
var velocity: Vector2 = Vector2.ZERO
## Dashes aéreos que sobraram. -1 = todos.
var air_dashes_left: int = -1
## Estava num dash-jump (no ar, continua na velocidade do dash).
var is_dash_jumping: bool = false
## A orientação vale só na partida. A entrega acompanha Miguel pelas portas.
var from_hq := false
var hq_kit_available := false


## Chegada simples numa entrada, com vida cheia e a Forma inicial.
static func to_entry(scene: String, entry: StringName) -> RoomArrival:
	var arrival: RoomArrival = RoomArrival.new()
	arrival.scene_path = scene
	arrival.entry_id = entry
	return arrival


## Chegada que leva junto o estado atual do herói (Forma, vida e movimento).
static func from_player(player: Player, scene: String, entry: StringName) -> RoomArrival:
	var arrival: RoomArrival = to_entry(scene, entry)
	arrival.form_id = player.form.id
	arrival.health = player.get_health().current_health
	arrival.velocity = player.velocity
	arrival.air_dashes_left = player.air_dashes_left
	arrival.is_dash_jumping = player.is_dash_jumping
	arrival.hq_kit_available = player.hq_kit_available
	return arrival
