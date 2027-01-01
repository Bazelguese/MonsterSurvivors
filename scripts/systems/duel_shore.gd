class_name DuelShore
extends RefCounted
## L'undicesimo gruppo di mostri nuovi nel duello (megattera, granchio scultore, ratto canguro, serpente delle
## correnti): la marea, il castello, i rimbalzi, la perla, e le dodici passive. È un pezzo del duello: i segnali
## sono i suoi. Quello che ricorda è legato al mostro, non al posto.

const Effect := PassiveData.Effect
const Kind := DuelMoveEffect.Kind
const NOBODY: int = -1
## Un attacco del turno che non c'è: la passiva è ancora da usare.
const UNUSED: int = -1

var duel: DuelSystem
var _passives: DuelPassives
## Il primo attacco normale del turno del boss è già partito, e quanto gli ha tolto l'alta marea.
var _first_done: bool = false
var _tide_now: float = 0.0
## La bassa marea ha già fatto inciampare il boss in questo giro.
var _toppled: bool = false
## Chi ha la bassa marea: Spiaggiati vale quando torna, non finché c'è.
var _low: Dictionary[DuelFighter, bool] = {}
## Il castello davanti al domatore nell'attacco in corso: di chi è, e se un colpo l'ha toccato.
var _builder: DuelFighter
var _knocked: bool = false
## Buon materiale: quanto si ferisce il boss se in questo attacco butta giù un piano.
var _glass_now: int = 0
## Il ritratto: chi l'ha già fatto in questo duello.
var _painted: Dictionary[DuelFighter, bool] = {}
## Quante tacche perderà il boss a fine attacco, per le righe che ha passato.
var _stumbles: int = 0
## Tamburo: quanto toglie l'attacco in corso a chi non ha agito, e se in questo turno è già servito.
var _drum_now: float = 0.0
var _drummed: bool = false
## Mai dove pensi: in quale attacco di questo turno è servita (UNUSED = non ancora).
var _dodged: Dictionary[DuelFighter, int] = {}
## Anche sulle vostre: chi paga meno la sua prossima mossa, e di quanto.
var _gifts: Dictionary[DuelFighter, float] = {}
## Chi ha agito per ultimo, anche nel giro prima: la perla è sua (null = ancora del serpente).
var _last: DuelFighter
## Sa di te: la prima mossa del giro dopo un compagno c'è già stata.
var _recalled: bool = false


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return i >= 0 and _passives.has(i, effect)


func _slot_of(who: DuelFighter) -> int:
	return duel._setup.fighters.find(who) if who != null else NOBODY


# I mostri in piedi con una linea che vuole questo.
func _standing(wants: Callable) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in duel._setup.fighters.size():
		if duel._lines.line(i) != null and wants.call(duel._lines.line(i)) and not duel.is_fighter_down(i):
			out.append(i)
	return out


# --- Il giro ------------------------------------------------------------------

## Comincia un giro nuovo, dopo il turno del boss.
func turn_over() -> void:
	_first_done = false
	_toppled = false
	_drummed = false
	_recalled = false
	_dodged.clear()


## Inizio del giro, dopo le tacche: la marea di chi è uscito cantando gira con le altre.
func begin_round() -> void:
	if duel._round <= 1:
		return
	for one: DuelKin.Holder in _singers():
		duel._kin._change(one, one.line.maximum if one.count == 0 else -one.count)


func _is_move(fighter: int, choice: int) -> bool:
	return choice > 0 and choice <= _who(fighter).moves.size()


func act_begins(fighter: int, choice: int) -> void:
	if _is_move(fighter, choice) and _gifts.has(_who(fighter)):
		_gifts.erase(_who(fighter))
		_passives.tell_tags()


