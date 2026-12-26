class_name RosterData
extends Resource
## I mostri tra cui si sceglie la squadra a inizio run.
## I valori veri sono in data/config/roster.tres.

## Tutti i mostri disponibili, nell'ordine in cui compaiono nella schermata.
@export var monsters: Array[MonsterData] = []
## Quanti mostri compongono una squadra finché non si sceglie una classe, o se
## la classe non lo dice (ClassData.field_monsters).
@export var squad_size: int = 0
## Le classi del domatore tra cui scegliere. Vuoto = nessuna classe da scegliere.
@export var classes: Array[ClassData] = []


## Quanti mostri si portano in campo con la classe class_index (-1 = nessuna).
func field_size(class_index: int) -> int:
	if class_index >= 0 and class_index < classes.size() and classes[class_index].field_monsters > 0:
		return classes[class_index].field_monsters
	return squad_size
