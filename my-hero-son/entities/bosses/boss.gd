class_name Boss
extends CharacterBody2D

## Base de todos os chefes: o que todo chefe tem igual (vida, alvo, lado
## para onde olha, fúria, apresentação na HUD e vitória). Cada chefe
## (BossTiger, BossGiraffe...) herda daqui e cuida do próprio corpo e ataques.
## A BossArena só conversa com esta parte comum.
## Também cuida do "suco" comum: piscar branco e tremer ao levar dano,
## brilho de aviso de ataque, tremor de tela e a derrota com explosões.
## Contato leve apenas nos deslocamentos que chamam set_moving_contact.
## Investidas, botes e rasantes usam set_body_attack e o impacto normal.

## Derrotado (depois da animação de morte).
signal defeated

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Grupo dos projéteis e ondas dos chefes (somem quando o chefe é derrotado,
## para nada acertar o herói durante a vitória).
const PROJECTILE_GROUP: StringName = &"boss_projectile"
## Meta com o chefe dono de cada projétil (ver `add_projectile`).
const PROJECTILE_OWNER_META: StringName = &"boss_owner"
const EXPLOSION_SCENE: PackedScene = preload("res://entities/effects/explosion.tscn")
## Sons comuns dos chefes: dano, aviso de ataque (com o brilho), rugido no
## começo da luta e a explosão final da derrota.
const HIT_SOUND: StringName = &"boss_hit"
const WARN_SOUND: StringName = &"boss_warn"
const ROAR_SOUND: StringName = &"boss_roar"
const FINAL_EXPLOSION_SOUND: StringName = &"boss_explode"

@export var boss_id: StringName = &""
@export var display_name: String = ""
## Forma que o herói ganha ao vencer (vazio = nenhuma ainda).
@export var reward_form: FormData
## Grava a derrota no GameState ao cair. Falso em lutas com vários chefes:
## aí a arena grava todos juntos, só quando o último cai (morrer no meio
## da luta recomeça com todos vivos).
@export var persist_defeat: bool = true
## Mostra o nome do estado em cima do chefe (só para depurar).
@export var show_state_label: bool = false

@export_group("Física")
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 600.0

@export_group("Fúria")
## Abaixo desta fração da vida, fica furioso.
@export_range(0.0, 1.0) var enrage_health_ratio: float = 0.5
@export var enraged_speed_multiplier: float = 1.25

@export_group("Contato")
## Dano durante deslocamentos normais, fora dos ataques.
@export var contact_damage: int = 1

@export_group("Impacto")
## Tremida (px) do desenho ao levar dano e quanto tempo (s) dura.
@export var hit_shake_distance: float = 2.0
@export var hit_shake_time: float = 0.1
## Tranco do golpe corpo a corpo: o chefe não sai do lugar (mudaria a
## luta), só o desenho pula para trás e volta. Px de tranco por px/s de
## empurrão do golpe, limite (px) e duração (s).
@export var hit_recoil_per_speed: float = 0.02
@export var hit_recoil_max: float = 7.0
@export var hit_recoil_time: float = 0.1

@export_group("Derrota")
## Tempo (s) piscando e soltando explosões antes de sumir.
@export var defeat_time: float = 1.8
## Uma explosão pequena a cada tantos segundos.
@export var defeat_explosion_interval: float = 0.12
## Ritmo (s) do pisca-pisca branco.
@export var defeat_blink_time: float = 0.06
## Tempo (s) sumindo (transparente) depois da explosão final.
@export var defeat_fade_time: float = 0.45
## Onde as explosões aparecem (em volta da origem, olhando para a direita).
@export var defeat_area: Rect2 = Rect2(-32, -96, 64, 88)
## Tamanho (px) das explosões pequenas e da final.
@export var defeat_explosion_radius: float = 14.0
@export var defeat_final_radius: float = 34.0
## Tremor de tela durante a derrota (força em px e duração em s, a final).
@export var defeat_shake_strength: float = 2.0
@export var defeat_final_shake_strength: float = 6.0

## 1 = direita, -1 = esquerda.
var facing: int = -1
## Quem o chefe persegue (a arena preenche).
var target: Player
## Último ataque e quantas vezes seguidas foi usado (evita repetir demais).
var last_attack: StringName = &""
var repeat_count: int = 0
## O que pisca branco ao levar dano (o chefe filho preenche).
var flash_target: CanvasItem
## O que treme ao levar dano e some na derrota (o "Visual" do chefe filho).
var shake_target: Node2D
## Área de dano do corpo (o chefe filho preenche com `setup_body_hitbox`).
var body_hitbox: HitboxComponent

var _shake_timer: float = 0.0
var _shake_strength: float = 0.0
var _shake_base: Vector2 = Vector2.ZERO
var _recoil_timer: float = 0.0
var _recoil_offset: Vector2 = Vector2.ZERO
var _defeat_timer: float = 0.0
var _defeat_explosion_timer: float = 0.0
var _defeat_fade_timer: float = 0.0
var _defeat_fading: bool = false

@onready var health: HealthComponent = $HealthComponent


func _ready() -> void:
	# O dano do chefe soa aqui (boss_hit); a hurtbox só toca o som do golpe
	# (ex.: a lâmina acertando), se ele tiver um.
	for hurtbox: Node in find_children("*", "HurtboxComponent"):
		(hurtbox as HurtboxComponent).hit_sound = &""
	health.damaged.connect(_on_damaged)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)