## Il mostro ha finito la sua azione; spent = ha speso delle tacche. Prima che sia segnata fra quelle del giro.
func action_done(fighter: int, choice: int, spent: bool) -> void:
	var who: DuelFighter = _who(fighter)
	var data: DuelMoveData = duel._moves.version_of(who.moves[choice - 1]) if _is_move(fighter, choice) else null
	var line: DuelLineData = duel._lines.line(fighter)
	var before: DuelKin.Act = duel._kin._before(fighter)
	if before != null and not duel.is_over():
		if line != null and not spent:
			duel._lines.gain(fighter, line.gain_after_mate)
		if _has(fighter, Effect.ON_YOURS_TOO):
			_gifts[before.who] = _passives.of(fighter).duel_amount
			_passives._tell(fighter, "rimbalza su %s" % _title_of(before.who))
		if data != null and not _recalled:
			_recalled = true
			_recall(before.who)
	for i: int in _standing(func(each: DuelLineData) -> bool: return each.gain_new_actor > 0):
		if _passed_by(i) != who and not (i == fighter and spent):
			duel._lines.gain(i, duel._lines.line(i).gain_new_actor)
	if data != null and data.gain_acted and not spent:
		duel._lines.gain(fighter, acted_mates(fighter))
	_last = who
	duel._moves.emit_waiting()


# Chi aveva la perla del serpente i.
func _passed_by(i: int) -> DuelFighter:
	return _last if _last != null else _who(i)


func _title_of(who: DuelFighter) -> String:
	return duel.fighter_title(_slot_of(who)) if _slot_of(who) >= 0 else "un compagno"


## Quanti altri mostri hanno già agito in questo giro.
func acted_mates(fighter: int) -> int:
	var seen: Dictionary[DuelFighter, bool] = {}
	for act: DuelKin.Act in duel._kin._acts:
		if act.who != _who(fighter):
			seen[act.who] = true
	return seen.size()


# Sa di te: il boss riprende il segno di chi ha agito prima, se non ne ha.
func _recall(mate: DuelFighter) -> void:
	var snake: int = _passives.find(Effect.KNOWS_YOU)
	if snake < 0 or duel._mark != null or mate.monster.primary_type == null:
		return
	_passives._tell(snake, "si ricorda di %s" % _title_of(mate))
	duel._set_mark(mate.monster.primary_type, snake)


## Il turno del giocatore finisce: prima piove, poi la sabbia bagnata tiene.
func end_turn() -> void:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.DOWNFALL) and duel._lines.value(i) >= _passives.of(i).duel_count and duel._mark == null:
			duel._set_mark(_passives.of(i).element, i)
			_passives._tell(i, "piove: il boss è bagnato")
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.GOOD_STUFF) and duel._wiles.is_wet() and duel._lines.missing(i) > 0:
			duel._lines.gain(i, 1)
			_passives._tell(i, "sabbia bagnata: un piano")


## Le tacche del mostro sono cambiate.
func line_changed(i: int) -> void:
	if _is_tide(duel._lines.line(i)):
		_tide_turned(i)
	if _has(i, Effect.NEVER_THERE):
		_passives.tell_tags()


## Il mostro del posto slot sta per uscire: la perla cade, o qualcuno la prende al volo.
func leaving(slot: int) -> void:
	for i: int in _standing(func(line: DuelLineData) -> bool: return line.gain_new_actor > 0):
		if _has(i, Effect.ON_THE_FLY):
			duel._lines.gain(i, _passives.of(i).duel_count)
			_passives._tell(i, "la prende al volo")
		elif _passed_by(i) == _who(slot):
			_drop_pearl(i)


func entered(_slot: int) -> void:
	duel._moves.emit_waiting()


func _drop_pearl(i: int) -> void:
	var lost: int = mini(duel._lines.line(i).lost_last, duel._lines.value(i))
	if lost > 0:
		duel._lines.take(i, lost)
		duel.trap_told.emit("la perla cade: %s in meno" % duel._lines.line(i).counted(lost))


## Il boss è andato a terra.
func boss_fell() -> void:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.SALVAGE) and duel._lines.missing(i) > 0:
			duel._lines.gain(i, _passives.of(i).duel_count)
			_passives._tell(i, "recupera i pezzi")


# --- La marea -----------------------------------------------------------------

func _is_tide(line: DuelLineData) -> bool:
	return line != null and line.flips and line.full_cut + line.empty_topples > 0.0


# Le maree che continuano da fuori (La canzone nuova).
func _singers() -> Array[DuelKin.Holder]:
	return duel._kin._holders(_is_tide).filter(func(one: DuelKin.Holder) -> bool: return one.slot < 0 and duel.config.passives and one.who.passive != null and one.who.passive.effect == Effect.NEW_SONG and not duel._bench.seats[one.seat].down)


