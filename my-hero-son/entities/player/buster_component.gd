class_name BusterComponent
extends Node2D

## Canhão do braço do herói (o antebraço vira canhão ao atirar).
## - Apertar `shoot`: tiro normal na hora (limite de tiros na tela).
## - Segurar: a Forma Base concentra a carga na boca do canhão.
## - Soltar carregado: tiro médio (nível 1) ou grande (nível 2).
## Funciona em qualquer estado, menos tomando dano.
## Avisa o Player com `fired` para ele mostrar a pose de tiro.
##
## Os valores exportados aqui são o canhão padrão do Miguel. Uma Forma com
## `FormData.buster` troca tudo isso (ex.: grito sônico da Forma Morcego,
## com menos tiros, espera entre eles e revoada de morcegos na carga máxima).

## Saiu um tiro (0 = normal, 1 = médio, 2 = grande).
signal fired(level: int)

const SMALL_SHOT_GROUP: StringName = &"player_small_shot"
## Nível da carga máxima (o tiro grande, ou a revoada do Morcego).
const MAX_CHARGE_LEVEL: int = 2
## Clarão e impacto exclusivos da carga máxima do canhão padrão.
const CHARGED_BURST_SCENE: PackedScene = preload("res://entities/effects/charged_burst.tscn")
const MEDIUM_FLASH_SCALE: float = 1.5
const LARGE_FLASH_SCALE: float = 0.8
## Alarga só a arte dos tiros carregados do canhão padrão.
const CHARGED_VISUAL_SCALE: Vector2 = Vector2(1.18, 1.10)
## Animação do sprite do tiro para cada nível.
const SHOT_ANIMATIONS: Array[StringName] = [&"small", &"medium", &"large"]
## Quantas faíscas giram em volta durante a carga.
const CHARGE_SPARK_COUNT: int = 6
const CHARGE_SPARK_SIZE: float = 2.0
## Camada do cenário (paredes): o tiro não nasce do outro lado dela.
const WORLD_LAYER_MASK: int = 1
## Som da carga (loop) e o "ding" de cada nível alcançado.
const CHARGE_LOOP_SOUND: StringName = &"charge_loop"
const CHARGE_LEVEL_SOUNDS: Array[StringName] = [&"", &"charge_level1", &"charge_level2"]
## Altura do som da carga: começa em CHARGE_PITCH_START e sobe até 1 no nível
## 1; depois, uma terça maior (nível 1) e uma quinta (nível 2) acima.
const CHARGE_PITCH_START: float = 0.84
const CHARGE_PITCH_LEVELS: Array[float] = [1.0, 1.26, 1.5]

@export var player: Player
@export var shot_scene: PackedScene
## Clarão na boca do canhão a cada tiro.
@export var muzzle_flash_scene: PackedScene
@export var max_small_shots: int = 3
@export_group("Carga")
## Tempo segurando (s) para chegar em cada nível de carga.
@export var charge_level_1_time: float = 0.45
@export var charge_level_2_time: float = 1.2
## Tempo (s) segurando até as faíscas aparecerem (evita piscar em toque rápido).
@export var charge_visual_delay: float = 0.15
## Cores da carga: começando, nível 1 e nível 2 (vermelho → laranja → branco).
@export var charge_start_color: Color = Color(0.95, 0.15, 0.2)
@export var charge_level_1_color: Color = Color(1.0, 0.55, 0.15)
@export var charge_level_2_color: Color = Color(1.0, 0.95, 0.9)
## Centro da carga em relação aos pés (peito do herói).
@export var charge_center: Vector2 = Vector2(0.0, -30.0)
@export var charge_ring_radius: float = 24.0
## Velocidade (voltas por segundo) com que as faíscas são puxadas para dentro.
@export var charge_spark_speed: float = 2.5
## Intervalo (s) do pisca do anel e do herói.
@export var charge_blink_time: float = 0.06
## Quanto a cor da carga tinge o herói quando pisca (0 a 1).
@export_range(0.0, 1.0) var charge_tint_strength: float = 0.4
@export_group("Tiros por nível (0 = normal, 1 = médio, 2 = grande)")
@export var shot_damage: Array[int] = [1, 2, 4]
@export var shot_size: Array[Vector2] = [Vector2(8, 6), Vector2(14, 10), Vector2(24, 18)]
@export var shot_speed: Array[float] = [360.0, 380.0, 400.0]
@export_group("")
## Saída do tiro (pés → boca do canhão, olhando para a direita) quando a
## Forma não define uma por animação em `FormData.muzzle_offsets`.
@export var muzzle_offset: Vector2 = Vector2(16.0, -28.0)

