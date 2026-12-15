class_name BusterData
extends Resource

## Tiro do braço de uma Forma (ex.: grito sônico da Forma Morcego).
## Sem este recurso na FormData, o BusterComponent usa o canhão padrão do
## Miguel (os valores exportados nele). Os níveis são 0 = normal,
## 1 = carga média e 2 = carga máxima.

## Cena do tiro (um Projectile com Hitbox e um AnimatedSprite2D "Visual"
## com as animações small, medium e large).
@export var shot_scene: PackedScene
## Clarão na boca a cada tiro (opcional).
@export var muzzle_flash_scene: PackedScene
## Quantos tiros normais podem estar na tela ao mesmo tempo.
@export var max_small_shots: int = 3
## Tempo mínimo (s) entre dois tiros normais (0 = sem espera).
@export var fire_cooldown: float = 0.0

@export_group("Carga")
@export var charge_level_1_time: float = 0.45
@export var charge_level_2_time: float = 1.2
## Cores da carga: começando, nível 1 e nível 2.
@export var charge_colors: Array[Color] = [Color(0.95, 0.15, 0.2), Color(1.0, 0.55, 0.15), Color(1.0, 0.95, 0.9)]

@export_group("Tiros por nível (0 = normal, 1 = médio, 2 = grande)")
@export var shot_damage: Array[int] = [1, 2, 4]
@export var shot_size: Array[Vector2] = [Vector2(8, 6), Vector2(14, 10), Vector2(24, 18)]
@export var shot_speed: Array[float] = [360.0, 380.0, 400.0]
## Quantos tiros saem de uma vez em cada nível (mais de 1 = leque).
@export var shot_count: Array[int] = [1, 1, 1]
## Abertura total do leque (graus) em cada nível.
@export var shot_spread: Array[float] = [0.0, 0.0, 0.0]
## A partir deste nível o tiro atravessa os alvos (2 = só o grande).
@export_range(0, 2) var pierce_level: int = 2
## Som de cada nível de tiro (ids do Audio). Uma Forma pode trocar.
@export var shot_sounds: Array[StringName] = [&"shoot_small", &"shoot_medium", &"shoot_large"]

@export_group("Revoada (carga máxima)")
## Se preenchido, a carga máxima solta esta cena várias vezes em leque
## (ex.: morceguinhos) no lugar do tiro grande.
@export var swarm_scene: PackedScene
@export var swarm_count: int = 5
## Abertura total do leque (graus).
@export var swarm_spread: float = 60.0
