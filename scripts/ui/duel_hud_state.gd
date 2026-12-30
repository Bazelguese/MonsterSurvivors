class_name DuelHudState
extends RefCounted
## Quello che la schermata del duello sa in questo momento: lo scrive DuelHud
## ascoltando il duello, lo leggono i pezzi che disegnano. Qui stanno anche le
## parole ricavate dai dati (nomi, tacche, segni delle voci).

## Il rosso dell'allarme: titolo, menu e bordi.
const ALARM_COLOR: Color = Color(1.0, 0.2, 0.28)

## Il segno di una voce, dal più importante.
enum Sign { NONE, CLOSES, REACTION, ORDER, WEAK, RESIST, REST, FOCUS, IDLE, BLOCKED }

## Come comincia quello che una passiva aggiunge a una voce, e quante lettere ce ne stanno su una striscia.
const PASSIVE_WORD: String = "passiva: "
const PASSIVE_ROOM: int = 17
const ROLE_NAMES: PackedStringArray = ["prepara", "spinge", "chiude"]
const CLOSES_PREFIX: String = "CHIUDE! "

## Il boss non ha ancora scelto chi colpire.
const NO_TARGET: int = -2
## Il colore di ogni modo di intervenire (DuelIntervention.Style).
const STYLE_COLORS: Array[Color] = [Color(0.42, 0.66, 1.0), Color(1.0, 0.56, 0.24), Color(0.42, 0.9, 0.95), Color(0.5, 0.92, 0.5)]
const LOSS_COLOR: Color = Color(1.0, 0.36, 0.36)
const GAIN_COLOR: Color = Color(0.4, 0.92, 0.48)
const SOAK_COLOR: Color = Color(0.5, 0.82, 1.0)
const BOSS_COLOR: Color = Color(1.0, 0.78, 0.25)
const WARM_COLOR: Color = Color(1.0, 0.36, 0.3)
const REACTION_COLOR: Color = Color(0.5, 0.95, 1.0)
const TAMER_COLOR: Color = Color(1.0, 0.82, 0.25)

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
## Un attacco si gioca: la schermata è via, si vedono solo la scena e i numeri del danno.
var away: bool = false
## Ci si difende: se ne va a lame, non morbida.
var blades: bool = false
## Quanto è uscito ogni pezzo (0 = al suo posto, 1 = via), nell'ordine in cui se ne vanno
## (DuelHudPart.leave_slot).
var gone: PackedFloat32Array = PackedFloat32Array()
## I pezzi che restano (stesso ordine), e se resta la barra del Focus: quello che l'ordine tocca.
var stays: PackedInt32Array = PackedInt32Array()
var focus_stays: bool = false

# --- L'allarme (docs/PIANO_ALLARME.md) ---
## Il boss attacca e si sceglie chi interviene; è il primo attacco del turno?
var alarm: bool = false
var alarm_strong: bool = false
## Il battito, come un cuore: quanto è forte adesso (0-1), e verso dove spinge
## (lungo al massimo 1).
var pulse: float = 0.0
var jolt: Vector2 = Vector2.ZERO
## Chi prenderà i colpi: {who (0 = domatore, i+1 = mostro i), face, mirrored, eyes,
## color}, come lo dà la scena.
var prey: Array[Dictionary] = []

# --- Il boss ---
var boss_hp: int = 0
var boss_max_hp: int = 1
var stagger: int = 0
var stagger_max: int = 0
## Il pezzo riempito della tacca dopo (0-1).
var stagger_part: float = 0.0
var down: bool = false
## A terra dal turno del giocatore: il suo prossimo turno lo salta. Se cade nel
## suo turno, invece, al prossimo si rialza e attacca.
var skips_turn: bool = false
## La vena del sonno: deve ancora saltare un turno; e se lo sta saltando.
var sleepy: bool = false
## La regola del boss: come sta, e l'elemento dell'enigma (null = nessuno).
var rule_notes: PackedStringArray = PackedStringArray()
## Cosa chiede la sfinge in questo giro: mostro -> Array[RiddleAsk].
var asks: Dictionary[int, Array] = {}
var riddle: TypeData
## L'attacco in corso colpisce tutti i mostri.
var sweeping: bool = false
## Chi prende i colpi dell'attacco in corso (DuelBlows.Spread) e, se ognuno ha il suo bersaglio, quale
## (0 = domatore, i+1 = mostro i).
var spread: int = DuelBlows.Spread.ONE
var drawn: PackedInt32Array = PackedInt32Array()
## Per chi si interviene, quando i colpi vanno su più d'uno.
var guarded_target: int = NO_TARGET
var sleeping: bool = false
var mark: TypeData
## Quante reazioni fa ancora il segno.
var mark_depth: int = 1
## Il segno che sta insieme all'altro (Doppia traccia).
var second_mark: TypeData
var boss_states: PackedStringArray = PackedStringArray()
var vulnerable: bool = false
var burn_turns: int = 0
var dazed: bool = false
var lingers: int = 0
## Trappole, mosse che restano, creature.
var waiting: PackedStringArray = PackedStringArray()
var attack_name: String = ""
## Quanti colpi tira l'attacco (0 = non lo si sa ancora).
var attack_hits: int = 0
## È l'attacco speciale: sul domatore, con l'anello.
var attack_special: bool = false
## Il boss tiene il domatore sotto la zampa: lo dice la scena.
var held: bool = false
## Il boss si sta caricando: il nome dell'attacco speciale ("" = no).
var special_name: String = ""

