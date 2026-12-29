class_name DuelReactions
extends RefCounted
## Le 28 reazioni nel duello (docs/DESIGN.md, "Le reazioni nel duello"): cosa fa ognuna oltre
## allo scoppio, cosa resta in campo, cosa cambia nel turno del boss, e le parole della carta.
## È un pezzo del sistema Duello, come DuelInterlocks: la carta e il colpo chiedono qui la
## stessa cosa. Senza DuelConfig.reactions valgono i tre effetti di prima.
## Le fa anche un colpo dato in difesa: "questo giro" sta finendo, quindi quello che dura poco
## vale per il turno del giocatore dopo.
## La stessa reazione due volte nello stesso giro fa solo lo scoppio. L'attacco speciale del
## boss non lo tocca nessuna.

const Kind := DuelReactionData.Kind
const State := TypeData.ElementState
const DONE: String = "In questo giro l'avete già fatta: solo lo scoppio."
const BURNS_ENOUGH: String = "Brucia già al massimo: solo lo scoppio."
## Quelle che restano in campo e contano come cose lasciate dalla squadra.
const THINGS: PackedInt32Array = [Kind.POOL, Kind.PILLAR, Kind.GROWTH]


## Una cosa lasciata in campo da una reazione.
class Thing:
	var data: DuelReactionData
	var power: float = 1.0
	var turns: int = 0
	var ticks: int = 0


## La mossa che sta colpendo: chi, quale voce, com'era il lancio, e se è già una che torna.
class Blow:
	var fighter: int = -1
	var choice: int = 0
	var launch: DuelMoves.Launch
	var returned: bool = false
	## La mossa colpisce, quindi può tornare.
	var strikes: bool = true


var duel: DuelSystem
var things: Array[Thing] = []
var _set: DuelReactionSet
var _blow: Blow = Blow.new()
## Per genere: l'ultimo giro in cui è scattata, quanto è forte, fino a che giro vale.
var _done: Dictionary[int, int] = {}
var _powers: Dictionary[int, float] = {}
var _until: Dictionary[int, int] = {}
## Quelle che aspettano: il prossimo attacco, il prossimo turno in cui attacca, chi agisce.
var _waiting: Dictionary[int, bool] = {}
## Quelle che valgono per l'attacco, o per il turno del boss, in corso.
var _now: Dictionary[int, bool] = {}
## Vampata appena scattata: la mossa che l'ha fatta non la usa.
var _fresh: bool = false
## Contro chi è girato il boss (Radici).
var _rooted_on: DuelFighter
## Chi riposa, e fino a che giro (Ritorno).
var _resting: Dictionary[DuelFighter, int] = {}
## Chi deve ancora tirare il suo attacco base (Calamita).
var _pulled: Array[DuelFighter] = []
## Calamita in difesa: chi era pronto quando si è scelto l'intervento. Chi cade durante quell'attacco
## il suo colpo lo dà lo stesso, com'è scritto sulla carta.
var _drawn_ahead: Array[DuelFighter] = []
## Quanti attacchi normali ha già cominciato in questo turno, e i colpi che andranno a vuoto.
var _attacks: int = 0
var _missed: Dictionary[int, bool] = {}
## Fermo immagine fatto in difesa: il primo colpo del turno dopo non lo ferisce.
var _stiff: bool = false


func _init(system: DuelSystem) -> void:
	duel = system
	_set = duel.config.reactions


func is_on() -> bool:
	return _set != null


func of(reaction: ReactionData) -> DuelReactionData:
	return _set.of(reaction) if _set != null and reaction != null else null


func _of_kind(kind: Kind) -> DuelReactionData:
	for data: DuelReactionData in _set.list:
		if data.kind == kind:
			return data
	return null


func _round() -> int:
	return duel._states.round


# Vero se vale ancora (quelle che durano fino a un giro).
func _lasts(kind: Kind) -> bool:
	return (_until.get(kind, 0) as int) >= _round()


# Vero nel turno del boss: a colpire è chi difende.
func _defending() -> bool:
	return duel._help.in_boss_turn()


# L'ultimo giro in cui vale una reazione che dura turns giri, fatta adesso.
func _last_round(turns: int = 1) -> int:
	return _round() + turns - 1 + int(_defending())


# --- Quanto valgono ---

