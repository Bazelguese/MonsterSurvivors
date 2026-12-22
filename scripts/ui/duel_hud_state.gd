class_name DuelHudState
extends RefCounted
## Quello che la schermata del duello sa in questo momento: lo scrive DuelHud
## ascoltando il duello, lo leggono i pezzi che disegnano. Qui stanno anche le
## parole ricavate dai dati (nomi, tacche, segni delle voci).

## Il segno di una voce, dal più importante.
enum Sign { NONE, CLOSES, REACTION, WEAK, RESIST, REST, FOCUS, IDLE }

const ROLE_NAMES: PackedStringArray = ["prepara", "spinge", "chiude"]
const CLOSES_PREFIX: String = "CHIUDE! "

## Il boss non ha ancora scelto chi colpire.
const NO_TARGET: int = -2

var setup: DuelSetup
var boss: BossData
var side: int = DuelSystem.Side.PLAYER
var round: int = 1
var ended: bool = false
## Il boss sta entrando in scena: la schermata non c'è ancora.
var entering: bool = false
## Nel turno del boss c'è una scena (contrattacco, KO, ruggito, finale): niente
## da parare adesso.
var in_scene: bool = false
var won: bool = false

# --- Il boss ---
var boss_hp: int = 0
var boss_max_hp: int = 1
var stagger: int = 0
var stagger_max: int = 0
var down: bool = false
## A terra dal turno del giocatore: il suo prossimo turno lo salta. Se cade nel
## suo turno, invece, al prossimo si rialza e attacca.
var skips_turn: bool = false
var mark: TypeData
var boss_states: PackedStringArray = PackedStringArray()
var vulnerable: bool = false
var burn_turns: int = 0
var dazed: bool = false
var lingers: int = 0
## Trappole, mosse che restano, creature.
var waiting: PackedStringArray = PackedStringArray()
var attack_name: String = ""

# --- Il domatore e la squadra ---
var tamer_hp: int = 0
var tamer_max_hp: int = 1
var shield: bool = false
var barrier: int = 0
var boost: bool = false
var focus: float = 0.0
var focus_max: float = 1.0
var charge: float = 0.0
var charge_max: float = 0.0
var life: Dictionary = {}  # mostro -> Vector2(vita, massima)
var knocked: Dictionary = {}
var shielded: Dictionary = {}
var dug: Dictionary = {}
var stages: Dictionary = {}
var lines: Dictionary = {}  # mostro -> [nome, tacche, massimo]
var can_act: PackedByteArray = PackedByteArray()
## Chi prende di mira il boss (-1 = il domatore, NO_TARGET = ancora nessuno).
var target: int = NO_TARGET

# --- La scelta (vuota mentre un mostro agisce o tocca al boss) ---
var fighter: int = -1
## La lista è quella dei bersagli ("su chi?"), per la mossa asking.
var targeting: bool = false
var asking: String = ""
var cursor: int = 0
var names: PackedStringArray = PackedStringArray()
var elements: Array[TypeData] = []
var costs: PackedFloat32Array = PackedFloat32Array()
var damages: PackedInt32Array = PackedInt32Array()
var matchups: PackedInt32Array = PackedInt32Array()
var affordable: PackedByteArray = PackedByteArray()
var reactions: PackedStringArray = PackedStringArray()
var notes: PackedStringArray = PackedStringArray()
var roles: PackedInt32Array = PackedInt32Array()
var closes: PackedByteArray = PackedByteArray()


func is_choosing() -> bool:
	return not names.is_empty() and not ended


## Vero mentre una mossa si gioca: si vedono solo vita del boss e squadra.
func is_playing() -> bool:
	return names.is_empty() and (side == DuelSystem.Side.PLAYER or in_scene) and not ended


func is_all_out_ready() -> bool:
	return charge_max > 0.0 and charge >= charge_max


func fighter_count() -> int:
	return setup.fighters.size() if setup != null else 0


func stage_of(index: int) -> int:
	return clampi(stages.get(index, setup.fighters[index].stage) as int, 1, 3)


func fighter_name(index: int) -> String:
	if index < 0 or index >= fighter_count():
		return ""
	return setup.fighters[index].monster.name_at(stage_of(index) - 1)


func fighter_color(index: int) -> Color:
	if index < 0 or index >= fighter_count() or setup.fighters[index].monster.primary_type == null:
		return Color.WHITE
	return ElectricUi.vivid(setup.fighters[index].monster.primary_type.color)


