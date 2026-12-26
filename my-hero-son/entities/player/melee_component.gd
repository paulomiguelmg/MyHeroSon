class_name MeleeComponent
extends Node2D

## Golpes com a lâmina de energia do antebraço.
## - No chão: combo de golpes (`ground_combo`). Apertar de novo depois do
##   corte encadeia o próximo. Cada golpe controla o próprio avanço.
##   O Player aplica `get_ground_velocity`.
## - Depois do corte, o fim do golpe é só visual e pode ser cancelado:
##   apertar uma direção nova, pular, dar dash ou atirar solta o herói na
##   hora (o combo continua valendo).
## - No ar: um golpe só (`air_attack`), o giro, sem travar o movimento.
##   Com `air_velocity` ele vira um mergulho; com `landing_attack`, tocar o
##   chão emenda outro golpe (ex.: a pancada no chão do Rinoceronte: impacto,
##   ondas e recuperação travada, `locks_hero`).
## Pular, dar dash ou tomar dano cancela o golpe.
## Os dados de cada golpe ficam em MeleeAttackData (data/attacks/*.tres).
## Cada Forma pode trocar os golpes (`FormData.melee_combo` e
## `melee_air_attack`); sem isso, vale o padrão daqui (a lâmina).

## Começou um golpe: o Player mostra a pose `animation` por `duration` segundos.
signal swung(animation: StringName, duration: float)
## O golpe foi interrompido (pulo, dash, dano): o Player sai da pose.
signal cancelled
## O mergulho tocou o chão (o Player treme a tela e levanta poeira).
signal dive_landed
## Um golpe acertou alguém (o Player dá o hit-stop do golpe).
signal impact(attack: MeleeAttackData)

## Estados em que o mergulho continua (dash, parede ou dano cancelam).
const DIVE_STATES: Array[StringName] = [PlayerState.JUMP, PlayerState.FALL]

@export var player: Player
@export var hitbox: HitboxComponent
## Golpes padrão do combo no chão, em ordem (a Forma pode trocar).
@export var ground_combo: Array[MeleeAttackData] = []
## Golpe padrão no ar (a Forma pode trocar).
@export var air_attack: MeleeAttackData
## Espera (s) depois do último golpe do combo antes de recomeçar.
@export var combo_end_cooldown: float = 0.1
## Quanto tempo (s) um aperto antecipado fica guardado para o próximo golpe.
@export var input_buffer_time: float = 0.2

var _attack: MeleeAttackData
## Índice do golpe atual no combo (-1 = nenhum combo em andamento).
var _combo_index: int = -1
var _is_ground_attack: bool = false
## Tempo (s) desde o começo do golpe atual.
var _time: float = 0.0
var _cut_started: bool = false
var _cut_ended: bool = false
var _buffer_timer: float = 0.0
var _cooldown_timer: float = 0.0
## Para onde o herói olhava no começo do golpe no chão (fica travado).
var _attack_facing: int = 1
## Direção do input no começo do golpe (segurar a mesma não cancela).
var _start_input: int = 0
## Pico do passo em px/s, incluindo o embalo da corrida.
var _step_peak_speed: float = 0.0
var _step_probe: PhysicsShapeQueryParameters2D
var _hit_shape: RectangleShape2D
## Forma do começo do golpe: trocar de Forma no meio cancela o combo.
var _attack_form: FormData

@onready var _hit_collision: CollisionShape2D = hitbox.get_node("CollisionShape2D") as CollisionShape2D


func _ready() -> void:
	hitbox.active = false
	_hit_shape = RectangleShape2D.new()
	_hit_collision.shape = _hit_shape
	hitbox.hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
	_buffer_timer = maxf(_buffer_timer - delta, 0.0)
	if Input.is_action_just_pressed(&"melee"):
		_buffer_timer = input_buffer_time
	if not player.can_attack():
		_cancel()
		return
	if _attack and _is_ground_attack and not _can_stay_on_ground():
		_cancel()
	if (_attack or _combo_index >= 0) and player.form != _attack_form:
		_cancel()
	# Mergulho: tocar o chão encerra o golpe na hora (ou emenda o golpe de
	# pouso, `landing_attack`); dash, parede e escalada o cancelam.
	if is_diving() and player.is_on_floor():
		_land_dive()
	elif is_diving() and not DIVE_STATES.has(player.get_state_name()):
		_cancel()
	if _attack:
		_update_attack(delta)
	elif _combo_index >= 0:
		# Entre golpes: ainda dá para continuar o combo até a janela fechar.
		_time += delta
		if _time > _last_window_end():
			_reset_combo()
	if _buffer_timer > 0.0 and _cooldown_timer <= 0.0 and _can_start_next():
		_start_next()


