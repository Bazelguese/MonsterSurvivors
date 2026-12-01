class_name WaveData
extends Resource
## Come nascono i nemici durante una run. Un file .tres per run in data/waves/.
## Nella fase 1 i nemici sono tutti uguali: tipi, élite e boss arrivano dopo.

## Durata della run, in secondi di gioco.
@export var duration_seconds: float = 0.0
## Nemici che nascono al secondo all'inizio della run.
@export var spawn_per_second_start: float = 0.0
## Nemici che nascono al secondo alla fine: si sale in modo regolare.
@export var spawn_per_second_end: float = 0.0
## Tetto di nemici vivi: oltre questo numero non ne nascono altri.
@export var max_alive: int = 0
