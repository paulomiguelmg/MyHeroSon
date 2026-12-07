class_name BossGlint
extends Node2D

## Brilho de aviso de ataque (estrelinha de 4 pontas que cresce, pisca e
## some), desenhado por código. Os chefes põem um na arma ou nos olhos
## logo antes de atacar: "vai vir golpe daqui".
## Instancie com `BossGlint.create(cor)`, posicione e adicione à cena.

## Tempo (s) total do brilho.
const DURATION: float = 0.32
## Tamanho (px) da ponta mais comprida no auge.
const MAX_ARM: float = 11.0
const CORE_COLOR: Color = Color(1.0, 1.0, 1.0)

var color: Color = Color(1.0, 0.85, 0.4)

var _time: float = 0.0


static func create(glint_color: Color) -> BossGlint:
	var glint: BossGlint = BossGlint.new()
	glint.color = glint_color
	glint.z_index = 6
	return glint


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	# Sobe rápido e desce devagar (o "pling" do brilho).
	var t: float = _time / DURATION
	var grow: float = minf(t / 0.3, 1.0) * (1.0 - maxf(t - 0.3, 0.0) / 0.7)
	var arm: float = roundf(MAX_ARM * grow)
	if arm < 1.0:
		return
	var diagonal: float = roundf(arm * 0.45)
	# Cruz grande (cor do chefe) + cruz pequena em X + miolo branco.
	draw_rect(Rect2(-arm, -1.0, arm * 2.0 + 1.0, 3.0), color)
	draw_rect(Rect2(-1.0, -arm, 3.0, arm * 2.0 + 1.0), color)
	for i: int in range(1, int(diagonal) + 1):
		for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_rect(Rect2(s * i, Vector2.ONE), color)
	draw_rect(Rect2(-arm + 2.0, 0.0, arm * 2.0 - 3.0, 1.0), CORE_COLOR)
	draw_rect(Rect2(0.0, -arm + 2.0, 1.0, arm * 2.0 - 3.0), CORE_COLOR)
	draw_rect(Rect2(-1.0, -1.0, 3.0, 3.0), CORE_COLOR)
