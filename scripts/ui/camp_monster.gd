class_name CampMonster
extends RefCounted
## Un mostro nella pagina Squadra: quello che se ne sa, tenuto in pari dai segnali (CampMenu), e le
## frasi che se ne leggono. Un'informazione nuova di un mostro è una riga qui.

enum Where { FIELD, RESERVE, AWAY }

## L'elenco delle carte che potenziano una mossa, per dirle col loro nome.
const UPGRADES: MoveUpgradesConfig = preload("res://data/config/move_upgrades.tres")


## Una mossa in campo, coi numeri veri di adesso.
class Move:
	var data: TechniqueData
	## Le carte prese ({tipo: volte}) e la gemma (null = nessuna).
	var cards: Dictionary = {}
	var gem: MoveGemData


var index: int = 0
var data: MonsterData
var display_name: String = ""
var picture: Texture2D
var stage: int = 0
var level: int = 1
var life: float = 0.0
var max_life: float = 0.0
var is_down: bool = false
var where: Where = Where.FIELD
var moves: Array[Move] = []
var passive: PassiveData
## Come le manda il gioco: "Rallenta 37/100 → Downpour", "Evolve: Liv. 5".
var goal: String = ""
var growth: String = ""


func element() -> TypeData:
	return data.primary_type


func floats() -> bool:
	return data.floats if data.stages.is_empty() else data.stages[_stage()].floats


func faces_right() -> bool:
	return data.sprite_faces_right if data.stages.is_empty() else data.stages[_stage()].sprite_faces_right


## Il suo scheletro (null = non ce l'ha).
func rig() -> RigData:
	return data.rig_at(_stage())


## Quanta vita ha, da 0 a 1.
func life_share() -> float:
	return life / maxf(max_life, 1.0)


# --- Cosa se ne legge ----------------------------------------------------------------------

## Sulla testa: elemento e livello, o perché non sta attorno al fuoco.
func tag() -> String:
	if is_down:
		return "a terra"
	match where:
		Where.RESERVE:
			return "in riserva"
		Where.AWAY:
			return "via"
	return "%s, %d" % [data.element_words(stage), level]


func lead() -> String:
	return "%s, %s %d. Vita %d su %d" % [data.element_words(stage), "liv." if data.has_two_elements(stage) else "livello", level, ceili(life), ceili(max_life)]


## Dov'è, se non è in campo in piedi ("" = lo è).
func place_line() -> String:
	var words: PackedStringArray = PackedStringArray()
	if is_down:
		words.append("A terra.")
	if where == Where.RESERVE:
		words.append("In riserva.")
	elif where == Where.AWAY:
		words.append("È via, in un passaggio: torna da sé.")
	return " ".join(words)


## "danno 10, ogni 7 s": chi non fa danno dice solo ogni quanto torna.
static func numbers(move: Move) -> String:
	var said: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in MoveChoice.numbers(move.data, {}, null, move.gem):
		said.append("ogni %s" % row[1] if row[0] == "RICARICA" else "%s %s" % [row[0].to_lower(), row[1]])
	return ", ".join(said)


## Cosa fa, senza i numeri che stanno di fianco, e l'elemento se non è quello del mostro.
func does(move: Move) -> String:
	var said: String = ChoiceFacts.without_numbers(TechniqueInfo.without_foreign(TechniqueInfo.describe(move.data, move.data.type), data)).replace(" · ", ", ")
	if said == "":
		said = "Solo danno"  # Whiplash
	if move.data.type != null and move.data.type != element():
		return "%s. %s" % [move.data.type.display_name, said]
	return said


## Il carattere: il nome, e quando vale e cosa fa.
static func character(move: Move) -> PackedStringArray:
	var nature: MoveCharacterData = move.data.character
	if nature == null:
		return PackedStringArray()
	return PackedStringArray([nature.display_name, "%s, %s" % [_capital(nature.when_text), nature.text]])


## La gemma e le carte prese: [nome, cosa fa] per riga.
static func gifts(move: Move) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if move.gem != null:
		# Doppia natura dice qual è il secondo carattere.
		var gives: String = move.gem.text if move.gem.second == null else "anche %s: %s, %s" % [move.gem.second.display_name, move.gem.second.when_text, move.gem.second.text]
		rows.append(PackedStringArray([move.gem.display_name, "%s, %s" % [_capital(gives), move.gem.price_text]]))
	var taken: PackedStringArray = PackedStringArray()
	for id: StringName in move.cards:
		var times: int = move.cards[id]
		taken.append(_card_name(move.data.source_file(), id) if times == 1 else "%s per %d" % [_card_name(move.data.source_file(), id), times])
	if not taken.is_empty():
		rows.append(PackedStringArray(["Carte", _capital(", ".join(taken))]))
	return rows


static func _card_name(move: TechniqueData, id: StringName) -> String:
	for kind: MoveUpgradeData in UPGRADES.kinds:
		if kind.id == id:
			return kind.display_name.to_lower()
	var change: MoveAlterationData = UPGRADES.alteration_of(move, id)
	return change.short_name.to_lower() if change != null else String(id)


## La prossima mossa: "Imparerà Downpour: rallenta 37 su 100." ("" = nessuna).
func goal_line() -> String:
	var halves: PackedStringArray = goal.split(" → ")
	if halves.size() < 2:
		return ""
	return "Imparerà %s: %s." % [halves[1], _plain(halves[0].left(1).to_lower() + halves[0].substr(1))]


## Il prossimo stadio: "Evolve: terrore 23 su 50, o livello 12." ("" = è l'ultimo).
func growth_line() -> String:
	if growth.is_empty():
		return ""
	var said: String = _plain(growth)
	return said if said.ends_with("!") else said + "."


# I segni corti delle caselle, scritti per esteso.
static func _plain(said: String) -> String:
	var counts: RegEx = RegEx.create_from_string("(\\d+)/(\\d+)")
	return counts.sub(said, "$1 su $2", true).replace("  ·  ", ", ").replace("Liv.", "livello")


static func _capital(said: String) -> String:
	return said.left(1).to_upper() + said.substr(1)


func _stage() -> int:
	return clampi(stage, 0, data.stages.size() - 1)
