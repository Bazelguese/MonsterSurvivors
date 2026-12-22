class_name DuelAct
extends Resource
## I tempi di una coreografia del duello (docs/PIANO_REGIA_DUELLO.md, sezione
## 5): quanto si carica, quanto ci mette il colpo ad arrivare, quanto resta la
## scena dopo l'impatto. Stanno in data/config/duel_stage.tres.

## Chi agisce si carica, in secondi.
@export var charge: float = 0.2
## Dalla fine della carica all'impatto: la corsa, il volo, il colpo che cade.
@export var travel: float = 0.15
## Dopo l'impatto, finché tocca a chi viene dopo.
@export var after: float = 0.5
## Il disegno della mossa parte quando il colpo lascia il mostro (linee e coni:
## sono loro che attraversano il campo), invece che all'impatto.
@export var drawn_at_launch: bool = false
## L'inquadratura mentre il colpo è in viaggio.
@export var shot: DuelShot


## Quando arriva il colpo.
func impact() -> float:
	return charge + travel


## Quanto dura in tutto, col peso normale.
func seconds() -> float:
	return charge + travel + after
