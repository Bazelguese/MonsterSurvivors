class_name MoveUpgradesConfig
extends Resource
## I potenziamenti delle mosse (MOSSE.md, sezione 5; passo M9 del piano delle
## mosse). I valori veri sono in data/config/move_upgrades.tres.
##
## Il conto di una mossa è un Dictionary "taken": per ogni tipo preso (la sua
## chiave, StringName) quante volte. Una mossa ha al massimo
## max_kinds_per_move tipi diversi; ogni tipo si prende al massimo le sue
## max_times volte. Le alterazioni (passo M10) useranno lo stesso conto con
## la loro chiave e max_times 1: contano nei 3 tipi come i numeri (risposta 3
## di Davide). can_take è la regola unica per tutti e due.

## Quanti tipi di potenziamento diversi può avere una mossa, numeri e
## alterazioni insieme.
@export var max_kinds_per_move: int = 0
## I tipi di potenziamento di numeri, nell'ordine in cui si mostrano.
@export var kinds: Array[MoveUpgradeData] = []


## Il tipo con questa chiave (vuoto se non c'è).
func kind(id: StringName) -> MoveUpgradeData:
	for entry: MoveUpgradeData in kinds:
		if entry != null and entry.id == id:
			return entry
	return null


## Se una mossa col conto taken può prendere ancora una volta il tipo con
## chiave id, che si può prendere al massimo max_times volte: non ne ha già il
## massimo e, se è un tipo nuovo per la mossa, non ha già tutti i tipi.
func can_take(taken: Dictionary, id: StringName, max_times: int) -> bool:
	var times: int = taken.get(id, 0)
	if times >= max_times:
		return false
	return times > 0 or taken.size() < max_kinds_per_move


## I tipi di numeri che la mossa move (il file, o la sua copia) col conto
## taken può prendere adesso, nell'ordine dei dati.
func options_for(move: TechniqueData, taken: Dictionary) -> Array[MoveUpgradeData]:
	var list: Array[MoveUpgradeData] = []
	for entry: MoveUpgradeData in kinds:
		if entry != null and entry.applies_to(move) and can_take(taken, entry.id, entry.max_times):
			list.append(entry)
	return list


## I potenziamenti presi, in parole: "Danno 2/3 · Ricarica 1/3" (nell'ordine
## in cui sono stati presi; vuoto se nessuno).
func summary(taken: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for id: StringName in taken.keys():
		var entry: MoveUpgradeData = kind(id)
		if entry != null:
			parts.append("%s %d/%d" % [entry.display_name, taken[id], entry.max_times])
		else:
			parts.append("%s %d" % [id, taken[id]])
	return " · ".join(parts)


## I pallini dei potenziamenti presi, un gruppo per tipo nell'ordine in cui
## sono stati presi: "2 1" vuol dire due volte il primo tipo, una il secondo.
## Per le prove e il registro (i pallini veri li disegnano HUD e lista).
static func dots_text(taken: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for id: StringName in taken.keys():
		parts.append(str(taken[id]))
	return " ".join(parts)
