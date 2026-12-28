class_name DuelBossRule
extends RefCounted
## La regola propria del boss nel duello (BossRuleData): a che punto è e cosa cambia.
## È un pezzo del sistema Duello, come DuelRelics: lo crea DuelSystem, che tiene turni e
## segnali e gli chiede cosa fare. Senza regola non cambia niente.

const Kind = BossRuleData.Kind
## Quello che succede, per la scena.
enum Event { CHARGED, FULL, SWEEPS, STUCK, FREED, ASKED, SOLVED, FAILED, MIMICS, RESENTS }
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
## Ti imita: l'attacco che copia l'ultima mossa del giro (null = nessuna lo ha colpito), l'ultimo
## mostro che ha agito, e se in questo turno il primo attacco normale c'è già stato.
var echo: BossAttackData
var last_actor: int = NOBODY
# Chi ha fatto la mossa copiata.
var _echoed: int = NOBODY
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
	duel.boss_rule_changed.emit(notes(), riddle if riddle != null else (echo.type if echo != null and not resents() else null))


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
				return ["PIANTATO: %s" % _fewer()]
			return ["dopo lo speciale resta piantato", "il giro dopo, %s" % _fewer()]
		Kind.RIDDLE:
			if riddle != null:
				return ["ENIGMA: %s" % riddle.display_name, "come prima mossa:", "Squilibrio +%d" % data.count]
		Kind.MIMIC:
			if resents():
				if duel._setup == null or not duel._targetable(last_actor):
					return ["RANCORE", "contro l'ultimo che agisce"]
				return ["RANCORE: contro %s" % _title_of(last_actor)]
			if echo == null:
				return ["TI IMITA", "copia la tua ultima mossa"]
			return ["TI IMITA: %s" % _echo_text(echo)]
	return PackedStringArray()


func _fewer() -> String:
	return "un attacco in meno" if data.count == 1 else "%d attacchi in meno" % data.count


# --- Il turno del giocatore ---

## Tocca al giocatore: chi doveva rialzarsi è già in piedi.
func begin_turn() -> void:
	if data == null:
		return
	riddle = null
	echo = null
	last_actor = NOBODY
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


# --- Ti imita, poi il rancore ---

## Vero se non finge più: sotto metà vita, anche prima che si strappi la faccia.
func resents() -> bool:
	return _is(Kind.MIMIC) and (duel._enraged or duel._is_low())


func _title_of(fighter: int) -> String:
	return duel._setup.fighters[fighter].monster.name_at(duel._stage_now[fighter] - 1)


func _echo_text(copy: BossAttackData) -> String:
	return "%s, %s" % [copy.type.display_name, data.echoes[_shape_in(copy)].display_name]


# Di quale forma è un attacco copiato.
func _shape_in(copy: BossAttackData) -> int:
	return copy.get_meta(&"shape", 0) as int


## L'attacco che copia la voce choice di un mostro; null se non gli fa male.
func echo_of(fighter: DuelFighter, choice: int) -> BossAttackData:
	if not _is(Kind.MIMIC):
		return null
	var drawn: DuelMoveData = duel._version(fighter, choice)
	if not (drawn.attacks() if drawn != null else duel._choice_hits_boss(fighter, choice)):
		return null
	var move: TechniqueData = fighter.moves[choice - 1] if choice > 0 else null
	var shape: BossRuleData.Shape = data.shape_of(move, drawn)
	var out: BossAttackData = data.echoes[shape].duplicate() as BossAttackData
	out.set_meta(&"shape", shape)
	out.display_name = "Imita %s" % (move.display_name if move != null else "il colpo base")
	out.type = duel._choice_element(fighter, choice)
	out.physical = move.is_physical() if move != null else true
	out.damage_per_hit *= data.amount
	if out.gesture == BossAttackData.Gesture.CAST and drawn != null:
		out.hit_sheet = drawn.hit_sheet
	return out


## Un mostro ha finito la sua azione.
func action_done(fighter: int, choice: int) -> void:
	if not _is(Kind.MIMIC):
		return
	last_actor = fighter
	var copy: BossAttackData = echo_of(duel._setup.fighters[fighter], choice)
	if copy != null:
		echo = copy
		_echoed = fighter
	emit()


