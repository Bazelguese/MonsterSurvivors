class_name DuelOrders
extends RefCounted
## Gli ordini del domatore nel duello (docs/PIANO_ORDINI_DOMATORE.md, sezione
## 4): uno per giro, in più rispetto alle azioni dei mostri. Qui stanno le voci
## con quello che faranno (rows), cosa succede quando se ne dà una (give) e gli
## effetti che valgono fino alla fine del turno del giocatore, che DuelSystem e
## DuelMoves chiedono mentre fanno i conti: così la carta di una mossa mostra
## già il danno giusto.
## È un pezzo del sistema Duello, come DuelMoves: lo crea DuelSystem, che tiene
## turni e segnali, e ne usa le parti interne. Nessuna regola guarda il nome
## della classe: il suo ordine è un dato (ClassData.duel_order).

const Kind = DuelOrderData.Kind
const PASS_TITLE: String = "Passa al boss"
## A che posto va l'ordine della classe, fra quelli di tutti.
const CLASS_PLACE: int = 1


## Una voce della scelta: un ordine, o "Passa al boss" (order vuoto).
class Row:
	var order: DuelOrderData
	var title: String = ""
	## Cosa fa, e cosa succederà coi numeri di adesso.
	var text: String = ""
	var effect: String = ""
	var damage: int = 0
	var usable: bool = true
	## Perché non si può dare.
	var reason: String = ""
	## A chi serve (vedi DuelSystem.choice_aims_offered).
	var aim: int = DuelSystem.AIM_BOSS
	## Soccorri: con quanta vita si rialza ognuno (bersaglio -> vita).
	var lives: Dictionary[int, int] = {}


var duel: DuelSystem
var list: Array[DuelOrderData] = []
## L'ordine di questo giro è già stato dato.
var given: bool = false
## L'ordine che sta aspettando la sua mossa (null = nessuno), e l'elemento che passa.
var active: DuelOrderData
var active_element: TypeData
## L'elemento dell'ultima azione di questo giro; acted = ce n'è stata una.
var last_element: TypeData
var acted: bool = false
## Quante volte è stato dato ogni ordine.
var _uses: Dictionary[DuelOrderData, int] = {}


func _init(system: DuelSystem, tamer_class: ClassData) -> void:
	duel = system
	if not duel.config.orders:
		return
	list = duel.config.tamer_orders.duplicate()
	var own: ClassData = tamer_class if tamer_class != null else duel.config.default_class
	if own != null and own.duel_order != null:
		list.insert(mini(CLASS_PLACE, list.size()), own.duel_order)


# --- Turni ---

func begin_turn() -> void:
	given = false
	acted = false
	last_element = null
	_set_active(null)


## Un effetto non usato finisce col turno del giocatore.
func end_turn() -> void:
	_set_active(null)


## Vero se in questo giro si può ancora dare un ordine.
func can_order() -> bool:
	return not given and not list.is_empty()


## Vero se almeno un ordine adesso serve a qualcosa.
func has_usable() -> bool:
	if not can_order():
		return false
	for order: DuelOrderData in list:
		if _row_of(order).usable:
			return true
	return false


# --- Le voci ---

## Gli ordini di adesso; se nessun mostro può più agire, in fondo "Passa al boss".
func rows() -> Array[Row]:
	var out: Array[Row] = []
	for order: DuelOrderData in list:
		out.append(_row_of(order))
	if _to_act().is_empty():
		var row: Row = Row.new()
		row.title = PASS_TITLE
		row.text = "Nessun ordine: il turno finisce qui."
		out.append(row)
	return out


