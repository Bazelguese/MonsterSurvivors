class_name BardSignData
extends Resource
## Il segno di un elemento sulla Bardatura, la bestia da sella: criniera, dorso, coda, e il colore e il passo della luce
## che la riempie. Vale per tutti i mostri di quell'elemento. Lo scrive tools/bard_model.py in data/bard/ (non si
## ritocca a mano).

@export var title: String = ""
## Vuoto = la bestia neutra, senza nessuno dentro.
@export var element: TypeData
@export var model: PackedScene
@export var cloth: Texture2D
## La luce, dal buio al chiaro (cinque colori).
@export var light: PackedColorArray = PackedColorArray()
## Quanto in fretta scorre, e quante onde ci sono lungo il corpo.
@export var flow_speed: float = 0.5
@export var flow_waves: float = 3.0
## Quanto è grande nei tre stadi del mostro.
@export var growth: Vector3 = Vector3(0.62, 0.8, 1.0)
