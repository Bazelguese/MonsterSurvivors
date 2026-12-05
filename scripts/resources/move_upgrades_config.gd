class_name MoveUpgradesConfig
extends Resource
## I potenziamenti delle mosse (MOSSE.md, sezione 5; passo M9 del piano delle
## mosse). I valori veri sono in data/config/move_upgrades.tres.
##
## Il conto di una mossa è un Dictionary "taken": per ogni tipo preso (la sua
## chiave, StringName) quante volte. Una mossa ha al massimo
## max_kinds_per_move tipi diversi; ogni tipo si prende al massimo le sue
## max_times volte. Le alterazioni (passo M10, alterations) usano lo stesso
## conto con la loro chiave e volte massime 1: contano nei 3 tipi come i
## numeri (risposta 3 di Davide). can_take è la regola unica per tutti e due.

## Quanti tipi di potenziamento diversi può avere una mossa, numeri e
## alterazioni insieme.
@export var max_kinds_per_move: int = 0
## I tipi di potenziamento di numeri, nell'ordine in cui si mostrano.
@export var kinds: Array[MoveUpgradeData] = []
## Le alterazioni dei gesti e le famiglie (passo M10): data/config/move_alterations.tres.
## Quelle di ogni mossa sono nel suo file (TechniqueData.alterations).
## Vuoto: niente alterazioni.
@export var alterations: MoveAlterationsConfig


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


## Le alterazioni che la mossa move (il file, o la sua copia) col conto taken
## può prendere adesso: quelle nel gioco per lei (MoveAlterationsConfig.is_in_game) che non ha ancora, finché
## ha meno di max_kinds_per_move tipi (una volta sola ognuna: volte massime 1).
func alteration_options_for(move: TechniqueData, taken: Dictionary) -> Array[MoveAlterationData]:
	var list: Array[MoveAlterationData] = []
	if alterations == null:
		return list
	for alteration: MoveAlterationData in alterations.alterations_for(move):
		if alterations.is_in_game(alteration, move) and can_take(taken, alteration.id, 1):
			list.append(alteration)
	return list


## L'alterazione della mossa move con la chiave id (vuota se non ce l'ha).
func alteration_of(move: TechniqueData, id: StringName) -> MoveAlterationData:
	if alterations == null:
		return null
	for alteration: MoveAlterationData in alterations.alterations_for(move):
		if alteration.id == id:
			return alteration
	return null


## Il colore dei pallini della chiave id sulla mossa move: quello del tipo di
## numeri o, per un'alterazione, quello della sua famiglia. fallback se non
## si sa.
func color_of(id: StringName, move: TechniqueData, fallback: Color) -> Color:
	var entry: MoveUpgradeData = kind(id)
	if entry != null:
		return entry.color
	var alteration: MoveAlterationData = alteration_of(move, id) if move != null else null
	if alteration != null:
		return alterations.family_color(alteration.family)
	return fallback


## Se la chiave id è di un'alterazione della mossa move (non un tipo di numeri).
func is_alteration(id: StringName, move: TechniqueData) -> bool:
	return kind(id) == null and alteration_of(move, id) != null


## I potenziamenti presi, in parole: "Danno 2/3 · Ricarica 1/3 · Area doppia
## in raffica" (nell'ordine in cui sono stati presi; vuoto se nessuno). Le
## alterazioni si riconoscono solo con la mossa move (la copia in campo va bene).
func summary(taken: Dictionary, move: TechniqueData = null) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for id: StringName in taken.keys():
		var entry: MoveUpgradeData = kind(id)
		var alteration: MoveAlterationData = alteration_of(move, id) if entry == null and move != null else null
		if entry != null:
			parts.append("%s %d/%d" % [entry.display_name, taken[id], entry.max_times])
		elif alteration != null:
			parts.append(alteration.short_name.left(1).to_upper() + alteration.short_name.substr(1))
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
