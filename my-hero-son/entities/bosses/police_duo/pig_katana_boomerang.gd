class_name PigKatanaBoomerang
extends Node2D

## Katana bumerangue do Porco samurai: a 2ª katana (a das costas) voa
## girando para a frente, para perto da parede ou no fim do alcance, gira
## parada um instante e VOLTA para a mão dele, acertando o herói de novo no
## caminho de volta. Quando chega na mão avisa (`caught`) e some.
## Ataque de chefe: a área de dano fica na camada enemy_hitbox e só acerta o
## herói (player_hurtbox); não acerta o macaco nem abre a tranca dos reféns.
## Fica no grupo dos projéteis do chefe (`Boss.add_projectile`): some na
## derrota dele. Se o dono sumir, some também.

## Voltou para a mão do dono.
signal caught

enum Phase { OUT, HANG, BACK }

## Passo do giro (22,5°) quando gira a katana sozinha (sem a faixa).
const ROTATION_STEP: float = PI / 8.0
## Distância (px) da mão em que ela conta como pega.
const CATCH_DISTANCE: float = 14.0
## Segurança: tempo máximo (s) no ar.
const MAX_LIFETIME: float = 6.0
## Rastro vermelho de faíscas enquanto gira.
const TRAIL_COLOR: Color = Color(1.0, 0.35, 0.3)

## O chefe que arremessou (para onde ela volta).
var thrower: BossSamuraiPig
## 1 = direita, -1 = esquerda.
var direction: int = 1
var damage: int = 2
## Velocidade de ida e de volta (px/s).
var speed: float = 330.0
var return_speed: float = 360.0
## Alcance máximo (px) e folga da parede (px) para virar antes dela.
var max_range: float = 400.0
var wall_margin: float = 28.0
## Tempo (s) girando parada antes de voltar.
var hang_time: float = 0.18
## Linha (y no mundo) em que ela voa; logo depois de sair da mão desce até
## ela a `drop_speed` px/s. NAN = voa na altura em que saiu.
var flight_y: float = NAN
var drop_speed: float = 260.0
## Ponto da mão do dono (olhando para a direita, em relação aos pés).
var catch_point: Vector2 = Vector2(30, -40)
## Voltas por segundo do giro.
var turns_per_second: float = 5.0
## Faixa de quadros da katana girando (vazio = gira `katana_texture`).
var spin_texture: Texture2D
var katana_texture: Texture2D

var _phase: Phase = Phase.OUT
var _start_x: float = 0.0
var _timer: float = 0.0
var _life: float = 0.0
var _angle: float = 0.0

@onready var hitbox: HitboxComponent = $Hitbox
@onready var _sprite: Sprite2D = $Sprite
@onready var _trail: CPUParticles2D = $Trail


func _ready() -> void:
	_start_x = global_position.x
	hitbox.damage = damage
	hitbox.active = true
	if spin_texture:
		_sprite.texture = spin_texture
		_sprite.hframes = maxi(spin_texture.get_width() / maxi(spin_texture.get_height(), 1), 1)
	elif katana_texture:
		_sprite.texture = katana_texture
		_sprite.hframes = 1
	_sprite.flip_h = direction < 0
	_trail.color = TRAIL_COLOR


func _physics_process(delta: float) -> void:
	if not is_instance_valid(thrower) or thrower.health.is_dead():
		queue_free()
		return
	_life += delta
	if _life >= MAX_LIFETIME:
		queue_free()
		return
	_spin(delta)
	match _phase:
		Phase.OUT:
			global_position.x += direction * speed * delta
			if not is_nan(flight_y):
				global_position.y = move_toward(global_position.y, flight_y, drop_speed * delta)
			if absf(global_position.x - _start_x) >= max_range or _wall_ahead():
				_phase = Phase.HANG
				_timer = hang_time
		Phase.HANG:
			_timer -= delta
			if _timer <= 0.0:
				_turn_back()
		Phase.BACK:
			var goal: Vector2 = thrower.to_world_point(catch_point)
			var to_goal: Vector2 = goal - global_position
			var step: float = return_speed * delta
			if to_goal.length() <= maxf(CATCH_DISTANCE, step):
				caught.emit()
				queue_free()
				return
			global_position += to_goal.normalized() * step


## Está voltando para a mão.
func is_returning() -> bool:
	return _phase == Phase.BACK


## Começa a volta: acerta de novo quem já levou na ida.
func _turn_back() -> void:
	_phase = Phase.BACK
	hitbox.reset_hits()


## Parede (camada world) logo à frente?
func _wall_ahead() -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + Vector2(direction * wall_margin, 0.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Gira a katana: com a faixa, troca o quadro pelo ângulo; sem ela, gira o
## desenho em passos de 22,5° (robótico, sem borrar o pixel art).
func _spin(delta: float) -> void:
	_angle = fposmod(_angle + TAU * turns_per_second * delta * direction, TAU)
	if _sprite.hframes > 1:
		var turn: float = _angle if direction > 0 else TAU - _angle
		_sprite.frame = int(turn / TAU * _sprite.hframes) % _sprite.hframes
	else:
		_sprite.rotation = snappedf(_angle, ROTATION_STEP)