# Una parte della vita massima del boss, per quanto è forte la coppia.
func _life(data: DuelReactionData, power: float, times: float = 1.0) -> int:
	return roundi(duel._boss_max_hp * data.amount * power * times * passes())


## Il numero della frase, com'è adesso. who = chi la fa scattare.
func number(data: DuelReactionData, power: float, who: int) -> int:
	match data.kind:
		Kind.FIRE_UP:
			return mini(mini(things_in_field(), data.count), maxi(duel.config.burn_state_max_stacks, 1) - duel._states.count(State.BURN))
		Kind.BLAST:
			return roundi(duel.config.burn_state_damage * duel._states.power_of(State.BURN) * duel._states.count(State.BURN) * duel._states.burn_turns * duel._side_multiplier() * data.amount)
		Kind.OBLIVION:
			return _life(data, power, duel._states.distinct())
		Kind.FLING:
			return _life(data, power, mini(things_in_field(), data.count))
		Kind.GLASS, Kind.POOL, Kind.PILLAR, Kind.GRAFT, Kind.MUTATE, Kind.FLAY, Kind.GROWTH:
			return _life(data, power)
		Kind.MERGE:
			return roundi(data.amount * 100.0)
		Kind.SINK:
			return roundi(DuelStats.firm(data.amount, power) * 100.0)
		Kind.FLOWER, Kind.SHARPEN:
			return roundi(data.amount)
		Kind.VEIN:
			var line: DuelLineData = duel._lines.line(who)
			return mini(data.count, line.maximum - duel._lines.value(who)) if line != null else 0
		Kind.MAGNET:
			var total: int = 0
			for fighter: DuelFighter in _drawn_by(who):
				total += _base_damage(fighter)
			return total
	return 0


# Quello del prezzo.
func _price_number(data: DuelReactionData) -> int:
	if data.kind == Kind.MUTATE:
		return roundi(data.price_amount * 100.0)
	return roundi(duel._tamer_max_hp * data.price_amount)


func _base_damage(fighter: DuelFighter) -> int:
	# Il danno si conta per chi ha la parola: la si presta per un attimo.
	var actor: int = duel._actor
	duel._actor = duel._setup.fighters.find(fighter)
	var damage: int = duel._choice_damage(fighter, 0)
	duel._actor = actor
	return damage


# Chi la calamita fa colpire: ha già agito in questo giro ed è in piedi e sopra terra.
## L'intervento di who è scelto (vedi _drawn_ahead).
func help_chosen(who: int) -> void:
	_drawn_ahead = []
	_drawn_ahead = _drawn_by(who)


func _drawn_by(who: int) -> Array[DuelFighter]:
	var out: Array[DuelFighter] = []
	for i: int in duel._setup.fighters.size():
		if i != who and duel._acted[i] == 1 and (duel._targetable(i) or _defending() and _drawn_ahead.has(duel._setup.fighters[i])):
			out.append(duel._setup.fighters[i])
	return out


## Le cose della squadra in campo: quelle delle mosse e quelle delle reazioni.
func things_in_field() -> int:
	return duel._moves.things_on_boss()


# --- La carta ---

## Perché adesso farebbe solo lo scoppio ("" = serve).
func idle_reason(data: DuelReactionData, who: int) -> String:
	if _done.get(data.kind, 0) == _round():
		return DONE
	var useless: bool = false
	match data.kind:
		Kind.FIRE_UP:
			if things_in_field() > 0 and number(data, 1.0, who) <= 0:
				return BURNS_ENOUGH
			useless = things_in_field() <= 0
		Kind.BLAST:
			useless = not duel._states.has(State.BURN)
		Kind.RUST, Kind.OBLIVION:
			useless = duel._states.distinct() == 0
		Kind.RENEW, Kind.FLING:
			useless = things_in_field() + (duel._moves.barrier_life() if data.kind == Kind.RENEW else 0) <= 0
		Kind.VEIN:
			useless = number(data, 1.0, who) <= 0
		Kind.MAGNET:
			useless = _drawn_by(who).is_empty()
		Kind.LIFT:
			# In difesa il boss prende un colpo di Squilibrio solo per turno.
			useless = duel._down or duel._stagger_max <= 0 or (_defending() and duel._help.pushed)
		Kind.REWIND:
			useless = not duel._states.lost_some()
		Kind.FREEZE:
			# Perde un attacco per turno, e mai in due turni di fila.
			useless = duel.on_guard() or duel._states.is_waiting(DuelStates.STUNNED)
		Kind.TIDE:
			useless = _blow.returned or not _blow.strikes
	return "%s Solo lo scoppio." % data.idle if useless else ""