# --- Interventi (docs/PIANO_INTERVENTI.md) ---
## Il duello si gioca con gli interventi, al posto di parate e schivate.
var with_help: bool = false
## Le voci sono i modi di intervenire del mostro fighter.
var helping: bool = false
var help_rows: Array[DuelInterventions.Row] = []
## Il buio: non si sa chi punta il boss; e le voci sono chi coprire (la seconda scelta).
var dark: bool = false
var covering: bool = false
## Chi è già intervenuto in questo turno del boss (1 = sì).
var helped: PackedByteArray = PackedByteArray()
## A che forza aiuta ogni mostro (1 = piena); vuoto se la guardia è spenta.
var help_factors: PackedFloat32Array = PackedFloat32Array()
## Gli scudi che assorbono (0 = domatore, i+1 = mostro i).
var soaks: Dictionary = {}
## Incoraggiati: mostro -> quanto farà in più la sua prossima mossa che colpisce.
var cheers: Dictionary = {}
## Chi è affilato (Whetstone).
var honed: Dictionary = {}
## Chi riceverà il primo attacco del boss (0 = domatore, i+1; -1 = nessuno).
var threat: int = -1

# --- Ordini (docs/PIANO_ORDINI_DOMATORE.md) ---
## Le voci sono gli ordini del domatore (fighter è allora il numero dopo
## l'ultimo mostro).
var ordering: bool = false
var order_rows: Array[DuelOrders.Row] = []
## La riserva: chi può entrare con un cambio.
var bench: Array[DuelBench.Seat] = []
## L'ordine che aspetta la sua mossa ("" = nessuno).
var order_text: String = ""
## Vero se in questo turno del giocatore l'ordine è già stato dato.
var order_done: bool = false
## Le azioni che restano nel round, su quante (total 0 = non si contano).
var actions_left: int = 0
var actions_total: int = 0
## Cosa dà l'ordine attivo a ogni voce ("" = niente).
var boosts: PackedStringArray = PackedStringArray()
## Per ogni voce, le reazioni che farebbe: [nome, cosa succede, prezzo], una dopo l'altra.
var reaction_cards: Array[PackedStringArray] = []

# --- Preparazioni (docs/PIANO_CLASSI.md, sezione 2) ---
## Lo stato comune che ogni voce lascia, o che vuole (null = nessuno).
var openings: Array[DuelOpeningData] = []
## Come ogni mostro ha lasciato il boss in questo round (null = non ha preparato).
var prepared: Array[DuelOpeningData] = []
## Chi l'ha lasciato così difendendo, nel turno del boss di prima: può ancora agire.
var guarded: Dictionary[int, bool] = {}

# --- Le classi (docs/PIANO_CLASSI.md, sezione 4) ---
## Chi rientra dopo un giro fermo: il danno in più di ogni mostro (0 = niente).
var returning: PackedFloat32Array = PackedFloat32Array()
## I cartellini delle passive: bersaglio (0 = il domatore, i+1 = il mostro i) -> parola.
var passive_tags: Dictionary[int, String] = {}
## Il danno in più dei mostri col boss a terra (0 = niente).
var downed_bonus: float = 0.0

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
## Si guardano tutti per scegliere chi agisce; se no si è addosso a uno.
var overview: bool = true
## Chi è nel mirino si vede nella scena (se no lo dice la sua casella).
var threat_in_view: bool = false
## Da dove nasce il ventaglio: la terra davanti a chi si guarda, in parti dello
## schermo (INF = non si sa ancora).
var menu_root: Vector2 = Vector2.INF
## La lista è quella dei bersagli ("su chi?"), per la mossa asking.
var targeting: bool = false
var asking: String = ""
var asking_row: int = 0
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


