class_name DuelKin
extends RefCounted
## Il nono gruppo di mostri nuovi nel duello (cactus, calamaro volante, rana pescatrice, chitone): i figli
## attaccati al boss, le scie, i compagni collegati al filo, le scaglie tolte, e le dodici passive. È un pezzo
## del duello: i segnali sono i suoi. Quello che ricorda è legato al mostro, non al posto.

const Effect := PassiveData.Effect
const NOBODY: int = -1

## Un mostro che ha agito in questo giro. moved = con una mossa, non con l'attacco base.
class Act:
	var who: DuelFighter
	var moved: bool = false

## Chi ha tacche sul boss, in campo o in riserva.
class Holder:
	var who: DuelFighter
	var line: DuelLineData
	var count: int = 0
	## Il suo posto (-1 = in riserva, al posto seat).
	var slot: int = NOBODY
	var seat: int = NOBODY

var duel: DuelSystem
var _passives: DuelPassives
## Chi ha agito in questo giro, in ordine. Vale anche nel turno del boss che lo chiude.
var _acts: Array[Act] = []
## Family Ties: in questo giro le sue tacche non se ne vanno.
var _staying: Dictionary[DuelFighter, bool] = {}
## Hook, Line and Sinker: l'esca di questo giro, e chi ha già fatto scattare la sua scossa.
var _snag: DuelMoves.Placed
var _snagged: Dictionary[DuelFighter, bool] = {}
## Presa di corrente: chi l'ha lasciata al prossimo (null = nessuno).
var _socket: DuelFighter
## Adottato: chi porta in spalla un figlio, e di chi è. _parting = sta uscendo adesso.
var _adopted: Dictionary[DuelFighter, DuelFighter] = {}
var _parting: DuelFighter
## Sparisce nel nero: quanto toglierà al primo attacco del turno, e quanto toglie a quello in corso.
var _cloud: float = 0.0
var _cloud_now: float = 0.0
var _first_done: bool = false
## Baby-sitter: chi ha il figlio in spalla in questo attacco, e se in questo turno è già servito.
var _ward: DuelFighter
var _sat: bool = false
## Messa a terra: questo attacco si divide fra i mostri in piedi.
var _grounded: bool = false
var _split_told: bool = false
## Gli elementi a cui il boss non resiste più, e quanti ne ha tolti ognuno.
var bare: Array[TypeData] = []
var _strips: Dictionary[DuelFighter, int] = {}


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return i >= 0 and _passives.has(i, effect)


func _slot_of(who: DuelFighter) -> int:
	return duel._setup.fighters.find(who) if who != null else NOBODY


# Anche da fuori, o da a terra: vale per quello che è rimasto sul boss.
func _brings(who: DuelFighter, effect: Effect) -> bool:
	return duel.config.passives and who.passive != null and who.passive.effect == effect


# Chi ha la meccanica che wants chiede, in campo e in riserva.
func _holders(wants: Callable) -> Array[Holder]:
	var out: Array[Holder] = []
	for i: int in duel._setup.fighters.size():
		if duel._lines.line(i) != null and wants.call(duel._lines.line(i)):
			var one: Holder = Holder.new()
			one.who = _who(i)
			one.line = duel._lines.line(i)
			one.count = duel._lines.value(i)
			one.slot = i
			out.append(one)
	for k: int in duel._bench.seats.size():
		var seat: DuelBench.Seat = duel._bench.seats[k]
		if seat.line[0] != null and wants.call(seat.line[0]):
			var one: Holder = Holder.new()
			one.who = seat.fighter
			one.line = seat.line[0]
			one.count = seat.line[1]
			one.seat = k
			out.append(one)
	return out


# Cambia di amount le tacche di uno, dovunque sia.
func _change(one: Holder, amount: int) -> void:
	if one.slot >= 0:
		if amount > 0:
			duel._lines.gain(one.slot, amount)
		else:
			duel._lines.take(one.slot, -amount)
		return
	var now: int = clampi(one.count + amount, 0, one.line.maximum)
	if now == one.count:
		return
	var seats: Array[DuelBench.Seat] = duel._bench.seats.duplicate()
	var next: DuelBench.Seat = seats[one.seat].copy()
	next.line = [one.line, now] + next.line.slice(2)
	seats[one.seat] = next
	duel._bench.seats = seats
	duel.bench_changed.emit(seats)


