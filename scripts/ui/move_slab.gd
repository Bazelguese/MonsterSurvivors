class_name MoveSlab
extends RefCounted
## La lastra di una mossa che può lasciare il posto a un'altra (smalto): la usano la mossa da imparare e la
## firma dell'evoluzione. Il prezzo (carte e gemma perse) non sta fra i numeri: è scritto a parole, in rosso.

const WIDE: float = 968.0
const TALL: float = 86.0
const GAP: float = 30.0
const LINE: int = 26
const LINE_STEP: float = 30.0
const TURNS: PackedFloat32Array = [-0.006, 0.005, -0.004, 0.006]
const LOST_CARDS: String = "CARTE PERSE"
const LOST_GEM: String = "GEMMA PERSA"


## facts = MoveChoice.slot_facts; lost = le carte che si perdono; blocked = perché resta ("" = può lasciare il posto).
static func make(key: String, facts: ChoiceFacts, tones: EnamelTones, is_signature: bool, lost: int, blocked: String) -> ChoiceSlab:
	var slab: ChoiceSlab = ChoiceSlab.new()
	slab.key_text = key
	slab.facts = facts
	slab.tones = tones
	slab.enabled = blocked == ""
	var gem: String = ""
	var rows: Array[PackedStringArray] = []
	for row: PackedStringArray in facts.rows:
		if row[0] == LOST_GEM:
			gem = row[2]
		elif row[0] != LOST_CARDS:
			rows.append(row)
	facts.rows = rows
	# Il rombo delle firme non è nel carattere dell'interfaccia: lo dice la parola.
	facts.tag = facts.tag.replace(" ◆", "").replace("◆ ", "")
	var price: PackedStringArray = PackedStringArray()
	if lost > 0:
		price.append("1 carta" if lost == 1 else "%d carte" % lost)
	if gem != "":
		price.append("la gemma %s" % gem)
	var kind: String = "Firma" if is_signature else facts.who
	if not slab.enabled:
		slab.brief = blocked
	else:
		slab.brief = kind if price.is_empty() else "%s  ·  perde %s" % [kind, " e ".join(price)]
		slab.warning = "" if price.is_empty() else "Perde %s" % " e ".join(price)
	slab.wide = WIDE
	slab.short_tall = TALL
	slab.line = LINE
	slab.line_step = LINE_STEP
	return slab


## Dove se ne scelgono alcune (mosse d'inizio, nel patto e nella squadra offerta): la riga sotto il nome.
static func brief_of(move: TechniqueData, is_taken: bool, links: LinksConfig) -> String:
	var said: PackedStringArray = PackedStringArray()
	if is_taken:
		said.append("Presa")
	if links != null and move.character != null:
		said.append(move.character.display_name)
	if TechniqueInfo.trains_short(move) != "":
		said.append(TechniqueInfo.trains_short(move))
	return "  ·  ".join(said)


## Tutto quello che dice quella guardata: cosa fa, il carattere, il duello. [testo, colore].
static func told(move: TechniqueData, element: TypeData, links: LinksConfig, tones: EnamelTones) -> Array[Array]:
	var notes: PackedStringArray = ChoiceSlab.split_notes(MoveChoice.notes(move, links))
	var out: Array[Array] = [["%s: %s%s" % [move.display_name, element.display_name + " · " if element != null else "", ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element))], Enamel.CONFIG.paper]]
	for k: int in 2:
		if notes[k] != "":
			out.append([notes[k].replace("\n", " · "), [tones.tones[4], Enamel.CONFIG.bright][k]])
	return out