## Si sceglie chi agisce: la vista generale coi nomi.
func picks_who() -> bool:
	return is_choosing() and overview and not targeting and not helping


## Si sceglie cosa fa, su chi, o come interviene: il ventaglio.
func picks_what() -> bool:
	return is_choosing() and not picks_who()


## Perché il mostro adesso non può agire ("" se può).
func idle_reason(index: int) -> String:
	if index < can_act.size() and can_act[index] == 1:
		return ""
	if index == fighter_count():
		return "ordine dato"
	if knocked.has(index):
		return "a terra"
	if index < can_act.size() and can_act[index] == DuelSystem.RISEN:
		return "appena rialzato"
	if index < can_act.size() and can_act[index] == DuelSystem.ASLEEP:
		return "dorme"
	if index < can_act.size() and can_act[index] == DuelSystem.SHUT_OUT:
		return "agisce solo un altro"
	if index < can_act.size() and can_act[index] == DuelSystem.TIRED:
		return "riposa un giro"
	return "azioni finite" if index < can_act.size() and can_act[index] == DuelSystem.NO_ACTIONS else "ha agito"


## Quante voci ha la lista di chi agisce: i mostri, e il domatore se dà ordini.
func who_count() -> int:
	return maxi(can_act.size(), fighter_count())


## Vero se adesso è scelto il domatore.
func is_tamer_picked() -> bool:
	return is_choosing() and fighter == fighter_count()


## Il ritratto del domatore vestito dal guardaroba, e dove ha gli occhi (null = quello della classe).
var worn_face: Texture2D
var worn_eyes: Vector2


## Il ritratto del domatore: com'è vestito, se no quello della classe scelta, o spare se non c'è.
func tamer_face(spare: Texture2D) -> Texture2D:
	if worn_face != null:
		return worn_face
	var chosen: ClassData = setup.tamer_class if setup != null else null
	return chosen.tamer_face if chosen != null and chosen.tamer_face != null else spare


## Vero se in questo turno del giocatore l'ordine è già stato dato.
func is_order_given() -> bool:
	if actions_total > 0:
		return side == DuelSystem.Side.PLAYER and order_done
	return side == DuelSystem.Side.PLAYER and can_act.size() > fighter_count() and can_act[fighter_count()] == 0


## Vero mentre si sceglie chi entra dalla riserva: l'ultima voce torna agli ordini.
func asks_who_enters() -> bool:
	return ordering and not targeting and not order_rows.is_empty() and order_rows[-1].goes_back


## La domanda di "su chi?".
func question() -> String:
	if not ordering:
		return "chi porta giù?" if picks_carried() else "su chi?"
	if asking_row < order_rows.size() and order_rows[asking_row].order != null and order_rows[asking_row].order.kind == DuelOrderData.Kind.PROTECT:
		return "chi protegge?"
	return "al posto di chi?" if entering_seat() >= 0 else "chi rialzi?"


## Vero se il bersaglio che si sceglie è chi scende con la talpa.
func picks_carried() -> bool:
	return targeting and not ordering and asking_row > setup.fighters[fighter].moves.size()


## La passiva del mostro, se la porta ("" = nessuna).
func passive_name(index: int) -> String:
	if setup == null or index < 0 or index >= fighter_count() or setup.fighters[index].passive == null:
		return ""
	return setup.fighters[index].passive.display_name


## Chi della riserva sta per entrare con la voce col cursore, o con quella già scelta (-1 = nessuno).
func entering_seat() -> int:
	if not ordering or order_rows.is_empty() or picks_who():
		return -1
	var row: int = asking_row if targeting else cursor
	return order_rows[row].entrant if row < order_rows.size() else -1


## Vero se la voce row è "Passa al boss" e un mostro potrebbe ancora agire.
func wastes_round(row: int) -> bool:
	return ordering and not targeting and row < order_rows.size() and order_rows[row].order == null and can_act.slice(0, fighter_count()).has(1)


## Cosa può ancora fare il domatore, sotto il suo nome nella vista generale.
func actions_text() -> String:
	if actions_total == 0:
		return "un ordine per giro, in più"
	if actions_left == 0:
		return "azioni finite"
	return "%s, %s" % ["1 azione" if actions_left == 1 else "%d azioni" % actions_left, "ordine dato" if order_done else "un ordine a round"]


