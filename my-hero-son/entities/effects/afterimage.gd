class_name Afterimage
extends Sprite2D

## Cópia parada de um quadro do herói (rastro do dash e do rasante).
## Fica no lugar onde nasceu e some em degraus (fica mais "pixel art" que
## um sumiço suave). Quem cria chama `setup()` antes de pôr na árvore.

const SHADER: Shader = preload("res://entities/effects/afterimage.gdshader")

## Tempo (s) até sumir.
@export var lifetime: float = 0.18
## Transparência inicial.
@export_range(0.0, 1.0) var start_alpha: float = 0.55
## Quantos degraus de transparência até sumir.
@export var fade_steps: int = 3

var _elapsed: float = 0.0


## Copia o quadro atual de um AnimatedSprite2D e pinta com a cor do rastro.
## (A posição no mundo quem define é quem cria, depois de pôr na árvore.)
func setup(source: AnimatedSprite2D, color: Color) -> void:
	texture = source.sprite_frames.get_frame_texture(source.animation, source.frame)
	flip_h = source.flip_h
	offset = source.offset
	scale = source.scale
	texture_filter = source.texture_filter
	centered = source.centered
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter(&"tint", color)
	material = shader_material
	modulate.a = start_alpha


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	var remaining: float = 1.0 - _elapsed / lifetime
	var step: float = ceilf(remaining * fade_steps) / fade_steps
	modulate.a = start_alpha * step
