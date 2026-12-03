class_name VfxRamps
extends Resource
## Le scale di colori degli effetti: per ogni elemento 8 colori dallo scuro al
## chiaro. Un effetto non sfuma tra due colori: sceglie un gradino.
## I valori veri sono in data/config/vfx_ramps.tres.

const STEPS: int = 8

## Gli elementi, e nella stessa posizione la scala di ciascuno (8 colori).
@export var types: Array[TypeData] = []
@export var ramps: Array[PackedColorArray] = []
## La scala neutra: fumo, polvere, pietra. Uguale per tutti gli elementi.
@export var grey: PackedColorArray = PackedColorArray()


## La riga della scala più vicina a un colore (i colpi arrivano col colore
## del loro elemento).
func row_of(color: Color) -> int:
	var best: int = 0
	var best_distance: float = INF
	for k: int in types.size():
		var other: Color = types[k].color
		var distance: float = absf(other.r - color.r) + absf(other.g - color.g) + absf(other.b - color.b)
		if distance < best_distance:
			best_distance = distance
			best = k
	return best
