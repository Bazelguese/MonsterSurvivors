class_name RosterData
extends Resource
## I mostri tra cui si sceglie la squadra a inizio run.
## I valori veri sono in data/config/roster.tres.

## Tutti i mostri disponibili, nell'ordine in cui compaiono nella schermata.
@export var monsters: Array[MonsterData] = []
## Quanti mostri compongono una squadra.
@export var squad_size: int = 0
## Le classi del domatore tra cui scegliere. Vuoto = nessuna classe da scegliere.
@export var classes: Array[ClassData] = []
