class_name DuelBench
extends RefCounted
## Chi è in riserva durante il duello, e il cambio (docs/PIANO_CAMBIO_DUELLO.md).
## Nel duello un mostro è il numero del suo posto: il cambio non allunga gli elenchi,
## scambia tutto quello che il duello si ricorda di un posto con quello messo da parte
## qui per chi era fuori. Così chi non sa della riserva continua a funzionare.
## È un pezzo del sistema Duello, come DuelOrders e DuelClass.

## Un mostro fuori dal campo, con tutto quello che il duello sa di lui. Non si cambia
## mai: a ogni scambio se ne fa uno nuovo.
class Seat:
	var fighter: DuelFighter
	var life: float = 1.0
	var max_life: float = 1.0
	var defense_cut: float = 0.0
	var magic_cut: float = 0.0
	var down: bool = false
	var stage: int = 1
	## Quanto danno ha fatto al boss finora.
	var dealt: float = 0.0
	## La meccanica della sua linea: [DuelLineData o null, tacche, alimentata].
	var line: Array = [null, 0, 0]
	## Le dieci statistiche, e le mosse pesanti appena fatte (voce -> quando).
	var values: PackedFloat32Array = PackedFloat32Array()
	var heavy: Dictionary = {}
	## Le mosse che riposano (voce -> ultimo giro di riposo).
	var rest: Dictionary = {}


	func title() -> String:
		return fighter.monster.name_at(stage - 1)


	## Lo stesso mostro, da cambiare (vedi sopra: questo resta com'è).
	func copy() -> Seat:
		var out: Seat = Seat.new()
		for one: Dictionary in get_property_list():
			if one["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out.set(one["name"], get(one["name"]))
		return out


var duel: DuelSystem
var seats: Array[Seat] = []
## Quanti potevano entrare quando il duello è cominciato: il boss ne tiene conto (monster_hit).
var at_start: int = 0


func _init(system: DuelSystem, reserve: Array[DuelFighter]) -> void:
	duel = system
	if not duel.config.swaps:
		return
	for fighter: DuelFighter in reserve:
		if fighter == null or fighter.monster == null:
			continue
		var seat: Seat = Seat.new()
		seat.fighter = fighter
		seat.stage = fighter.stage
		seat.values = duel._stats.values_of(fighter)
		var life: PackedFloat32Array = duel.entry_life(fighter)
		seat.max_life = life[0]
		seat.defense_cut = life[1]
		seat.magic_cut = life[2]
		# Chi era a terra ci resta: la riserva non rialza nessuno.
		seat.down = fighter.life == 0.0
		seat.life = 0.0 if seat.down else (minf(fighter.life, seat.max_life) if fighter.life > 0.0 else seat.max_life)
		seat.line = DuelLines.entry(fighter, duel.config.move_versions)
		seats.append(seat)
	if duel.config.orders:
		at_start = ready().size()


func is_empty() -> bool:
	return seats.is_empty()


## I posti di chi può entrare: è in piedi.
func ready() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for k: int in seats.size():
		if not seats[k].down:
			out.append(k)
	return out


# --- Lo scambio ---

## Chi è fuori al posto entrant entra al posto slot. Chi esce tiene vita, tacche e riposi;
## potenziamenti, scudi e pose finiscono. Quello che ha lasciato in campo resta.
func swap(slot: int, entrant: int) -> void:
	var leaver: DuelFighter = duel._setup.fighters[slot]
	duel._passives.leaving(slot)
	duel._moves.fighter_left(slot)
	duel._help.fighter_left(slot)
	duel._riddles.fighter_left(slot)
	var coming: Seat = seats[entrant]
	var gone: Seat = _take(slot)
	_put(slot, coming)
	var next: Array[Seat] = seats.duplicate()
	next[entrant] = gone
	seats = next
	duel._moves.move_owners(slot, leaver, coming.fighter)


## Fa fare a then quello che il mostro author, che adesso è fuori, avrebbe fatto dal posto
## slot: serve alle mosse in ritardo di chi intanto è uscito. Nessuno se ne accorge.
func lend(author: DuelFighter, slot: int, then: Callable) -> void:
	for k: int in seats.size():
		if seats[k].fighter != author:
			continue
		var held: Seat = _take(slot)
		_put(slot, seats[k])
		then.call()
		var next: Array[Seat] = seats.duplicate()
		next[k] = _take(slot)
		seats = next
		_put(slot, held)
		return


# Quello che il duello si ricorda del posto slot.
func _take(slot: int) -> Seat:
	var seat: Seat = Seat.new()
	seat.fighter = duel._setup.fighters[slot]
	seat.life = duel._life[slot]
	seat.max_life = duel._max_life[slot]
	seat.defense_cut = duel._defense_cut[slot]
	seat.magic_cut = duel._magic_cut[slot]
	seat.down = duel._fighter_down[slot] == 1
	seat.stage = duel._stage_now[slot]
	seat.dealt = duel._dealt_by[slot]
	seat.line = duel._lines.held(slot)
	seat.values = duel._stats._values[slot]
	seat.heavy = _of_slot(duel._stats._heavy, slot)
	seat.rest = _of_slot(duel._rest, slot)
	return seat


func _put(slot: int, seat: Seat) -> void:
	duel._setup.fighters[slot] = seat.fighter
	duel._life[slot] = seat.life
	duel._max_life[slot] = seat.max_life
	duel._defense_cut[slot] = seat.defense_cut
	duel._magic_cut[slot] = seat.magic_cut
	duel._fighter_down[slot] = 1 if seat.down else 0
	duel._stage_now[slot] = seat.stage
	duel._dealt_by[slot] = seat.dealt
	duel._lines.hold(slot, seat.line)
	duel._stats._values[slot] = seat.values
	_to_slot(duel._stats._heavy, slot, seat.heavy)
	_to_slot(duel._rest, slot, seat.rest)


# Le voci di un elenco Vector2i(mostro, voce) che sono di questo posto.
static func _of_slot(all: Dictionary, slot: int) -> Dictionary:
	var out: Dictionary = {}
	for key: Vector2i in all:
		if key.x == slot:
			out[key.y] = all[key]
	return out


static func _to_slot(all: Dictionary, slot: int, mine: Dictionary) -> void:
	for key: Vector2i in all.keys():
		if key.x == slot:
			all.erase(key)
	for choice: int in mine:
		all[Vector2i(slot, choice)] = mine[choice]


# --- Le voci ---

## "Chi entra?": una voce per mostro, e in fondo "Indietro". Senza order la domanda è di una
## mossa (Hit and Run): il posto si sa già.
func rows(order: DuelOrderData) -> Array[DuelOrders.Row]:
	var of_move: bool = order == null
	if of_move:
		order = DuelOrderData.new()
		order.kind = DuelOrderData.Kind.SWAP
	var out: Array[DuelOrders.Row] = []
	for k: int in seats.size():
		var row: DuelOrders.Row = DuelOrders.Row.new()
		row.order = order
		row.entrant = k
		row.element = seats[k].fighter.monster.primary_type
		row.title = seats[k].title()
		row.text = about(k)
		row.effect = life_text(k)
		row.asks = "" if of_move else "%s: al posto di chi?%s" % [row.title, _free_text()]
		row.lives = duel._orders.leavers()
		if seats[k].down:
			row.reason = "è a terra"
		row.usable = row.reason.is_empty()
		out.append(row)
	var back: DuelOrders.Row = DuelOrders.Row.new()
	back.order = order
	back.goes_back = true
	back.title = "Indietro"
	back.text = "Torna alle mosse." if of_move else "Torna agli ordini."
	out.append(back)
	return out


# Testimone: chi può uscire senza spendere un'azione.
func _free_text() -> String:
	for i: int in duel._setup.fighters.size():
		if duel._quartet.would_swap_free(i):
			return " (se esce %s non costa un'azione)" % duel.fighter_title(i)
	return ""


## Elemento, mosse e meccanica di chi è fuori.
func about(k: int) -> String:
	var seat: Seat = seats[k]
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in seat.fighter.moves:
		names.append(move.display_name)
	var text: String = "%s: %s." % [seat.fighter.monster.primary_type.display_name, ", ".join(names)] if not names.is_empty() else "%s." % seat.fighter.monster.primary_type.display_name
	var line: DuelLineData = seat.line[0]
	if line != null:
		text += " %s %d / %d." % [line.display_name.capitalize(), seat.line[1], line.maximum]
	if duel.config.passives and seat.fighter.passive != null:
		text += " Passiva: %s." % seat.fighter.passive.display_name
	return text


## La sua vita, e cosa gli serve sapere di adesso.
func life_text(k: int) -> String:
	var seat: Seat = seats[k]
	if seat.down:
		return "a terra"
	var text: String = "vita %d / %d" % [roundi(seat.life), roundi(seat.max_life)]
	if duel._orders.hits_weakness(seat.fighter):
		text += ", colpisce la debolezza"
	return text
