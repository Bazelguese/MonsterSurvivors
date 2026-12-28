class_name WardrobeShot
extends LakeShot
## Un'inquadratura del guardaroba: come quelle del lago (i punti si contano dal domatore), e in più come sta lui.

## Dove è voltato (0 = verso chi guarda dalla via, in senso antiorario) e in che posa sta.
@export_range(-180.0, 180.0, 1.0, "degrees") var turn: float = 0.0
@export var pose: StringName = &"idle"
## Se ogni tanto fa un giro su sé stesso, perché si veda dietro.
@export var spins: bool = false
## Con un cappello alto la telecamera si tira indietro: di quanto per ogni unità in più.
@export_range(0.0, 4.0, 0.05) var hat_room: float = 1.0
## Conta solo la testa, non quello che spunta dalla schiena.
@export var only_head: bool = false