## È uscito dal campo: il rancore contro di lui non vale più.
func fighter_left(fighter: int) -> void:
	if last_actor == fighter:
		last_actor = NOBODY
		emit()


## Cosa scrive la carta: quello che torna indietro se quella voce è l'ultima del giro ("" = niente).
func echo_text(fighter: DuelFighter, choice: int) -> String:
	if not _is(Kind.MIMIC) or duel._down:
		return ""
	if resents():
		# Chi esce col colpo (Hit and Run) il rancore non lo trova più.
		return "se è l'ultimo, colpisce lui" if not duel.leaves_after(duel._version(fighter, choice)) else "esce: niente rancore"
	var copy: BossAttackData = echo_of(fighter, choice)
	return "se è l'ultima ti torna: %s" % _echo_text(copy) if copy != null else ""


## Contro chi va il primo attacco del turno, per rancore (-1 = sceglie come sempre).
func grudge() -> int:
	return last_actor if resents() and not _first_done and last_actor >= 0 and duel._targetable(last_actor) else NOBODY


## L'attacco normale che viene adesso: quello del suo giro al posto cursor, o la copia. Per rancore
## il primo del turno va su uno solo: chi prende tutti aspetta quello dopo.
func coming(cursor: int) -> BossAttackData:
	var list: Array[BossAttackData] = duel.boss.attack_list()
	if not _is(Kind.MIMIC):
		return list[cursor % list.size()]
	return echo if copies_now() else list[_order[_place_of_next()]]


## Vero se il prossimo attacco normale è la copia: allora il suo ordine non va avanti.
func copies_now() -> bool:
	return _is(Kind.MIMIC) and not resents() and not _first_done and echo != null


# A che posto della fila sta il prossimo.
func _place_of_next() -> int:
	if _order.is_empty():
		_order.assign(range(duel.boss.attack_list().size()))
	if grudge() >= 0:
		for place: int in _order.size():
			if DuelBlows.spread_of(duel.boss, duel.boss.attack_list()[_order[place]]) == DuelBlows.Spread.ONE:
				return place
	return 0


## Prima dell'attacco: vero se c'è da guardarlo mentre copia, o mentre se la prende.
func announce() -> bool:
	if copies_now():
		duel.boss_rule_eyed.emit(_echoed)
		_tell(Event.MIMICS, "TI IMITA!", echo.type)
		return true
	# Chi lo provoca o lo tiene all'amo vale di più.
	if grudge() >= 0 and duel._next_target(true) == grudge():
		duel.boss_rule_eyed.emit(last_actor)
		_tell(Event.RESENTS, "RANCORE!")
		return true
	return false


## Parte un attacco normale: se non è la copia, torna in fondo alla fila. Va detto prima di scegliere
## l'attacco dopo, e dopo aver scelto il bersaglio di questo.
func _normal_begins() -> void:
	if not copies_now():
		_order.append(_order.pop_at(_place_of_next()))
	_first_done = true


# --- Il turno del boss ---

## Quanti attacchi fa in meno in questo turno.
func fewer_attacks() -> int:
	return data.count if stuck_round > 0 and stuck_round == duel._round else 0


## Parte un attacco (special = quello speciale).
func attack_begins(special: bool) -> void:
	if _is(Kind.MIMIC) and not special:
		_normal_begins()
	sweeping = _is(Kind.CHARGE) and charge >= data.count and not special
	if sweeping:
		_tell(Event.SWEEPS, "SU TUTTI!", duel.boss.types[0])


func attack_over(special: bool) -> void:
	if _is(Kind.MIMIC) and _first_done and (echo != null or last_actor != NOBODY):
		# Fatto: quelli dopo sono attacchi suoi.
		echo = null
		last_actor = NOBODY
		emit()
	if sweeping:
		sweeping = false
		charge = 0
		emit()
	elif special and _is(Kind.STUCK) and not duel._down:
		stuck_round = duel._round + 1
		_tell(Event.STUCK, "RESTA PIANTATO!")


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