func _process(delta: float) -> void:
	if shake_target == null or not _is_visual_moving():
		return
	_shake_timer = maxf(_shake_timer - delta, 0.0)
	_recoil_timer = maxf(_recoil_timer - delta, 0.0)
	var offset := Vector2.ZERO
	if _shake_timer > 0.0:
		offset += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_strength
	if _recoil_timer > 0.0:
		# volta em linha reta até o lugar
		offset += _recoil_offset * (_recoil_timer / hit_recoil_time)
	shake_target.position = _shake_base + offset.round()


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func is_enraged() -> bool:
	return health.current_health <= int(health.max_health * enrage_health_ratio)


func get_speed_multiplier() -> float:
	return enraged_speed_multiplier if is_enraged() else 1.0


## Vira o chefe. Os filhos sobrescrevem para espelhar o visual (chamando super).
func set_facing(direction: int) -> void:
	if direction != 0:
		facing = direction


func face_target() -> void:
	if target:
		set_facing(int(signf(target.global_position.x - global_position.x)))


func distance_to_target() -> float:
	if target == null:
		return INF
	return absf(target.global_position.x - global_position.x)


## Sorteia o próximo ataque sem repetir o mesmo mais que `max_repeats` vezes.
func pick_attack(options: Array[StringName], max_repeats: int) -> StringName:
	var choice: StringName = options.pick_random()
	if choice == last_attack and repeat_count >= max_repeats:
		var others: Array[StringName] = options.filter(func(o: StringName) -> bool: return o != choice)
		if not others.is_empty():
			choice = others.pick_random()
	if choice == last_attack:
		repeat_count += 1
	else:
		last_attack = choice
		repeat_count = 1
	return choice


## O corpo começa inofensivo. A apresentação e a derrota também desligam a área.
func setup_body_hitbox(hitbox: HitboxComponent) -> void:
	body_hitbox = hitbox
	set_body_attack(0)


## Cada estado de locomoção desliga o contato ao sair, inclusive ao ser interrompido.
func set_moving_contact(moving: bool) -> void:
	if body_hitbox == null or body_hitbox.body_contact == moving:
		return
	if moving:
		body_hitbox.setup_contact(contact_damage)
	else:
		set_body_attack(0)


func set_body_attack(damage: int) -> void:
	if body_hitbox:
		body_hitbox.body_contact = false
		body_hitbox.process_physics_priority = 0
		body_hitbox.damage = damage


## O corpo está machucando agora?
func is_body_harmful() -> bool:
	return body_hitbox != null and body_hitbox.active and body_hitbox.damage > 0


## Golpe corpo a corpo do herói (o MeleeComponent chama). O chefe não é
## empurrado de verdade: só o desenho dá um tranco para o lado do empurrão.
func apply_knockback(push_velocity: Vector2) -> void:
	if shake_target == null or push_velocity.x == 0.0:
		return
	var distance: float = minf(absf(push_velocity.x) * hit_recoil_per_speed, hit_recoil_max)
	_capture_visual_base()
	_recoil_offset = Vector2(signf(push_velocity.x) * distance, 0.0)
	_recoil_timer = hit_recoil_time


## Faz o desenho do chefe tremer (`strength` px por `duration` s).
func shake(strength: float, duration: float) -> void:
	if shake_target == null:
		return
	_capture_visual_base()
	_shake_strength = maxf(strength, _shake_strength if _shake_timer > 0.0 else 0.0)
	_shake_timer = maxf(duration, _shake_timer)


## Pede um tremor de tela (impactos fortes). Só funciona se o EventBus
## tiver o sinal `screen_shake_requested` (criado pela câmera do jogo).
func request_screen_shake(strength: float, duration: float) -> void:
	if EventBus.has_signal(&"screen_shake_requested"):
		EventBus.emit_signal(&"screen_shake_requested", strength, duration)


## Ponto do chefe (olhando para a direita) convertido para o mundo,
## espelhando conforme o lado para onde ele olha.
func to_world_point(local_point: Vector2) -> Vector2:
	return global_position + Vector2(local_point.x * facing, local_point.y)


## Brilho de aviso ("vai atacar daqui") num ponto do chefe, com o som de
## aviso (`with_sound` falso para brilhos que não são ataque, como as
## estrelinhas de tontura).
func spawn_glint(local_point: Vector2, color: Color, with_sound: bool = true) -> void:
	var glint: BossGlint = BossGlint.create(color)
	glint.global_position = to_world_point(local_point)
	get_parent().add_child(glint)
	if with_sound:
		Audio.play(WARN_SOUND, glint.global_position)