## Il meglio che promettono le mosse di chi è scelto: [testo, colore].
func promises() -> Array[Array]:
	if ordering:
		return _order_promises()
	var seen: Array[Sign] = []
	for row: int in names.size():
		if is_usable(row):
			seen.append_array(signs_of(row))
	var out: Array[Array] = []
	if not return_text(fighter).is_empty():
		out.append([return_text(fighter), GAIN_COLOR])
	if seen.has(Sign.CLOSES):
		out.append(["può CHIUDERE!", WARM_COLOR])
	if seen.has(Sign.REACTION):
		out.append(["reazione", REACTION_COLOR])
	if seen.has(Sign.WEAK):
		out.append(["DEBOLE!", BOSS_COLOR])
	return out


# Per il domatore: gli ordini che servono adesso, i più importanti.
func _order_promises() -> Array[Array]:
	var out: Array[Array] = []
	for row: DuelOrders.Row in order_rows:
		if not row.usable or row.order == null or row.order.kind == DuelOrderData.Kind.PROTECT:
			continue
		match row.order.kind:
			DuelOrderData.Kind.ALL_OUT:
				out.append(["ALL-OUT!", WARM_COLOR])
			DuelOrderData.Kind.RESCUE:
				out.append(["può rialzare", GAIN_COLOR])
			DuelOrderData.Kind.FOCUS:
				pass
			DuelOrderData.Kind.SWAP:
				# Mentre si sceglie chi entra ogni voce è un cambio: si dice una volta.
				if not asks_who_enters():
					out.append(["può cambiare", GAIN_COLOR])
			_:
				out.append([row.title, BOSS_COLOR])
	return out


## Vero mentre una mossa si gioca: si vedono solo vita del boss e squadra.
func is_playing() -> bool:
	return not away and names.is_empty() and (side == DuelSystem.Side.PLAYER or in_scene) and not ended


func is_all_out_ready() -> bool:
	return charge_max > 0.0 and charge >= charge_max


## Carico, e nessun ordine già dato lo fa aspettare (contando le azioni non succede).
func can_launch_all_out() -> bool:
	return is_all_out_ready() and (actions_total > 0 or not is_order_given())


func fighter_count() -> int:
	return setup.fighters.size() if setup != null else 0


func stage_of(index: int) -> int:
	return clampi(stages.get(index, setup.fighters[index].stage) as int, 1, 3)


func fighter_name(index: int) -> String:
	if setup != null and index == fighter_count():
		return "Domatore"
	if index < 0 or index >= fighter_count():
		return ""
	return setup.fighters[index].monster.name_at(stage_of(index) - 1)


func fighter_color(index: int) -> Color:
	if setup != null and index == fighter_count():
		return TAMER_COLOR
	if index < 0 or index >= fighter_count() or setup.fighters[index].monster.primary_type == null:
		return Color.WHITE
	return ElectricUi.vivid(setup.fighters[index].monster.primary_type.color)


## L'elemento di un mostro (null = il domatore, o chi non ne ha): dice il bordo.
func fighter_type(index: int) -> TypeData:
	return setup.fighters[index].monster.primary_type if index >= 0 and index < fighter_count() else null


## Una copia da disegnare mentre la scelta di prima rientra: gli elenchi
## arrivano nuovi a ogni offerta, quindi bastano i riferimenti.
func frozen() -> DuelHudState:
	var out: DuelHudState = DuelHudState.new()
	for title: StringName in _own_names():
		out.set(title, get(title))
	return out


static var _names_seen: Array[StringName] = []


static func _own_names() -> Array[StringName]:
	if _names_seen.is_empty():
		for one: Dictionary in (DuelHudState as Script).get_script_property_list():
			if (one["usage"] as int) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_names_seen.append(StringName(one["name"]))
	return _names_seen


## Chi altro può ancora agire: "Fioretto o Lampuro" ("" se nessuno).
func others_to_act() -> String:
	var others: PackedStringArray = PackedStringArray()
	for i: int in can_act.size():
		if i != fighter and can_act[i] == 1:
			others.append(fighter_name(i) if i < fighter_count() else "il domatore")
	return " o ".join(others)


## Vero se il mostro ha già agito in questo turno del giocatore.
func has_acted(index: int) -> bool:
	return side == DuelSystem.Side.PLAYER and index < can_act.size() and can_act[index] == 0 and not knocked.has(index)


