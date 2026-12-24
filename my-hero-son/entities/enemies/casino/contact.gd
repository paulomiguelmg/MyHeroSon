extends HitboxComponent

## A arma tem prioridade quando o golpe e o corpo acertam no mesmo passo.
func _ready() -> void:
	super._ready()
	continuous = true
	setup_contact(damage)