## Está no meio de um golpe?
func is_swinging() -> bool:
	return _attack != null


## Golpe no chão em andamento: o herói fica parado (só o passinho à frente).
func is_locking_ground() -> bool:
	return _attack != null and _is_ground_attack


## Mergulhando agora (golpe no ar com `air_velocity`)?
func is_diving() -> bool:
	return _attack != null and not _is_ground_attack and _attack.air_velocity != Vector2.ZERO


## Golpe que trava o herói (`locks_hero`) em andamento: não anda, não pula,
## não atira nem troca de Forma.
func is_locking_hero() -> bool:
	return _attack != null and _attack.locks_hero


## Velocidade do herói no mergulho (já virada para onde ele olha). Na
## preparação (`air_hang_time`) ele fica parado no ar.
func get_dive_velocity() -> Vector2:
	if not is_diving() or _time < _attack.air_hang_time:
		return Vector2.ZERO
	return Vector2(_attack.air_velocity.x * player.facing, _attack.air_velocity.y)


## Direção travada no começo do golpe no chão.
func get_attack_facing() -> int:
	return _attack_facing


## Velocidade horizontal do herói durante um golpe no chão.
func get_ground_velocity() -> float:
	if _attack == null or _attack.step_time <= 0.0 or _time >= _attack.step_time:
		return 0.0
	if _attack.stop_at_target:
		var box := _step_probe.shape as RectangleShape2D
		var center := Vector2(_attack_facing * box.size.x * 0.5, _attack.hitbox_offset.y)
		_step_probe.transform = Transform2D(0.0, player.global_position + center)
		if not player.get_world_2d().direct_space_state.intersect_shape(_step_probe, 1).is_empty():
			return 0.0
	# Concentrar o avanço na descida da arma quando há preparação.
	var peak := clampf(_attack.step_peak_time, 0.0, _attack.step_time)
	if _time < peak:
		return _step_peak_speed * (_time / peak) * _attack_facing
	var remaining := 1.0 - (_time - peak) / (_attack.step_time - peak)
	return _step_peak_speed * remaining * _attack_facing


## Reservar a distância até o início da lâmina mais um passo de física.
## Usar a mesma altura e máscara do golpe sem ligar o dano na preparação.
func _prepare_step_probe(attack: MeleeAttackData) -> void:
	var gap := attack.hitbox_offset.x - attack.hitbox_size.x * 0.5
	var width := maxf(gap, 0.0) + _step_peak_speed / Engine.physics_ticks_per_second
	var box := RectangleShape2D.new()
	box.size = Vector2(width, attack.hitbox_size.y)
	_step_probe = PhysicsShapeQueryParameters2D.new()
	_step_probe.shape = box
	_step_probe.collision_mask = hitbox.collision_mask
	_step_probe.collide_with_areas = true
	_step_probe.collide_with_bodies = false


## Combo no chão da Forma atual (ou o padrão).
func get_combo() -> Array[MeleeAttackData]:
	if player.form and not player.form.melee_combo.is_empty():
		return player.form.melee_combo
	return ground_combo


## Golpe no ar da Forma atual (ou o padrão).
func get_air_attack() -> MeleeAttackData:
	if player.form and player.form.melee_air_attack:
		return player.form.melee_air_attack
	return air_attack


## Índice do golpe atual do combo (-1 = nenhum).
func get_combo_index() -> int:
	return _combo_index


func _update_attack(delta: float) -> void:
	_time += delta
	if not _cut_started and _time >= _attack.startup_time:
		_start_cut()
	if _cut_started and not _cut_ended:
		_place_hitbox()
		if _time >= _attack.startup_time + _attack.active_time and not _dives_until_floor():
			_end_cut()
	if _time >= _attack.duration and not _dives_until_floor():
		_finish_attack()
	elif _cut_ended and not _attack.locks_hero and _wants_recovery_cancel():
		_finish_attack()
		cancelled.emit()


