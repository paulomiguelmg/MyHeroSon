class_name KunaiMark
extends Node2D

## Marca de aviso no chão/degrau onde uma kunai da chuva vai cair: uma setinha
## vermelha piscando, desenhada por código. Some sozinha depois de `duration`.
## Crie com `KunaiMark.create(duração)`, posicione (ponto da superfície) e
## adicione à cena.

const COLOR: Color = Color(1.0, 0.3, 0.25)
const BLINK_TIME: float = 0.08
## Tamanho (px) da setinha.
const HALF_WIDTH: float = 4.0
const HEIGHT: float = 5.0

var duration: float = 0.5

var _time: float = 0.0


static func create(mark_duration: float) -> KunaiMark:
	var mark: KunaiMark = KunaiMark.new()
	mark.duration = mark_duration
	mark.z_index = 4
	return mark


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if int(_time / BLINK_TIME) % 2 == 1:
		return
	# setinha para baixo, com a ponta encostando na superfície
	draw_colored_polygon(PackedVector2Array([
		Vector2(-HALF_WIDTH, -HEIGHT - 2.0), Vector2(HALF_WIDTH, -HEIGHT - 2.0), Vector2(0.0, -2.0)]), COLOR)
	draw_rect(Rect2(-HALF_WIDTH - 2.0, -1.0, HALF_WIDTH * 2.0 + 4.0, 1.0), COLOR)