func _row_of(order: DuelOrderData) -> Row:
	var row: Row = Row.new()
	row.order = order
	row.title = order.display_name
	row.text = order.text.format({"n": roundi(order.amount * 100.0)})
	match order.kind:
		Kind.ALL_OUT:
			row.aim = DuelSystem.AIM_SQUAD
			row.damage = duel.all_out_damage()
			if not duel.is_all_out_full():
				row.reason = "carica %d / %d" % [floori(duel._charge), roundi(duel._charge_max())]
		Kind.FOCUS:
			var after: float = minf(duel._focus + order.amount, duel.config.focus_max)
			row.effect = "Focus %d → %d" % [roundi(duel._focus), roundi(after)]
			if duel._focus >= duel.config.focus_max:
				row.reason = "Focus già pieno"
		Kind.RESCUE:
			_fill_rescue(row)
		Kind.WEAK_NOTCHES:
			_fill_notches(row)
		Kind.LAST_BOOST:
			_fill_last(row)
		Kind.SAME_ELEMENT:
			_fill_same(row)
	if order.uses_per_duel > 0 and (_uses.get(order, 0) as int) >= order.uses_per_duel:
		row.reason = "già dato in questo duello"
	row.usable = row.reason.is_empty()
	return row


func _fill_rescue(row: Row) -> void:
	for i: int in duel._life.size():
		if duel.is_fighter_down(i):
			row.lives[i + 1] = duel.revived_life(i)
	if row.lives.is_empty():
		row.reason = "nessuno è a terra"
	elif row.lives.size() == 1:
		row.aim = row.lives.keys()[0]
		row.effect = "%s in piedi con %d di vita" % [_name(row.aim - 1), row.lives[row.aim]]
	else:
		row.effect = "scegli chi fra %d" % row.lives.size()


func _fill_notches(row: Row) -> void:
	var who: PackedStringArray = PackedStringArray()
	for i: int in _to_act():
		if _hits_weakness(i):
			who.append(_name(i))
	if duel._down:
		row.reason = "il boss è già a terra"
	elif _to_act().is_empty():
		row.reason = "hanno già agito tutti"
	elif who.is_empty():
		row.reason = "nessuno può colpire una debolezza"
	else:
		row.effect = "vale per " + _either(who)


func _fill_last(row: Row) -> void:
	row.aim = DuelSystem.AIM_SQUAD
	var left: PackedInt32Array = _to_act()
	if left.is_empty():
		row.reason = "hanno già agito tutti"
	elif left.size() == 1:
		row.aim = left[0] + 1
		row.effect = "+%d%% alla mossa di %s" % [roundi(row.order.amount * 100.0), _name(left[0])]
	else:
		row.effect = "+%d%% a chi agisce per ultimo" % roundi(row.order.amount * 100.0)


func _fill_same(row: Row) -> void:
	if _to_act().is_empty():
		row.reason = "hanno già agito tutti"
	elif not acted or last_element == null:
		row.reason = "prima deve agire un mostro"
	else:
		row.effect = "la prossima mossa: %s, +%d%%%s" % [last_element.display_name, roundi(row.order.amount * 100.0), ", gratis" if row.order.free_move else ""]


# Chi può ancora agire in questo giro.
func _to_act() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in duel._acted.size():
		if duel._can_act(i):
			out.append(i)
	return out


# Vero se il mostro ha una mossa che riempie lo Squilibrio per debolezza.
func _hits_weakness(fighter: int) -> bool:
	for move: TechniqueData in duel._setup.fighters[fighter].moves:
		if fills_notch(move.type, duel._moves.version_of(move)):
			return true
	return false


func _name(fighter: int) -> String:
	return duel._setup.fighters[fighter].monster.name_at(duel.fighter_stage(fighter) - 1)


# "Fioretto", "Fioretto o Lampuro", "Fioretto, Lampuro o Ciclomeda".
static func _either(names: PackedStringArray) -> String:
	if names.size() < 2:
		return "".join(names)
	return "%s o %s" % [", ".join(names.slice(0, -1)), names[-1]]


# --- Dare un ordine ---

