class_name WardrobeShot
extends LakeShot
## Un'inquadratura del guardaroba: come quelle del lago (i punti si contano dal domatore), e in più come sta lui
## e quanto è grande il pezzo che si sceglie.

## Dove è voltato (0 = verso chi guarda dalla via, in senso antiorario) e in che posa sta.
@export_range(-180.0, 180.0, 1.0, "degrees") var turn: float = 0.0
@export var pose: StringName = &"idle"
## Se ogni tanto fa un giro su sé stesso, perché si veda dietro.
@export var spins: bool = false
## Quanto dello spazio libero riempie il pezzo che si guarda (0-1), e fin dove si può stringere o allargare. Dove
## guardare e con che lente lo trova WardrobeFraming: qui contano solo eye_from ed eye_to (look e fov no).
@export_range(0.2, 1.0, 0.01) var fill: float = 0.9
@export_range(10.0, 90.0, 0.5, "degrees") var narrowest: float = 20.0
@export_range(10.0, 90.0, 0.5, "degrees") var widest: float = 62.0
