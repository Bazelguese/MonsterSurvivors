class_name CardData
extends Resource
## Una carta di level-up: dice che cosa cresce e come. Un file .tres per carta
## in data/cards/. Ogni carta cambia un numero solo: il vecchio valore viene
## moltiplicato per "multiplier" e poi gli si somma "add".

## Che cosa potenzia.
## TECHNIQUE: una tecnica di un mostro (esce solo se quel mostro è in squadra).
## REACTION: una reazione (esce solo se la squadra ha i suoi due elementi).
## TAMER: il domatore o il suo Focus.
enum Kind { TECHNIQUE, REACTION, TAMER }

@export var display_name: String = ""
## La frase che si legge sulla carta.
@export var description: String = ""
@export var kind: Kind = Kind.TECHNIQUE
## TECHNIQUE: la tecnica che cresce.
@export var technique: TechniqueData
## REACTION: la reazione che cresce.
@export var reaction: ReactionData
## Il nome del numero che cambia, com'è scritto nei dati della tecnica, della
## reazione, del domatore (TamerData) o del Focus (TimeConfig).
@export var property: StringName = &""
@export var multiplier: float = 1.0
@export var add: float = 0.0


## Il valore nuovo di un numero che prima valeva "before".
func apply_to(before: float) -> float:
	return before * multiplier + add
