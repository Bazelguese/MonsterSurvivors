class_name DuelReaction
extends Resource
## Come il boss incassa un colpo disegnato per il duello (DuelMoveData.Reaction):
## quanto si sposta, si piega e si deforma, e in quanto tempo. I numeri stanno in
## data/config/duel_stage.tres ("reactions", nell'ordine dell'elenco).

## Lungo la linea dal domatore al boss: più = spinto via, meno = tirato in qua.
@export var step: float = 0.0
## Gradi: più = si piega verso la squadra, meno = all'indietro.
@export var bend: float = 0.0
## La forma nel momento peggiore (1, 1 = com'è).
@export var crush: Vector2 = Vector2.ONE
## Quanto trema.
@export var shake: float = 0.2
## Quanto ci mette ad arrivarci e a tornare.
@export var hit_seconds: float = 0.06
@export var back_seconds: float = 0.4
## Ai colpi dopo il primo si piega una volta di qua e una di là.
@export var swings: bool = false
