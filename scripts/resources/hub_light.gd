class_name HubLight
extends Resource
## Una luce vera dentro l'hub (le altre sono cotte nel tessuto). flicker = quanto trema, come un fuoco.

@export var at: Vector3 = Vector3.ZERO
@export var color: Color = Color.WHITE
@export var energy: float = 1.0
@export var reach: float = 5.0
@export_range(0.0, 1.0, 0.01) var flicker: float = 0.0
