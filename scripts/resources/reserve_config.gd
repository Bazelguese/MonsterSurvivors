class_name ReserveConfig
extends Resource
## La riserva (docs/PIANO_RISERVA.md): quanto costa un cambio. I valori veri
## sono in data/config/reserve.tres. Segnaposto. Quanti posti ha la riserva lo
## dice la classe (ClassData.reserve_monsters), quanta esperienza prende chi
## è lì MonsterLevelsConfig.reserve_xp_share.

## Focus speso per ogni cambio.
@export var swap_focus_cost: float = 0.0
## Secondi di gioco prima del cambio dopo, uno solo per tutta la squadra.
@export var swap_recharge_seconds: float = 0.0
