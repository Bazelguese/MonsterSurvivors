class_name SpriteEyes
extends Resource
## Dove sono gli occhi in uno sprite: servono alla corruzione, che sui nemici
## li fa sempre rossi (deciso da Davide il 2026-12-03). I valori veri sono in
## data/config/eyes.tres.

@export var sprite: Texture2D
## Un occhio per voce: x e y = centro in coordinate dello sprite (da 0 a 1,
## x verso destra e y verso il basso, sul disegno com'è nel file, non
## specchiato), z = raggio (stessa scala).
@export var eyes: PackedVector3Array = PackedVector3Array()
## Dubbi su questo sprite (per esempio occhi chiusi o nascosti), da far vedere a Davide.
@export var note: String = ""
