class_name GearPieceData
extends Resource
## Un pezzo di equipaggiamento del domatore, sopra il corpo base: una testa, delle spalle, un busto, delle
## braccia o delle gambe. Dentro ci sono le parti di tutte le sue versioni (la manica più magra sotto una
## mantella, l'orlo che si vede solo con le gambe di un altro set): quali si montano lo dicono i vicini.
## Lo scrive tools/gear_bake.py in data/tamer/gear/. Anche corpo e sciarpa sono fatti così (slot -1).

enum Slot { HEAD, SHOULDERS, CHEST, ARMS, LEGS }

@export var slot: int = Slot.HEAD
## Di che set è: è il nome con cui lo cercano le regole dei vicini.
@export var family: StringName = &""
@export var title: String = ""
@export var model: PackedScene
@export var cloth: Texture2D
## Solo per le gambe: dietro non c'è lo spacco, le due falde sono una stoffa sola fino all'orlo.
@export var closed_back: bool = false
## Solo per le braccia: la mano destra mentre indica, sullo stesso tessuto (il puntatore della mappa).
@export var pointing: PackedScene
## Per ogni parte del modello le sue regole: basta che ne valga una. Una regola è {posto: set che ci possono stare}.
@export var needs: Array = []


## Quali parti si vedono, coi vicini che ha addosso (per posto, il nome del set; vuoto = niente).
func shown(worn: Array[StringName]) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	for rules: Array in needs:
		out.append(1 if rules.any(func(rule: Dictionary) -> bool: return _holds(rule, worn)) else 0)
	return out


func _holds(rule: Dictionary, worn: Array[StringName]) -> bool:
	for near: int in rule:
		if not (rule[near] as PackedStringArray).has(String(worn[near])):
			return false
	return true
