class_name HubMood
extends Resource
## Un'ora della conca dell'hub: cielo, sole, foschia, e quanto si scuriscono le cose che non prendono luce.

@export_group("Cielo")
@export var low: Color = Color.WHITE
@export var middle: Color = Color.WHITE
@export var high: Color = Color.WHITE
@export var cloud: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var cover: float = 0.5
@export_range(0.0, 1.0, 0.01) var stars: float = 0.0
## Dove sta la luna (zero = non c'è).
@export var moon: Vector3 = Vector3.ZERO

@export_group("Luce")
@export var sun_from: Vector3 = Vector3.UP
@export var sun_color: Color = Color.WHITE
@export var sun_energy: float = 1.0
@export var ambient: Color = Color.WHITE
@export var ambient_energy: float = 1.0
@export var fog: Color = Color.WHITE
@export_range(0.0, 0.1, 0.001) var fog_density: float = 0.0
## Quanto si accendono finestre e neon della cabina: energia e fin dove arrivano.
@export var windows: Vector2 = Vector2.ONE
@export var neon: Vector2 = Vector2.ONE

@export_group("Quello che non prende luce")
@export_range(0.0, 2.0, 0.01) var water: float = 1.0
@export_range(0.0, 2.0, 0.01) var fall: float = 1.0
@export_range(0.0, 2.0, 0.01) var cabin_shine: float = 1.0
@export_range(0.0, 2.0, 0.01) var cabin_lift: float = 1.0
@export var leaves: Color = Color.WHITE
@export var creatures: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var spray: float = 0.2
@export var tamer: HubTones
