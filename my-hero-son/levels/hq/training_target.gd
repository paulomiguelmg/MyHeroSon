class_name TrainingTarget
extends HurtboxComponent

## O próprio HitboxComponent filtra repetições por golpe e consome os projéteis.
const COMBO_WINDOW := 2.5
const CHALLENGE_SECONDS := 15.0
const GOAL := 20
const TURQUOISE := Color("68edff")
const ORANGE := Color("ffb84c")
const INK := Color("0b1528")

var hits: int = 0
var damage: int = 0
var best: int = 0
var _remaining: float = 0.0
var _last: int = 0
var _armed := false
var _clock := 0.0
var _score := 0
var _result_time := 0.0


func arm_challenge() -> void:
	_armed = true
	_clock = 0.0
	_score = 0
	_result_time = 0.0
	_remaining = 0.0
	queue_redraw()


func receive_hit(hitbox: HitboxComponent) -> bool:
	if hitbox.damage <= 0:
		return false
	if _remaining <= 0.0:
		hits = 0
		damage = 0
	_last = hitbox.damage
	if _armed:
		_armed = false
		_clock = CHALLENGE_SECONDS
	if _clock > 0.0:
		_score += _last
	hits += 1
	damage += _last
	best = maxi(best, damage)
	_remaining = COMBO_WINDOW
	Audio.play(hitbox.hit_sound if hitbox.hit_sound != &"" else hit_sound, global_position)
	queue_redraw()
	return true


func _process(delta: float) -> void:
	if _clock > 0.0:
		_clock = maxf(0.0, _clock - delta)
		if _clock <= 0.0:
			_result_time = 4.0
			Audio.play(&"menu_confirm" if _score >= GOAL else &"menu_back")
		queue_redraw()
	elif _result_time > 0.0:
		_result_time = maxf(0.0, _result_time - delta)
		queue_redraw()
	if _remaining > 0.0:
		_remaining = maxf(0, _remaining - delta)
		queue_redraw()


func _draw() -> void:
	var pulse := clampf((_remaining - COMBO_WINDOW + 0.22) / 0.22, 0.0, 1.0)
	var center := Vector2(pulse * 5.0, -4)
	var tint := ORANGE.lerp(Color.WHITE, pulse)
	draw_rect(Rect2(-21, 30, 42, 6), INK)
	draw_rect(Rect2(-14, 30, 28, 2), TURQUOISE)
	draw_line(Vector2(0, 30), center, INK, 12)
	draw_line(Vector2(0, 30), center, Color("687f9a"), 5)
	draw_circle(center, 24, INK)
	draw_circle(center, 21, Color("37455d"))
	draw_circle(center, 18, INK)
	for r in [17, 10]:
		draw_arc(center, r, 0, TAU, 48, tint, 2, true)
	draw_circle(center, 5, tint)
	for i in 4:
		var axis := Vector2.RIGHT.rotated(PI * i / 2.0)
		draw_line(center + axis * 13, center + axis * 23, tint, 2)
	var panel := Rect2(-70, -102, 118, 45)
	draw_rect(panel, INK)
	draw_rect(panel, TURQUOISE.darkened(.5), false, 1)
	var top := "TREINO" if hits == 0 else "%d ×    %d dano" % [hits, damage]
	var bottom := "J   Tiro     K   Golpe" if hits == 0 else "Recorde   %d" % best
	if _armed:
		top = "Acerte o alvo"
		bottom = "%d de dano em 15 s" % GOAL
	elif _clock > 0.0:
		top = "%.1f s" % _clock
		bottom = "%d / %d de dano" % [_score, GOAL]
	elif _result_time > 0.0:
		top = "Concluído!" if _score >= GOAL else "Tempo esgotado"
		bottom = "%d / %d de dano" % [_score, GOAL]
	draw_string(ThemeDB.fallback_font, Vector2(-70,-85), top, HORIZONTAL_ALIGNMENT_CENTER, 118, 12, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(-70,-67), bottom, HORIZONTAL_ALIGNMENT_CENTER, 118, 11, TURQUOISE)
	if _remaining > 0.0:
		draw_rect(Rect2(-70, -60, 118 * _remaining / COMBO_WINDOW, 3), ORANGE)
	if pulse > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-43,-54 + pulse * 16), "+%d" % _last, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)