## Depois do corte: o jogador quer sair do golpe (direção nova, pulo, dash, tiro)?
func _wants_recovery_cancel() -> bool:
	if _buffer_timer > 0.0:
		return false  # vai encadear o próximo golpe
	for action: StringName in [&"jump", &"dash", &"shoot"]:
		if Input.is_action_just_pressed(action):
			return true
	var direction: int = player.get_input_direction()
	return direction != 0 and direction != _start_input


## Pode começar um golpe agora (o primeiro ou o próximo do combo)?
func _can_start_next() -> bool:
	if not player.is_on_floor():
		return _attack == null and get_air_attack() != null
	if get_combo().is_empty() or not _can_stay_on_ground():
		return false
	if _attack == null:
		return true
	if _attack.locks_hero:
		return false
	# Durante um golpe do chão: só depois do corte e se houver próximo.
	return _is_ground_attack and _cut_ended and _combo_index + 1 < get_combo().size()


func _start_next() -> void:
	_buffer_timer = 0.0
	_attack_form = player.form
	var combo: Array[MeleeAttackData] = get_combo()
	if not player.is_on_floor():
		_reset_combo()
		_start_input = player.get_input_direction()
		_begin(get_air_attack(), false)
		return
	_combo_index = _combo_index + 1 if _combo_index + 1 < combo.size() else 0
	_attack_facing = player.facing
	_start_input = player.get_input_direction()
	var attack: MeleeAttackData = combo[_combo_index]
	# Quem vem correndo para a frente mantém o embalo no passinho.
	var carried: float = player.velocity.x * _attack_facing
	_step_peak_speed = maxf(attack.step_speed, carried)
	_begin(attack, true)


func _begin(attack: MeleeAttackData, on_ground: bool) -> void:
	_end_cut()
	_attack = attack
	_is_ground_attack = on_ground
	if on_ground and attack.stop_at_target:
		_prepare_step_probe(attack)
	_time = 0.0
	_cut_started = false
	_cut_ended = false
	# Já leva a área (ainda desligada) para o lugar do corte: a física só
	# atualiza quem encosta no quadro seguinte, e assim o golpe não acerta
	# quem estava no lugar do golpe anterior.
	_hit_shape.size = attack.hitbox_size
	_place_hitbox()
	# Mergulho até o chão: a pose fica até tocar o chão (sem prazo).
	swung.emit(attack.animation, INF if attack.dive_until_floor else attack.duration)
	if attack.startup_time <= 0.0:
		_start_cut()


# Os cortes encadeados passam direto para _begin, sem recolher a lâmina.
func _set_saber(enabled: bool) -> void:
	if enabled == Audio.is_loop_playing(&"aurora_hum", self):
		return
	if enabled:
		Audio.stop(&"aurora_off")
		Audio.play(&"aurora_on")
		Audio.start_loop(&"aurora_hum", self)
	else:
		Audio.stop_loop(&"aurora_hum", self)
		Audio.play(&"aurora_off")


func _start_cut() -> void:
	_cut_started = true
	hitbox.reset_hits()
	hitbox.damage = _attack.damage
	hitbox.hit_sound = _attack.hit_sound
	_hit_shape.size = _attack.hitbox_size
	hitbox.active = true
	_place_hitbox()
	_spawn_effect()
	_set_saber(_attack.energy_saber)
	if _attack.swing_sound != &"":
		Audio.play(_attack.swing_sound)
	if _is_ground_attack and _attack.ground_wave_scene:
		_spawn_ground_waves()


func _end_cut() -> void:
	_cut_ended = true
	hitbox.active = false


func _finish_attack() -> void:
	_end_cut()
	var was_last: bool = not _is_ground_attack or _combo_index + 1 >= get_combo().size()
	if not was_last and _attack.auto_chain:
		_buffer_timer = input_buffer_time
	_set_saber(false)
	_attack = null
	_time = 0.0
	if was_last:
		_reset_combo()
		_cooldown_timer = combo_end_cooldown


## Fim da janela para continuar o combo, contada desde o fim do último golpe.
func _last_window_end() -> float:
	var combo: Array[MeleeAttackData] = get_combo()
	if _combo_index < 0 or _combo_index >= combo.size():
		return 0.0
	return combo[_combo_index].combo_window


## Mergulho que só acaba no chão (`dive_until_floor`) ainda no ar?
func _dives_until_floor() -> bool:
	return is_diving() and _attack.dive_until_floor


