class_name HubTones
extends Resource
## Come prende luce il domatore in un posto dell'hub: i suoi tre toni e il filo chiaro sul bordo.

@export var dark: Color = Color.WHITE
@export var middle: Color = Color.WHITE
@export var light: Color = Color.WHITE
@export var rim: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var rim_strength: float = 0.0
