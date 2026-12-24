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

@export_group("Posti da trovare (prova sulla brughiera)")
## Quanti posti, campo e riserva insieme, si possono avere all'inizio: di più
## la riserva ne ha di meno (0 = quelli della classe).
@export var start_total_max: int = 0
## Fin dove si arriva trovando posti: in tutto, in campo, in riserva (0 = non
## se ne trovano).
@export var total_max: int = 0
@export var field_max: int = 0
@export var reserve_max: int = 0


## Quanti posti ha la riserva a inizio partita con questa classe.
func start_reserve(tamer_class: ClassData) -> int:
	if start_total_max <= 0:
		return tamer_class.reserve_monsters
	return clampi(start_total_max - tamer_class.field_monsters, 0, tamer_class.reserve_monsters)


## Quanti posti può ancora trovare questa classe.
func places_to_find(tamer_class: ClassData) -> int:
	return maxi(total_max - tamer_class.field_monsters - start_reserve(tamer_class), 0)