## Cosa farebbe: [nome, cosa succede, il prezzo], per la carta. Vuoto se sono spente.
func card(reaction: ReactionData, power: float, who: int) -> PackedStringArray:
	var data: DuelReactionData = of(reaction)
	if data == null:
		return PackedStringArray()
	var idle: String = idle_reason(data, who)
	if not idle.is_empty():
		return PackedStringArray([reaction.display_name, idle, ""])
	var helps: bool = _defending()
	var text: String = data.help_text if helps and not data.help_text.is_empty() else data.text
	var price: String = data.help_price if helps and not data.help_price.is_empty() else data.price
	return PackedStringArray([reaction.display_name, _say(text, data, power, who), _say(price, data, power, who)])


## Quanto danno farebbe subito, oltre allo scoppio.
func at_once(reaction: ReactionData, power: float, who: int) -> int:
	var data: DuelReactionData = of(reaction)
	if data == null or not data.kind in [Kind.BLAST, Kind.OBLIVION, Kind.FLING, Kind.MAGNET] or not idle_reason(data, who).is_empty():
		return 0
	return number(data, power, who)


## Vero se quella reazione farebbe davvero la sua cosa.
func would_work(reaction: ReactionData, kind: Kind, who: int) -> bool:
	var data: DuelReactionData = of(reaction)
	return data != null and data.kind == kind and idle_reason(data, who).is_empty()


func _say(text: String, data: DuelReactionData, power: float, who: int, left: int = 0) -> String:
	if text.is_empty():
		return ""
	var line: DuelLineData = duel._lines.line(who)
	return text.format({"n": number(data, power, who), "m": _price_number(data), "t": "%d" % left,
		"line": line.display_name if line != null else "", "who": _title_of(_rooted_on)})


func _title_of(fighter: DuelFighter) -> String:
	var slot: int = duel._setup.fighters.find(fighter)
	return fighter.monster.name_at(duel._stage_now[slot] - 1) if slot >= 0 else "nessuno"


## Quello che vale adesso, per i foglietti accanto al boss.
func notes() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if _set == null:
		return out
	for item: Thing in things:
		out.append(_say(item.data.chip, item.data, item.power * (1.0 + item.ticks if item.data.kind == Kind.GROWTH else 1.0), -1, mini(item.turns, item.data.turns)))
	for data: DuelReactionData in _set.list:
		var kind: Kind = data.kind
		if data.chip.is_empty() or THINGS.has(kind):
			continue
		if kind == Kind.ROOT and rooted() < 0:
			continue
		if _waiting.has(kind) or _now.has(kind) or _lasts(kind):
			out.append(_say(data.chip, data, _powers.get(kind, 1.0), -1, mini((_until.get(kind, 0) as int) - _round() + 1, maxi(data.turns, 1))))
	if _stiff:
		out.append("il primo colpo non lo ferisce")
	for fighter: DuelFighter in _resting:
		if _resting[fighter] > _round() and duel._setup.fighters.has(fighter):
			out.append("%s riposa il giro dopo" % _title_of(fighter))
	return out


# --- Quando scatta ---

## Una mossa sta per colpire: chi, quale voce, com'era il lancio. strikes = può tornare.
func casting(fighter: int, choice: int, launch: DuelMoves.Launch, returned: bool, strikes: bool = true) -> void:
	_blow = Blow.new()
	_blow.fighter = fighter
	_blow.choice = choice
	_blow.launch = launch
	_blow.returned = returned
	_blow.strikes = strikes


## La reazione è scoppiata: adesso fa la sua cosa. power = la forza della coppia.
func work(reaction: ReactionData, power: float, who: int) -> void:
	var data: DuelReactionData = of(reaction)
	if data == null or duel.is_over():
		return
	# Lo ha già detto la carta: resta solo lo scoppio.
	if not idle_reason(data, who).is_empty():
		return
	_done[data.kind] = _round()
	_powers[data.kind] = power
	# Il numero di prima che cambi qualcosa.
	var told: String = _say(data.told, data, power, who)
	var amount: int = number(data, power, who)
	duel.reaction_worked.emit(data, told, false)
	_do(data, power, who, amount)
	if not duel.is_over():
		duel._emit_states()
		duel._moves.emit_waiting()