## Faíscas que espirram de `point` (mundo) na direção pedida.
func spawn_sparks(point: Vector2, direction: Vector2, spark_color: Color, amount: int = 10) -> void:
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = amount
	sparks.lifetime = 0.35
	sparks.direction = direction
	sparks.spread = 45.0
	sparks.initial_velocity_min = 90.0
	sparks.initial_velocity_max = 200.0
	sparks.gravity = Vector2(0.0, 420.0)
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	sparks.color = spark_color
	sparks.z_index = 6
	sparks.global_position = point
	sparks.finished.connect(sparks.queue_free)
	get_parent().add_child(sparks)
	sparks.emitting = true


## Põe um projétil/onda do chefe na cena (no grupo que some na derrota),
## marcado com o dono (numa luta em dupla, cada chefe limpa só os seus).
func add_projectile(projectile: Node2D) -> void:
	projectile.add_to_group(PROJECTILE_GROUP)
	projectile.set_meta(PROJECTILE_OWNER_META, self)
	get_parent().add_child(projectile)


## Apaga os projéteis deste chefe e os sem dono (postos no grupo direto,
## como as sementes das cuspidoras da Planta-mãe). Os de outro chefe ficam.
func clear_projectiles() -> void:
	for projectile: Node in get_tree().get_nodes_in_group(PROJECTILE_GROUP):
		var owner_boss: Variant = null
		if projectile.has_meta(PROJECTILE_OWNER_META):
			owner_boss = projectile.get_meta(PROJECTILE_OWNER_META)
		if owner_boss == null or not is_instance_valid(owner_boss) or owner_boss == self:
			projectile.queue_free()


## Começa a animação de derrota (o estado de morte chama).
func begin_defeat() -> void:
	clear_projectiles()
	_defeat_timer = defeat_time
	_defeat_explosion_timer = 0.0
	_defeat_fading = false
	shake(1.0, defeat_time)
	request_screen_shake(defeat_shake_strength, defeat_time)


## Avança a derrota: pisca branco soltando explosões, explosão final e
## some. Devolve true quando terminou (aí o estado chama finish_defeat).
func update_defeat(delta: float) -> bool:
	if _defeat_fading:
		_defeat_fade_timer -= delta
		if shake_target:
			shake_target.modulate.a = clampf(_defeat_fade_timer / defeat_fade_time, 0.0, 1.0)
		return _defeat_fade_timer <= 0.0
	_defeat_timer -= delta
	_defeat_explosion_timer -= delta
	if _defeat_explosion_timer <= 0.0:
		_defeat_explosion_timer = defeat_explosion_interval
		var point := Vector2(
			randf_range(defeat_area.position.x, defeat_area.end.x),
			randf_range(defeat_area.position.y, defeat_area.end.y))
		_spawn_explosion(to_world_point(point), defeat_explosion_radius * randf_range(0.7, 1.3))
	if flash_target:
		var lit: bool = int(_defeat_timer / defeat_blink_time) % 2 == 0
		flash_target.modulate = HIT_FLASH_COLOR if lit else Color.WHITE
	if _defeat_timer <= 0.0:
		_defeat_fading = true
		_defeat_fade_timer = defeat_fade_time
		if flash_target:
			flash_target.modulate = HIT_FLASH_COLOR
		_spawn_explosion(to_world_point(defeat_area.get_center()), defeat_final_radius, FINAL_EXPLOSION_SOUND)
		shake(3.0, defeat_fade_time)
		request_screen_shake(defeat_final_shake_strength, 0.4)
	return false


func is_defeat_fading() -> bool:
	return _defeat_fading


func begin_fight() -> void:
	EventBus.boss_fight_started.emit(boss_id, display_name, health.max_health)
	Audio.play(ROAR_SOUND)


## Chamado pelo estado de morte ao fim da animação.
func finish_defeat() -> void:
	if persist_defeat:
		GameState.mark_boss_defeated(boss_id)
		GameState.unlock_form(reward_form)
	EventBus.boss_defeated.emit(boss_id)
	defeated.emit()
	queue_free()


## Outro chefe da mesma luta caiu (a arena avisa os que continuam vivos).
## Os filhos sobrescrevem para reagir (fúria, mudar de ataque...).
func on_partner_defeated() -> void:
	pass


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	shake(hit_shake_distance, hit_shake_time)
	if not health.is_dead():
		Audio.play(HIT_SOUND, global_position)
	if flash_target == null or health.is_dead():
		return
	flash_target.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(flash_target, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _is_visual_moving() -> bool:
	return _shake_timer > 0.0 or _recoil_timer > 0.0


## Guarda onde o desenho fica parado (só quando nada o está mexendo).
func _capture_visual_base() -> void:
	if not _is_visual_moving():
		_shake_base = shake_target.position


## `sound` vazio = o som padrão da explosão (pequena).
func _spawn_explosion(point: Vector2, radius: float, sound: StringName = &"") -> void:
	var explosion: Explosion = EXPLOSION_SCENE.instantiate() as Explosion
	explosion.max_radius = radius
	if sound != &"":
		explosion.sound = sound
	explosion.global_position = point
	get_parent().add_child(explosion)


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.boss_health_changed.emit(boss_id, current, maximum)


## Os filhos sobrescrevem para entrar no estado de morte.
func _on_died() -> void:
	pass
