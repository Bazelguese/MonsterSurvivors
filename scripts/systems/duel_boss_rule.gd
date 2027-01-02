class_name DuelBossRule
extends RefCounted
## La regola propria del boss nel duello (BossRuleData): a che punto è e cosa cambia.
## È un pezzo del sistema Duello, come DuelRelics: lo crea DuelSystem, che tiene turni e
## segnali e gli chiede cosa fare. Senza regola non cambia niente.

const Kind = BossRuleData.Kind
## Quello che succede, per la scena.
enum Event { CHARGED, FULL, SWEEPS, STUCK, FREED, ASKED, SOLVED, FAILED, DARKENS }
const NOBODY: int = -1

var duel: DuelSystem
var data: BossRuleData
## Le cariche prese, e se l'attacco in corso colpisce tutti.
var charge: int = 0
var sweeping: bool = false
## In quale giro è piantato (0 = no).
var stuck_round: int = 0
## L'elemento chiesto in questo giro (null = nessuno, o già risposto).
var riddle: TypeData
var _last_riddle: TypeData
## Il buio: chi sta puntando (0 = domatore, i+1 = mostro i; NOBODY = non è buio), e se in questo turno
## il primo attacco normale c'è già stato.
var prey: int = NOBODY
## Per le prove: al buio punta sempre questo (NOBODY = a caso).
var always: int = NOBODY
var _first_done: bool = false
# I suoi attacchi in fila, coi numeri di attack_list.
var _order: Array[int] = []


func _init(system: DuelSystem, rule: BossRuleData) -> void:
	duel = system
	data = rule


func _is(kind: Kind) -> bool:
	return data != null and data.kind == kind


func _tell(event: Event, text: String, element: TypeData = null) -> void:
	duel.boss_rule_worked.emit(event, text, element)
	emit()


## Come sta la regola, in due righe corte per i foglietti accanto al boss.
func emit() -> void:
	duel.boss_rule_changed.emit(notes(), riddle)


func notes() -> PackedStringArray:
	if data == null:
		return PackedStringArray()
	match data.kind:
		Kind.CHARGE:
			if charge >= data.count:
				return ["CARICO: colpirà tutti", "a terra si scarica"]
			return ["Carica %d su %d" % [charge, data.count], "piena, colpisce tutti", "a terra si scarica"]
		Kind.STUCK:
			if stuck_round >= duel._round and stuck_round > 0:
				return ["%s: %s" % [data.staying, _fewer()]]
			return ["dopo lo speciale %s" % data.stays, "il giro dopo, %s" % _fewer()]
		Kind.RIDDLE:
			if riddle != null:
				return ["ENIGMA: %s" % riddle.display_name, "come prima mossa:", "Squilibrio +%d" % data.count]
		Kind.DARK:
			if duel._down:
				return ["IL BUIO", "a terra non può"]
			if not is_dark_round():
				return ["IL BUIO: il giro dopo"]
			return ["IL BUIO: in questo giro", "guarda su chi si ferma", "se lo provochi, niente buio"]
	return PackedStringArray()


func _fewer() -> String:
	return "un attacco in meno" if data.count == 1 else "%d attacchi in meno" % data.count


# --- Il turno del giocatore ---

## Tocca al giocatore: chi doveva rialzarsi è già in piedi.
func begin_turn() -> void:
	if data == null:
		return
	riddle = null
	prey = NOBODY
	_first_done = false
	if duel._down:
		emit()
		return
	if _is(Kind.CHARGE) and charge < data.count:
		charge += 1
		if charge == data.count:
			_tell(Event.FULL, "CARICO!", duel.boss.types[0])
		else:
			_tell(Event.CHARGED, "carica %d su %d" % [charge, data.count], duel.boss.types[0])
		duel._bouts.boss_charged()
	elif _is(Kind.RIDDLE):
		riddle = _pick_riddle()
		if riddle != null:
			_last_riddle = riddle
			_tell(Event.ASKED, "ENIGMA: %s?" % riddle.display_name, riddle)
	emit()


# Un elemento delle mosse che la squadra può fare adesso; se si può, non quello di prima.
func _pick_riddle() -> TypeData:
	var found: Array[TypeData] = []
	# Il costo di una mossa si conta per chi ha la parola: si passa a tutti, poi si rimette.
	var actor: int = duel._actor
	for i: int in duel._setup.fighters.size():
		if duel.is_fighter_down(i):
			continue
		duel._actor = i
		var fighter: DuelFighter = duel._setup.fighters[i]
		for choice: int in range(1, fighter.moves.size() + 1):
			var element: TypeData = duel._choice_element(fighter, choice)
			if element != null and not found.has(element) and duel._choice_cost(fighter, choice) <= duel.purse() and not duel.is_resting(i, choice):
				found.append(element)
	duel._actor = actor
	if found.size() > 1:
		found.erase(_last_riddle)
	return found.pick_random() if not found.is_empty() else null


