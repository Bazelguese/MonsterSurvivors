class_name HabitatLight
extends Resource
## Una luce di un habitat. Con aim è un faro che guarda lì, senza è una lampada.

@export var at: Vector3 = Vector3.ZERO
@export var color: Color = Color.WHITE
@export var energy: float = 1.0
@export var reach: float = 6.0
@export var has_shadow: bool = false
@export var is_beam: bool = false
@export var aim: Vector3 = Vector3.ZERO
@export_range(1.0, 89.0, 1.0, "degrees") var angle: float = 25.0