# --- Il giro ------------------------------------------------------------------

## Il giro è finito (il turno del boss compreso) e ne comincia un altro: qualcuno torna a casa. Prima che il
## boss si rialzi, se era a terra.
func turn_over(first: bool) -> void:
	if not first:
		for one: Holder in _holders(func(line: DuelLineData) -> bool: return line.leave_round > 0):
			if one.count <= 0 or _staying.has(one.who):
				continue
			if duel._down and _brings(one.who, Effect.TAKES_ROOT):
				if one.slot >= 0:
					_passives._tell(one.slot, "mettono radici")
				continue
			_change(one, -one.line.leave_round)
	_acts.clear()
	_staying.clear()
	_cloud = 0.0
	_cloud_now = 0.0
	_first_done = false
	_ward = null
	_sat = false
	_grounded = false


func begin_round() -> void:
	_strip()


func end_turn() -> void:
	_snag = null
	_snagged.clear()
	_socket = null


## Il mostro ha finito la sua azione.
func action_done(fighter: int, choice: int) -> void:
	var who: DuelFighter = _who(fighter)
	var act: Act = Act.new()
	act.who = who
	act.moved = choice > 0 and choice <= who.moves.size()
	var data: DuelMoveData = duel._moves.version_of(who.moves[choice - 1]) if act.moved else null
	if data != null and data.notch_stay:
		_staying[who] = true
	for i: int in duel._setup.fighters.size():
		var line: DuelLineData = duel._lines.line(i)
		if i == fighter or duel.is_fighter_down(i):
			continue
		if line != null and line.gain_after_mates > 0 and _has_acted(_who(i)):
			duel._lines.gain(i, line.gain_after_mates)
		if line != null and line.gain_two_elements > 0 and _changes_wind(who, i):
			duel._lines.gain(i, line.gain_two_elements)
		if act.moved and _has(i, Effect.IN_FLOCK) and displaces(who.moves[choice - 1]):
			duel._lines.gain(i, _passives.of(i).duel_count)
			_passives._tell(i, "parte con lui")
	var filer: int = _filer(fighter, data)
	if filer >= 0:
		duel._lines.gain(filer, _passives.of(filer).duel_count)
		_passives._tell(filer, "una scaglia in meno")
	var family: Holder = _family_of(who)
	if family != null:
		_change(family, family.who.passive.duel_count)
	if act.moved and _has(fighter, Effect.POWER_SOCKET):
		_socket = who
	_acts.append(act)
	duel._moves.emit_waiting()


func _has_acted(who: DuelFighter) -> bool:
	return _acts.any(func(act: Act) -> bool: return act.who == who)


# Chi ha agito subito prima di fighter, se è un altro (null = nessuno).
func _before(fighter: int) -> Act:
	return _acts.back() if not _acts.is_empty() and (_acts.back() as Act).who != _who(fighter) else null


# who ha agito subito dopo un altro compagno del mostro i, e non hanno elementi in comune.
func _changes_wind(who: DuelFighter, i: int) -> bool:
	if _acts.is_empty() or (_acts.back() as Act).who in [who, _who(i)]:
		return false
	var before: Array[TypeData] = (_acts.back() as Act).who.elements()
	return not who.elements().any(func(element: TypeData) -> bool: return before.has(element))


## Vero se la mossa porta altrove chi la usa: corre, salta, scava.
static func displaces(move: TechniqueData) -> bool:
	return move.dash_speed > 0.0 or LaunchForecast.home_after(move, Vector2.ZERO, Vector2.RIGHT, Vector2.RIGHT * 2.0) != Vector2.ZERO


## Quanti elementi diversi hanno i mostri che hanno già agito in questo giro.
func elements_acted() -> int:
	var seen: Dictionary[TypeData, bool] = {}
	for act: Act in _acts:
		for element: TypeData in act.who.elements():
			seen[element] = true
	return seen.size()


## Il mostro del posto slot sta per uscire.
func leaving(slot: int) -> void:
	_parting = _who(slot) if _has(slot, Effect.ADOPTED) else null
	if _has(slot, Effect.INTO_THE_BLACK):
		_cloud = _passives.of(slot).duel_amount
		_passives._tell(slot, "lascia una nuvola nera")