## Una mossa ha colpito (o fatto il suo effetto): la prima del giro risponde all'enigma.
func move_done(element: TypeData) -> void:
	if riddle == null:
		return
	var solved: bool = element == riddle
	riddle = null
	if not solved:
		_tell(Event.FAILED, "enigma perso")
		return
	if duel._down:
		emit()
		return
	_tell(Event.SOLVED, "ENIGMA RISOLTO: Squilibrio +%d" % data.count, element)
	for k: int in data.count:
		duel._add_stagger()


## Cosa scrive la carta di una mossa di questo elemento.
func boost_text(element: TypeData) -> String:
	return "enigma +%d" % data.count if riddle != null and element == riddle else ""


## È andato a terra: si scarica, non è più piantato, non chiede niente.
func fell() -> void:
	if data == null:
		return
	charge = 0
	stuck_round = 0
	riddle = null
	emit()


# --- Il buio ---

## Vero se in questo giro il suo primo attacco normale arriva al buio: uno ogni count giri, tutti sotto
## metà vita.
func is_dark_round() -> bool:
	return _is(Kind.DARK) and (is_quick() or duel._round % maxi(data.count, 1) == 0)


## Sotto metà vita: più spesso, e lo sguardo dura meno.
func is_quick() -> bool:
	return duel._enraged or duel._is_low()


## Vero se il prossimo attacco normale sarà al buio, per come stanno le cose adesso. Chi lo provoca o lo
## tiene all'amo si sa già che è il bersaglio; e se qualcuno si è messo in mezzo per tutto il turno, il colpo è suo. E se nessuno può intervenire non c'è niente da indovinare.
func darkens() -> bool:
	var able: bool = duel.config.interventions and range(duel._setup.fighters.size()).any(func(i: int) -> bool: return duel._help.can(i))
	return is_dark_round() and able and not _first_done and duel._lure() == NOBODY and not duel._help.has_taker() and duel._blows.in_sight(true).size() > 1


## L'attacco normale che viene adesso, al posto cursor del suo giro. Al buio va su uno solo: chi prende
## tutti aspetta quello dopo.
func coming(cursor: int) -> BossAttackData:
	var list: Array[BossAttackData] = duel.boss.attack_list()
	return list[_order[_place_of_next()]] if _is(Kind.DARK) else list[cursor % list.size()]


# A che posto della fila sta il prossimo.
func _place_of_next() -> int:
	if _order.is_empty():
		_order.assign(range(duel.boss.attack_list().size()))
	if prey != NOBODY or darkens():
		for place: int in _order.size():
			if DuelBlows.spread_of(duel.boss, duel.boss.attack_list()[_order[place]]) == DuelBlows.Spread.ONE:
				return place
	return 0


## Prima dell'attacco: se arriva al buio sceglie chi puntare e lo guarda più degli altri. Vero se c'è
## da aspettare lo sguardo.
func announce() -> bool:
	if not darkens():
		return false
	var able: PackedInt32Array = duel._blows.in_sight(true)
	prey = always if able.has(always) else able[randi_range(0, able.size() - 1)]
	_tell(Event.DARKENS, "IL BUIO")
	duel.gaze_told.emit(able, prey, data.glances_low if is_quick() else data.glances)
	return true


# --- Il turno del boss ---

## Quanti attacchi fa in meno in questo turno.
func fewer_attacks() -> int:
	return data.count if stuck_round > 0 and stuck_round == duel._round else 0


## Parte un attacco (special = quello speciale).
func attack_begins(special: bool) -> void:
	if _is(Kind.DARK) and not special:
		# Fatto: torna in fondo alla fila.
		_order.append(_order.pop_at(_place_of_next()))
		_first_done = true
	sweeping = _is(Kind.CHARGE) and charge >= data.count and not special
	if sweeping:
		_tell(Event.SWEEPS, "SU TUTTI!", duel.boss.types[0])


func attack_over(special: bool) -> void:
	prey = NOBODY
	if sweeping:
		sweeping = false
		charge = 0
		emit()
	elif special and _is(Kind.STUCK) and not duel._down:
		stuck_round = duel._round + 1
		_tell(Event.STUCK, data.notice)


func boss_turn_over() -> void:
	riddle = null
	if stuck_round > 0 and duel._round >= stuck_round:
		stuck_round = 0
		_tell(Event.FREED, "")


## Chi altro prende i colpi dell'attacco in corso, oltre a target (0 = domatore, i+1).
func swept(target: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if sweeping and not duel._blows.shields_all():
		for i: int in duel._setup.fighters.size():
			if i + 1 != target and duel._targetable(i):
				out.append(i + 1)
	return out


## Quanto toglie un colpo a uno di loro.
func swept_damage(target: int) -> int:
	return duel.hit_size(target, data.amount)
