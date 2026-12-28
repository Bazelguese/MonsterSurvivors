class_name HubCreature
extends Resource
## Una creatura che sta nella conca, ferma a respirare.

@export var monster: MonsterData
@export var at: Vector2 = Vector2.ZERO
@export var high: float = 0.0
@export var tall: float = 1.0
@export var mirrored: bool = false
