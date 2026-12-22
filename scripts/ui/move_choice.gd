class_name MoveChoice
extends RefCounted
## I numeri e le schede di una mossa nelle schermate di scelta (mossa da
## imparare, firma nuova nell'evoluzione): danno e ricarica coi potenziamenti
## presi, senza le statistiche del mostro (così una mossa nuova e una che il
## mostro ha già si confrontano alla pari) e quante carte si perdono lasciando
## una mossa. Solo conti.

const GOLD: Color = Color(1.0, 0.8, 0.3)


## Quante carte ha preso una mossa (potenziamenti e alterazioni): taken è
## {tipo: volte}, come lo manda la squadra.
static func card_count(taken: Dictionary) -> int:
	var total: int = 0
	for times: Variant in taken.values():
		total += int(times)
	return total


## Per quanto è moltiplicato un numero della mossa dai potenziamenti presi.
static func factor(property: String, taken: Dictionary, upgrades: MoveUpgradesConfig) -> float:
	var result: float = 1.0
	if upgrades == null:
		return result
	for kind: MoveUpgradeData in upgrades.kinds:
		if taken.has(kind.id) and kind.properties.has(property):
			result *= kind.factor(int(taken[kind.id]))
	return result


## Danno (o danno al secondo) e ricarica di una mossa: [etichetta, valore].
static func numbers(move: TechniqueData, taken: Dictionary = {}, upgrades: MoveUpgradesConfig = null) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if move.damage > 0.0:
		rows.append(PackedStringArray(["DANNO", ChoiceFacts.number(move.damage * factor("damage", taken, upgrades))]))
	elif move.damage_per_second > 0.0:
		rows.append(PackedStringArray(["DANNO AL SECONDO", ChoiceFacts.number(move.damage_per_second * factor("damage_per_second", taken, upgrades))]))
	if move.cooldown > 0.0:
		rows.append(PackedStringArray(["RICARICA", "%s s" % ChoiceFacts.number(move.cooldown * factor("cooldown", taken, upgrades))]))
	return rows


## Gli stessi numeri su una riga: "DANNO 12 · RICARICA 7 s".
static func numbers_line(move: TechniqueData, taken: Dictionary = {}, upgrades: MoveUpgradesConfig = null) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in numbers(move, taken, upgrades):
		parts.append("%s %s" % [row[0], row[1]])
	return " · ".join(parts)


## I fatti della scheda di una mossa che il mostro ha, nella pagina in cui si
## sceglie chi lascia il posto. blocked: perché non si può scegliere ("" = si
## può: allora dice quante carte si perdono).
static func slot_facts(move: TechniqueData, element: TypeData, blocked: String, taken: Dictionary, upgrades: MoveUpgradesConfig) -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = blocked.to_upper() if blocked != "" else "LASCIA IL POSTO"
	facts.who = element.display_name if element != null else ""
	facts.title = move.display_name
	for row: PackedStringArray in numbers(move, taken, upgrades):
		facts.add_row(row[0], "", row[1])
	if blocked == "":
		facts.add_row("CARTE PERSE", "", str(card_count(taken)))
	facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element))
	facts.duel = TechniqueInfo.duel_line(move)
	return facts
