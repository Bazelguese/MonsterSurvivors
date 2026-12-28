class_name GearWardrobeData
extends Resource
## Tutti i pezzi di equipaggiamento del domatore, col corpo base che li indossa e i colori della sciarpa.
## Lo scrive tools/gear_bake.py in data/tamer/gear_wardrobe.tres.

@export var body: GearPieceData
@export var scarf: GearPieceData
@export var scarves: Array[Texture2D] = []
@export var pieces: Array[GearPieceData] = []


## I pezzi che possono stare in un posto.
func of_slot(slot: int) -> Array[GearPieceData]:
	return pieces.filter(func(piece: GearPieceData) -> bool: return piece.slot == slot)


## Il pezzo di un set per un posto; null se quel set non ce l'ha.
func piece(family: StringName, slot: int) -> GearPieceData:
	for one: GearPieceData in pieces:
		if one.slot == slot and one.family == family:
			return one
	return null
