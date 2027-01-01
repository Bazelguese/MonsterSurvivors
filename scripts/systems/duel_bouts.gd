class_name DuelBouts
extends RefCounted
## L'ottavo gruppo di mostri nuovi nel duello (grillo, canocchia, casuario, diavolo spinoso): le vittorie che si
## perdono cadendo, i colori delle bolle, i sassi, la testa finta, e le dodici passive. È un pezzo del duello: i
## segnali sono i suoi. Quello che ricorda è legato al mostro, non al posto.

const Effect := PassiveData.Effect
const NOBODY: int = -1
## Quante lettere coi colori delle bolle regge il foglietto: oltre, delle altre si dice quante sono.
const COLORS_ROOM: int = 28

## Un cactus spuntato dalla testa finta: punge il boss a ogni attacco.
class Cactus:
	var author: DuelFighter
	var damage: float = 0.0
	var power: float = 1.0
	var reach: float = 1.0

## Chi ha bolle sul boss, in campo o in riserva.
class Holder:
	var who: DuelFighter
	var line: DuelLineData
	var count: int = 0
	var values: PackedFloat32Array = PackedFloat32Array()
	## Il suo posto (-1 = in riserva, al posto seat).
	var slot: int = NOBODY
	var seat: int = NOBODY

var duel: DuelSystem
var _passives: DuelPassives
## Cambio!: il grillo sta uscendo, e chi è già entrato così (la sua prima mossa vale come su una debolezza).
var _tags: bool = false
var _tagged: Dictionary[DuelFighter, bool] = {}
## Un volo e via: le vittorie perse cadendo.
var _lost: Dictionary[DuelFighter, int] = {}
## Le bolle di ognuno, dalla più vecchia: di ogni bolla gli elementi che tiene, l'ultimo è il suo colore.
var _bubbles: Dictionary[DuelFighter, Array] = {}
## Due colori: in questo giro la reazione c'è già stata.
var _mixed: bool = false
## Bluff: chi l'ha già fatto, chi il boss non guarda, e se l'attacco in corso è già andato su un altro.
var _bluffed: Dictionary[DuelFighter, bool] = {}
var _hiding: DuelFighter
var _hid: bool = false
## Assist: chi ha appena passato un sasso (null = nessuno).
var _assisting: DuelFighter
## Lo senti nelle ossa: in questo giro ha già fatto.
var _rumbled: bool = false
## La testa finta: il primo attacco del turno c'è già stato, chi ce l'ha messa davanti a quello in corso, e
## quanto toglie. Quella lasciata da chi è uscito è _left.
var _first_done: bool = false
var _head: DuelFighter
var _head_cut: float = 0.0
var _left: DuelFighter
var _left_cut: float = 0.0
## Polline: quanti attacchi ha preso la testa di ognuno, e i cactus in campo.
var _bites: Dictionary[DuelFighter, int] = {}
var cacti: Array[Cactus] = []


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return _passives.has(i, effect)


func _slot_of(who: DuelFighter) -> int:
	return duel._setup.fighters.find(who)


# --- Il giro ------------------------------------------------------------------

func begin_round() -> void:
	_mixed = false
	_rumbled = false
	_left = null


func end_turn() -> void:
	_first_done = false
	_assisting = null
	_drink()


## Il mostro ha finito la sua azione.
func action_done(fighter: int, choice: int) -> void:
	if choice > 0 and choice <= _who(fighter).moves.size() and _has(fighter, Effect.ASSIST):
		_assisting = _who(fighter)


## Il mostro del posto slot sta per uscire.
func leaving(slot: int) -> void:
	_tags = _has(slot, Effect.TAG_TEAM)
	var line: DuelLineData = duel._lines.line(slot)
	if _has(slot, Effect.LEFT_BEHIND) and line != null and line.head_cost > 0 and duel._lines.value(slot) >= line.head_cost:
		_left = _who(slot)
		_left_cut = line.head_cut
		_passives._tell(slot, "lascia la testa finta")


