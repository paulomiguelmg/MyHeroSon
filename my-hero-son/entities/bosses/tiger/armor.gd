extends Node2D
## Arte integral do Tigre V3. As coordenadas abaixo são locais, olhando à direita.
## O pai Visual espelha a pose inteira, sem mudar a direção da física.
const Barrage := preload("res://entities/bosses/tiger/states/barrage.gd")
const WEAPON := preload("res://entities/bosses/tiger/ferro.svg")
const GALLOP := [7, 8, 9, 10, 0, 1, 2, 3, 4, 5, 6]
const CUTS := [[22, 23, 24, 25, 26, 27, 28], [31, 32, 33, 34, 35, 36, 37],
	[47, 48, 49, 50, 51, 52, 53, 54, 55]]
const DROP := [17, 16, 15, 14, 13]
const RISE := [11, 12, 13, 14, 15, 16, 17]
const OPEN := [17, 18, 19, 20, 21, 22]
const HOLD := [22, 21, 20, 21]
const CLOSE := [28, 29, 30, 17]
const LAND := [22, 19, 18, 16, 15, 13, 11]
const FLOOR_RUN := [221, 221, 224, 223, 223, 221, 224, 224, 224, 222, 221]
const CENTER := Vector2(224, 126)

@onready var boss: BossTiger = get_parent().get_parent()
@onready var clock: AnimatedSprite2D = $"../Sprite"
@onready var skin: Sprite2D = $Tiger
@onready var shadow: Sprite2D = $Shadow
@onready var machine: StateMachine = $"../../StateMachine"
@onready var combo: Barrage = $"../../StateMachine/Barrage"
@onready var motion := $Motion

var flare := 0.0
var barrel := 0.0
var _travel := 0.0
var _time := 0.0
var _angle := 0.0
var _shift := Vector2.ZERO


func advance(delta: float) -> void:
	_time += delta
	flare = move_toward(flare, 0., delta * 13.)
	barrel = move_toward(barrel, float(boss.aiming), delta * 8.)
	_angle = 0.
	_shift = Vector2.ZERO
	if clock.animation != BossTiger.POSE_RUN:
		_travel = 0.
	# O salto de reposicionamento usa a mesma pose, mas não tem aviso de dano.
	skin.self_modulate = Color(1.12, .91, .86) if boss.is_enraged() else Color.WHITE
	if boss.warning and clock.animation in [BossTiger.POSE_DROP, BossTiger.POSE_CROUCH]:
		skin.self_modulate *= Color(1.4, 1.22, 1.05)
	motion.animate(boss, machine.current_state, delta)
	skin.visible = not motion.visible
	motion.self_modulate = skin.self_modulate
	if skin.visible:
		_update_sprite()
	shadow.visible = boss.is_on_floor() and not boss.braced
	shadow.scale.x = 2.35 if boss.is_on_all_fours() else 1.65
	queue_redraw()


func _update_sprite() -> void:
	var frame := _pose()
	var anchor := _anchor(frame)
	# A segunda garra foi desenhada da direita para a esquerda no atlas.
	# Inverte só a célula durante a passagem pela pose frontal.
	skin.flip_h = frame >= 33 and frame <= 39
	var offset := CENTER - anchor
	if skin.flip_h:
		offset.x = -offset.x
	skin.frame = frame
	skin.rotation = _angle
	skin.position = _shift + (offset * skin.scale).rotated(_angle)


func _anchor(frame: int) -> Vector2:
	if frame <= 10:
		return Vector2(219, FLOOR_RUN[frame])
	if frame <= 19:
		return Vector2(199, 234 if frame >= 16 else 229)
	if frame <= 39:
		return Vector2(210 if frame >= 30 else 199, 229)
	return Vector2(205 if frame < 48 else 221, 222)


func _sample(frames: Array, progress: float) -> int:
	return frames[clampi(int(progress * frames.size()), 0, frames.size() - 1)]