## Il segno e gli stati del boss, in parole (le cose in attesa sono in waiting).
func boss_notes() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if mark != null:
		out.append("segno: %s%s%s" % [mark.display_name, " ×%d" % mark_depth if mark_depth > 1 else "", " e %s" % second_mark.display_name if second_mark != null else ""])
	out.append_array(boss_states)
	if vulnerable:
		out.append("vulnerabile")
	if burn_turns > 0:
		out.append("brucia (%d)" % burn_turns)
	if dazed:
		out.append("frastornato")
	if lingers > 0:
		out.append("resta (%d)" % lingers)
	# Le vene spezzate nella brughiera.
	if setup != null:
		if sleepy:
			out.append("dorme: salta un turno")
		if setup.boss_bare_to != null:
			out.append("non resiste %s" % setup.boss_bare_to.to_name())
		if setup.boss_stays_calm:
			out.append("senza collera")
	return out


## Il nome dell'elemento della voce row ("" se non ne ha).
func element_label(row: int) -> String:
	if row < 0 or row >= elements.size() or elements[row] == null:
		return ""
	return elements[row].display_name


## La voce del ventaglio, quando si interviene (null = altrimenti).
func help_row(row: int) -> DuelInterventions.Row:
	return help_rows[row] if helping and row >= 0 and row < help_rows.size() else null


## Come finirà l'attacco con la voce col cursore (null = non si sta scegliendo).
func outcome() -> DuelInterventions.Outcome:
	return help_rows[cursor].outcome if helping and cursor < help_rows.size() else null


## Il nome di un bersaglio (0 = domatore, i+1 = mostro i).
func target_name(who: int) -> String:
	return "Domatore" if who == 0 else fighter_name(who - 1)


## Come finirà, in pezzi da leggere: [testo, colore], dal più importante.
func outcome_parts(row: int) -> Array[Array]:
	var out: Array[Array] = []
	var end: DuelInterventions.Outcome = help_rows[row].outcome
	if help_rows[row].cover == DuelInterventions.Row.GO_BACK:
		return out
	if not end.cases.is_empty():
		return _dark_parts(row)
	# Se ne prende tanti: il totale (quanto a testa lo dicono i musi) e chi cadrebbe.
	var hurt: Array = end.losses.keys().filter(func(who: int) -> bool: return end.losses[who] > 0)
	var many: bool = spread != DuelBlows.Spread.ONE and hurt.size() > 1
	if many:
		var total: int = 0
		for who: int in hurt:
			total += end.losses[who]
		out.append(["in tutto −%d" % total, LOSS_COLOR])
	for who: int in end.losses:
		if many and end.losses[who] > 0:
			if end.falls.has(who):
				out.append(["%s KO" % target_name(who), LOSS_COLOR])
		elif end.losses[who] > 0:
			out.append(["%s −%d%s" % [target_name(who), end.losses[who], " KO" if end.falls.has(who) else ""], LOSS_COLOR])
	if out.is_empty():
		out.append(["nessun danno", GAIN_COLOR])
	if end.rescuer >= 0:
		out.append(["%s torna piccola: niente KO" % fighter_name(end.rescuer), SOAK_COLOR])
	for who: int in end.shed:
		if not end.falls.has(who):
			out.append(["%s resta in piedi" % target_name(who), SOAK_COLOR])
	if end.regrows >= 0:
		out.append(["%s si rialza a fine turno" % fighter_name(end.regrows), SOAK_COLOR])
	if end.stands:
		out.append(["ultima salvezza: resta con 1", SOAK_COLOR])
	if end.shields.size() > 1:
		out.append(["scudo a tutti", SOAK_COLOR])
	for who: int in end.shields:
		if end.shields[who] > 0 and end.shields.size() == 1:
			out.append(["%s scudo %d" % [target_name(who), end.shields[who]], SOAK_COLOR])
	if spread != DuelBlows.Spread.ONE and end.heals.size() > 2:
		var given: int = 0
		for who: int in end.heals:
			given += end.heals[who]
		out.append(["cura +%d in tutto" % given, GAIN_COLOR])
	for who: int in end.heals if spread == DuelBlows.Spread.ONE or end.heals.size() <= 2 else {}:
		out.append(["%s +%d" % [target_name(who), end.heals[who]], GAIN_COLOR])
	if end.boss_damage > 0:
		out.append(["boss −%d" % end.boss_damage, BOSS_COLOR])
	if end.topples:
		out.append(["boss A TERRA", BOSS_COLOR])
	if help_rows[row].opening != null:
		out.append(["boss %s" % help_rows[row].opening.display_name, help_rows[row].opening.color])
	return out


