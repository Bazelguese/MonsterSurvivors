class_name GearWardrobeData
extends Resource
## Tutti i pezzi di equipaggiamento del domatore, col corpo base che li indossa e i colori della sciarpa.
## Lo scrive tools/gear_bake.py in data/tamer/gear_wardrobe.tres.

@export var body: GearPieceData
@export var scarf: GearPieceData
@export var scarves: Array[Texture2D] = []
@export var pieces: Array[GearPieceData] = []
## I set, coi vestiti delle classi per primi: nomi, frasi, ritratti (tools/gear_pictures.py).
@export var sets: Array[GearSetData] = []


## I pezzi che possono stare in un posto.
func of_slot(slot: int) -> Array[GearPieceData]:
	return pieces.filter(func(piece: GearPieceData) -> bool: return piece.slot == slot)


## Il pezzo di un set per un posto; null se quel set non ce l'ha.
func piece(family: StringName, slot: int) -> GearPieceData:
	for one: GearPieceData in pieces:
		if one.slot == slot and one.family == family:
			return one
	return null


## Il set con questo nome.
func set_of(id: StringName) -> GearSetData:
	for one: GearSetData in sets:
		if one.id == id:
			return one
	return null


## I set che non sono di una classe.
func own_sets() -> Array[GearSetData]:
	return sets.filter(func(one: GearSetData) -> bool: return not one.of_class)