# Le maree di adesso: di chi è in piedi in campo, e di chi canta da fuori.
func _tides() -> Array[DuelKin.Holder]:
	return duel._kin._holders(_is_tide).filter(func(one: DuelKin.Holder) -> bool: return one.slot >= 0 and not duel.is_fighter_down(one.slot)) + _singers()


## Quanto toglie al primo attacco del boss la marea di adesso.
func tide_cut() -> float:
	var cut: float = 0.0
	for one: DuelKin.Holder in _tides():
		if one.count > 0:
			cut = maxf(cut, one.line.full_cut)
	return cut


# Quante tacche toglie la bassa alla prossima mossa pesante.
func _topples() -> int:
	var out: int = 0
	if not _toppled and not duel._down and duel._stagger_max > 0:
		for one: DuelKin.Holder in _tides():
			if one.count == 0:
				out = maxi(out, one.line.empty_topples)
	return out


## La mossa ha ferito il boss: la prima pesante, con la bassa, lo fa vacillare di più.
func struck(data: DuelMoveData, damage: int) -> void:
	if damage <= 0 or data == null or data.weight != DuelMoveData.Weight.HEAVY:
		return
	var notches: int = _topples()
	if notches <= 0:
		return
	_toppled = true
	duel.trap_told.emit("bassa marea: perde l'appoggio")
	for k: int in notches:
		duel._add_stagger()
	duel._moves.emit_waiting()


## Turn the Tide. La seconda volta di una mossa doppia non la rigira.
func turn_tide(fighter: int) -> void:
	if not _is_tide(duel._lines.line(fighter)) or duel._stats.is_second_time():
		return
	if duel._lines.value(fighter) == 0:
		duel._lines.gain(fighter, duel._lines.line(fighter).maximum)
	else:
		duel._lines.take(fighter, duel._lines.value(fighter))
	duel._moves.emit_waiting()


# Spiaggiati: la bassa è appena tornata.
func _tide_turned(i: int) -> void:
	if duel._lines.value(i) > 0:
		_low.erase(_who(i))
		return
	if _low.has(_who(i)):
		return
	_low[_who(i)] = true
	if _has(i, Effect.STRANDED) and not duel.is_over():
		duel._states.apply(TypeData.ElementState.UNBALANCED, 1, false, 0, 0.0, duel._stats.affinity(i))
		duel._emit_states()
		_passives._tell(i, "il boss è sbilanciato")


# Relitti: chi con l'alta marea fa durare di più le cose messe in campo (-1 = nessuno).
func _floater() -> int:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.FLOTSAM_TIDE) and duel._lines.value(i) > 0:
			return i
	return NOBODY


## Vero per le cose che restano in campo e poi finiscono da sole.
static func ends_alone(effect: DuelMoveEffect) -> bool:
	return DuelInterlocks.LASTING.has(effect.kind) or effect.kind in [Kind.BARRIER, Kind.HIT_TOLL, Kind.MIRRORS] or (effect.kind == Kind.TRAP and (effect.turns > 0 or effect.each_turn))


## La mossa ha messo in campo qualcosa (before = le cose di prima): con l'alta marea dura un giro in più.
func floated(before: Array[DuelMoves.Placed]) -> void:
	var whale: int = _floater()
	if whale < 0:
		return
	var any: bool = false
	for item: DuelMoves.Placed in duel._moves.placed:
		if before.has(item) or item.effect == null or item.grows or not ends_alone(item.effect):
			continue
		any = true
		if item.kind in [Kind.BARRIER, Kind.HIT_TOLL]:
			item.spare += 1
		elif item.effect.each_turn:
			item.count += 1
		else:
			item.turns += 1
	if any:
		_passives._tell(whale, "la marea lo tiene a galla")


# --- Il castello e la riga ----------------------------------------------------

