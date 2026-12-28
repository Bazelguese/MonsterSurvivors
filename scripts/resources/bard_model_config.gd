class_name BardModelConfig
extends Resource
## Come si vede la Bardatura, la bestia da sella (BardModel): la luce che le scorre dentro. Il ferro prende la
## luce del domatore (light).

@export var light: TamerModelConfig

@export_group("La luce dentro")
## Quanto in fretta scorre verso la coda, e quante onde ci sono lungo il corpo.
@export var flow_speed: float = 0.55
@export var flow_waves: float = 3.0
## Quanto si vedono le onde, e quanto la luce respira.
@export_range(0.0, 1.0) var flow_strength: float = 0.24
@export_range(0.0, 1.0) var breath: float = 0.06
@export var breath_seconds: float = 2.6
## Quanto l'orlo è più chiaro del mezzo.
@export_range(0.0, 1.0) var rim: float = 0.22
## Quanto si accende a slancio pieno.
@export_range(0.0, 1.0) var full_glow: float = 0.18

@export_group("Il domatore in sella")
## Quanto è grande (oggi sui mostri è 0,7) e di quanto affonda nel cuoio.
@export var rider_size: float = 1.0
@export var rider_sinks: float = 0.02
