class_name TimeConfig
extends Resource
## Velocità del tempo di gioco. I valori veri sono in data/config/time.tres.

## Velocità normale della simulazione.
@export_range(0.0, 2.0, 0.01) var normal_speed: float = 0.0
## Velocità della simulazione mentre il Focus è attivo.
@export_range(0.0, 2.0, 0.01) var focus_speed: float = 0.0

@export_group("Barra del Focus")
## Quanto Focus sta nella barra piena.
@export var focus_max: float = 0.0
## Quanto Focus c'è all'inizio.
@export var focus_start: float = 0.0
## Focus consumato per ogni secondo reale passato in Focus.
@export var focus_drain_per_second: float = 0.0
## Focus ricaricato da solo ogni secondo, fuori dal Focus.
@export var focus_regen_per_second: float = 0.0
