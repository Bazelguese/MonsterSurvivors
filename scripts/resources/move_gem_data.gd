class_name MoveGemData
extends Resource
## Una gemma (progetto dei colpi legati, parte 3): un bonus con un prezzo che si
## mette su una mossa. Un file per gemma in data/gems/.

enum Id { NONE, DOUBLE, MIRROR, FOURTH, RECALL, STUBBORN, RELAY, LONG_THREAD, DOUBLE_KNOT, LOAN }

@export var id: Id = Id.NONE
@export var display_name: String = ""
## Cosa dà e cosa costa, a parole.
@export var text: String = ""
@export var price_text: String = ""
## Il prezzo in numeri: Focus in più, quota della ricarica, quota del danno.
@export var focus_cost: float = 0.0
@export var cooldown_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0

## Il secondo carattere: solo sulla copia di Doppia natura data a una mossa.
var second: MoveCharacterData
