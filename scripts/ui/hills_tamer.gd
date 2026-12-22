class_name HillsTamer
extends FreeCameraTamer
## PROVA delle colline (passo T3): il domatore cammina sul rilievo e non sale
## le pareti. La velocità è la stessa in salita e in discesa.

@export var terrain: HillsTerrain


func _process(delta: float) -> void:
	super(delta)
	var at: Vector2 = Vector2(global_position.x, global_position.z)
	var free: Vector2 = terrain.keep_out(at)
	var next: Vector3 = Vector3(free.x, terrain.height_at(free), free.y)
	if next != global_position:
		global_position = next
		position_changed.emit(next)