## Il boss sta per attaccare, e il bersaglio è scelto.
func attack_begins() -> void:
	_tide_now = 0.0
	_builder = null
	_knocked = false
	_glass_now = 0
	_drum_now = 0.0
	# L'attacco speciale passa sopra a tutto.
	if duel._special_now:
		return
	if not _first_done:
		_first_done = true
		_tide_now = tide_cut()
		if _tide_now > 0.0:
			duel.trap_told.emit("alta marea: attacco −%d%%" % roundi(_tide_now * 100.0))
	for i: int in _standing(func(line: DuelLineData) -> bool: return line.tamer_cut > 0.0):
		if duel._lines.value(i) > 0:
			_builder = _who(i)
			if _has(i, Effect.GOOD_STUFF) and duel._states.has(TypeData.ElementState.BURN):
				_glass_now = duel._moves.damage_now(_passives.of(i).duel_amount, _who(i).power_multiplier, _who(i).monster.primary_type, false, false, 0.0, true, duel._stats.reach(i))
			break
	if not _drummed and _passives.find(Effect.DRUMMING) >= 0:
		_drum_now = _passives.of(_passives.find(Effect.DRUMMING)).duel_amount


## Che parte dell'attacco in corso passa dall'acqua.
func tide_share() -> float:
	return 1.0 - _tide_now


## Che parte del colpo arriva al domatore dietro il castello.
func castle_share() -> float:
	return 1.0 - duel._lines.line(_slot_of(_builder)).tamer_cut if _slot_of(_builder) >= 0 else 1.0


## Un colpo è arrivato sul domatore.
func castle_hit() -> void:
	_knocked = _knocked or _builder != null


## Quanto si ferisce il boss se l'attacco arriva sul domatore.
func glass() -> int:
	return roundi(_glass_now * duel._reactions.passes()) if _builder != null else 0


## Il boss passa la riga: la tacca la perde a fine attacco, o subito se la riga scatta prima.
func stumble(notches: int, at_once: bool) -> void:
	_stumbles += notches
	if at_once:
		_trip()


func _trip() -> void:
	var notches: int = _stumbles
	_stumbles = 0
	for k: int in notches:
		if not duel.is_over():
			duel._add_stagger()


## Il ritratto: con tutti i piani il boss si ferma a guardarsi, una volta per duello.
func loses_first() -> bool:
	var i: int = _portrait()
	if i < 0 or not duel.lose_attack():
		return false
	_painted[_who(i)] = true
	_passives._tell(i, "si guarda: perde un attacco")
	return true


# Chi ha il ritratto pronto (-1 = nessuno).
func _portrait() -> int:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.PORTRAIT) and not _painted.has(_who(i)) and duel._lines.value(i) >= _passives.of(i).duel_count:
			return i
	return NOBODY


# --- Il ratto -----------------------------------------------------------------

## Tamburo: che parte del colpo arriva al mostro i.
func drum_share(i: int) -> float:
	return 1.0 - _drum_now if _drum_now > 0.0 and i < duel._acted.size() and duel._acted[i] == 0 else 1.0


## Mai dove pensi: vero se l'attacco in corso, sul mostro i, va a vuoto.
func dodges(i: int) -> bool:
	if not _has(i, Effect.NEVER_THERE) or duel._attack == null or not duel._help.is_boss_turn():
		return false
	var used: int = _dodged.get(_who(i), UNUSED)
	return used == duel._attack_index if used != UNUSED else duel._lines.value(i) >= _passives.of(i).duel_count


## Il colpo ha morso l'aria: costa le tacche, una volta per attacco.
func dodged(i: int) -> void:
	if not dodges(i) or _dodged.has(_who(i)):
		return
	_dodged[_who(i)] = duel._attack_index
	duel._lines.take(i, _passives.of(i).duel_count)
	_passives._tell(i, "non è più lì")


## Anche sulle vostre: quanto paga in meno il mostro la sua prossima mossa.
func gift_of(i: int) -> float:
	return _gifts.get(_who(i), 0.0) if i >= 0 and i < duel._setup.fighters.size() else 0.0


# --- Il turno del boss --------------------------------------------------------