## Chi è entrato nel posto slot è pronto.
func entered(slot: int) -> void:
	if _tags:
		_tagged[_who(slot)] = true
	_tags = false
	if _lost.has(_who(slot)) and _has(slot, Effect.SHAKEN_OFF):
		duel._lines.gain(slot, maxi(_lost[_who(slot)] - duel._lines.value(slot), 0))
		_lost.erase(_who(slot))
		_passives._tell(slot, "ritrova le sue vittorie")


## Il mostro del posto slot è andato a terra.
func fell(slot: int) -> void:
	var line: DuelLineData = duel._lines.line(slot)
	if line == null or not line.lost_down or duel._lines.value(slot) <= 0:
		return
	var passive: PassiveData = _passives.of(slot)
	if passive != null and passive.effect == Effect.SHAKEN_OFF:
		_lost[_who(slot)] = duel._lines.value(slot)
	duel._lines.take(slot, duel._lines.value(slot))


# --- Il grillo ----------------------------------------------------------------

## Vero se la prossima mossa che colpisce del mostro vale come su una debolezza: è appena entrato.
func is_tagged(fighter: int, data: DuelMoveData) -> bool:
	return _tagged.has(_who(fighter)) and data.strikes() and not data.delayed


## La sua mossa ha colpito. Vero se valeva per quello.
func tag_used(fighter: int) -> bool:
	if not _tagged.erase(_who(fighter)):
		return false
	_passives._tell(fighter, "come su una debolezza")
	return true


## Rissa: il boss si è rialzato.
func rose() -> void:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.BRAWL):
			duel._states.apply(TypeData.ElementState.CONFUSED, 1, false, 0, 0.0, duel._stats.affinity(i))
			duel._emit_states()
			_passives._tell(i, "il boss si rialza confuso")
			return


# --- Le bolle della canocchia -------------------------------------------------

## Le bolle di who, che ne ha count: quelle nuove hanno il suo elemento, quelle in meno sono le più vecchie.
func _set_of(who: DuelFighter, count: int) -> Array:
	var set_: Array = _bubbles.get(who, [])
	while set_.size() > count:
		set_.pop_front()
	while set_.size() < count:
		set_.append([who.monster.primary_type])
	_bubbles[who] = set_
	return set_


## Le tacche del mostro sono cambiate.
func line_changed(fighter: int) -> void:
	var line: DuelLineData = duel._lines.line(fighter)
	if line != null and line.pop_damage > 0.0:
		_set_of(_who(fighter), duel._lines.value(fighter))


# Chi ne ha, in campo e in riserva.
func _holders() -> Array[Holder]:
	var out: Array[Holder] = []
	for i: int in duel._setup.fighters.size():
		var one: Holder = Holder.new()
		one.who = _who(i)
		one.line = duel._lines.line(i)
		one.count = duel._lines.value(i)
		one.values = duel._stats._values[i]
		one.slot = i
		out.append(one)
	for k: int in duel._bench.seats.size():
		var seat: DuelBench.Seat = duel._bench.seats[k]
		var one: Holder = Holder.new()
		one.who = seat.fighter
		one.line = seat.line[0]
		one.count = seat.line[1]
		one.values = seat.values
		one.seat = k
		out.append(one)
	return out.filter(func(one: Holder) -> bool: return one.line != null and one.line.pop_damage > 0.0 and one.count > 0)


## Gli elementi dei colpi della mossa, uno per bolla che scoppia (vuoto = quello della mossa).
func hit_elements(fighter: int, data: DuelMoveData, launch: DuelMoves.Launch) -> Array[TypeData]:
	var out: Array[TypeData] = []
	if data.notch_elements and not duel._orders.changes_element(data):
		for bubble: Array in _set_of(_who(fighter), duel._lines.value(fighter)).slice(0, maxi(launch.spent, 1)):
			out.append(bubble.back())
	return out


## La migliore debolezza fra quelle di elements.
func best_matchup(elements: Array[TypeData]) -> int:
	return elements.map(duel._matchup).max()