func _do(data: DuelReactionData, power: float, who: int, amount: int) -> void:
	var states: DuelStates = duel._states
	match data.kind:
		Kind.FIRE_UP:
			states.apply(State.BURN, amount, false, 0, 0.0, power)
		Kind.FLARE:
			_until[data.kind] = _last_round()
			_fresh = not _defending()
		Kind.SHARPEN:
			_until[data.kind] = _last_round()
		Kind.GLASS, Kind.FLAY:
			_until[data.kind] = _last_round(data.turns)
		Kind.HIDE_TAMER, Kind.MERGE, Kind.SINK, Kind.SAND, Kind.FLOWER, Kind.GRAFT, Kind.MUTATE:
			_waiting[data.kind] = true
		Kind.ROOT:
			_waiting[data.kind] = true
			_rooted_on = duel._setup.fighters[who]
		Kind.BLAST:
			states.consume(State.BURN)
			_hurt(amount, data.reaction.display_name)
		Kind.RUST:
			states.extend_all()
		Kind.POOL, Kind.PILLAR, Kind.GROWTH:
			_leave(data, power)
		Kind.TIDE:
			_send_back(data)
		Kind.VEIN:
			duel._lines.gain(who, data.count)
		Kind.KEEP_MARK:
			duel._set_mark(data.element, who)
		Kind.RENEW:
			duel._moves.renew_things()
			for item: Thing in things:
				item.turns = item.data.turns
		Kind.MAGNET:
			if _defending():
				_hurt(amount, data.reaction.display_name)
			else:
				_pulled = _drawn_by(who)
		Kind.LIFT:
			for k: int in data.count:
				duel._add_stagger()
			if _defending():
				duel._help.pushed = true
		Kind.OBLIVION:
			for state: int in DuelStates.NAMES:
				states.consume(state)
			_hurt(amount, data.reaction.display_name)
		Kind.REWIND:
			states.take_back()
			_resting[duel._setup.fighters[who]] = _round() + 1
		Kind.FREEZE:
			_waiting[data.kind] = true
			if _defending():
				_stiff = true
			else:
				_until[data.kind] = _round()
		Kind.FLING:
			_hurt(amount, data.reaction.display_name)
			if not duel.is_over():
				duel.pay_tamer_life(data.price_amount)


# La stessa di prima si rinnova: non se ne mettono due.
func _leave(data: DuelReactionData, power: float) -> void:
	# La pozza si accorcia a fine turno del boss: messa in difesa, quello di adesso non conta.
	var turns: int = data.turns + int(_defending() and data.kind == Kind.POOL)
	for item: Thing in things:
		if item.data == data:
			item.turns = turns
			item.power = maxf(item.power, power)
			return
	var made: Thing = Thing.new()
	made.data = data
	made.power = power
	made.turns = turns
	things.append(made)


# Risacca: la mossa colpirà ancora all'inizio del prossimo turno, a metà.
func _send_back(data: DuelReactionData) -> void:
	var from: DuelMoves.Launch = _blow.launch
	if from == null:
		return
	var launch: DuelMoves.Launch = DuelMoves.Launch.new()
	launch.opened = from.opened
	launch.partners = from.partners
	launch.returning = from.returning
	launch.reach = from.reach
	launch.honed = from.honed
	launch.cheer = from.cheer
	launch.times = from.times * data.amount
	launch.affinity = from.affinity * data.amount
	launch.notches = from.notches * data.amount
	duel._moves.send_back(_blow.fighter, _blow.choice, launch)


# Il boss perde vita senza che lo colpisca un mostro.
func _hurt(damage: int, title: String) -> void:
	if damage <= 0 or duel.is_over():
		return
	duel.hurt_boss(damage)
	duel.boss_state_damage.emit(title, damage)
	duel.emit_boss_hp()


# --- Il turno del giocatore ---

## Quanto danno passa: niente, mentre il boss è fermo del tutto.
func passes() -> float:
	return 0.0 if _lasts(Kind.FREEZE) or (_stiff and not _defending()) else 1.0


