class_name RiddleData
extends Resource
## Una cosa che la sfinge può chiedere alla squadra (docs/DESIGN.md, "La sfinge"). Stanno in
## data/config/riddles.tres.

## REACTION: una reazione. ELEMENT: una mossa di un elemento, sorteggiato fra quelli che si
## hanno. HARMLESS: una mossa che non fa danno. INTERLOCK: un incastro.
## Solo nell'orda. FALLS: count nemici a terra. CROWD: count nemici con un colpo solo.
## UNTOUCHED: il domatore non perde vita per count secondi.
## Solo nel duello. COMBO: chi chiude trova il boss preparato da un altro. REST: un mostro in
## piedi resta fermo. STAGGER: un colpo di Squilibrio, o il boss che cade.
enum Kind { REACTION, ELEMENT, HARMLESS, INTERLOCK, FALLS, CROWD, UNTOUCHED, COMBO, REST, STAGGER }

@export var kind: Kind = Kind.REACTION
## Come lo chiede: {n} è count, {element} l'elemento sorteggiato.
@export var text: String = ""
## Lo stesso in poche parole, dove c'è poco posto.
@export var short_text: String = ""
@export var count: int = 1
@export var in_horde: bool = true
@export var in_duel: bool = true
## Con Domanda doppia: è la risposta difficile, che dà due sigilli.
@export var is_hard: bool = false