# Al buio: fra quanto e quanto si perde, secondo chi sta puntando (quanto a testa lo dicono le caselle).
func _dark_parts(row: int) -> Array[Array]:
	var end: DuelInterventions.Outcome = help_rows[row].outcome
	var span: Vector2i = dark_span(end)
	var text: String = "nessun danno" if span.y <= 0 else span_text(span)
	var out: Array[Array] = [["se indovini %s" % text if help_rows[row].asks else text, LOSS_COLOR if span.y > 0 else GAIN_COLOR]]
	if not end.falls.is_empty():
		out.append(["KO possibile", LOSS_COLOR])
	if end.stands:
		out.append(["ultima salvezza: resta con 1", SOAK_COLOR])
	if end.boss_damage > 0:
		out.append(["boss −%d" % end.boss_damage, BOSS_COLOR])
	if end.topples:
		out.append(["boss A TERRA", BOSS_COLOR])
	return out


## Al buio: il meno e il più che si può perdere con questa voce.
func dark_span(end: DuelInterventions.Outcome) -> Vector2i:
	var least: int = -1
	var most: int = 0
	for who: int in end.cases:
		var lost: int = end.cases[who].total()
		least = lost if least < 0 else mini(least, lost)
		most = maxi(most, lost)
	return Vector2i(maxi(least, 0), most)


func span_text(span: Vector2i) -> String:
	return "−%d" % span.y if span.x == span.y else "da −%d a −%d" % [span.x, span.y]


## Come finirà, in una riga corta per le voci non scelte.
func outcome_line(row: int) -> String:
	var words: PackedStringArray = PackedStringArray()
	for part: Array in outcome_parts(row):
		words.append(part[0])
	return " · ".join(words)


func style_color(style: int) -> Color:
	return STYLE_COLORS[style] if style >= 0 and style < STYLE_COLORS.size() else Color(0.75, 0.75, 0.8)


func style_text(style: int) -> String:
	return DuelIntervention.STYLE_NAMES[style] if style >= 0 else ""


## Cosa fa l'intervento della voce. I numeri della frase sono quelli a forza piena: se chi
## interviene ha già agito, davanti c'è a che forza lo fa.
func help_text(row: int) -> String:
	var help: DuelInterventions.Row = help_rows[row]
	if not help.halved:
		return help.text
	return "%s. %s" % ["Metà forza" if _is_half(help.force) else "Forza al %d%%" % roundi(help.force * 100.0), help.text]


func _is_half(force: float) -> bool:
	return absf(force - 0.5) < 0.005


## Vero se il mostro è rimasto fermo, può intervenire e lo fa a forza piena.
func helps_fully(index: int) -> bool:
	return side == DuelSystem.Side.BOSS and index < help_factors.size() and help_factors[index] >= 1.0 and index < can_act.size() and can_act[index] == 1


## Come interviene il mostro che si guarda ("" se la guardia è spenta).
func help_strength_text() -> String:
	if not helping or fighter >= help_factors.size():
		return ""
	var force: float = help_factors[fighter]
	if force >= 1.0:
		return "è rimasto fermo: a forza piena"
	return "ha già agito: a metà forza" if _is_half(force) else "ha già agito: forza al %d%%" % roundi(force * 100.0)


## Per chi vale l'aiuto, quando i colpi vanno su più d'uno ("" = non serve dirlo).
func help_reach() -> String:
	if covering:
		return "con %s" % asking
	if dark:
		return "non si vede chi punta"
	match spread:
		DuelBlows.Spread.ALL:
			return "chi interviene protegge tutti"
		DuelBlows.Spread.SCATTERED:
			return "ferma solo i colpi su %s" % ("domatore" if guarded_target < 0 else fighter_name(guarded_target))
	return ""


## Vero se l'attacco in corso colpisce who (0 = domatore, i+1 = mostro i).
func is_aimed(who: int) -> bool:
	if side != DuelSystem.Side.BOSS or target == NO_TARGET or (who > 0 and knocked.has(who - 1)):
		return false
	match spread:
		DuelBlows.Spread.ALL:
			return true
		DuelBlows.Spread.SCATTERED:
			return drawn.has(who)
	return target == who - 1


## Cosa dire sulla casella di chi è colpito.
func aimed_text(who: int) -> String:
	return "%d colpi" % drawn.count(who) if spread == DuelBlows.Spread.SCATTERED and drawn.count(who) > 1 else ("un colpo" if spread == DuelBlows.Spread.SCATTERED else "bersaglio!")