# La mossa di un compagno ha colpito: le bolle che ci sono prendono il suo elemento.
func _paint(fighter: int, element: TypeData) -> void:
	if element == null or element.element_state == TypeData.ElementState.NONE:
		return
	for one: Holder in _holders():
		if one.slot == fighter:
			continue
		var keeps: bool = one.who.passive != null and one.who.passive.effect == Effect.TWO_COLORS and duel.config.passives
		for bubble: Array in _set_of(one.who, one.count):
			if bubble.back() != element:
				bubble.append(element)
				while bubble.size() > (2 if keeps else 1):
					bubble.pop_front()


# La reazione fra i due colori di una di queste bolle (null = nessuna, o già fatta in questo giro).
func _mix_of(bubbles: Array) -> ReactionData:
	if _mixed:
		return null
	for bubble: Array in bubbles:
		var reaction: ReactionData = duel._reaction_with(bubble.front(), bubble.back())
		if reaction != null:
			return reaction
	return null


# La fa scattare. slot = di chi sono le bolle (-1 = è fuori).
func _mix(bubbles: Array, slot: int) -> void:
	var reaction: ReactionData = _mix_of(bubbles)
	if reaction == null or duel.is_over():
		return
	_mixed = true
	if slot >= 0:
		_passives._tell(slot, reaction.display_name)
	duel._reactions.casting(slot, 0, null, true, false)
	duel._react(reaction, duel._stats.pair(duel._stats.affinity(slot), slot), slot)
	duel._reactions.blow_over()
	duel.emit_boss_hp()


## Una mossa che fa scoppiare le bolle ha colpito: quelle che spende fanno la loro reazione.
func popped(fighter: int, data: DuelMoveData, launch: DuelMoves.Launch) -> void:
	if data.notch_elements and launch.spent > 0:
		_mix(_set_of(_who(fighter), duel._lines.value(fighter)).slice(0, launch.spent), fighter)


func will_pop() -> bool:
	return not _holders().is_empty()


## Comincia il turno del boss: di ognuno scoppia la più vecchia.
func pop_oldest() -> void:
	for one: Holder in _holders():
		var bubble: Array = _set_of(one.who, one.count).front()
		var element: TypeData = bubble.back()
		var damage: int = duel._moves.damage_now(one.line.pop_damage, one.who.power_multiplier, element, false, false, 0.0, true, duel._stats.reach_of(one.values))
		duel.hurt_boss(damage, one.slot)
		duel.boss_state_damage.emit("%s (%s)" % [one.line.one_name, element.display_name], damage)
		duel.emit_boss_hp()
		if duel.is_over():
			return
		if one.slot >= 0:
			duel._lines.take(one.slot, 1)
		else:
			_take_outside(one)
		_mix([bubble], one.slot)
		if duel.is_over():
			return


func _take_outside(one: Holder) -> void:
	var seats: Array[DuelBench.Seat] = duel._bench.seats.duplicate()
	var next: DuelBench.Seat = seats[one.seat].copy()
	next.line = [one.line, one.count - 1] + next.line.slice(2)
	seats[one.seat] = next
	duel._bench.seats = seats
	_set_of(one.who, one.count - 1)
	duel.bench_changed.emit(seats)


## Bluff: il mostro ha perso vita.
func was_hurt(fighter: int) -> void:
	if _has(fighter, Effect.BLUFF) and not _bluffed.has(_who(fighter)) and duel._life[fighter] > 0.0 and duel._life[fighter] < duel._max_life[fighter] * _passives.of(fighter).bonus:
		_bluffed[_who(fighter)] = true
		_hiding = _who(fighter)
		_hid = false
		_passives._tell(fighter, "il prossimo attacco va su un altro")
		_passives.tell_tags()


## Il boss in questo attacco non può mirarlo.
func shuns(i: int) -> bool:
	return _hiding != null and _hiding == _who(i)


# --- I sassi del casuario -----------------------------------------------------