var _charging: bool = false
## Canhão padrão (montado no _ready com os valores exportados acima).
var _default_data: BusterData
var _cooldown: float = 0.0
var _charge_time: float = 0.0
var _blink_timer: float = 0.0
var _blink_on: bool = false
## Último nível de carga que já tocou o "ding".
var _sounded_level: int = 0
var _plasma: AuroraPlasma


func _ready() -> void:
	_default_data = BusterData.new()
	_default_data.shot_scene = shot_scene
	_default_data.muzzle_flash_scene = muzzle_flash_scene
	_default_data.max_small_shots = max_small_shots
	_default_data.charge_level_1_time = charge_level_1_time
	_default_data.charge_level_2_time = charge_level_2_time
	_default_data.charge_colors = [charge_start_color, charge_level_1_color, charge_level_2_color]
	_default_data.shot_damage = shot_damage
	_default_data.shot_size = shot_size
	_default_data.shot_speed = shot_speed
	refresh_equipment()


## Só a instância do Buster padrão muda. As armas próprias das Formas ficam intactas.
func refresh_equipment() -> void:
	_default_data.max_small_shots = max_small_shots
	_default_data.charge_level_2_time = charge_level_2_time
	match GameState.buster_mode:
		GameState.BusterMode.QUICK_CHARGE:
			_default_data.max_small_shots = maxi(1, max_small_shots - 1)
			_default_data.charge_level_2_time *= 0.75
		GameState.BusterMode.BURST:
			_default_data.max_small_shots += 1
			_default_data.charge_level_2_time *= 1.25


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	# Forma com rifle de precisão: quem atira é o SniperComponent.
	if not player.can_attack() or player.is_attack_locked() or (player.form and player.form.sniper):
		_stop_charge()
		return
	if Input.is_action_just_pressed(&"shoot"):
		_fire(0)
		_charging = true
		_charge_time = 0.0
	elif _charging and Input.is_action_pressed(&"shoot"):
		_charge_time += delta
	elif _charging:
		var level: int = get_charge_level()
		if level > 0:
			_fire(level)
		_stop_charge()
	_update_charge_visual(delta)
	_update_charge_sound()


## Nível de carga atual: 0 (nada), 1 ou 2.
func get_charge_level() -> int:
	if not _charging:
		return 0
	var data: BusterData = get_data()
	if _charge_time >= data.charge_level_2_time:
		return MAX_CHARGE_LEVEL
	if _charge_time >= data.charge_level_1_time:
		return 1
	return 0


## Tiro da Forma atual (ou o canhão padrão, se ela não tiver um próprio).
func get_data() -> BusterData:
	if player.form and player.form.buster:
		return player.form.buster
	return _default_data


func uses_plasma() -> bool:
	return player.form != null and player.form.id == &"base" and get_data() == _default_data


func holding_cannon() -> bool:
	return _is_charge_visible() and uses_plasma()


## Boca do canhão em relação aos pés, já virada para onde o herói olha.
func get_muzzle_position() -> Vector2:
	var offset: Vector2 = muzzle_offset
	var shoot_animation: StringName = player.get_shoot_animation()
	if player.form and player.form.muzzle_offsets.has(shoot_animation):
		offset = player.form.muzzle_offsets[shoot_animation]
	return Vector2(offset.x * player.facing, offset.y)


func _fire(level: int) -> void:
	var data: BusterData = get_data()
	if level == 0:
		if _cooldown > 0.0 or get_tree().get_nodes_in_group(SMALL_SHOT_GROUP).size() >= data.max_small_shots:
			return
		_cooldown = data.fire_cooldown
	var muzzle: Vector2 = _muzzle_outside_wall(get_muzzle_position())
	if level == 2 and data.swarm_scene:
		_release_swarm(data, muzzle)
	else:
		# Mais de um tiro no nível = leque (ex.: penas da Forma Águia).
		var count: int = data.shot_count[level] if level < data.shot_count.size() else 1
		var spread: float = data.shot_spread[level] if level < data.shot_spread.size() else 0.0
		for i: int in maxi(count, 1):
			var t: float = 0.5 if count < 2 else float(i) / (count - 1)
			_spawn_shot(data, level, muzzle, lerpf(-spread, spread, t) * 0.5)
	_spawn_muzzle_flash(data, muzzle, level)
	if level < data.shot_sounds.size() and data.shot_sounds[level] != &"":
		Audio.play(data.shot_sounds[level])
	fired.emit(level)


