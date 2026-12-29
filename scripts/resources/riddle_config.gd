class_name RiddleConfig
extends Resource
## Gli enigmi della sfinge: quali, e ogni quanto. Sta nel campo riddles di GaugeData.

@export var list: Array[RiddleData] = []
@export_group("Orda")
## Un enigma ogni tanti secondi di gioco, e quanti se ne hanno per risolverlo: fermi nel
## Focus e nella raffica.
@export var every: float = 25.0
@export var seconds: float = 15.0
## Il primo, da quando la sfinge entra in campo.
@export var first: float = 6.0
## Non chiede niente se attorno ci sono meno nemici di così; "a terra" ne vuole di più, e
## "con una mossa sola" ancora di più.
@export var enemies: int = 4
@export var falls_enemies: int = 14
@export var crowd_enemies: int = 26
@export_group("Premi")
@export var seals: int = 1
@export var hard_seals: int = 2


## Una richiesta fra candidates: non quella di prima, se ce n'è un'altra. null = nessuna.
static func pick(candidates: Array[RiddleData], last: RiddleData) -> RiddleData:
	var left: Array[RiddleData] = candidates.filter(func(one: RiddleData) -> bool: return one != last)
	return left.pick_random() if not left.is_empty() else null
