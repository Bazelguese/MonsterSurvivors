class_name TypeChart
extends Resource
## La regola dei tipi: un ciclo chiuso in cui ogni tipo batte il successivo
## (e l'ultimo batte il primo). I valori veri sono in data/types/chart.tres.

## I tipi in ordine di ciclo: ognuno batte quello che viene dopo.
@export var cycle: Array[TypeData] = []
## Moltiplicatore del danno quando un colpo prende la debolezza.
@export var weakness_multiplier: float = 0.0


## Vero se "attacker" batte "defender" nel ciclo.
func beats(attacker: TypeData, defender: TypeData) -> bool:
	var at: int = cycle.find(attacker)
	if at == -1:
		return false
	return cycle[(at + 1) % cycle.size()] == defender


## Vero se un colpo di tipo "attack" prende la debolezza di un bersaglio con
## questi tipi (uno o due). Regola del design: il bersaglio è debole ai tipi che
## battono ciascuno dei suoi, ma mai a un tipo che ha anche lui.
func hits_weakness(attack: TypeData, defender_types: Array[TypeData]) -> bool:
	if attack == null or defender_types.has(attack):
		return false
	for defender: TypeData in defender_types:
		if beats(attack, defender):
			return true
	return false