## Colado numa parede fina, a boca do canhão (o punho do Rinoceronte, que
## tem braço longo) pode ficar do outro lado dela. Um raio do meio do corpo
## até a boca acha a parede: o tiro nasce encostado nela e bate (ou quebra
## o bloco), em vez de atravessar.
func _muzzle_outside_wall(muzzle: Vector2) -> Vector2:
	var from: Vector2 = player.global_position + Vector2(0.0, muzzle.y)
	var to: Vector2 = player.global_position + muzzle
	var query := PhysicsRayQueryParameters2D.create(from, to, WORLD_LAYER_MASK, [player.get_rid()])
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return muzzle
	return Vector2((hit.position as Vector2).x - player.global_position.x, muzzle.y)


## `angle` (graus): desvio do tiro no leque (negativo = para cima).
func _spawn_shot(data: BusterData, level: int, muzzle: Vector2, angle: float = 0.0) -> void:
	var shot: Projectile = data.shot_scene.instantiate() as Projectile
	shot.direction = player.facing
	if angle != 0.0:
		var radians: float = deg_to_rad(angle) * player.facing
		shot.aim_direction = Vector2(player.facing, 0.0).rotated(radians)
		shot.rotation = radians
	shot.speed = data.shot_speed[level]
	shot.pierce = level >= data.pierce_level
	if data == _default_data and level == MAX_CHARGE_LEVEL:
		shot.impact_scene = CHARGED_BURST_SCENE
	shot.global_position = player.global_position + muzzle
	if level == 0:
		shot.add_to_group(SMALL_SHOT_GROUP)
	player.get_parent().add_child(shot)
	shot.hitbox.damage = data.shot_damage[level]
	var hit_shape: RectangleShape2D = RectangleShape2D.new()
	hit_shape.size = data.shot_size[level]
	(shot.hitbox.get_node("CollisionShape2D") as CollisionShape2D).shape = hit_shape
	var visual: AnimatedSprite2D = shot.get_node("Visual") as AnimatedSprite2D
	if uses_plasma():
		visual.hide()
		shot.impact_scene = null
		var plasma := AuroraPlasma.new(AuroraPlasma.Phase.FLIGHT, level, shot.direction)
		shot.add_child(plasma)
		shot.impacted.connect(plasma.hit)
		return
	visual.flip_h = player.facing < 0
	if data == _default_data and level > 0:
		visual.scale *= CHARGED_VISUAL_SCALE
	visual.play(SHOT_ANIMATIONS[level])


## Carga máxima com revoada: solta vários (ex.: morceguinhos) em leque.
func _release_swarm(data: BusterData, muzzle: Vector2) -> void:
	for i: int in data.swarm_count:
		var t: float = 0.5 if data.swarm_count < 2 else float(i) / (data.swarm_count - 1)
		var angle: float = deg_to_rad(lerpf(-data.swarm_spread, data.swarm_spread, t) * 0.5)
		var bat: Node2D = data.swarm_scene.instantiate() as Node2D
		bat.set(&"direction", Vector2(player.facing, 0.0).rotated(angle * player.facing))
		bat.global_position = player.global_position + muzzle
		player.get_parent().add_child(bat)


## O clarão é filho do canhão, então acompanha o herói enquanto some.
func _spawn_muzzle_flash(data: BusterData, muzzle: Vector2, level: int) -> void:
	if uses_plasma():
		var pulse := AuroraPlasma.new(AuroraPlasma.Phase.FLASH, level, player.facing)
		pulse.top_level = true
		pulse.position = player.global_position + muzzle
		add_child(pulse)
		return
	var scene: PackedScene = data.muzzle_flash_scene
	if data == _default_data and level == MAX_CHARGE_LEVEL:
		scene = CHARGED_BURST_SCENE
	if scene == null:
		return
	var flash: OneShotEffect = scene.instantiate() as OneShotEffect
	if data == _default_data:
		if level == MAX_CHARGE_LEVEL:
			flash.scale = Vector2.ONE * LARGE_FLASH_SCALE
		elif level == 1:
			flash.scale = Vector2.ONE * MEDIUM_FLASH_SCALE
	flash.position = muzzle
	flash.face(player.facing)
	add_child(flash)


