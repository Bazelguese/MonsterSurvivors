class_name TamerPieceData
extends Resource
## Un pezzo di quello che indossa il domatore in 3D: una testa, un paio di mani o un vestito. Va con
## tutti gli altri. Lo scrive tools/tamer_wardrobe.py in data/tamer/pieces/.

enum Slot { HEAD, HANDS, DRESS }

@export var slot: Slot = Slot.HEAD
@export var title: String = ""
@export var model: PackedScene
@export var cloth: Texture2D
## Solo per un vestito: dietro non ha lo spacco, le due falde sono una stoffa sola fino all'orlo.
@export var closed_back: bool = false
