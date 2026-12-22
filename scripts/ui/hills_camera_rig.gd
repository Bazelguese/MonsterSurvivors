class_name HillsCameraRig
extends FreeCameraRig
## PROVA delle colline (passo T3): la telecamera libera, che in più segue con
## dolcezza la quota del domatore e non entra mai nel terreno.

@export var terrain: HillsTerrain

var _lift: float = 0.0


func _process(delta: float) -> void:
	_lift = lerpf(_lift, terrain.height_at(_tamer), 1.0 - exp(-terrain.config.height_follow * delta))
	super(delta)


func _apply() -> void:
	super()
	if not terrain.is_node_ready():
		return
	global_position.y += _lift
	global_position.y = maxf(global_position.y, terrain.height_at(Vector2(global_position.x, global_position.z)) + terrain.config.ground_margin)
