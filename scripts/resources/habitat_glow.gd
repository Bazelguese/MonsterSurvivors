class_name HabitatGlow
extends Resource
## Un chiarore, un fascio di luce o un banco di nuvole: un foglio sfumato fermo nell'aria.

@export var at: Vector3 = Vector3.ZERO
@export var size: Vector2 = Vector2.ONE
@export var color: Color = Color.WHITE
## Un fascio che scende, invece di uno sbuffo tondo.
@export var is_shaft: bool = false
@export var tilt_degrees: float = 0.0