func _stop_charge() -> void:
	if _plasma:
		_plasma.hide()
	_charging = false
	_charge_time = 0.0
	_sounded_level = 0
	Audio.stop_loop(CHARGE_LOOP_SOUND, self)
	if _blink_on:
		_blink_on = false
		player.set_charge_tint(Color.WHITE)
	queue_redraw()


## Zumbido da carga (aparece junto com as faíscas), subindo de altura até o
## nível 1 e pulando de tom a cada nível, com um "ding" quando chega.
func _update_charge_sound() -> void:
	if not _is_charge_visible():
		Audio.stop_loop(CHARGE_LOOP_SOUND, self)
		return
	var level: int = get_charge_level()
	var pitch: float = CHARGE_PITCH_LEVELS[level]
	if level == 0:
		var ramp: float = clampf(_charge_time / maxf(get_data().charge_level_1_time, 0.01), 0.0, 1.0)
		pitch = lerpf(CHARGE_PITCH_START, CHARGE_PITCH_LEVELS[0], ramp)
	Audio.start_loop(CHARGE_LOOP_SOUND, self, pitch)
	if level > _sounded_level:
		_sounded_level = level
		Audio.play(CHARGE_LEVEL_SOUNDS[level])


func _is_charge_visible() -> bool:
	return _charging and _charge_time >= charge_visual_delay


func _get_charge_color() -> Color:
	return get_data().charge_colors[get_charge_level()]


## Pisca o herói na cor da carga e redesenha as faíscas.
func _update_charge_visual(delta: float) -> void:
	if holding_cannon():
		if not _plasma:
			_plasma = AuroraPlasma.new()
			add_child(_plasma)
		_plasma.visible = player.showing_cannon()
		_plasma.focus(get_muzzle_position(), player.facing, get_charge_level(),
				_charge_time, charge_visual_delay, get_data().charge_level_2_time)
	elif _plasma:
		_plasma.hide()
	if not _is_charge_visible() or uses_plasma():
		if _blink_on:
			_blink_on = false
			player.set_charge_tint(Color.WHITE)
		queue_redraw()
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = charge_blink_time
		_blink_on = not _blink_on
		var tint: Color = Color.WHITE.lerp(_get_charge_color(), charge_tint_strength)
		player.set_charge_tint(tint if _blink_on and get_charge_level() > 0 else Color.WHITE)
	queue_redraw()


func _draw() -> void:
	if not _is_charge_visible() or uses_plasma():
		return
	var color: Color = _get_charge_color()
	# Faíscas girando e sendo puxadas para o peito.
	for i: int in CHARGE_SPARK_COUNT:
		var phase: float = fmod(_charge_time * charge_spark_speed + float(i) / CHARGE_SPARK_COUNT, 1.0)
		var angle: float = TAU * float(i) / CHARGE_SPARK_COUNT + _charge_time * 3.0
		var distance: float = charge_ring_radius * (1.0 - phase)
		var spark: Vector2 = charge_center + Vector2.from_angle(angle) * distance
		draw_rect(Rect2(spark.round(), Vector2.ONE * CHARGE_SPARK_SIZE), color)
	# Trilhas orbitais do reator Project Zane: apenas no canhão da Forma Base.
	if player.form and player.form.id == &"base" and get_charge_level() > 0:
		var level: int = get_charge_level()
		var phase: float = _charge_time * (5.0 if level == 2 else 3.0)
		var radius: float = charge_ring_radius + (3.0 if level == 2 else 0.0)
		var orbit_color: Color = Color(1.0, 0.32, 0.24, 0.85)
		for i: int in 3:
			var angle: float = phase + TAU * float(i) / 3.0
			draw_arc(charge_center, radius, angle, angle + 0.85, 12, orbit_color, 1.0)
			var tip: Vector2 = (charge_center + Vector2.from_angle(angle + 0.85) * radius).round()
			draw_rect(Rect2(tip - Vector2.ONE, Vector2(2.0, 2.0)), color)
		if level == 2:
			var inner: float = radius - 7.0 + sin(phase * 1.5) * 2.0
			draw_arc(charge_center, inner, -phase, -phase + 1.35, 16, color, 2.0)
	# Com carga pronta, um anel piscando mostra o nível.
	if get_charge_level() > 0 and _blink_on:
		draw_arc(charge_center, charge_ring_radius, 0.0, TAU, 24, color, 2.0)
