class_name GearSetData
extends Resource
## Un set di equipaggiamento come lo presenta il guardaroba: nome, frase, colore, ritratto, e cosa porta in ogni
## posto (GearPieceData.Slot). Anche i vestiti delle tre classi sono set. Lo scrive tools/gear_pictures.py in
## data/tamer/gear_sets/.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var phrase: String = ""
@export var color: Color = Color.GRAY
@export var face: Texture2D
## Quello che una classe porta già di suo (campo tamer_gear di ClassData).
@export var of_class: bool = false
## Per ogni posto di chi è il pezzo: il cappuccio, per esempio, ha il cappotto del cappello.
@export var families: Array[StringName] = []
## Per ogni posto, solo dove il pezzo è proprio suo: nome, frase, ritratto del pezzo da solo.
@export var names: PackedStringArray = PackedStringArray()
@export var phrases: PackedStringArray = PackedStringArray()
@export var pictures: Array[Texture2D] = []


## In questo posto ha un pezzo tutto suo.
func has_own(slot: int) -> bool:
	return families[slot] == id
