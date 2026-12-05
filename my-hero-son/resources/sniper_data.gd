class_name SniperData
extends Resource

## Rifle de precisão de uma Forma (ex.: Forma Girafa).
## Segurar o tiro mostra a mira laser; cima/baixo mudam o ângulo; soltar
## dispara um tiro rápido que atravessa inimigos e vai longe.
## A Forma que tem um SniperData usa o rifle no lugar do canhão do braço.

@export var shot_scene: PackedScene
@export var damage: int = 4
## Velocidade do tiro (px/s) e quanto tempo (s) ele vive.
@export var shot_speed: float = 900.0
@export var shot_lifetime: float = 1.0
## Espera (s) entre um tiro e o próximo (o rifle é lento).
@export var cooldown: float = 0.6
## Ângulo máximo da mira para cima ou para baixo (graus).
@export_range(0.0, 89.0) var max_aim_angle: float = 45.0
## Quão rápido (graus por segundo) a mira gira segurando cima/baixo.
@export var aim_turn_speed: float = 90.0
## Comprimento máximo da mira laser (px). Ela para na primeira parede.
@export var laser_length: float = 700.0
@export var laser_color: Color = Color(1.0, 0.75, 0.2, 0.6)
@export var laser_width: float = 1.0
## Saída do tiro em relação aos pés (olhando para a direita).
@export var muzzle_offset: Vector2 = Vector2(18.0, -38.0)
