class_name DrillShot
extends Projectile

## Broca giratória lançada pela Forma Rinoceronte: lenta, atravessa
## inimigos (`pierce`) e quebra bloco rachado que aceite a tag
## `break_ability` (o mesmo bloco que a investida quebra).

## Tag de habilidade que a broca usa para quebrar blocos.
@export var break_ability: StringName = &"break_blocks"


func _on_body_entered(body: Node2D) -> void:
	var block: BreakableBlock = body as BreakableBlock
	if block and block.can_break_with(break_ability):
		block.shatter()
	super(body)
