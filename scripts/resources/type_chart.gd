class_name TypeChart
extends Resource
## La regola degli elementi: una tabella fatta a mano che dice, per ogni
## elemento, a quali è debole. Le resistenze sono a specchio: se A è debole a
## B, allora B resiste ad A. I valori veri sono in data/types/chart.tres.

## Una riga per elemento. L'ordine delle righe è l'ordine degli elementi.
@export var matchups: Array[TypeMatchup] = []
## Moltiplicatore del danno quando un colpo prende la debolezza.
@export var weakness_multiplier: float = 0.0
## Moltiplicatore del danno quando un colpo trova una resistenza.
@export var resistance_multiplier: float = 0.0
## Per quanti secondi di gioco resta su un nemico il segno dell'elemento che
## lo ha colpito.
@export var mark_seconds: float = 0.0
## Lo stesso per il segno di una mossa (0 = come quello dell'attacco base): così c'è il
## tempo di usarlo nel Focus.
@export var move_mark_seconds: float = 0.0
## Le reazioni tra coppie di elementi. Le coppie che non compaiono non reagiscono.
@export var reactions: Array[ReactionData] = []


## Tutti gli elementi, nell'ordine della tabella.
func elements() -> Array[TypeData]:
	var all: Array[TypeData] = []
	for row: TypeMatchup in matchups:
		all.append(row.element)
	return all


## Vero se "defender" è debole ai colpi di "attack".
func is_weak_to(defender: TypeData, attack: TypeData) -> bool:
	for row: TypeMatchup in matchups:
		if row.element == defender:
			return row.weak_to.has(attack)
	return false


## Come va un colpo di elemento "attack" contro un bersaglio con questi
## elementi (uno o due): più di zero = debolezza, meno di zero = resistenza,
## zero = neutro. Per ogni elemento del bersaglio: +1 se è debole al colpo,
## -1 se gli resiste. Un bersaglio non è mai debole a un suo elemento.
## bare = le resistenze a quel colpo non contano (il guscio spezzato del boss).
func matchup(attack: TypeData, defender_types: Array[TypeData], bare: bool = false) -> int:
	if attack == null:
		return 0
	var score: int = 0
	for defender: TypeData in defender_types:
		if is_weak_to(defender, attack):
			score += 1
		elif not bare and is_weak_to(attack, defender):
			score -= 1
	if defender_types.has(attack):
		score = mini(score, 0)
	return score


## Vero se un colpo di elemento "attack" prende la debolezza del bersaglio.
func hits_weakness(attack: TypeData, defender_types: Array[TypeData]) -> bool:
	return matchup(attack, defender_types) > 0


## Vero se uno di questi elementi batte quello di un altro.
func beats(attacks: Array[TypeData], defender: TypeData) -> bool:
	return attacks.any(func(attack: TypeData) -> bool: return hits_weakness(attack, [defender]))


## Vero se il bersaglio resiste a un colpo di elemento "attack".
func is_resisted(attack: TypeData, defender_types: Array[TypeData]) -> bool:
	return matchup(attack, defender_types) < 0


## Gli elementi a cui un bersaglio perderebbe qualcosa se smettesse di resistere: quelli
## a cui resiste almeno uno dei suoi elementi.
func shell_of(defender_types: Array[TypeData]) -> Array[TypeData]:
	var found: Array[TypeData] = []
	for row: TypeMatchup in matchups:
		if matchup(row.element, defender_types, true) > matchup(row.element, defender_types):
			found.append(row.element)
	return found