## Chi è entrato nel posto slot è pronto.
func entered(slot: int) -> void:
	var who: DuelFighter = _who(slot)
	# Il cactus è tornato: il figlio torna con lui.
	for carrier: DuelFighter in _adopted.keys():
		if _adopted[carrier] == who:
			_adopted.erase(carrier)
	if _parting != null:
		_adopted[who] = _parting
	_parting = null
	if _has(slot, Effect.OWN_HOLLOW):
		duel._lines.gain(slot, _passives.of(slot).duel_count)
		_passives._tell(slot, "torna nel suo buco")
	_strip()
	duel._moves.emit_waiting()
	_passives.tell_tags()


# --- I figli del cactus -------------------------------------------------------

## Quanto resta dei colpi del boss con quello che ha addosso (1 = tutto).
func weight_share() -> float:
	var out: float = 1.0
	for one: Holder in _holders(_weighs):
		out -= one.line.weigh_each * one.count
	return maxf(out, 0.1)


static func _weighs(line: DuelLineData) -> bool:
	return line.weigh_each > 0.0


# Di chi è il figlio che who ha in spalla, se è ancora fuori (null = nessuno).
func _family_of(who: DuelFighter) -> Holder:
	if not _adopted.has(who):
		return null
	for one: Holder in _holders(_weighs):
		if one.who == _adopted[who] and one.seat >= 0:
			return one
	return null


# Baby-sitter: il compagno in piedi con meno vita, in proporzione (-1 = nessuno, o in questo turno è già servito).
func _neediest() -> int:
	var sitter: int = _passives.find(Effect.BABYSITTER)
	if sitter < 0 or _sat:
		return NOBODY
	var worst: int = NOBODY
	for i: int in duel._setup.fighters.size():
		if i != sitter and not duel.is_fighter_down(i) and (worst < 0 or duel._life[i] / duel._max_life[i] < duel._life[worst] / duel._max_life[worst]):
			worst = i
	return worst


## Che parte del colpo arriva al mostro i.
func sitter_share(i: int) -> float:
	return 1.0 - _passives.of(_passives.find(Effect.BABYSITTER)).duel_amount if _ward == _who(i) and _passives.find(Effect.BABYSITTER) >= 0 else 1.0


# --- Il calamaro --------------------------------------------------------------

## Vento in poppa: quanto Focus in meno paga il mostro, se agisce adesso.
func tailwind(fighter: int) -> float:
	var before: Act = _before(fighter)
	var slot: int = _slot_of(before.who) if before != null and before.moved else NOBODY
	return leaves_wind(slot)


## Quanto Focus in meno pagherebbe chi agisse dopo la mossa del mostro slot.
func leaves_wind(slot: int) -> float:
	return _passives.of(slot).duel_amount if _has(slot, Effect.TAILWIND) else 0.0


## Che parte del danno passa dalla nuvola nera nell'attacco in corso.
func cloud_share() -> float:
	return 1.0 - _cloud_now


## Quanto fanno in più il primo e l'ultimo colpo della mossa, se partisse adesso.
func first_more(data: DuelMoveData, prepared: bool) -> float:
	return data.first_elements if prepared and elements_acted() >= 2 else 0.0


func last_more(data: DuelMoveData, prepared: bool) -> float:
	return data.last_bonus if prepared and data.last_state != TypeData.ElementState.NONE and duel._states.has(data.last_state) else 0.0


# --- Il filo della rana pescatrice --------------------------------------------

## Hook, Line and Sinker: da qui a fine giro.
func set_snag(item: DuelMoves.Placed) -> void:
	_snag = item
	_snagged.clear()


# Quanto farebbe la scossa dell'esca se adesso il mostro ferisse il boss (0 = niente).
func _snag_damage(fighter: int) -> int:
	if _snag == null or _snag.author == _who(fighter) or _snagged.has(_who(fighter)):
		return 0
	return duel._moves.damage_now(_snag.damage, _snag.power, _snag.element, false, false, 0.0, true, _snag.reach)