## La mossa del mostro fighter ha ferito il boss: colora le bolle, e chi ha passato un sasso lo tira.
func move_struck(fighter: int, element: TypeData, damage: int) -> void:
	_paint(fighter, element)
	var from: int = _assist_for(fighter)
	if from < 0 or damage <= 0:
		return
	_assisting = null
	duel._lines.take(from, _passives.of(from).duel_count)
	_passives._tell(from, "tira un sasso")
	var stone: int = stone_damage(from, element)
	duel.hurt_boss(stone, from)
	duel.boss_state_damage.emit(duel._lines.line(from).one_name, stone)
	duel.emit_boss_hp()


# Chi tirerebbe un sasso con la mossa di fighter (-1 = nessuno).
func _assist_for(fighter: int) -> int:
	var from: int = _slot_of(_assisting) if _assisting != null else NOBODY
	return from if from >= 0 and from != fighter and _has(from, Effect.ASSIST) and duel._lines.value(from) >= _passives.of(from).duel_count else NOBODY


func stone_damage(from: int, element: TypeData) -> int:
	return duel._moves.damage_now(_passives.of(from).duel_amount, _who(from).power_multiplier, element, false, false, 0.0, true, duel._stats.reach(from))


## Di sponda: quante volte vale il danno della mossa, con una barriera in campo.
func bank_times(fighter: int, move: TechniqueData) -> float:
	return 1.0 + _passives.of(fighter).duel_amount if _has(fighter, Effect.BANK_SHOT) and move.source_file() == _passives.of(fighter).move and duel._moves.barrier_life() > 0 else 1.0


## Il boss si è caricato: per la sua regola, o per l'attacco speciale.
func boss_charged() -> void:
	if _rumbled or duel._down:
		return
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.IN_THE_BONES):
			_rumbled = true
			_passives._tell(i, "i sassi tremano")
			duel._add_stagger()
			return


# --- La testa finta del diavolo -----------------------------------------------

# Il mostro ha una testa finta che può prendere un attacco.
func _head_ready(i: int) -> bool:
	var line: DuelLineData = duel._lines.line(i)
	return line != null and line.head_cost > 0 and duel._lines.value(i) >= line.head_cost and not duel.is_fighter_down(i)


## Comincia un attacco, col bersaglio già scelto: quello speciale non conta, e la testa non lo tocca.
func attack_begins() -> void:
	_head = null
	_hid = _hiding != null
	if duel._special_now or _first_done:
		return
	_first_done = true
	if _left != null:
		_head = _left
		_head_cut = _left_cut
	else:
		for i: int in duel._setup.fighters.size():
			if _head_ready(i):
				_head = _who(i)
				_head_cut = duel._lines.line(i).head_cut
				break
	if _head != null:
		duel.trap_told.emit("testa finta: attacco −%d%%" % roundi(_head_cut * 100.0))


## Che parte del danno passa dalla testa finta nell'attacco in corso.
func head_share() -> float:
	return 1.0 - _head_cut if _head != null else 1.0


# L'attacco è finito: la testa ha preso il suo morso.
func _bite() -> void:
	if _head == null:
		return
	var i: int = _slot_of(_head)
	if _head == _left:
		_left = null
	elif i >= 0:
		duel._lines.take(i, duel._lines.line(i).head_cost)
		if _has(i, Effect.POLLEN):
			_bites[_head] = _bites.get(_head, 0) + 1
			if _bites[_head] % maxi(_passives.of(i).duel_count, 1) == 0 and cacti.size() < _passives.of(i).duel_most:
				_sprout(i)
	_head = null


func _sprout(i: int) -> void:
	var cactus: Cactus = Cactus.new()
	cactus.author = _who(i)
	cactus.damage = _passives.of(i).duel_amount
	cactus.power = _who(i).power_multiplier
	cactus.reach = duel._stats.reach(i)
	cacti.append(cactus)
	_passives._tell(i, "spunta un cactus")


