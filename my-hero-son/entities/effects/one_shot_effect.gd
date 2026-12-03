class_name OneShotEffect
extends AnimatedSprite2D

## Efeito visual que toca uma animação uma vez e some sozinho
## (clarão do canhão, faísca de impacto, arco do golpe...).
## A arte olha para a direita; `face(-1)` espelha.


func _ready() -> void:
	animation_finished.connect(queue_free)
	play(animation)


## Vira o efeito para a direção pedida (1 = direita, -1 = esquerda).
func face(direction: int) -> void:
	flip_h = direction < 0
