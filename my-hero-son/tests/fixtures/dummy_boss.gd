class_name DummyBoss
extends Boss

## Chefe falso só para testar arenas com vários chefes: começa a luta ao
## nascer e, ao morrer, termina a derrota na hora. Guarda se o parceiro caiu.

var partner_defeated_called: bool = false


func _ready() -> void:
	super._ready()
	begin_fight()


func on_partner_defeated() -> void:
	partner_defeated_called = true


func _on_died() -> void:
	finish_defeat()
