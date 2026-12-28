class_name HubTree
extends Resource
## Un albero della conca (i modelli sono quelli di art/trees). Senza quota sta sul terreno.

@export var model: PackedScene
@export var cloth: Texture2D
@export var at: Vector3 = Vector3.ZERO
@export var on_ground: bool = true
@export var size: float = 1.0
@export var turn: float = 0.0
