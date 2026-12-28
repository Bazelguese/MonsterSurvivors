class_name EnamelTones
extends Resource
## Una tavolozza dello smalto: cinque toni, dal più scuro al più chiaro.

## L'elemento di cui è il colore (vuoto = non è di un elemento).
@export var element: TypeData
@export var tones: PackedColorArray = PackedColorArray()


static func of(colors: PackedColorArray) -> EnamelTones:
	var made: EnamelTones = EnamelTones.new()
	made.tones = colors
	return made