## Il mostro ha ferito il boss, con una mossa o con l'attacco base.
func struck(fighter: int, is_move: bool, damage: int) -> void:
	if damage <= 0:
		return
	if is_move and _plugs(fighter):
		duel._states.apply(TypeData.ElementState.CHARGED, 1, false, 0, 0.0, duel._stats.affinity(_slot_of(_socket)))
		_passives._tell(_slot_of(_socket), "il boss resta carico")
		_socket = null
		duel._emit_states()
	var shock: int = _snag_damage(fighter)
	if shock > 0:
		_snagged[_who(fighter)] = true
		duel.move_struck.emit(_snag.move)
		_shock(shock, _slot_of(_snag.author), _snag.move.display_name)


# Il mostro userebbe la presa di corrente di un compagno.
func _plugs(fighter: int) -> bool:
	return _socket != null and _socket != _who(fighter) and _has(_slot_of(_socket), Effect.POWER_SOCKET)


func _shock(damage: int, owner: int, title: String) -> void:
	duel.hurt_boss(damage, owner)
	duel.boss_state_damage.emit(title, damage)
	duel.emit_boss_hp()


## Il mostro mate ha agito dopo il mostro from in questo giro: è al suo filo.
func is_linked(mate: int, from: int) -> bool:
	if mate == from:
		return false
	var seen: bool = false
	for act: Act in _acts:
		if act.who == _who(mate) and seen:
			return true
		seen = seen or act.who == _who(from)
	return false


func _is_on_line(i: int) -> bool:
	return range(duel._setup.fighters.size()).any(func(from: int) -> bool:
		var line: DuelLineData = duel._lines.line(from)
		return not duel.is_fighter_down(from) and line != null and line.gain_after_mates > 0 and is_linked(i, from))


