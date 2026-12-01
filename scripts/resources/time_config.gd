class_name TimeConfig
extends Resource
## Velocità del tempo di gioco. I valori veri sono in data/config/time.tres.

## Velocità normale della simulazione.
@export_range(0.0, 2.0, 0.01) var normal_speed: float = 0.0
## Velocità della simulazione quando il tempo è rallentato (il futuro Focus).
@export_range(0.0, 2.0, 0.01) var focus_speed: float = 0.0