## L'attacco è finito.
func attack_over() -> void:
	var hurt: PackedInt32Array = _passives.hurt_now()
	if _drum_now > 0.0 and range(duel._setup.fighters.size()).any(func(i: int) -> bool: return duel._acted[i] == 0 and _passives.was_struck(i)):
		_drummed = true
		_passives._tell(_passives.find(Effect.DRUMMING), "batte il piede: attenti")
	_drum_now = 0.0
	for i: int in _standing(func(line: DuelLineData) -> bool: return line.lost_struck):
		if hurt.has(i) and duel._lines.value(i) > 0:
			duel._lines.take(i, duel._lines.value(i))
			duel.trap_told.emit("%s torna a terra" % duel.fighter_title(i))
	if hurt.has(_slot_of(_last)):
		for i: int in _standing(func(line: DuelLineData) -> bool: return line.lost_last > 0):
			_drop_pearl(i)
	_knock()
	_trip()
	duel._moves.emit_waiting()


# Il colpo sul domatore ha buttato giù un piano: se era di vetro, taglia.
func _knock() -> void:
	var i: int = _slot_of(_builder)
	var cuts: int = glass()
	_builder = null
	_glass_now = 0
	if not _knocked or i < 0 or duel.is_fighter_down(i):
		return
	_knocked = false
	duel._lines.take(i, 1)
	duel.trap_told.emit("crolla un piano")
	if cuts > 0:
		_passives._tell(i, "vetro tagliente")
		duel._kin._shock(cuts, i, "vetro")


## Il turno del boss è finito: una riga passata senza poi attaccare vale lo stesso.
func end_boss_turn() -> void:
	_trip()


# --- Parole -------------------------------------------------------------------

## Quello che aggiunge a una mossa che colpisce.
func extras(data: DuelMoveData) -> PackedStringArray:
	return PackedStringArray(["bassa marea: +%d Squilibrio" % _topples()]) if data != null and data.weight == DuelMoveData.Weight.HEAVY and _topples() > 0 else PackedStringArray()


## Quello che le passive cambiano alla voce choice (data = la mossa, null se non lo è).
func text(fighter: int, _choice: int, data: DuelMoveData) -> String:
	var out: PackedStringArray = PackedStringArray()
	var before: DuelKin.Act = duel._kin._before(fighter)
	if data != null and _floater() >= 0 and data.effects.any(func(effect: DuelMoveEffect) -> bool: return ends_alone(effect)):
		out.append("alta marea: dura un giro in più")
	if before != null and _has(fighter, Effect.ON_YOURS_TOO):
		out.append("la prossima mossa di %s costa %d in meno" % [_title_of(before.who), roundi(_passives.of(fighter).duel_amount)])
	if before != null and data != null and not _recalled and _passives.find(Effect.KNOWS_YOU) >= 0:
		out.append("se resta senza segno, lascia quello di %s" % _title_of(before.who))
	return ", ".join(out)


## Il cartellino sulla casella del mostro i ("" = niente).
func tag(i: int) -> String:
	if gift_of(i) > 0.0:
		return "mossa −%d Focus" % roundi(gift_of(i))
	if _has(i, Effect.NEVER_THERE) and not _dodged.has(_who(i)) and duel._lines.value(i) >= _passives.of(i).duel_count:
		return "schiva il primo"
	return "ha la perla" if _last == _who(i) and not _standing(func(line: DuelLineData) -> bool: return line.gain_new_actor > 0).is_empty() else ""


## Le cose che aspettano, per i foglietti del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if tide_cut() > 0.0 and not _first_done:
		out.append("alta marea: primo attacco −%d%%" % roundi(tide_cut() * 100.0))
	elif _topples() > 0:
		out.append("bassa marea: prima mossa pesante, +%d Squilibrio" % _topples())
	for i: int in _standing(func(line: DuelLineData) -> bool: return line.tamer_cut > 0.0):
		if duel._lines.value(i) > 0:
			out.append("castello di %s: attacchi al domatore −%d%%" % [duel._lines.line(i).counted(duel._lines.value(i)), roundi(duel._lines.line(i).tamer_cut * 100.0)])
	if _portrait() >= 0:
		out.append("il ritratto è pronto: perde un attacco%s" % (" appena può" if duel.on_guard() else ""))
	if not _drummed and _passives.find(Effect.DRUMMING) >= 0:
		out.append("tamburo: primo attacco a chi è fermo −%d%%" % roundi(_passives.of(_passives.find(Effect.DRUMMING)).duel_amount * 100.0))
	return out
