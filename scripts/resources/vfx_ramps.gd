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
## La scala del fuoco vero: le fiamme di uno scoppio, di qualunque elemento sia.
@export var warm: PackedColorArray = PackedColorArray()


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


## Tutte le scale in fila, come le vuole lo shader.
func shader_ramps() -> PackedVector3Array:
	var colors: PackedVector3Array = PackedVector3Array()
	for ramp: PackedColorArray in ramps:
		for k: int in STEPS:
			colors.append(Vector3(ramp[k].r, ramp[k].g, ramp[k].b))
	return colors


## La scala neutra, come la vuole lo shader.
func shader_grey() -> PackedVector3Array:
	return _as_vectors(grey)


## La scala del fuoco vero, come la vuole lo shader.
func shader_warm() -> PackedVector3Array:
	return _as_vectors(warm)


func _as_vectors(ramp: PackedColorArray) -> PackedVector3Array:
	var colors: PackedVector3Array = PackedVector3Array()
	for k: int in STEPS:
		colors.append(Vector3(ramp[k].r, ramp[k].g, ramp[k].b))
	return colors