## Un attacco base o l'All-Out è arrivato.
func blow_over() -> void:
	_stiff = _stiff and _defending()


## Il turno del giocatore è finito.
func end_player_turn() -> void:
	_stiff = false


## Vampata: la mossa è finita, e chi non è quella che l'ha accesa lascia uno strato.
func move_over(power: float) -> void:
	if not _blow.returned:
		blow_over()
	if _fresh:
		_fresh = false
	elif _lasts(Kind.FLARE) and not duel.is_over():
		duel._states.apply(State.BURN, _of_kind(Kind.FLARE).count, false, 0, 0.0, power)
		duel._emit_states()
	_blow = Blow.new()


## Spolpato: hits colpi sono arrivati, ognuno toglie qualcosa in più.
func flayed(hits: int) -> void:
	if hits > 0 and _lasts(Kind.FLAY):
		var data: DuelReactionData = _of_kind(Kind.FLAY)
		_hurt(_life(data, _powers.get(data.kind, 1.0)) * hits, data.reaction.display_name)


## Affilatura: quanto Focus in meno costano le mosse adesso.
func discount() -> float:
	return _of_kind(Kind.SHARPEN).amount if _lasts(Kind.SHARPEN) else 0.0


## Fioritura: il Focus che raccoglierà chi agisce adesso.
func flower() -> float:
	return _of_kind(Kind.FLOWER).amount if _waiting.has(Kind.FLOWER) else 0.0


## Chi agisce lo raccoglie.
func pick_flower() -> float:
	var focus: float = flower()
	_waiting.erase(Kind.FLOWER)
	return focus


## Vero se il mostro in questo giro riposa (Ritorno).
func rests(fighter: int) -> bool:
	return (_resting.get(duel._setup.fighters[fighter], 0) as int) == _round()


## Il prossimo che la calamita fa colpire (-1 = nessuno).
func next_pulled() -> int:
	while not _pulled.is_empty():
		var slot: int = duel._setup.fighters.find(_pulled.pop_front())
		if slot >= 0 and duel._targetable(slot):
			return slot
	return -1


## Quanto perderebbe cadendo adesso, se è di vetro.
func crack() -> int:
	return _life(_of_kind(Kind.GLASS), _powers.get(Kind.GLASS, 1.0)) if _set != null and _lasts(Kind.GLASS) else 0


## È andato a terra: il vetro si crepa.
func boss_fell() -> void:
	if _lasts(Kind.GLASS):
		var data: DuelReactionData = _of_kind(Kind.GLASS)
		_until.erase(data.kind)
		duel.reaction_worked.emit(data, "va in frantumi", true)
		_hurt(_life(data, _powers[data.kind]), data.reaction.display_name)


# --- A fine turno: quello che colpisce da solo ---

func has_lone_effects() -> bool:
	return _waiting.has(Kind.GRAFT) or things.any(func(item: Thing) -> bool: return item.data.kind != Kind.POOL)


## Il pilastro, l'escrescenza e il ramo innestato.
func play_lone_effects() -> void:
	for item: Thing in things.duplicate():
		if item.data.kind == Kind.POOL:
			continue
		item.ticks += 1
		item.turns -= 1
		if item.turns <= 0:
			things.erase(item)
		_strike_again(item.data, _life(item.data, item.power, item.ticks if item.data.kind == Kind.GROWTH else 1))
		if duel.is_over():
			return
		if item.data.price_amount > 0.0:
			duel.pay_tamer_life(item.data.price_amount)
	if _waiting.has(Kind.GRAFT):
		_waiting.erase(Kind.GRAFT)
		var graft: DuelReactionData = _of_kind(Kind.GRAFT)
		_strike_again(graft, _life(graft, _powers[graft.kind]))


func _strike_again(data: DuelReactionData, damage: int) -> void:
	if damage > 0:
		duel.reaction_worked.emit(data, "", true)
	_hurt(damage, data.reaction.display_name)


# --- Il turno del boss ---

