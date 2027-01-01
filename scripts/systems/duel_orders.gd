class_name DuelOrders
extends RefCounted
## Gli ordini del domatore nel duello (docs/PIANO_ORDINI_DOMATORE.md, sezione
## 4): uno per giro, e costa una delle azioni del round (docs/PIANO_CLASSI.md),
## tranne l'All-Out. Il conto delle azioni lo tiene DuelSystem. Qui stanno le voci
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
	## Soccorri: con quanta vita si rialza ognuno (bersaglio -> vita). Cambia: chi può
	## uscire, e la sua vita.
	var lives: Dictionary[int, int] = {}
	## Cambia: chi entra (il suo posto nella riserva, -1 = da scegliere), il suo elemento, la
	## domanda che viene dopo, e se la voce torna agli ordini.
	var entrant: int = -1
	var element: TypeData
	var asks: String = ""
	var goes_back: bool = false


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
	list = duel.config.tamer_orders.filter(func(order: DuelOrderData) -> bool: return (order.kind != Kind.SWAP or not duel._bench.is_empty()) and order.kind != Kind.PROTECT)
	var own: ClassData = tamer_class if tamer_class != null else duel.config.default_class
	if own != null and own.duel_order != null and not (own.duel_order.needs_everyone and duel.config.counts_actions()):
		list.insert(mini(CLASS_PLACE, list.size()), own.duel_order)


# --- Turni ---

func begin_turn() -> void:
	given = false
	acted = false
	last_element = null
	_set_active(null)


## Una passiva che dà un ordine in più è in squadra.
func add_free(order: DuelOrderData) -> void:
	if duel.config.orders and order != null and not list.has(order):
		list.append(order)


## Un effetto non usato finisce col turno del giocatore.
func end_turn() -> void:
	_set_active(null)


## Vero se in questo giro si può ancora dare un ordine.
func can_order() -> bool:
	return not given and not list.is_empty()


## Vero se il domatore si può scegliere: contando le azioni sempre, perché da lì
## si passa al boss e si lancia l'All-Out; se no solo per dare l'ordine.
func can_speak() -> bool:
	return not list.is_empty() if duel.config.counts_actions() else can_order()


## Vero se almeno un ordine adesso serve a qualcosa.
func has_usable() -> bool:
	if not can_speak():
		return false
	for order: DuelOrderData in list:
		# Scegliere chi protegge non vale una fermata in più a ogni giro.
		if order.kind != Kind.PROTECT and _row_of(order).usable:
			return true
	return false


# --- Le voci ---

## Gli ordini di adesso, e in fondo "Passa al boss": sempre contando le azioni,
## se no quando nessun mostro può più agire.
func rows() -> Array[Row]:
	var out: Array[Row] = []
	for order: DuelOrderData in list:
		out.append(_row_of(order))
	if duel.config.counts_actions() or _to_act().is_empty():
		var row: Row = Row.new()
		row.title = PASS_TITLE
		row.text = _pass_text()
		out.append(row)
	return out


# Cosa si perde passando adesso.
func _pass_text() -> String:
	if not duel.config.counts_actions():
		return "Nessun ordine: il turno finisce qui."
	var text: String = "Restano %d azioni: si perdono." % duel._actions_left
	match duel._actions_left:
		0:
			text = "Nessuna azione rimasta."
		1:
			text = "Resta 1 azione: si perde."
	var back: float = duel._class.next_return()
	if duel.config.guard_on() and duel.config.interventions and duel.boss_will_attack() and Array(_to_act()).any(duel._help.is_able):
		text += " Chi è rimasto fermo aiuta a forza piena contro il boss%s." % (", e uno rientra a %s" % ClassData.percent(back) if back > 0.0 else "")
	elif back > 0.0:
		text += " Uno di chi è rimasto fermo rientra a %s." % ClassData.percent(back)
	return text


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
			var after: float = minf(duel._focus + order.amount, duel._focus_max)
			row.effect = "Focus %d → %d" % [roundi(duel._focus), roundi(after)]
			if duel._focus >= duel._focus_max:
				row.reason = "Focus già pieno"
		Kind.RESCUE:
			_fill_rescue(row)
		Kind.WEAK_NOTCHES:
			_fill_notches(row)
		Kind.LAST_BOOST:
			_fill_last(row)
		Kind.SAME_ELEMENT:
			_fill_same(row)
		Kind.SWAP:
			_fill_swap(row)
		Kind.PROTECT:
			_fill_protect(row)
	if order.uses_per_duel > 0 and (_uses.get(order, 0) as int) >= order.uses_per_duel:
		row.reason = "già dato in questo duello"
	var missing: String = _missing_action(order)
	if not missing.is_empty():
		row.reason = missing
	row.usable = row.reason.is_empty()
	return row


