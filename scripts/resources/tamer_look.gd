class_name TamerLook
extends Resource
## Cosa indossa il domatore: per ogni posto (testa, spalle, busto, braccia, gambe: GearPieceData.Slot) il set da
## cui viene il pezzo. Vuoto = quello che porta di suo la classe scelta. Lo sceglie il guardaroba; glielo mette
## addosso TamerModel.wear_look.

@export var families: Array[StringName] = [&"", &"", &"", &"", &""]
## La sciarpa scelta rispondendo alle domande (QuestionsScreen). Vuoto = il colore lo decide la classe.
@export var own_scarf: Texture2D


## Il domatore di sempre: abiti della classe e la sciarpa di sempre.
func is_plain() -> bool:
	return own_scarf == null and wears_class()


## Tutti i pezzi sono quelli della classe, qualunque sia la sciarpa.
func wears_class() -> bool:
	return families.all(func(one: StringName) -> bool: return one == &"")


func is_same(other: TamerLook) -> bool:
	return other != null and families == other.families and own_scarf == other.own_scarf


## I pezzi vengono tutti dallo stesso set (o dalla classe).
func is_whole() -> bool:
	return families.all(func(one: StringName) -> bool: return one == families[0])


func put(slot: int, family: StringName) -> void:
	families[slot] = family


## Un set intero; null = gli abiti della classe.
func put_all(from: GearSetData) -> void:
	for slot: int in families.size():
		families[slot] = from.families[slot] if from != null else &""


func copy() -> TamerLook:
	var out: TamerLook = TamerLook.new()
	out.families = families.duplicate()
	out.own_scarf = own_scarf
	return out


## Il set che la classe porta di suo; senza classe il primo del guardaroba.
static func own_of(tamer_class: ClassData, wardrobe: GearWardrobeData) -> GearSetData:
	return tamer_class.tamer_gear if tamer_class != null and tamer_class.tamer_gear != null else wardrobe.sets[0]


## Di che set è il pezzo in quel posto, con addosso questa classe.
func family_at(slot: int, tamer_class: ClassData, wardrobe: GearWardrobeData) -> StringName:
	return families[slot] if families[slot] != &"" else own_of(tamer_class, wardrobe).families[slot]


## I pezzi da mettere addosso, uno per posto (null = niente: solo la testa può restare scoperta).
func pieces(tamer_class: ClassData, wardrobe: GearWardrobeData) -> Array[GearPieceData]:
	var out: Array[GearPieceData] = []
	for slot: int in families.size():
		out.append(wardrobe.piece(family_at(slot, tamer_class, wardrobe), slot))
	return out


## La sciarpa: finché la testa è quella della classe è quella di sempre; se no prende il colore della classe,
## perché la testa non dice più con chi si gioca.
func scarf(tamer_class: ClassData, wardrobe: GearWardrobeData) -> Texture2D:
	if own_scarf != null:
		return own_scarf
	var head: int = GearPieceData.Slot.HEAD
	if tamer_class == null or tamer_class.tamer_scarf == null or family_at(head, tamer_class, wardrobe) == own_of(tamer_class, wardrobe).families[head]:
		return wardrobe.scarves[0]
	return tamer_class.tamer_scarf