## Messa a terra: chi divide col mostro i il colpo che sta per prendere (vuoto = nessuno).
func splits(i: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if not _grounded or i < 0 or not duel._rule.swept(i + 1).is_empty():
		return out
	for mate: int in duel._setup.fighters.size():
		if mate != i and not duel.is_fighter_down(mate):
			out.append(mate)
	return out


## Il colpo si è diviso: si dice una volta per attacco.
func tell_split() -> void:
	if not _split_told and _passives.find(Effect.EARTHED) >= 0:
		_split_told = true
		_passives._tell(_passives.find(Effect.EARTHED), "diviso fra tutti")


# --- Le scaglie del chitone ---------------------------------------------------

## Il boss non resiste più a questo elemento.
func is_bare(element: TypeData) -> bool:
	return bare.has(element)


## Le tacche del mostro sono cambiate.
func line_changed(fighter: int) -> void:
	var line: DuelLineData = duel._lines.line(fighter)
	if line != null and line.strips_every > 0:
		_strip()


# Ogni tante scaglie, un elemento della squadra a cui resisteva: prima quelli di chi è in campo.
func _strip() -> void:
	for one: Holder in _holders(func(line: DuelLineData) -> bool: return line.strips_every > 0):
		while _strips.get(one.who, 0) < one.count / one.line.strips_every:
			var element: TypeData = _next_resisted()
			if element == null:
				return
			bare.append(element)
			_strips[one.who] = _strips.get(one.who, 0) + 1
			duel.trap_told.emit("nudo: non resiste più a %s" % element.display_name)


func _next_resisted() -> TypeData:
	for team: Array[DuelFighter] in [duel._setup.fighters, duel._setup.reserve]:
		for fighter: DuelFighter in team:
			if fighter == null:
				continue
			for element: TypeData in fighter.elements():
				if duel._matchup(element) < 0:
					return element
	return null


# Mano di lima: chi toglie una scaglia con la mossa di fighter (-1 = nessuno).
func _filer(fighter: int, data: DuelMoveData) -> int:
	var before: Act = _before(fighter)
	if before == null or not before.moved or data == null or not data.strikes() or data.delayed:
		return NOBODY
	var slot: int = _slot_of(before.who)
	return slot if _has(slot, Effect.FILE_HAND) else NOBODY


# --- Il turno del boss --------------------------------------------------------

## Il boss sta per attaccare, e il bersaglio è scelto.
func attack_begins() -> void:
	_cloud_now = 0.0
	_ward = null
	_grounded = false
	_split_told = false
	if duel._special_now:
		return
	var needy: int = _neediest()
	_ward = _who(needy) if needy >= 0 else null
	if _first_done:
		return
	_first_done = true
	_cloud_now = _cloud
	_cloud = 0.0
	if _cloud_now > 0.0:
		duel.trap_told.emit("nuvola nera: attacco −%d%%" % roundi(_cloud_now * 100.0))
	_grounded = _passives.find(Effect.EARTHED) >= 0 and duel._blows.spread in [DuelBlows.Spread.ONE, DuelBlows.Spread.HIDDEN]


## L'attacco è finito.
func attack_over() -> void:
	_grounded = false
	if duel.is_over():
		return
	if _ward != null and _slot_of(_ward) >= 0 and _passives.was_struck(_slot_of(_ward)):
		var sitter: int = _passives.find(Effect.BABYSITTER)
		if sitter >= 0:
			_sat = true
			duel._lines.gain(sitter, _passives.of(sitter).duel_count)
			_passives._tell(sitter, "lo prende il figlio")
	_ward = null
	for i: int in duel._setup.fighters.size():
		if duel.is_fighter_down(i):
			continue
		if _has(i, Effect.SANDPAPER) and (_passives.was_struck(i) or duel._help.plan.fighter == i):
			duel._lines.gain(i, _passives.of(i).duel_count)
			_passives._tell(i, "una scaglia in meno")
		if not range(duel._setup.fighters.size()).any(func(mate: int) -> bool: return is_linked(mate, i) and _passives.was_struck(mate)):
			continue
		var line: DuelLineData = duel._lines.line(i)
		if line != null and line.gain_linked_struck > 0:
			duel._lines.gain(i, line.gain_linked_struck)
		if _has(i, Effect.SHORT_CIRCUIT):
			_passives._tell(i, "corto circuito")
			_shock(circuit_damage(i), i, "corto circuito")
			if duel.is_over():
				return
	_passives.tell_tags()
	duel._moves.emit_waiting()


func circuit_damage(i: int) -> int:
	return duel._moves.damage_now(_passives.of(i).duel_amount, _who(i).power_multiplier, _who(i).monster.primary_type, false, false, 0.0, true, duel._stats.reach(i))


# --- Parole -------------------------------------------------------------------

## Quello che aggiunge a una mossa che colpisce.
func extras(fighter: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if _snag_damage(fighter) > 0:
		out.append("esca: una scossa, +%d" % _snag_damage(fighter))
	return out


## Quello che le passive cambiano alla voce choice (data = la mossa, null se non lo è).
func text(fighter: int, choice: int, data: DuelMoveData) -> String:
	var out: PackedStringArray = PackedStringArray()
	if choice == 0 and _snag_damage(fighter) > 0:
		out.append("fa scattare l'esca, +%d" % _snag_damage(fighter))
	if data != null:
		if tailwind(fighter) > 0.0:
			out.append("vento in poppa, −%d Focus" % roundi(tailwind(fighter)))
		if _plugs(fighter) and data.strikes() and not data.delayed:
			out.append("lascia il boss carico")
		if _filer(fighter, data) >= 0:
			out.append("toglie una scaglia")
	if _family_of(_who(fighter)) != null:
		out.append("si attacca un figlio")
	return ", ".join(out)


## Il cartellino sulla casella del mostro i ("" = niente).
func tag(i: int) -> String:
	if _ward == _who(i) or (_ward == null and _neediest() == i):
		return "figlio in spalla"
	if _family_of(_who(i)) != null:
		return "porta un figlio"
	return "al filo" if _is_on_line(i) else ""


## Le cose che aspettano, per i foglietti del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for one: Holder in _holders(_weighs):
		if one.count > 0:
			out.append("%s: i suoi attacchi −%d%%" % [one.line.counted(one.count), roundi(one.line.weigh_each * one.count * 100.0)])
	if not bare.is_empty():
		out.append("nudo: non resiste a %s" % ", ".join(bare.map(func(element: TypeData) -> String: return element.display_name)))
	if _snag != null:
		out.append("esca: chi lo colpisce fa scattare una scossa")
	if _socket != null and _slot_of(_socket) >= 0:
		out.append("presa di corrente: la prossima mossa lo carica")
	if _cloud > 0.0:
		out.append("nuvola nera: il primo attacco −%d%%" % roundi(_cloud * 100.0))
	return out
