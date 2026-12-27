class_name TamerLook
extends Resource
## Cosa indossa il domatore: per ogni pezzo (testa, mani, vestito) il set da cui viene. Vuoto = quello che
## porta di suo la classe scelta. Lo sceglie il guardaroba; lo mettono addosso TamerModel.wear_look e il duello.

@export var sets: Array[TamerSetData] = [null, null, null]


## Tutto della classe: il domatore di sempre.
func is_plain() -> bool:
	return sets.all(func(one: TamerSetData) -> bool: return one == null)


## I tre pezzi vengono dallo stesso set.
func is_whole() -> bool:
	return sets[0] == sets[1] and sets[1] == sets[2]


func put(slot: TamerPieceData.Slot, from: TamerSetData) -> void:
	sets[slot] = from


func put_all(from: TamerSetData) -> void:
	sets = [from, from, from]


func copy() -> TamerLook:
	var out: TamerLook = TamerLook.new()
	out.sets = sets.duplicate()
	return out


## I pezzi da mettere addosso; senza classe quelli che mancano vengono dal primo set del guardaroba.
func pieces(tamer_class: ClassData, wardrobe: TamerWardrobeData) -> Array[TamerPieceData]:
	var own: TamerSetData = tamer_class.tamer_set if tamer_class != null and tamer_class.tamer_set != null else wardrobe.sets[0]
	var out: Array[TamerPieceData] = []
	for slot: int in sets.size():
		out.append((sets[slot] if sets[slot] != null else own).piece(slot))
	return out


## La sciarpa: finché la testa è quella della classe è quella di sempre; se no prende il colore della classe,
## perché la testa non dice più con chi si gioca.
func scarf(tamer_class: ClassData, wardrobe: TamerWardrobeData) -> Texture2D:
	if sets[TamerPieceData.Slot.HEAD] == null or tamer_class == null or tamer_class.tamer_scarf == null:
		return wardrobe.scarves[0]
	return tamer_class.tamer_scarf