## Vero se who rischia il prossimo attacco del boss.
func is_threatened(who: int) -> bool:
	return threat == who or threat == DuelSystem.THREAT_ALL or is_threat_unknown()


## Vero se il prossimo attacco arriva al buio.
func is_threat_unknown() -> bool:
	return threat == DuelSystem.THREAT_UNKNOWN


## Vero se il mostro è già intervenuto in questo turno del boss.
func has_helped(index: int) -> bool:
	return side == DuelSystem.Side.BOSS and index < helped.size() and helped[index] == 1 and not knocked.has(index)


## "3 colpi su Ciclomeda" ("" se non c'è un attacco in arrivo).
func attack_line() -> String:
	if attack_hits > 0 and dark:
		return "%s: non si vede su chi" % ("un colpo" if attack_hits == 1 else "%d colpi" % attack_hits)
	if attack_hits <= 0 or target == NO_TARGET:
		return ""
	var many: String = "un colpo" if attack_hits == 1 else "%d colpi" % attack_hits
	if spread == DuelBlows.Spread.ALL:
		return "%s su tutti, domatore compreso" % many
	if spread == DuelBlows.Spread.SCATTERED:
		var shares: PackedStringArray = PackedStringArray()
		for who: int in fighter_count() + 1:
			if drawn.count(who) > 0:
				shares.append("%s %d" % [target_name(who), drawn.count(who)])
		return "%s: %s" % [many, ", ".join(shares)]
	var line: String = "%s %s" % [many, "sul domatore" if target < 0 else "su %s" % fighter_name(target)]
	if sweeping:
		line += " e su tutti i mostri" if target < 0 else " e sugli altri mostri"
	return line


func row_color(row: int) -> Color:
	if ordering and not targeting and row < order_rows.size() and order_rows[row].element != null:
		return ElectricUi.vivid(order_rows[row].element.color)
	if row < elements.size() and elements[row] != null:
		return ElectricUi.vivid(elements[row].color)
	return fighter_color(fighter)


## L'attacco speciale: l'allarme è sul nero invece che sul rosso.
func alarm_black() -> bool:
	return attack_special


## La scena sotto la schermata è nera, non rossa: l'attacco speciale, o il buio.
func is_black() -> bool:
	return attack_special or dark


## Il colore del menu: quello della voce, o rosso durante l'allarme.
func menu_color(row: int) -> Color:
	return ALARM_COLOR if alarm else row_color(row)


func is_usable(row: int) -> bool:
	return row < affordable.size() and affordable[row] == 1


## La voce adesso incassa: si accende.
func is_lit(row: int) -> bool:
	return not targeting and not helping and not ordering and is_usable(row) and row < closes.size() and closes[row] == 1


func cost_text(row: int) -> String:
	if targeting or helping or ordering:
		return ""
	return "gratis" if costs[row] <= 0.0 else "%d Focus" % roundi(costs[row])


## La nota intera della voce, senza il "CHIUDE!" davanti (lo dice il segno).
func note_text(row: int) -> String:
	if targeting:
		return _target_note(row)
	if helping:
		return help_text(row)
	if ordering:
		return order_rows[row].text
	return notes[row].trim_prefix(CLOSES_PREFIX) if row < notes.size() else ""


# Per un bersaglio: la sua vita adesso, o perché non si può scegliere.
func _target_note(row: int) -> String:
	if row > fighter_count():
		return "torna indietro" if ordering else "torna alle mosse"
	var now: String = "vita %d / %d" % [tamer_hp, tamer_max_hp]
	if row > 0:
		var held: Vector2 = life.get(row - 1, Vector2.ONE)
		now = "a terra" if knocked.has(row - 1) else "vita %d / %d" % [roundi(held.x), roundi(held.y)]
	if picks_carried():
		return "%s · scende da sola" % now if row == fighter + 1 else "%s · %s" % [now, "scende con lei: il boss non può puntarlo, ma non agisce" if is_usable(row) else ("resta a guardia" if row == 0 else "non può scendere")]
	if ordering and order_rows[asking_row].order.kind == DuelOrderData.Kind.PROTECT:
		return "%s · %s" % [now, "a zero, lo salva lei" if is_usable(row) else "non si può scegliere"]
	if ordering and is_usable(row) and order_rows[asking_row].entrant >= 0:
		return "%s · torna in riserva%s" % [now, ", e resta a terra" if knocked.has(row - 1) else ""]
	if ordering and is_usable(row):
		return "%s · si rialza con %d di vita" % [now, order_rows[asking_row].lives[row]]
	return now if is_usable(row) else now + " · non gli serve"