## Chi altro può ancora agire: "Fioretto o Lampuro" ("" se nessuno).
func others_to_act() -> String:
	var others: PackedStringArray = PackedStringArray()
	for i: int in can_act.size():
		if i != fighter and can_act[i] == 1:
			others.append(fighter_name(i))
	return " o ".join(others)


## Vero se il mostro ha già agito in questo turno del giocatore.
func has_acted(index: int) -> bool:
	return side == DuelSystem.Side.PLAYER and index < can_act.size() and can_act[index] == 0 and not knocked.has(index)


## Il segno e gli stati del boss, in parole (le cose in attesa sono in waiting).
func boss_notes() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if mark != null:
		out.append("segno: %s" % mark.display_name)
	out.append_array(boss_states)
	if vulnerable:
		out.append("vulnerabile")
	if burn_turns > 0:
		out.append("brucia (%d)" % burn_turns)
	if dazed:
		out.append("frastornato")
	if lingers > 0:
		out.append("resta (%d)" % lingers)
	return out


## Il nome dell'elemento della voce row ("" se non ne ha).
func element_label(row: int) -> String:
	if row < 0 or row >= elements.size() or elements[row] == null:
		return ""
	return elements[row].display_name


func row_color(row: int) -> Color:
	if row < elements.size() and elements[row] != null:
		return ElectricUi.vivid(elements[row].color)
	return fighter_color(fighter)


func is_usable(row: int) -> bool:
	return row < affordable.size() and affordable[row] == 1


## La voce adesso incassa: si accende.
func is_lit(row: int) -> bool:
	return not targeting and is_usable(row) and row < closes.size() and closes[row] == 1


func cost_text(row: int) -> String:
	if targeting:
		return ""
	return "gratis" if costs[row] <= 0.0 else "%d Focus" % roundi(costs[row])


## La nota intera della voce, senza il "CHIUDE!" davanti (lo dice il segno).
func note_text(row: int) -> String:
	if targeting:
		return _target_note(row)
	return notes[row].trim_prefix(CLOSES_PREFIX) if row < notes.size() else ""


# Per un bersaglio: la sua vita adesso, o perché non si può scegliere.
func _target_note(row: int) -> String:
	if row > fighter_count():
		return "torna alle mosse"
	var now: String = "vita %d / %d" % [tamer_hp, tamer_max_hp]
	if row > 0:
		var held: Vector2 = life.get(row - 1, Vector2.ONE)
		now = "a terra" if knocked.has(row - 1) else "vita %d / %d" % [roundi(held.x), roundi(held.y)]
	return now if is_usable(row) else now + " · non gli serve"


## Tutti i segni che valgono per la voce, dal più importante.
func signs_of(row: int) -> Array[Sign]:
	var out: Array[Sign] = []
	if targeting:
		return out
	var usable: bool = is_usable(row)
	if is_lit(row):
		out.append(Sign.CLOSES)
	if usable and row < reactions.size() and not reactions[row].is_empty():
		out.append(Sign.REACTION)
	if matchups[row] > 0:
		out.append(Sign.WEAK)
	elif matchups[row] < 0:
		out.append(Sign.RESIST)
	if not usable:
		if notes[row] == DuelSystem.REST_NOTE:
			out.append(Sign.REST)
		elif costs[row] > focus:
			out.append(Sign.FOCUS)
		else:
			out.append(Sign.IDLE)
	return out


## Il segno solo delle voci non scelte: il più importante.
func sign_of(row: int) -> Sign:
	var all: Array[Sign] = signs_of(row)
	return all[0] if not all.is_empty() else Sign.NONE


## Il segno in parole; full = come si legge sulla voce scelta.
func sign_text(row: int, sign: Sign, full: bool) -> String:
	match sign:
		Sign.CLOSES:
			return "CHIUDE!"
		Sign.REACTION:
			return "reazione: %s" % reactions[row] if full else "reazione"
		Sign.WEAK:
			return "DEBOLE!"
		Sign.RESIST:
			return "resiste"
		Sign.REST:
			return "riposa"
		Sign.FOCUS:
			return "poco Focus"
		Sign.IDLE:
			return "ora no"
	return ""


## Il ruolo della voce ("" se non ne ha).
func role_text(row: int) -> String:
	if targeting or row >= roles.size() or roles[row] < 0 or roles[row] >= ROLE_NAMES.size():
		return ""
	return ROLE_NAMES[roles[row]]


## Le tacche del mostro: [nome, tacche, massimo] (vuoto se non ne ha).
func line_of(index: int) -> Array:
	return lines.get(index, [])


func clear_choice() -> void:
	names = PackedStringArray()
	targeting = false
