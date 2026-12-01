class_name SquadConfig
extends Resource
## Regole della coda delle tecniche. I valori veri sono in data/config/squad.tres.

## Quante tecniche possono stare in coda (una per mostro).
@export var queue_size: int = 0
## Secondi di gioco tra il lancio di una tecnica in coda e la successiva.
@export var launch_interval: float = 0.0
