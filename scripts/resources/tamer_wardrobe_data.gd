class_name TamerWardrobeData
extends Resource
## Il guardaroba del domatore: il corpo che indossa tutto (collo, sciarpa, ossa e movimenti), i colori
## della sciarpa e i set. Lo scrive tools/tamer_wardrobe.py in data/tamer/wardrobe.tres.

@export var body: PackedScene
@export var scarves: Array[Texture2D] = []
@export var sets: Array[TamerSetData] = []