## O mergulho tocou o chão: acaba e, se houver, emenda o golpe de pouso
## (`landing_attack`), que conta como golpe no chão (ondas, trava).
func _land_dive() -> void:
	var landing: MeleeAttackData = _attack.landing_attack
	_finish_attack()
	dive_landed.emit()
	if landing == null:
		cancelled.emit()
		return
	_attack_form = player.form
	_attack_facing = player.facing
	_start_input = player.get_input_direction()
	_step_peak_speed = landing.step_speed
	_begin(landing, true)


func _reset_combo() -> void:
	_combo_index = -1
	_time = 0.0


func _cancel() -> void:
	if _attack == null and _combo_index < 0:
		return
	_end_cut()
	_set_saber(false)
	_attack = null
	_reset_combo()
	cancelled.emit()


## O golpe do chão só continua parado ou correndo no chão (pular ou dar
## dash cancela).
func _can_stay_on_ground() -> bool:
	var state: StringName = player.get_state_name()
	return player.is_on_floor() and (state == PlayerState.IDLE or state == PlayerState.RUN)


func _place_hitbox() -> void:
	var facing: int = _attack_facing if _is_ground_attack else player.facing
	var offset: Vector2 = _hitbox_offset_now()
	hitbox.position = Vector2(offset.x * facing, offset.y)


## Centro da área de dano agora (olhando para a direita): fixo ou seguindo o
## `hitbox_path` do golpe ao longo do corte.
func _hitbox_offset_now() -> Vector2:
	var path: PackedVector2Array = _attack.hitbox_path
	if path.is_empty():
		return _attack.hitbox_offset
	if path.size() == 1 or _attack.active_time <= 0.0:
		return path[0]
	var t: float = clampf((_time - _attack.startup_time) / _attack.active_time, 0.0, 1.0)
	var position: float = t * (path.size() - 1)
	var index: int = mini(int(position), path.size() - 2)
	return path[index].lerp(path[index + 1], position - index)


func _on_hit_landed(hurtbox: HurtboxComponent) -> void:
	if _attack == null:
		return
	if _attack.hit_shake.x > 0.0:
		EventBus.screen_shake_requested.emit(_attack.hit_shake.x, _attack.hit_shake.y)
	_push_target(hurtbox)
	impact.emit(_attack)
	# Mergulho que acerta: quica para cima e o golpe acaba.
	if is_diving() and _attack.bounce_on_hit > 0.0:
		player.velocity.y = -_attack.bounce_on_hit
		_finish_attack()
		cancelled.emit()


## Empurra quem levou o golpe para longe do herói (`knockback` do golpe).
## Quem sabe reagir tem `apply_knockback`: inimigos comuns são empurrados,
## os presos no chão e os chefes só dão um tranco no desenho.
func _push_target(hurtbox: HurtboxComponent) -> void:
	var target: Node = hurtbox.owner
	if target == null or not target.has_method(&"apply_knockback") or _attack.knockback == Vector2.ZERO:
		return
	var side: float = signf(hurtbox.global_position.x - player.global_position.x)
	if side == 0.0:
		side = player.facing
	target.call(&"apply_knockback", Vector2(_attack.knockback.x * side, _attack.knockback.y))


## O arco é filho deste nó, então acompanha o herói enquanto some.
func _spawn_effect() -> void:
	if _attack.effect_scene == null:
		return
	var facing: int = _attack_facing if _is_ground_attack else player.facing
	var effect: OneShotEffect = _attack.effect_scene.instantiate() as OneShotEffect
	effect.position = Vector2(_attack.effect_offset.x * facing, _attack.effect_offset.y)
	effect.face(facing)
	add_child(effect)


## Soco no chão: uma onda para cada lado, saindo dos pés (fica na sala,
## não segue o herói).
func _spawn_ground_waves() -> void:
	for side: int in [-1, 1]:
		var wave: Projectile = _attack.ground_wave_scene.instantiate() as Projectile
		wave.direction = side
		wave.global_position = player.global_position + Vector2(side * _attack.ground_wave_offset, 0.0)
		player.get_parent().add_child(wave)
	if _attack.ground_wave_shake.x > 0.0:
		EventBus.screen_shake_requested.emit(_attack.ground_wave_shake.x, _attack.ground_wave_shake.y)
