class_name StrongholdData
extends Resource
## Una roccaforte della brughiera (prova 1, docs/PIANO_ZONE.md): dove sta, quanto
## è grande il suo esercito e di che elemento è. I file sono in data/zones_spike/.

## Che cosa c'è in mezzo, solo da vedere.
enum Landmark { STONES, OAK, SPRINGS }

@export var display_name: String = ""
@export var landmark: Landmark = Landmark.STONES
## Il centro (x, z) e il raggio, in unità.
@export var center: Vector2 = Vector2.ZERO
@export var radius: float = 29.0
## Quanti sono in tutto, e quanti al massimo stanno attorno al domatore.
@export var army: int = 0
@export var field: int = 0
@export var element: TypeData
## L'élite che esce quando l'esercito è quasi finito (fra le specie dell'orda).
@export var guardian: EnemyData
## Il premio, e dove si accende rispetto al centro.
@export var prize: ZonesPrizeData
@export var prize_spot: Vector2 = Vector2.ZERO
