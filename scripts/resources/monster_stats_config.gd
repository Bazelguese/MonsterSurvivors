class_name MonsterStatsConfig
extends Resource
## Come le statistiche dei mostri diventano numeri. I valori veri sono in
## data/config/monster_stats.tres. Tutti segnaposto (vedi DESIGN.md, "I mostri").

## Moltiplicatore per ogni valore della scala da 1 a 5 (l'elemento 0 non si usa):
## 3 è la media e vale 1.
@export var scale_multipliers: PackedFloat32Array = PackedFloat32Array()
## Di quanto cresce, a ogni livello del mostro, una statistica del suo profilo
## (0.06 = +6%) e una delle altre. Le percentuali si sommano livello dopo
## livello: al livello 11, +60% e +20%.
@export var growth_main_per_level: float = 0.0
@export var growth_other_per_level: float = 0.0
## Il salto di tutte le statistiche quando il mostro evolve (0.2 = +20%).
@export var evolution_jump: float = 0.0
