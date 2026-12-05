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
## A mira anda em passos deste tamanho (graus), um para cada quadro do rifle girado.
@export var aim_step: float = 15.0
## Comprimento máximo da mira laser (px). Ela para na primeira parede.
@export var laser_length: float = 700.0
@export var laser_color: Color = Color(1.0, 0.75, 0.2, 0.6)
@export var laser_width: float = 1.0
## Saída do tiro em relação aos pés (olhando para a direita, rifle reto).
## Com `rifle_texture`, ela gira em volta de `rifle_pivot` junto com a mira.
@export var muzzle_offset: Vector2 = Vector2(18.0, -38.0)

@export_group("Rifle na mão")
## Faixa com o rifle girado (de -max_aim_angle a +max_aim_angle, a cada aim_step).
## Cada quadro é quadrado e a mão (ponto de giro) fica no centro. Vazio = sem rifle desenhado.
@export var rifle_texture: Texture2D
## Ponto de giro (a mão no cabo) em relação aos pés, olhando para a direita.
@export var rifle_pivot: Vector2 = Vector2.ZERO
## Tempo (s) para o rifle se materializar na mão e para sumir.
@export var materialize_time: float = 0.12
## Depois do tiro, o rifle fica na mão por este tempo (s) antes de sumir.
@export var hold_time: float = 0.35
