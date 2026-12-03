class_name WaveData
extends Resource
## Come nascono i nemici durante una run. Un file .tres per run in data/waves/.
## Due modi: una scaletta a tratti (segments), con un elemento dominante che
## cambia; oppure, se la scaletta è vuota, una salita regolare senza elementi
## (come nella fase 1). Gli élite arrivano a momenti fissi (gruppo Élite);
## i boss più avanti nella fase 3.

## Durata della run, in secondi di gioco.
@export var duration_seconds: float = 0.0
## Nemici che nascono al secondo all'inizio della run.
@export var spawn_per_second_start: float = 0.0
## Nemici che nascono al secondo alla fine: si sale in modo regolare.
@export var spawn_per_second_end: float = 0.0
## Tetto di nemici vivi: oltre questo numero non ne nascono altri.
@export var max_alive: int = 0

@export_group("Scaletta")
## I tratti della run, in ordine. Se ce ne sono, la run dura quanto la loro
## somma e i due numeri "al secondo" qui sopra non si usano.
@export var segments: Array[WaveSegment] = []
## Gli elementi tra cui viene scelto il dominante di ogni tratto.
@export var elements: Array[TypeData] = []
## Quanti secondi di gioco prima del cambio viene annunciato il tratto dopo.
@export var announce_seconds: float = 0.0


## Durata totale della run, in secondi di gioco.
func total_seconds() -> float:
	if segments.is_empty():
		return duration_seconds
	var total: float = 0.0
	for segment: WaveSegment in segments:
		total += segment.seconds
	return total

@export_group("Élite")
## Quando arrivano gli élite, in secondi di gioco dall'inizio della run
## (minuti 3, 5, 7 e 9 = 180, 300, 420, 540).
@export var elite_seconds: PackedFloat32Array = PackedFloat32Array()
## Gli élite possibili, uno per elemento: arriva quello del primo elemento
## dominante dell'ondata in quel momento (se l'ondata è mista, uno a caso).
@export var elites: Array[EnemyData] = []
## Quanti secondi di gioco prima dell'arrivo compare l'annuncio.
@export var elite_announce_seconds: float = 0.0
