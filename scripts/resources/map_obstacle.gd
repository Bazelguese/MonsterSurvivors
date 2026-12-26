class_name MapObstacle
extends Resource
## Una forma che non si attraversa: una spezzata con uno spessore. I valori li
## scrive il forno delle mappe (tools/map_bake.py) nel file della mappa.

enum Kind { ROCK, WATER, BORDER }

@export var kind: Kind = Kind.ROCK
## La spezzata, in unità del mondo (x, z).
@export var points: PackedVector2Array = PackedVector2Array()
## Metà spessore.
@export var radius: float = 0.0
## Quanto sporge dal terreno (0 per l'acqua).
@export var height: float = 0.0
## La spezzata si richiude (il bordo).
@export var closed: bool = false
## Ferma i proiettili (roccia e bordo sì, acqua no).
@export var stops_shots: bool = false
