class_name SquadConfig
extends Resource
## Regole della coda delle tecniche. I valori veri sono in data/config/squad.tres.

## Quante tecniche possono stare in coda (una per mostro).
@export var queue_size: int = 0
## Secondi di gioco tra il lancio di una tecnica in coda e la successiva.
@export var launch_interval: float = 0.0

@export_group("Patto di reclutamento")
## Il mostro reclutato compare quando l'élite finisce di purificarsi (segnale
## elite_purified dell'orda), dove stava il suo corpo. Se il segnale non
## arriva entro tanti secondi di gioco, compare nella sua zona.
@export var recruit_arrival_max_seconds: float = 0.0
