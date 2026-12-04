class_name TypeData
extends Resource
## Un elemento: nome e colore. Chi è debole a chi sta nella tabella degli
## elementi (data/types/chart.tres), non qui.

@export var display_name: String = ""
@export var color: Color = Color.WHITE
## I gesti che hanno le mosse del catalogo di questo elemento (MOSSE.md,
## sezione 4, "I gesti di ogni elemento"): da 6 a 8 dei 17.
@export var gestures: Array[TechniqueData.Gesture] = []
