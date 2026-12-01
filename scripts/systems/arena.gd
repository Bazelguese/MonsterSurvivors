class_name Arena
extends MeshInstance3D
## Il pavimento dell'arena: un piano grande quanto dice ArenaConfig.

@export var config: ArenaConfig


func _ready() -> void:
	var plane: PlaneMesh = mesh as PlaneMesh
	plane.size = Vector2(config.size, config.size)
