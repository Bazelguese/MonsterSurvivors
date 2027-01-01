class_name PrintMark
extends RefCounted
## Un'impronta dell'elefante d'argilla: la mossa di un compagno, il suo elemento e dove ha colpito.

var element: TypeData
var shape: TechniqueData.Shape = TechniqueData.Shape.CIRCLE
var a: Vector2
var b: Vector2
## Il raggio, la larghezza della linea o i gradi del cono.
var size: float = 0.0
## Secondi di gioco prima che si secchi.
var left: float = 0.0


## Il cerchio che la contiene: dove mettere il disegno e la camera.
func middle() -> Vector2:
	return a if shape == TechniqueData.Shape.CIRCLE else a.lerp(b, 0.5)


func wide() -> float:
	return size if shape == TechniqueData.Shape.CIRCLE else a.distance_to(b) * 0.5