## Il boss sta per fare left attacchi: Fermo immagine gliene toglie uno, Fusione li unisce.
## Quello speciale non si tocca.
func trim_attacks(left: int) -> int:
	_attacks = 0
	if _set == null:
		return left
	var special: int = 1 if duel._special_due() else 0
	if _waiting.has(Kind.FREEZE) and left > special:
		_waiting.erase(Kind.FREEZE)
		if duel.lose_attack():
			left -= 1
			duel.boss_attack_skipped.emit()
	var normal: int = left - special
	if normal <= 0:
		return left
	for kind: Kind in [Kind.MERGE, Kind.SINK, Kind.ROOT]:
		if _waiting.has(kind):
			_waiting.erase(kind)
			_now[kind] = true
	if _now.has(Kind.MERGE):
		if normal == 1:
			# Era già uno solo: niente da fondere, e niente di più forte.
			_now.erase(Kind.MERGE)
		else:
			left = special + 1
	return left


## Comincia un attacco di hits colpi.
func attack_begins(special: bool, hits: int) -> void:
	_missed.clear()
	if special:
		return
	_attacks += 1
	for kind: Kind in [Kind.HIDE_TAMER, Kind.MUTATE]:
		if _waiting.has(kind):
			_waiting.erase(kind)
			_now[kind] = true
	if _waiting.has(Kind.SAND) and hits > 1:
		_waiting.erase(Kind.SAND)
		_now[Kind.SAND] = true
		for back: int in range(0, hits, 2):
			_missed[hits - 1 - back] = true


## Il boss si muove per colpire: la pozza gli dà la scossa. Falso = il duello è finito qui.
func shock() -> bool:
	for item: Thing in things:
		if item.data.kind == Kind.POOL:
			_strike_again(item.data, _life(item.data, item.power))
	return not duel.is_over()


## L'attacco è finito: chi era gonfio scoppia.
func attack_over(special: bool) -> void:
	_missed.clear()
	if special:
		return
	_now.erase(Kind.HIDE_TAMER)
	_now.erase(Kind.SAND)
	if _now.has(Kind.MUTATE):
		_now.erase(Kind.MUTATE)
		var data: DuelReactionData = _of_kind(Kind.MUTATE)
		_strike_again(data, _life(data, _powers[data.kind]))


## Il turno del boss è finito (attacked = ha attaccato). Il giro è ancora quello.
func end_boss_turn(attacked: bool) -> void:
	_now.clear()
	_pulled.clear()
	_blow = Blow.new()
	if attacked:
		for item: Thing in things.duplicate():
			if item.data.kind == Kind.POOL:
				item.turns -= 1
				if item.turns <= 0:
					things.erase(item)


## Quante volte vale il danno dell'attacco in corso.
func dealt_times() -> float:
	if _set == null or duel._special_now:
		return 1.0
	var times: float = 1.0
	if _now.has(Kind.MERGE):
		times *= 1.0 + _of_kind(Kind.MERGE).amount
	if _now.has(Kind.MUTATE):
		times *= 1.0 + _of_kind(Kind.MUTATE).price_amount
	if _now.has(Kind.SINK):
		times *= maxf(1.0 - DuelStats.firm(_of_kind(Kind.SINK).amount, _powers[Kind.SINK]) * _attacks, 0.1)
	return times


## Vero se il boss non vede il domatore: nell'attacco in corso, o nel prossimo (coming).
func hides_tamer(coming: bool = false) -> bool:
	return not duel._special_now and _now.has(Kind.HIDE_TAMER) or (coming and _waiting.has(Kind.HIDE_TAMER))


## Vero se quel colpo va a vuoto per la sabbia negli occhi.
func misses(hit: int) -> bool:
	return _missed.has(hit) and not duel.hits_itself(hit)


func missed_hits() -> int:
	return _missed.keys().filter(misses).size()


## Chi il boss tiene d'occhio (Radici): il suo posto, o -1.
func rooted() -> int:
	# Nel turno del boss conta solo se valeva dall'inizio: fatta adesso vale dal prossimo.
	if not _now.has(Kind.ROOT) and (_defending() or not _waiting.has(Kind.ROOT)):
		return -1
	var slot: int = duel._setup.fighters.find(_rooted_on)
	return slot if slot >= 0 and duel._targetable(slot) else -1


## Vero se il boss è troppo svelto per chi ha già agito (Spolpato, il suo primo attacco).
func outruns(fighter: int) -> bool:
	return _lasts(Kind.FLAY) and not duel._special_now and _attacks <= 1 and duel._acted[fighter] == 1
