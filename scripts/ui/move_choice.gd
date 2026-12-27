class_name MoveChoice
extends RefCounted
## I numeri e le schede di una mossa nelle schermate di scelta (mossa da
## imparare, firma nuova nell'evoluzione): danno e ricarica coi potenziamenti
## presi, senza le statistiche del mostro (così una mossa nuova e una che il
## mostro ha già si confrontano alla pari) e quante carte si perdono lasciando
## una mossa; coi colpi legati, anche il carattere e la gemma. Solo conti.

const GOLD: Color = Color(1.0, 0.8, 0.3)
## I tasti delle mosse d'inizio, nelle schermate in cui si scelgono, e le loro azioni.
const START_KEYS: PackedStringArray = ["Q", "E", "R", "F", "T", "G"]
const START_ACTIONS: Array[StringName] = [&"focus_technique_1", &"focus_technique_2", &"focus_technique_3", &"focus_technique_4", &"start_move_5", &"start_move_6"]
## Fino a quante fasce tengono sotto la frase del duello: di più non ci starebbero,
## e la frase della mossa guardata si legge sul poster.
const FULL_RIBBONS: int = 4
const CROWDED_SLIM: float = 0.76


## Il tasto premuto fra quelli delle mosse d'inizio (-1 = nessuno).
static func start_key(event: InputEvent, count: int) -> int:
	for k: int in mini(count, START_ACTIONS.size()):
		if event.is_action_pressed(START_ACTIONS[k]):
			return k
	return -1


## I tasti da nominare: "Q, E, R, F" (between: cosa ci va in mezzo).
static func start_keys(count: int, between: String = ", ") -> String:
	return between.join(START_KEYS.slice(0, count))


## Una fascia di una pagina con count mosse d'inizio: oltre le quattro è più bassa, e
## più stretta quanto le ultime si spostano a destra (step). Prima di setup.
static func crowd(ribbon: ChoiceRibbon, count: int, step: float) -> void:
	if count > FULL_RIBBONS:
		ribbon.slim_scale = CROWDED_SLIM
		ribbon.ribbon_width -= step * (count - FULL_RIBBONS)


## Accanto al nome di una mossa d'inizio: l'elemento; quando le fasce sono troppe per
## la banda sotto, anche il carattere e la statistica che allena.
static func who_line(move: TechniqueData, element: TypeData, links: LinksConfig, count: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if element != null:
		parts.append(element.display_name)
	if count > FULL_RIBBONS:
		if links != null and move.character != null:
			parts.append(move.character.display_name)
		if TechniqueInfo.trains_short(move) != "":
			parts.append(TechniqueInfo.trains_short(move))
	return " · ".join(parts)


## Quando le fasce sono troppe per la frase del duello: la mossa guardata sul poster.
static func poster_note(move: TechniqueData, links: LinksConfig) -> String:
	return "%s · %s" % [move.display_name, notes(move, links).replace("\n", " · ")]


static func start_key_name(k: int) -> String:
	return START_KEYS[k] if k < START_KEYS.size() else "-"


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
