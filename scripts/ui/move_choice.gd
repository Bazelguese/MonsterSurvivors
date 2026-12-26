class_name MoveChoice
extends RefCounted
## I numeri e le schede di una mossa nelle schermate di scelta (mossa da
## imparare, firma nuova nell'evoluzione): danno e ricarica coi potenziamenti
## presi, senza le statistiche del mostro (così una mossa nuova e una che il
## mostro ha già si confrontano alla pari) e quante carte si perdono lasciando
## una mossa; coi colpi legati, anche il carattere e la gemma. Solo conti.

const GOLD: Color = Color(1.0, 0.8, 0.3)


## Sotto i numeri, coi colpi legati (links): carattere, gemma e duello; senza,
## la frase del duello di sempre.
static func notes(move: TechniqueData, links: LinksConfig, gem: MoveGemData = null) -> String:
	return TechniqueInfo.notes(move, gem) if links != null else TechniqueInfo.duel_line(move)


## Il carattere della mossa (e la gemma), "" coi colpi legati spenti.
static func character_line(move: TechniqueData, links: LinksConfig, gem: MoveGemData = null) -> String:
	return TechniqueInfo.character_line(move, gem) if links != null else ""


## Il posto della mossa (il file) del mostro fra le mosse in campo dette dalla
## squadra: files e owner_slots vanno in parallelo (-1 = non c'è).
static func index_of(move: TechniqueData, monster: int, files: Array[TechniqueData], owner_slots: PackedInt32Array) -> int:
	for k: int in files.size():
		if files[k] == move and k < owner_slots.size() and owner_slots[k] == monster:
			return k
	return -1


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


## Danno (o danno al secondo) e ricarica di una mossa, col prezzo della sua gemma
## (null = nessuna): [etichetta, valore].
static func numbers(move: TechniqueData, taken: Dictionary = {}, upgrades: MoveUpgradesConfig = null, gem: MoveGemData = null) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if move.damage > 0.0:
		rows.append(PackedStringArray(["DANNO", ChoiceFacts.number(move.damage * factor("damage", taken, upgrades) * LinkRules.gem_factor(gem, "damage"))]))
	elif move.damage_per_second > 0.0:
		rows.append(PackedStringArray(["DANNO AL SECONDO", ChoiceFacts.number(move.damage_per_second * factor("damage_per_second", taken, upgrades) * LinkRules.gem_factor(gem, "damage_per_second"))]))
	if move.cooldown > 0.0:
		rows.append(PackedStringArray(["RICARICA", "%s s" % ChoiceFacts.number(move.cooldown * factor("cooldown", taken, upgrades) * LinkRules.gem_factor(gem, "cooldown"))]))
	return rows


## Gli stessi numeri su una riga: "DANNO 12 · RICARICA 7 s".
static func numbers_line(move: TechniqueData, taken: Dictionary = {}, upgrades: MoveUpgradesConfig = null, gem: MoveGemData = null) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in numbers(move, taken, upgrades, gem):
		parts.append("%s %s" % [row[0], row[1]])
	return " · ".join(parts)


## Le scritte su una firma quando si sceglie chi lascia il posto.
const LAST_SIGNATURE: String = "Ultima firma ◆ · resta"
const LEAVING_SIGNATURE: String = "FIRMA ◆ · LASCIA IL POSTO"


## I fatti della scheda di una mossa che il mostro ha, nella pagina in cui si
## sceglie chi lascia il posto. blocked: perché non si può scegliere ("" = si
## può: allora dice quante carte si perdono). Coi colpi legati (links) c'è il
## carattere e, se la mossa ha la gemma gem, la riga che dice che si perde.
static func slot_facts(move: TechniqueData, element: TypeData, blocked: String, taken: Dictionary, upgrades: MoveUpgradesConfig, links: LinksConfig = null, gem: MoveGemData = null) -> ChoiceFacts:
	var priced: MoveGemData = gem if links != null else null
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = blocked.to_upper() if blocked != "" else "LASCIA IL POSTO"
	facts.who = element.display_name if element != null else ""
	facts.title = move.display_name
	for row: PackedStringArray in numbers(move, taken, upgrades, priced):
		facts.add_row(row[0], "", row[1])
	if blocked == "":
		facts.add_row("CARTE PERSE", "", str(card_count(taken)))
	if priced != null:
		facts.add_row("GEMMA PERSA" if blocked == "" else "GEMMA", "", gem.display_name)
	facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element, priced))
	facts.duel = notes(move, links)
	return facts