## L'ordine è dato: succede adesso, o resta attivo fino alla sua mossa. target
## solo per Soccorri (i+1 = mostro i). L'All-Out lo lancia DuelSystem.
func give(order: DuelOrderData, target: int) -> void:
	spend(order)
	match order.kind:
		Kind.ALL_OUT:
			pass
		Kind.FOCUS:
			duel._add_focus(order.amount)
		Kind.RESCUE:
			duel.rescue_fighter(target - 1)
		_:
			active_element = last_element if order.kind == Kind.SAME_ELEMENT else null
			_set_active(order)


## L'ordine del giro è usato (order vuoto = l'All-Out col tasto Q).
func spend(order: DuelOrderData) -> void:
	given = true
	if order != null:
		_uses[order] = (_uses.get(order, 0) as int) + 1


func _set_active(order: DuelOrderData) -> void:
	if order == active:
		return
	active = order
	var text: String = ""
	if order != null:
		text = order.active_text.format({"element": active_element.display_name if active_element != null else ""})
	duel.order_active_changed.emit(text)


# --- Cosa cambia per le mosse ---

# Vero se la mossa colpisce il boss adesso: solo allora un ordine vale per lei.
# L'attacco base e quelle che scoppiano il giro dopo non lo usano.
func _suits(data: DuelMoveData) -> bool:
	return data != null and data.strikes() and not data.delayed


## Vero se la mossa ha l'elemento dell'ordine: allora niente reazione.
func changes_element(data: DuelMoveData) -> bool:
	return active != null and active.kind == Kind.SAME_ELEMENT and _suits(data)


## L'elemento con cui la mossa colpisce adesso.
func element_of(move: TechniqueData, data: DuelMoveData) -> TypeData:
	return active_element if changes_element(data) else move.type


## Vero se la mossa la paga l'ordine: niente Focus.
func pays_for(data: DuelMoveData) -> bool:
	return active != null and active.free_move and _suits(data)


## Il danno in più della mossa del mostro (0.3 = +30%): si somma ai bonus aperti.
func bonus_for(fighter: int, data: DuelMoveData) -> float:
	if active == null or not _suits(data) or data.boss_life_share > 0.0:
		return 0.0
	if active.kind == Kind.SAME_ELEMENT or (active.kind == Kind.LAST_BOOST and duel.is_last_action(fighter)):
		return active.amount
	return 0.0


## Vero se una mossa di questo elemento riempie lo Squilibrio perché è sulla
## debolezza (la Corruzione non lo riempie mai).
func fills_notch(element: TypeData, data: DuelMoveData) -> bool:
	return _suits(data) and element != null and element.element_state != TypeData.ElementState.CORRUPTED and duel._matchup(element) > 0


## Le tacche in più di una mossa sulla debolezza, che consuma l'ordine.
func take_notches() -> int:
	if active == null or active.kind != Kind.WEAK_NOTCHES or duel._down:
		return 0
	var notches: int = roundi(active.amount)
	_set_active(null)
	return notches


## Un mostro ha finito di agire: con che elemento, e con quale mossa.
func action_done(element: TypeData, data: DuelMoveData) -> void:
	var used: bool = changes_element(data)
	acted = true
	last_element = element
	if used:
		_set_active(null)


## Il cartellino di una mossa che approfitta dell'ordine ("" = no).
func boost_text(fighter: int, move: TechniqueData, data: DuelMoveData) -> String:
	if active == null:
		return ""
	if active.kind == Kind.WEAK_NOTCHES:
		return "+%d Squilibrio" % roundi(active.amount) if fills_notch(move.type, data) and not duel._down else ""
	var bonus: float = bonus_for(fighter, data)
	var texts: PackedStringArray = PackedStringArray()
	if pays_for(data):
		texts.append("gratis")
	if bonus > 0.0:
		texts.append("+%d%%" % roundi(bonus * 100.0))
	return "" if texts.is_empty() else "ordine: %s" % ", ".join(texts)