func _pose() -> int:
	if clock.animation == BossTiger.POSE_RUN:
		return _gallop()
	if machine.current_state == combo:
		var u := combo.progress()
		match combo.step:
			Barrage.Step.DROP:
				return _sample(DROP, u)
			Barrage.Step.BRANDISH:
				return 11 + mini(11, int(u * 12.))
			Barrage.Step.CUT:
				return _sample(CUTS[combo.index], u)
			Barrage.Step.RESET:
				if combo.index == 1:
					return 28 + mini(3, int(u * 4.))
				return 38 + mini(9, int(u * 10.))
			Barrage.Step.OPEN:
				return _sample([56, 57, 57, 57, 57, 57, 57, 42, 16, 17], u)
	var phase := (clock.frame + clock.frame_progress) / clock.sprite_frames.get_frame_count(clock.animation)
	match clock.animation:
		BossTiger.POSE_CROUCH:
			_shift.x = clock.position.x
			return _sample([11, 12, 13, 14, 13, 12], fposmod(_time * 2., 1.))
		BossTiger.POSE_DROP, BossTiger.POSE_COLLAPSE:
			return _sample(DROP, phase)
		BossTiger.POSE_TURN:
			return _sample([42, 41, 16, 17], phase)
		BossTiger.POSE_STAND_UP, BossTiger.POSE_RECOVER:
			return _sample(RISE, phase)
		BossTiger.POSE_STOMP_RISE, BossTiger.POSE_CLAW_WINDUP:
			return _sample(OPEN, phase)
		BossTiger.POSE_STOMP_HOLD:
			return _sample(HOLD, phase)
		BossTiger.POSE_STOMP_SLAM:
			return _sample(LAND, phase)
		BossTiger.POSE_CLAW_STRIKE:
			return _sample(CUTS[0], phase)
		BossTiger.POSE_CLAW_RECOVER:
			return _sample(CLOSE, phase)
	if barrel == 0.:
		_angle = .016 * sin(_time * 5.)
	return 17


func _gallop() -> int:
	_travel = fposmod(_travel + absf(boss.get_position_delta().x), boss.run_stride)
	var step := boss.run_stride / GALLOP.size()
	var frame: int = GALLOP[int(_travel / step) % GALLOP.size()]
	# Os apoios avançam cerca de 35 texels por célula. Compensa o movimento
	# entre trocas de quadro apenas quando a pata está plantada.
	if frame >= 3 and frame <= 8:
		_shift.x = (.5 - fposmod(_travel, step) / step) * step
		_shift.x += ((frame - 3) % 3 - 1) * (35. * skin.scale.x - step)
	return frame


## Posições medidas nas manoplas da pose aberta e na transição do galope.
func claw_tip() -> Vector2:
	if skin.frame <= 15:
		return Vector2(82, -10)
	if skin.frame <= 17:
		return Vector2(67, -33)
	return Vector2(53, -78)


## Só a parte dianteira das lâminas aplica dano, sem incluir a luz residual.
func strike_center() -> Vector2:
	match skin.frame:
		23, 24, 32, 33:
			return Vector2(34, -45)
		25, 26, 27, 28:
			return Vector2(58, -33)
		34, 35, 36, 37:
			return Vector2(54, -51)
		49, 50, 51, 52, 53, 54, 55:
			return Vector2(58, -50)
	return Vector2(44, -48)


func _draw() -> void:
	if barrel > 0.:
		# Módulo retrátil sobre o antebraço. A boca coincide com o projétil.
		var length := boss.cannon.LENGTH * barrel
		var tip := Vector2(length, 0)
		var pivot := BossTiger.MUZZLE - Vector2(boss.cannon.LENGTH + 7.0 * flare, 0)
		draw_set_transform(pivot)
		draw_texture_rect_region(WEAPON, Rect2(Vector2(-16, -24),
			Vector2(length + 16, 44)), Rect2(0, 360, (length + 16) * 3, 132))
		if barrel >= .95:
			draw_circle(tip, 10 + flare * 7, Color(1, .38, .03, .23))
			draw_circle(tip, 3 + flare * 4, Color("ffe791"))
			if flare > 0.:
				draw_line(tip, tip + Vector2(27 * flare, 0), Color.WHITE, 5 * flare, true)