## Tutti i segni che valgono per la voce, dal più importante.
func signs_of(row: int) -> Array[Sign]:
	var out: Array[Sign] = []
	if targeting:
		return out
	if helping:
		if help_rows[row].matchup != 0:
			out.append(Sign.WEAK if help_rows[row].matchup > 0 else Sign.RESIST)
		if not is_usable(row):
			out.append(Sign.BLOCKED)
		return out
	if ordering:
		if not is_usable(row):
			out.append(Sign.BLOCKED)
		return out
	var usable: bool = is_usable(row)
	if is_lit(row):
		out.append(Sign.CLOSES)
	if usable and row < reactions.size() and not reactions[row].is_empty():
		out.append(Sign.REACTION)
	if usable and row < boosts.size() and not boosts[row].is_empty():
		out.append(Sign.ORDER)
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
		Sign.BLOCKED:
			if not full:
				return "ora no"
			return order_rows[row].reason if ordering else help_rows[row].reason
		Sign.ORDER:
			# Un cimelio può dire tre cose insieme: per intero solo sulla voce scelta.
			if full:
				return boosts[row]
			if not (boosts[row].contains("cimelio") or boosts[row].contains(DuelFruits.WORD)):
				# Lo stesso una passiva con una frase: sulla striscia coprirebbe costo e danno.
				if boosts[row].length() <= PASSIVE_ROOM or not boosts[row].contains(PASSIVE_WORD):
					return boosts[row]
				return "passiva" if boosts[row].begins_with(PASSIVE_WORD) else "ordine e altro"
			if boosts[row].contains(DuelFruits.WORD):
				return "frutti e altro" if boosts[row].contains("cimelio") or not boosts[row].begins_with(DuelFruits.WORD) else "frutti"
			return "ordine e cimelio" if boosts[row].contains("ordine") else "cimelio"
	return ""


## Il ruolo della voce ("" se non ne ha).
func role_text(row: int) -> String:
	if targeting or helping or ordering or row >= roles.size() or roles[row] < 0 or roles[row] >= ROLE_NAMES.size():
		return ""
	var role: String = ROLE_NAMES[roles[row]]
	if row >= openings.size() or openings[row] == null:
		return role
	return ("%s se è %s" if roles[row] == DuelMoveData.Role.CLOSE else "%s: %s") % [role, openings[row].display_name]


## "RIENTRA +40%" se il mostro index rientra e può ancora agire ("" = no).
func return_text(index: int) -> String:
	if side != DuelSystem.Side.PLAYER or index < 0 or index >= returning.size() or returning[index] <= 0.0 or ended or (actions_total > 0 and actions_left <= 0):
		return ""
	return ClassData.return_text(returning[index])


## Le reazioni che la voce farebbe, se si può usare (vuoto = nessuna).
func reaction_card(row: int) -> PackedStringArray:
	return PackedStringArray() if targeting or helping or ordering or row < 0 or row >= reaction_cards.size() or not is_usable(row) else reaction_cards[row]


## Quello che un intervento lascia: le reazioni che farebbe, poi come resta il boss per il turno
## dopo. [titolo, cosa succede, prezzo] una dopo l'altra, al massimo due.
func help_cards(row: int) -> PackedStringArray:
	var help: DuelInterventions.Row = help_row(row)
	if help == null or not help.usable:
		return PackedStringArray()
	var out: PackedStringArray = help.reaction.duplicate()
	if help.opening != null and out.size() < 6:
		out.append_array(["BOSS %s" % help.opening.display_name.to_upper(), help.opening_text, ""])
	return out


## Come il mostro index ha lasciato il boss in questo round (null = non ha preparato).
func prepared_by(index: int) -> DuelOpeningData:
	return prepared[index] if index >= 0 and index < mini(prepared.size(), fighter_count()) else null


## Gli stati comuni in cui è il boss adesso, una volta ognuno.
func boss_openings() -> Array[DuelOpeningData]:
	var out: Array[DuelOpeningData] = []
	for opening: DuelOpeningData in prepared:
		if opening != null and not out.has(opening):
			out.append(opening)
	return out


## Le tacche del mostro: [nome, tacche, massimo] (vuoto se non ne ha).
func line_of(index: int) -> Array:
	return lines.get(index, [])


func clear_choice() -> void:
	names = PackedStringArray()
	targeting = false
	helping = false
	help_rows = []
	ordering = false
	order_rows = []