# Perché le azioni del round non bastano per quest'ordine ("" = bastano).
func _missing_action(order: DuelOrderData) -> String:
	if not duel.config.counts_actions() or order.kind in [Kind.ALL_OUT, Kind.PROTECT]:
		return ""
	if given:
		return "un ordine a round"
	if duel._actions_left == 0:
		return "azioni finite"
	if duel._actions_left == 1 and order.kind in [Kind.WEAK_NOTCHES, Kind.SAME_ELEMENT]:
		return "serve un'azione anche per la mossa"
	return ""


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
	if duel.config.counts_actions() and duel._actions_left == 1 and not row.effect.is_empty():
		row.effect += ", ma in questo round non agisce"


func _fill_protect(row: Row) -> void:
	row.aim = DuelSystem.AIM_SQUAD
	row.lives = duel._passives.guardable()
	if row.lives.is_empty():
		row.reason = "non è pronta a salvare"
		return
	var now: int = duel._passives.guarded()
	row.effect = "adesso protegge %s" % ("te" if now == 0 else _name(now - 1))
	row.asks = "%s: chi protegge?" % _name(duel._passives.angel())


func _fill_swap(row: Row) -> void:
	var ready: PackedInt32Array = duel._bench.ready()
	var last: bool = duel.config.counts_actions() and duel._actions_left == 1
	row.aim = DuelSystem.AIM_SQUAD
	row.lives = leavers()
	if ready.is_empty():
		row.reason = "in riserva sono tutti a terra"
		return
	if ready.size() == 1:
		row.entrant = ready[0]
		var title: String = duel._bench.seats[ready[0]].title()
		row.asks = "%s: al posto di chi?" % title
		row.effect = "entra %s" % title
		if hits_weakness(duel._bench.seats[ready[0]].fighter) and not last:
			row.effect += ", colpisce la debolezza"
	else:
		row.effect = "scegli chi entra fra %d" % ready.size()
	if last:
		row.effect += "; in questo round non agisce"


## Chi può uscire: tutti quelli in campo (bersaglio -> la sua vita).
func leavers() -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for i: int in duel._life.size():
		out[i + 1] = 0 if duel.is_fighter_down(i) else roundi(duel._life[i])
	return out


func _fill_notches(row: Row) -> void:
	var who: PackedStringArray = PackedStringArray()
	for i: int in _to_act():
		if hits_weakness(duel._setup.fighters[i]):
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
func hits_weakness(fighter: DuelFighter) -> bool:
	for move: TechniqueData in fighter.moves:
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
## per Soccorri e Cambia (i+1 = mostro i). L'All-Out lo lancia DuelSystem.
func give(order: DuelOrderData, target: int) -> void:
	if order.kind == Kind.PROTECT:
		# È una passiva: non è l'ordine del giro e non costa niente.
		duel._passives.guard(target)
		return
	spend(order)
	match order.kind:
		Kind.ALL_OUT:
			pass
		Kind.FOCUS:
			duel._add_focus(order.amount)
		Kind.RESCUE:
			duel.rescue_fighter(target - 1)
		Kind.SWAP:
			duel.swap_fighter(target - 1, true)
			if duel._quartet.swaps_free():
				duel.gift_action()
		_:
			active_element = last_element if order.kind == Kind.SAME_ELEMENT else null
			_set_active(order)


## L'ordine del giro è usato, e costa un'azione (order vuoto = l'All-Out, che ci
## passa solo quando le azioni non si contano).
func spend(order: DuelOrderData) -> void:
	given = true
	duel.spend_action()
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
	if changes_element(data):
		return active_element
	return move.type if move.souvenirs.is_empty() else duel._quartet.souvenir(move)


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