# Ogni cactus punge il boss che ha appena attaccato.
func _prick() -> void:
	for cactus: Cactus in cacti:
		var sting: int = duel._moves.damage_now(cactus.damage, cactus.power, cactus.author.monster.primary_type, false, false, 0.0, true, cactus.reach)
		duel.hurt_boss(sting, _slot_of(cactus.author))
		duel.boss_state_damage.emit("cactus", sting)
		duel.emit_boss_hp()
		if duel.is_over():
			return


# Beve con la pelle: il giro finisce, e il segno d'Acqua diventa morsi.
func _drink() -> void:
	if duel._mark == null or duel._mark.element_state != TypeData.ElementState.SLOW:
		return
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.DRINKS_SKIN) and duel._lines.missing(i) > 0:
			duel._drop_mark()
			duel.refill_mark(true)
			duel._lines.gain(i, _passives.of(i).duel_count)
			_passives._tell(i, "beve il segno")
			return


## L'attacco del boss è finito, intervento compreso.
func attack_over() -> void:
	if _hid:
		_hiding = null
		_hid = false
		_passives.tell_tags()
	if duel.is_over():
		return
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.BLOW_FOR_BLOW) and (_passives.was_struck(i) or duel._help.plan.fighter == i):
			duel._lines.gain(i, _passives.of(i).duel_count)
			_passives._tell(i, "una bolla in più")
	_prick()
	if duel.is_over():
		return
	_bite()
	duel._moves.emit_waiting()


# --- Parole -------------------------------------------------------------------

## Quello che aggiunge a una mossa che colpisce.
func extras(fighter: int, element: TypeData) -> PackedStringArray:
	var from: int = _assist_for(fighter)
	return PackedStringArray(["assist: un sasso, +%d" % stone_damage(from, element)] if from >= 0 else [])


# "2 Acqua, 1 Fuoco", dalla più vecchia.
func _colors(bubbles: Array) -> String:
	var counts: Dictionary[String, int] = {}
	for bubble: Array in bubbles:
		var title: String = " e ".join(bubble.map(func(element: TypeData) -> String: return element.display_name))
		counts[title] = counts.get(title, 0) + 1
	var told: PackedStringArray = PackedStringArray()
	var rest: int = bubbles.size()
	for title: String in counts:
		var one: String = "%d %s" % [counts[title], title]
		if not told.is_empty() and ", ".join(told).length() + one.length() > COLORS_ROOM:
			break
		told.append(one)
		rest -= counts[title]
	return ", ".join(told) + (" e altre %d" % rest if rest > 1 else " e un'altra" if rest == 1 else "")


## Quello che cambiano alla voce ("" = niente).
func text(fighter: int, data: DuelMoveData) -> String:
	var out: PackedStringArray = PackedStringArray()
	if data == null:
		return ""
	var spent: int = duel._moves.notches_spent(fighter, data, duel._moves.is_opened(fighter, data))
	if data.notch_elements and spent > 0:
		var reaction: ReactionData = _mix_of(_set_of(_who(fighter), duel._lines.value(fighter)).slice(0, spent))
		if reaction != null:
			out.append("poi %s fra due colori" % reaction.display_name)
	return ", ".join(out)


## Il cartellino sulla casella del mostro i ("" = niente).
func tag(i: int) -> String:
	return "il boss non la guarda" if shuns(i) else ""


## Le cose che aspettano, per i foglietti del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for one: Holder in _holders():
		out.append("%s: %s" % [one.line.display_name, _colors(_set_of(one.who, one.count))])
	if _left != null:
		out.append("testa finta: il primo attacco −%d%%" % roundi(_left_cut * 100.0))
	else:
		for i: int in duel._setup.fighters.size():
			if _head_ready(i) and (not _first_done or _head == _who(i)):
				out.append("testa finta: il primo attacco −%d%%" % roundi(duel._lines.line(i).head_cut * 100.0))
				break
	if not cacti.is_empty():
		out.append("cactus%s: pungono a ogni attacco" % (" ×%d" % cacti.size() if cacti.size() > 1 else ""))
	return out
