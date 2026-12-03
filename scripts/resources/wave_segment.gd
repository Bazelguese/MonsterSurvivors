class_name WaveSegment
extends Resource
## Un tratto della scaletta di una run: per quanto dura e come nascono i nemici.

## Durata del tratto, in secondi di gioco.
@export var seconds: float = 0.0
## Nemici che nascono al secondo.
@export var spawn_per_second: float = 0.0
## Quanta parte dei nemici è dell'elemento dominante, scelto a caso all'inizio
## del tratto: 1 = tutti (ondata di un solo elemento), 0.7 = sette su dieci,
## 0 = nessun elemento dominante (ondata mista).
@export var dominant_share: float = 0.0
## Moltiplicatore della velocità dei nemici nati in questo tratto (1 = normale).
@export var enemy_speed_multiplier: float = 1.0
## Quanta parte dei nemici che nascono è di stadio 2 (le creature più grosse):
## 0 = nessuno, 0.5 = metà. Cresce andando avanti nella run (Davide, 2026-12-03).
@export_range(0.0, 1.0, 0.05) var stage_two_share: float = 0.0
