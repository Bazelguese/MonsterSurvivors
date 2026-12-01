class_name TypeData
extends Resource
## Un elemento: nome e colore. Chi è debole a chi sta nella tabella degli
## elementi (data/types/chart.tres), non qui.

@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Per quanti secondi di gioco ogni colpo di questo tipo lascia il nemico
## bagnato (Acqua: 4; 0 = non bagna).
@export var wet_seconds: float = 0.0
