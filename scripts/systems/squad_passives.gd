class_name SquadPassives
extends RefCounted
## Le passive dei mostri nella partita (docs/PIANO_PASSIVE.md), la parte che
## riguarda la Squadra: da dove parte una mossa in coda (Battistrada, Imboscata),
## chi dorme (Dormiglione), chi è sotto terra con la talpa (Tana comune), chi
## protegge la medusa (Angelo custode), la riserva (Fuori tiro, Valigia pronta).
## È un pezzo della Squadra: i segnali sono i suoi. Quello che succede ai nemici
## sta nell'orda, le cose sul campo in CombatPassives. In riserva e a terra una
## passiva è spenta, tranne quelle che parlano della riserva.

const Effect := PassiveData.Effect
## Battistrada: chi arriva col furetto si ferma un passo prima di lui.
const ESCORT_GAP: float = 0.9
## Quanto salta chi lo accompagna.
const ESCORT_LEAP: float = 1.0
## Tana comune: a che distanza dalla talpa sta il compagno, sotto terra.
const MATE_GAP: float = 1.1
## Ogni quanti secondi di gioco cura Fuori tiro.
const RESERVE_TICK: float = 1.0
## Risparmiatore: di quante mosse dev'essere la raffica corta.
const SAVER_SHOTS: int = 2
## Curioso: quante reazioni diverse, e fin quanto dopo la fine della raffica.
const CURIOUS_REACTIONS: int = 2
const LATE_SECONDS: float = 2.0
## Ultimo colpo: mira a chi è almeno a tanto.
const FAR_ENOUGH: float = 2.0
const AGAIN_NOTE: String = "Finisce gli anelli: poi un altro colpo, gratis"
## Sotto questa distanza due punti sono lo stesso.
const SAME_PLACE: float = 0.05

var _squad: Squad
## Trapianto: chi ha un ciuffo addosso, per quanto, e di che elemento.
var _grafts: Dictionary[int, float] = {}
var _grafted_by: TypeData
var _told: Array[PassiveData] = []
var _starts_told: bool = false
## Imboscata: il punto da cui parte la mossa che si sta mirando [slot, punto].
var _aimed: Array = [-1, Vector2.INF]
## Chi sta arrivando col furetto.
var _escorted: Dictionary[int, bool] = {}
## Dormiglione: secondi di sonno che restano, e chi si è appena svegliato.
var _asleep: Dictionary[int, float] = {}
var _rested: Dictionary[int, bool] = {}
## Chi ha lanciato in questa raffica, e di chi è già tornata pronta una mossa.
var _launchers: Dictionary[int, bool] = {}
var _rebounded: Dictionary[int, bool] = {}
## Tana comune: talpa -> compagno.
var _mates: Dictionary[int, int] = {}
## Riserva: secondi dall'ultima cura o scintilla.
var _waits: Dictionary[int, float] = {}
## Ultimo colpo: chi ha finito gli anelli e deve ancora scattare, e chi sta scattando.
var _emptied: Dictionary[int, bool] = {}
var _relocating: Dictionary[int, bool] = {}
## Idea fissa: la mossa che usa ogni mostro (il file d'origine), e cosa si è detto.
var _only: Dictionary[int, TechniqueData] = {}
var _only_told: Dictionary[int, TechniqueData] = {}
## Risparmiatore: i posti in più della prossima coda, e quante mosse ha avuto questa raffica.
var spare_places: int = 0
var _shots: int = 0
## Curioso: le reazioni diverse di questa raffica, se è finita, e da quanto.
var _seen: Array[ReactionData] = []
var _over_for: float = 0.0
var _is_over: bool = true
## Sente tremare: anelli già accesi in questa raffica, e chi sta per atterrare da un salto.
var _felt: Dictionary[int, int] = {}
var _leaps: Dictionary[int, bool] = {}
## Straordinari: chi li ha già fatti, e chi può farli adesso.
var _spent: Dictionary[int, bool] = {}
var _late_told: PackedInt32Array = PackedInt32Array()
## Anch'io: chi ha già imitato un compagno in questa raffica.
var _mimicked: Dictionary[int, bool] = {}
## Una faccia sola: chi ha le mosse dell'elemento che comanda.
var _faced: Dictionary[int, bool] = {}
## Camaleonte: l'elemento della mossa appena lanciata in questa raffica, e di chi era.
var _last_element: TypeData
var _last_owner: int = -1
## Angelo custode: chi protegge (-1 = il domatore).
var _guarded: int = -1
var _guard_told: Array = [-1, -1]
## Duro a cadere: chi ha abbastanza zavorra. Attrazione: se c'è chi attira.
var _armored: PackedInt32Array = PackedInt32Array()
var _draws: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


# --- Quali sono accese -------------------------------------------------------

## La passiva del mostro i, se adesso è accesa e fa effect; altrimenti null.
func with(i: int, effect: Effect) -> PassiveData:
	var passive: PassiveData = _live(i)
	return passive if passive != null and passive.effect == effect else null


## Lo stesso, ma dovunque sia il mostro: in riserva o mentre esce.
func has(i: int, effect: Effect) -> bool:
	var passive: PassiveData = _grown(i) if i >= 0 and i < _squad._passives.size() else null
	return passive != null and passive.effect == effect


## Le passive accese adesso, per mostro.
func shining() -> Array[PassiveData]:
	return _told


func _live(i: int) -> PassiveData:
	if i < 0 or i >= _squad._passives.size() or _squad._is_out(i) or _squad._is_down(i):
		return null
	return _grown(i)


# La passiva del mostro i, se il suo stadio basta (dovunque sia).
func _grown(i: int) -> PassiveData:
	var passive: PassiveData = _squad._passives[i]
	return passive if passive != null and _squad._stage[i] + 1 >= passive.works_from_stage else null


## Dice a tutti quali passive sono accese, se è cambiato qualcosa.
func refresh() -> void:
	if not _squad._is_set_up:
		return
	var now: Array[PassiveData] = []
	for i: int in _squad.monsters.size():
		now.append(_live(i))
	if now == _told:
		return
	_told = now
	for slot: int in _squad._techniques.size():
		_squad._techniques[slot].keeps_character = with(_squad._technique_owner[slot], Effect.SOLO) != null
		_squad._techniques[slot].ally_target = ally_of(_squad._technique_owner[slot], _squad._technique_bases[slot])
	_squad.active_passives_changed.emit(now)
	tell_guard()
	tell_starts()
	tell_only()


# --- L'axolotl: Trapianto, Compagnone, Come nuovo -----------------------------

## A chi si può dare la mossa: con Trapianto, Spare Gill anche a un compagno.
func ally_of(m: int, base: TechniqueData) -> TechniqueData.AllyTarget:
	return TechniqueData.AllyTarget.OTHERS if base.graft_seconds > 0.0 and with(m, Effect.GRAFT) != null else base.ally_target


## Il ciuffo attecchisce su mate: per tanti secondi quello che colpisce resta corrotto.
func graft(mate: int, move: TechniqueData) -> void:
	_grafts[mate] = move.graft_seconds
	_grafted_by = move.type
	_tell_grafts()


func grafted(m: int) -> TypeData:
	return _grafted_by if _grafts.has(m) else null


func _tell_grafts() -> void:
	_squad.grafts_changed.emit(PackedInt32Array(_grafts.keys()), _grafted_by)


func _wither_grafts(sim_delta: float) -> void:
	for m: int in _grafts.keys():
		_grafts[m] -= sim_delta
		if _grafts[m] <= 0.0 or _squad._is_out(m) or _squad._is_down(m):
			_grafts.erase(m)
			_tell_grafts()


## Compagnone: quello che giver dà a m lo riceve anche il mostro più vicino (-1 = nessuno).
func shares_with(m: int, giver: int) -> int:
	if giver < 0 or giver == m or with(m, Effect.GOOD_MATE) == null:
		return -1
	var best: int = -1
	for mate: int in _squad.monsters.size():
		if mate != m and not _squad._is_out(mate) and not _squad._is_down(mate) and (best < 0 or _squad._world_positions[mate].distance_to(_squad._world_positions[m]) < _squad._world_positions[best].distance_to(_squad._world_positions[m])):
			best = mate
	return best


## Come nuovo: Gill Tide rimette pronta a ogni compagno la mossa che gli manca di più.
func renews(m: int, move: TechniqueData) -> void:
	if move.heal_per_missing <= 0.0 or with(m, Effect.LIKE_NEW) == null:
		return
	for mate: int in _squad.monsters.size():
		if mate != m and not _squad._is_out(mate):
			readies_longest(mate)
	_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)


## La mossa di mate che aspetta da più tempo è subito pronta. Chi chiama poi dice le ricariche.
func readies_longest(mate: int) -> void:
	var slowest: int = -1
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] == mate and _squad._cooldown_left[slot] > 0.0 and (slowest < 0 or _squad._cooldown_left[slot] > _squad._cooldown_left[slowest]):
			slowest = slot
	if slowest >= 0:
		_squad._cooldown_left[slowest] = 0.0


## Il tempo di gioco passa.
func advance(sim_delta: float) -> void:
	refresh()
	if sim_delta <= 0.0:
		return
	_wither_grafts(sim_delta)
	_over_for += sim_delta
	_rest_from_work()
	for i: int in _asleep.keys():
		_asleep[i] -= sim_delta
		if _asleep[i] <= 0.0 or with(i, Effect.SLEEPER) == null:
			_wake(i)
	for i: int in _squad.monsters.size():
		if _faced.has(i) or with(i, Effect.ONE_FACE) != null:
			_turn_face(i)
		if _squad._is_out(i) and not _squad._is_down(i):
			_wait_in_reserve(i, sim_delta)
		elif with(i, Effect.HOT_ARMOR) != null:
			_scorch(i, sim_delta)
		if _emptied.has(i):
			_relocate(i)


# --- Il calore: Corazza rovente, Goloso ---------------------------------------

# Col calore oltre la metà, chi tocca lo scarabeo prende fuoco.
func _scorch(i: int, sim_delta: float) -> void:
	var armor: PassiveData = with(i, Effect.HOT_ARMOR)
	if _squad._gauges.share(i) <= 0.5 or _squad._arriving[i] == 1 or not _ticks(i, sim_delta, armor.interval):
		return
	var data: MonsterData = _squad.monsters[i]
	var touch: AttackInfo = AttackInfo.new(0.0, data.primary_type, false)
	touch.source = i
	touch.leaves_mark = false
	touch.lend_state(data.primary_type, _squad._stat_multiplier(i, MonsterData.Stat.AFFINITY))
	var at: Vector2 = _squad._world_positions[i]
	_squad.touch_fired.emit(TechniqueData.Shape.CIRCLE, at, at, data.radius + armor.radius, touch)


## Goloso: se la prossima mossa del mostro m toglie uno stato a chi prende.
func is_hungry(m: int) -> bool:
	return with(m, Effect.DEVOURER) != null and not _rebounded.has(m)


## Ha mangiato: vero se la sua mossa torna pronta.
func ate(m: int) -> bool:
	if not is_hungry(m):
		return false
	_rebounded[m] = true
	return true


# --- La rabbia: Vede le stelle, Una tira l'altra, Adesso basta -------------------

## Il mostro m carica con held di riserva: chi è vicino all'urto resta confuso.
func sees_stars(m: int, held: float) -> bool:
	var passive: PassiveData = with(m, Effect.SEES_STARS)
	return passive != null and floorf(held + 0.001) >= passive.count


func dazes(m: int, held: float, attack: AttackInfo) -> void:
	if sees_stars(m, held):
		attack.confuse_seconds = with(m, Effect.SEES_STARS).seconds


## Quante testate dà la carica del mostro m che ha held di riserva.
func butts(m: int, held: float) -> int:
	return maxi(floori(held + 0.001), 1) if with(m, Effect.ONE_AFTER_ANOTHER) != null else 1


## Il mostro who è andato a terra: chi non lo sopporta si arrabbia del tutto e ha tutto pronto.
func mate_fell(who: int) -> void:
	for m: int in _squad.monsters.size():
		if m == who or with(m, Effect.ENOUGH) == null:
			continue
		_squad._gauges.rise(m, _squad._gauges.usual(m))
		for slot: int in _squad._techniques.size():
			if _squad._technique_owner[slot] == m:
				_squad._cooldown_left[slot] = 0.0
		_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)


# --- Gli anelli: Ultimo colpo, Idea fissa, Risparmiatore ----------------------

## La mossa appena partita ha portato la riserva del mostro m da before a now.
func emptied(m: int, before: float, now: float) -> void:
	if fires_again(m, before, now):
		_emptied[m] = true


## Sull'incudine: la mossa del mostro m parte a riserva piena.
func lends_full(m: int, slot: int, move: TechniqueData, full: bool) -> void:
	if full and _on_anvil(m, move):
		_squad.knack_lent.emit(slot, Effect.ANVIL)


func full_note(m: int, move: TechniqueData, full: bool) -> String:
	return "Pressione piena: chi è trattenuto va a terra" if full and _on_anvil(m, move) else ""


func _on_anvil(m: int, move: TechniqueData) -> bool:
	return with(m, Effect.ANVIL) != null and move.hurts() and move.type == _squad.monsters[m].gauge.spending_element


## Se così il mostro m finisce gli anelli e spara ancora una volta.
func fires_again(m: int, before: float, now: float) -> bool:
	return before >= 1.0 and now < 1.0 and with(m, Effect.LAST_RING) != null and _gift_of(m) != -1


# Dove tiene la mossa che la passiva gli regala (-1 = non ce l'ha più).
func _gift_of(m: int) -> int:
	var gift: TechniqueData = _squad._passives[m].move
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] == m and _squad._techniques[slot].source_file() == gift:
			return slot
	return -1


# Ultimo colpo: finito quello che aveva in coda, scatta nel posto nuovo.
func _relocate(m: int) -> void:
	if _squad._queued_count(m) > 0 or _squad._held[m] == 1 or _squad._obstacle_leap[m] == 1 or _squad._gather_left > 0.0 or _squad._arriving[m] == 1:
		return
	_emptied.erase(m)
	var passive: PassiveData = with(m, Effect.LAST_RING)
	if passive == null:
		return
	_relocating[m] = true
	if m == _squad._ridden:
		landed(m)
		return
	_squad._hold_position[m] = _squad._world_positions[m]
	_squad._start_dash(m, _squad._tamer_pos + _squad._next_post(m), passive.speed)
	_squad._gauges.moving(m, false)


## Lo scatto del mostro m è finito: se era quello di Ultimo colpo, spara.
func landed(m: int) -> void:
	if _leaps.has(m):
		_leaps.erase(m)
		trembled(PackedVector2Array([_squad._hold_position[m]]), m)
	if not _relocating.has(m):
		return
	_relocating.erase(m)
	var slot: int = _gift_of(m) if with(m, Effect.LAST_RING) != null else -1
	if slot == -1 or _squad.horde == null:
		return
	var move: TechniqueData = _squad._techniques[slot]
	var from: Vector2 = _squad._world_positions[m] if m == _squad._ridden else _squad._hold_position[m]
	# Uno un po' distante: chi gli sta addosso non dice da che parte è la fila.
	var target: Vector2 = _squad.horde.nearest_enemy_position(from, move.attack_range, FAR_ENOUGH)
	if not target.is_finite():
		target = _squad.horde.nearest_enemy_position(from, move.attack_range)
	if target.is_finite():
		_squad._launch_second(slot, m, from, from + _squad._direction_to(from, target) * move.attack_range, 1.0)


# --- Il coniglio: Una faccia sola, Anch'io -------------------------------------

# Una faccia sola: col sorriso basso tutte le mosse, tranne le firme, sono dell'elemento che
# cala, con quello largo dell'elemento che cresce. Senza la passiva tornano com'erano.
func _turn_face(m: int) -> void:
	var gauge: GaugeData = _squad._gauges.of(m)
	var on: bool = with(m, Effect.ONE_FACE) != null and gauge != null
	if on:
		_faced[m] = true
	else:
		_faced.erase(m)
	var changed: bool = false
	for slot: int in _squad._techniques.size():
		var move: TechniqueData = _squad._techniques[slot]
		if _squad._technique_owner[slot] != m or move.move_kind == TechniqueData.MoveKind.SIGNATURE:
			continue
		var element: TypeData = move.source_file().element_in(_squad.monsters[m], _squad._stage[m])
		if on:
			element = gauge.rising_element if floorf(_squad._gauges.value(m) + 0.001) >= gauge.high_from else gauge.falling_element
		if move.type != element:
			move.type = element
			changed = true
	if changed:
		_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)


## Il mostro m ha lanciato move verso a e b: chi fa tutto quello che fanno gli altri, se ha la
## stessa mossa comune, la rifà subito dopo.
func mimic(m: int, move: TechniqueData, a: Vector2, b: Vector2) -> void:
	for i: int in _squad.monsters.size():
		if i == m or _mimicked.has(i) or with(i, Effect.ME_TOO) == null or _squad._arriving[i] == 1 or _squad._obstacle_leap[i] == 1:
			continue
		var common: CommonMovesData = _squad.monsters[i].common_moves
		var slot: int = _squad._slot_of_file(i, move.source_file())
		if common == null or not common.has(move) or slot == -1:
			continue
		_mimicked[i] = true
		_squad._techniques[slot].ally = move.ally
		_squad._repeat_later(slot, _squad._techniques[slot], i, _squad._world_positions[i] if move.shape == TechniqueData.Shape.LINE or move.shape == TechniqueData.Shape.CONE else a, b)


# --- Camaleonte ---------------------------------------------------------------

## L'elemento che prende la mossa del mostro m se prima di lei before ne ha lanciata una (null = il suo).
func borrowed(m: int, before: int, element: TypeData) -> TypeData:
	return element if before >= 0 and before != m and with(m, Effect.CHAMELEON) != null else null


func borrows_now(m: int) -> TypeData:
	return borrowed(m, _last_owner, _last_element)


## Il mostro m ha già lanciato in questa raffica?
func has_shot(m: int) -> bool:
	return _launchers.has(m) and not _is_over


## La mossa di m, di questo elemento, è partita.
func colored(m: int, element: TypeData) -> void:
	_last_owner = m
	_last_element = element


# --- La terra che trema: Sente tremare ----------------------------------------

## Il mostro m è partito con un salto: quando atterra la terra trema.
func leaps(m: int) -> void:
	_leaps[m] = true


## La terra ha tremato in questi punti (un nemico è andato a terra, o by è atterrato): chi lo
## sente vicino accende un anello, al più count per raffica.
func trembled(spots: PackedVector2Array, by: int = -1) -> void:
	for m: int in _squad.monsters.size():
		var passive: PassiveData = with(m, Effect.FEELS_TREMORS)
		if passive == null or m == by:
			continue
		for spot: Vector2 in spots:
			if _felt.get(m, 0) < passive.count and spot.distance_to(_squad._world_positions[m]) <= passive.radius:
				_felt[m] = _felt.get(m, 0) + 1
				_squad._gauges.felt(m)


# --- Straordinari ---------------------------------------------------------------

## Se il mostro m può usare adesso una mossa che è ancora in ricarica: una sola, e poi non più
## finché non sono tornate tutte.
func works_late(m: int) -> bool:
	if with(m, Effect.OVERTIME) == null or _spent.has(m):
		return false
	for slot: int in _squad._queue_slots:
		if _squad._technique_owner[slot] == m and _squad._cooldown_left[slot] > 0.0:
			return false
	return true


## Ne ha usata una: ricominciano tutte.
func overworked(m: int) -> void:
	if with(m, Effect.OVERTIME) == null:
		return
	_spent[m] = true
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] == m:
			_squad._start_cooldown(slot, 1.0)


# Chi ha riposato abbastanza può rifarli; chi può farli adesso lo sa anche la lista del Focus.
func _rest_from_work() -> void:
	for m: int in _spent.keys():
		var ready: bool = true
		for slot: int in _squad._techniques.size():
			ready = ready and (_squad._technique_owner[slot] != m or _squad._cooldown_left[slot] <= 0.0)
		if ready:
			_spent.erase(m)
	var now: PackedInt32Array = PackedInt32Array()
	for m: int in _squad.monsters.size():
		if works_late(m):
			now.append(m)
	if now != _late_told:
		_late_told = now
		_squad.late_workers_changed.emit(now)


## Idea fissa: la mossa del mostro m resta pronta.
func keeps_ready(m: int, move: TechniqueData) -> bool:
	if with(m, Effect.FIXATION) == null:
		return false
	_only[m] = move.source_file()
	return true


# L'unica mossa che il mostro m può usare adesso (null = tutte): quella di prima, o la
# prima che ha in coda.
func _only_of(m: int) -> TechniqueData:
	if with(m, Effect.FIXATION) == null:
		return null
	if _only.has(m):
		return _only[m]
	for slot: int in _squad._queue_slots:
		if _squad._technique_owner[slot] == m:
			return _squad._techniques[slot].source_file()
	return null


## Se adesso il mostro m non può usare la mossa: pensa a un'altra.
func shuts(m: int, move: TechniqueData) -> bool:
	var only: TechniqueData = _only_of(m)
	return only != null and move.source_file() != only


## Dice alla lista del Focus a che mossa pensa ognuno.
func tell_only() -> void:
	for m: int in _squad.monsters.size():
		var only: TechniqueData = _only_of(m)
		if only != _only_told.get(m):
			_only_told[m] = only
			_squad.only_move_changed.emit(m, only)


# La raffica è stata di due mosse: la prossima può averne una in più. Si spende
# quando comincia la raffica dopo.
func _set_spare(count: int) -> void:
	if count != spare_places:
		spare_places = count
		_squad.spare_places_changed.emit(count)


func _anyone(effect: Effect) -> bool:
	for m: int in _squad.monsters.size():
		if with(m, effect) != null:
			return true
	return false


# --- La riserva: Fuori tiro, Valigia pronta ----------------------------------

func _wait_in_reserve(i: int, sim_delta: float) -> void:
	var passive: PassiveData = _grown(i)
	if passive == null:
		return
	match passive.effect:
		Effect.OUT_OF_SIGHT:
			if _ticks(i, sim_delta, RESERVE_TICK):
				_squad.reserve_healed.emit(i, passive.heal_fraction * RESERVE_TICK)
		Effect.PACKED_BAG:
			# Fino a una scintilla dal pieno: scatta appena torna in campo.
			var data: MonsterData = _squad.monsters[i]
			if data.battery_sparks > 0 and _squad._battery[i] < data.battery_sparks - 1 and _ticks(i, sim_delta, passive.interval):
				_squad._battery[i] += 1
				_squad.battery_changed.emit(i, _squad._battery[i], data.battery_sparks)


func _ticks(i: int, sim_delta: float, every: float) -> bool:
	_waits[i] = _waits.get(i, 0.0) + sim_delta
	if _waits[i] < every:
		return false
	_waits[i] -= every
	return true


## Se le ricariche del mostro i scorrono anche in riserva.
func recharges_outside(i: int) -> bool:
	var passive: PassiveData = _grown(i)
	return passive != null and passive.effect == Effect.PACKED_BAG and not _squad._is_down(i)


# --- Da dove parte una mossa: Battistrada, Imboscata -------------------------

## La mira ha scelto da dove parte la mossa slot (INF = da dove sta il mostro).
func aim_from(slot: int, at: Vector2) -> void:
	_aimed = [slot, at]


## Il punto di partenza della mossa slot, che sta entrando in coda con questi due punti.
func start_for(slot: int, a: Vector2, b: Vector2) -> Vector2:
	return starts(slot, a, b)[_squad._queue_slots.size()]


## Da dove partirà ogni mossa in coda, più quella di slot (-1 = nessuna) mirata da a a
## b. INF = da dove sta il suo mostro, come sempre.
func starts(slot: int = -1, a: Vector2 = Vector2.ZERO, b: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var slots: PackedInt32Array = _squad._queue_slots.duplicate()
	var added: bool = slot >= 0
	if added:
		slots.append(slot)
	# Dove si trova chi è già stato spostato da un'altra mossa.
	var at: Dictionary[int, Vector2] = {}
	for m: int in _escorted:
		at[m] = _squad._dash_target[m] if _squad._dashing[m] == 1 else _squad._hold_position[m]
	var last_from: Vector2 = Vector2.INF
	var last_home: Vector2 = Vector2.INF
	var last_owner: int = -1
	for k: int in slots.size():
		var m: int = _squad._technique_owner[slots[k]]
		var move: TechniqueData = _squad._techniques[slots[k]]
		var is_new: bool = added and k == slots.size() - 1
		var start: Vector2 = Vector2.INF
		if with(m, Effect.AMBUSH) != null:
			start = _ambush_of(slots[k]) if is_new else _squad._queue_from[k]
		if not start.is_finite() and last_owner >= 0 and last_owner != m and last_home.is_finite():
			start = _beside(m, last_from, last_home)
		if not start.is_finite():
			start = at.get(m, Vector2.INF)
		out.append(start)
		var from: Vector2 = start if start.is_finite() else _squad._hold_position[m] if _squad._queued_count(m) > 0 else _squad._standing_at(m)
		var points: PackedVector2Array = _squad._points_from(m, move, from, a if is_new else _squad._queue_a[k], b if is_new else _squad._queue_b[k])
		var home: Vector2 = LaunchForecast.home_after(move, from, points[0], points[1])
		if start.is_finite():
			at[m] = home
		last_owner = m
		last_from = from
		last_home = home if with(m, Effect.FORERUNNER) != null and home.distance_to(from) > SAME_PLACE else Vector2.INF
	return out


func _ambush_of(slot: int) -> Vector2:
	return _aimed[1] if _aimed[0] == slot and not _squad._techniques[slot].helps_ally() else Vector2.INF


# Accanto a chi è corso da from a home, un passo prima.
func _beside(m: int, from: Vector2, home: Vector2) -> Vector2:
	return _squad._free_place(home + (from - home).normalized() * minf(ESCORT_GAP, from.distance_to(home)), _squad._floats(m))


## Dice alla mira da dove parte ogni mossa: quelle in coda, e le altre se venissero
## messe adesso (INF = da dove sta il mostro).
func tell_starts() -> void:
	var any: bool = false
	var told: PackedVector2Array = PackedVector2Array()
	told.resize(_squad._techniques.size())
	told.fill(Vector2.INF)
	var queued: PackedVector2Array = starts()
	for k: int in queued.size():
		told[_squad._queue_slots[k]] = queued[k]
		any = any or queued[k].is_finite()
	if _moves_others():
		for slot: int in told.size():
			if _squad._queue_slots.has(slot) or _squad._is_out(_squad._technique_owner[slot]):
				continue
			var at: Vector2 = _squad._world_positions[_squad._technique_owner[slot]]
			var next: Vector2 = starts(slot, at, at)[queued.size()]
			if with(_squad._technique_owner[slot], Effect.AMBUSH) == null or not _ambush_of(slot).is_finite():
				told[slot] = next
				any = any or next.is_finite()
	if any or _starts_told:
		_starts_told = any
		_squad.aim_starts_changed.emit(told)


func _moves_others() -> bool:
	if not _escorted.is_empty():
		return true
	for slot: int in _squad._queue_slots:
		var m: int = _squad._technique_owner[slot]
		if with(m, Effect.FORERUNNER) != null or with(m, Effect.AMBUSH) != null:
			return true
	return false


## La mossa del mostro m sta per partire: lui è già dove l'aveva mirata. aimed_from = il
## punto da cui era stata mirata. Risponde di quanto spostare la mira, se quel punto non
## c'è più (il furetto è caduto prima di correre).
func arrive_for(m: int, aimed_from: Vector2) -> Vector2:
	if _escorted.has(m):
		_escorted.erase(m)
		if _squad._dashing[m] == 1:
			_squad._hold_position[m] = _squad._dash_target[m]
			_squad._dashing[m] = 0
			_squad._leap_height[m] = 0.0
			_squad._leap_lift[m] = 0.0
	if not aimed_from.is_finite():
		return Vector2.ZERO
	if with(m, Effect.AMBUSH) != null:
		_surface_at(m, aimed_from)
		return Vector2.ZERO
	var off: Vector2 = _squad._hold_position[m] - aimed_from
	return off if off.length() > SAME_PLACE else Vector2.ZERO


## Il punto da cui il mostro m lancerà la prossima, per chi deve inquadrarlo prima.
func place_of_next(m: int, aimed_from: Vector2) -> Vector2:
	if aimed_from.is_finite() and with(m, Effect.AMBUSH) != null:
		return aimed_from
	if _escorted.has(m) and _squad._dashing[m] == 1:
		return _squad._dash_target[m]
	return _squad._hold_position[m]


# Imboscata: scende dov'è e spunta là.
func _surface_at(m: int, at: Vector2) -> void:
	var before: Vector2 = _squad._hold_position[m]
	if before.distance_to(at) <= SAME_PLACE:
		return
	_squad._dirt.append([before, Squad.DIRT_SECONDS, _squad._dirt_color(m), Squad.DIRT_RADIUS])
	_squad._dirt.append([at, Squad.DIRT_SECONDS, _squad._dirt_color(m), Squad.DIRT_RADIUS])
	_squad._hold_position[m] = at
	_squad._world_positions[m] = at
	_squad._offsets[m] = at - _squad._tamer_pos
	_squad._place_view(m, at)


## La mossa del mostro m l'ha fatto partire: chi viene dopo in coda corre con lui.
func escort(m: int, from: Vector2) -> void:
	if with(m, Effect.FORERUNNER) == null or _squad._queue_slots.is_empty() or _squad._dashing[m] == 0:
		return
	var next: int = _squad._technique_owner[_squad._queue_slots[0]]
	var home: Vector2 = _squad._dash_target[m]
	if next == m or _squad._is_down(next) or _squad._is_out(next) or _squad._queue_from[0].is_finite() and with(next, Effect.AMBUSH) != null:
		return
	var seconds: float = from.distance_to(home) / maxf(_squad._dash_speed[m], 0.1)
	var start: Vector2 = _squad._hold_position[next]
	var target: Vector2 = _beside(next, from, home)
	_squad._start_dash(next, target, maxf(start.distance_to(target) / maxf(seconds, 0.05), 1.0), true)
	_squad._leap_from[next] = start
	_squad._leap_height[next] = ESCORT_LEAP
	_squad._begin_arc(next, start, _squad._dash_target[next])
	_escorted[next] = true


## Il mostro m ha finito quello che aveva in coda, è caduto o è uscito.
func settle(m: int) -> void:
	_escorted.erase(m)
	_emptied.erase(m)
	_relocating.erase(m)
	_only.erase(m)
	tell_only()


# --- La raffica: Assolo, Dormiglione, Rimbalzo, Provocatore ------------------

## Comincia una raffica nuova.
func open_burst() -> void:
	_launchers.clear()
	_rebounded.clear()
	_felt.clear()
	_mimicked.clear()
	_last_element = null
	_last_owner = -1
	_squad._antlers.open_burst()
	_shots = 0
	_seen.clear()
	_is_over = false
	if not _squad._queue_slots.is_empty():
		_set_spare(0)


## Il mostro m ha appena lanciato la mossa slot. last = era l'ultima della coda.
func launched(m: int, last: bool) -> void:
	_launchers[m] = true
	_shots += 1
	var taunter: PassiveData = with(m, Effect.TAUNTER)
	if taunter != null:
		_squad.taunted.emit(m, taunter.seconds)
	if last:
		_close_burst()


# La raffica è finita: chi ha lanciato si addormenta, chi dormiva si sveglia.
func _close_burst() -> void:
	for i: int in _asleep.keys():
		if not _launchers.has(i):
			_wake(i)
	# Idea fissa: chi ha saltato la raffica può pensare a un'altra mossa.
	for i: int in _only.keys():
		if not _launchers.has(i):
			_only.erase(i)
	tell_only()
	if _shots == SAVER_SHOTS and _anyone(Effect.SAVER):
		_set_spare(1)
	_is_over = true
	_over_for = 0.0
	_please_curious()
	for i: int in _launchers:
		var sleeper: PassiveData = with(i, Effect.SLEEPER)
		if sleeper != null:
			_asleep[i] = sleeper.seconds
	_squad.asleep_changed.emit(PackedInt32Array(_asleep.keys()))


## È scattata una reazione. Quelle dell'ultima mossa arrivano un attimo dopo che la raffica è
## finita: contano lo stesso.
func reacted(reaction: ReactionData) -> void:
	if not _seen.has(reaction) and (not _is_over or _over_for <= LATE_SECONDS):
		_seen.append(reaction)
		_please_curious()


# Curioso: due reazioni diverse in una raffica, e la prossima coda ha un posto in più. Non
# si somma con quello del Risparmiatore.
func _please_curious() -> void:
	if _is_over and _seen.size() >= CURIOUS_REACTIONS and _anyone(Effect.CURIOUS):
		_seen.clear()
		_set_spare(1)


# --- Il domatore è colpito: Braccio destro ------------------------------------

## Il domatore ha perso vita: chi gli sta a fianco tira una scheggia a chi l'ha toccato.
func tamer_struck() -> void:
	for i: int in _squad.monsters.size():
		var answer: PassiveData = with(i, Effect.RIGHT_HAND)
		if answer == null or _squad._passive_timer[i] > 0.0 or _squad.horde == null or _squad._arriving[i] == 1:
			continue
		var data: MonsterData = _squad.monsters[i]
		var near: Vector2 = _squad._throw_splinter(i, data, true)
		if near.is_finite():
			_squad._passive_timer[i] = answer.interval
			if _squad.anim_config != null:
				_squad._start_attack_pose(i, data, near - _squad._world_positions[i])


func _wake(i: int) -> void:
	if not _asleep.has(i):
		return
	_asleep.erase(i)
	if with(i, Effect.SLEEPER) != null:
		_rested[i] = true
	_squad.asleep_changed.emit(PackedInt32Array(_asleep.keys()))


func is_asleep(i: int) -> bool:
	return _asleep.has(i)


## Lo hanno colpito: si sveglia.
func struck(i: int) -> void:
	_wake(i)


## Quanto vale la seconda volta della prossima mossa del mostro m (0 = parte una volta).
func second_share(m: int) -> float:
	var sleeper: PassiveData = with(m, Effect.SLEEPER)
	return sleeper.bonus if sleeper != null and _rested.has(m) else 0.0


## La mossa del risveglio: risponde quanto vale la seconda volta, e la spende.
func take_second(m: int) -> float:
	var share: float = second_share(m)
	_rested.erase(m)
	return share


## Rimbalzo: la mossa del mostro m ha preso chi era a terra. Vero se torna pronta.
func rebounds(m: int) -> bool:
	if with(m, Effect.REBOUND) == null or _rebounded.has(m):
		return false
	_rebounded[m] = true
	return true


## Lama rovente: l'elemento che il mostro m presta ai suoi colpi adesso (null = niente).
func lent_element(m: int, ardor: float) -> TypeData:
	var data: MonsterData = _squad.monsters[m]
	return data.primary_type if data.ardor_max > 0.0 and ardor >= data.ardor_max and with(m, Effect.HOT_BLADE) != null else null


## Quello che la passiva cambia alla mossa del mostro m, da leggere mentre si mira.
func note_for(m: int, move: TechniqueData, start: Vector2, ahead: int, ardor: float) -> String:
	if start.is_finite() and with(m, Effect.AMBUSH) != null:
		return "Parte da qui, di nascosto"
	if start.is_finite() and ahead >= 0 and ahead != m:
		return "Arriva con %s e parte da lì" % _squad.monsters[ahead].name_at(_squad._stage[ahead])
	if lent_element(m, ardor) != null:
		return "Ardore pieno: lascia la bruciatura"
	if with(m, Effect.FIXATION) != null:
		return "Non va in ricarica: finché la usa, usa solo questa"
	if is_hungry(m) and move.hurts():
		return "Toglie uno stato: se ci riesce torna pronta"
	if second_share(m) > 0.0 and Squad._repeats(move):
		return "Ben riposato: parte due volte"
	return ""


# --- Sotto terra: Tana comune ------------------------------------------------

## La talpa i va sotto (o ne esce).
func on_burrow(i: int, under: bool) -> void:
	if under:
		_take_mate(i)
	else:
		release_mate(i)


func _take_mate(i: int) -> void:
	var den: PassiveData = with(i, Effect.SHARED_BURROW)
	if den == null or _mates.has(i):
		return
	var best: int = -1
	var nearest: float = den.radius
	for m: int in _squad.monsters.size():
		if m == i or not _can_hide(m):
			continue
		var away: float = _squad._world_positions[m].distance_to(_squad._world_positions[i])
		if away <= nearest:
			nearest = away
			best = m
	if best == -1:
		return
	_mates[i] = best
	_squad._cancel_sit_leap(best)
	_squad._views[best].visible = false
	_squad.burrow_changed.emit(best, true, _squad._world_positions[best])


func _can_hide(m: int) -> bool:
	return not (_squad._is_out(m) or _squad._is_down(m) or _squad._held[m] == 1 or _squad._arriving[m] == 1 or _squad._underground[m] == 1 \
			or _squad._obstacle_leap[m] == 1 or _squad._ridden == m or _squad._gather_left > 0.0 or _mates.values().has(m))


## Il compagno della talpa i torna fuori.
func release_mate(i: int) -> void:
	if not _mates.has(i):
		return
	var m: int = _mates[i]
	_mates.erase(i)
	if m >= _squad._views.size() or _squad._is_out(m):
		return
	_squad._views[m].visible = true
	_squad.burrow_changed.emit(m, false, _squad._world_positions[m])


## Vero se il mostro m è sotto terra con la talpa: ci pensa lei.
func carry(m: int) -> bool:
	for i: int in _mates:
		if _mates[i] != m:
			continue
		if _squad._underground[i] == 0 or _squad._held[m] == 1 or _squad._gather_left > 0.0 or _squad._is_down(m) or _squad._ridden == m:
			release_mate(i)
			return false
		var mole: Vector2 = _squad._world_positions[i]
		var side: Vector2 = _squad._world_positions[m] - mole
		var at: Vector2 = _squad._free_place(mole + (side.normalized() if side.length_squared() > 0.0001 else Vector2.RIGHT) * minf(side.length(), MATE_GAP), _squad._floats(m))
		_squad._world_positions[m] = at
		_squad._offsets[m] = at - _squad._tamer_pos
		return true
	return false


# --- Entrare in campo: Atterraggio pesante -----------------------------------

func entered(i: int, at: Vector2) -> void:
	_make_entrance(i, at)
	var heavy: PassiveData = with(i, Effect.HEAVY_LANDING)
	if heavy == null:
		return
	var element: TypeData = _squad.monsters[i].primary_type
	var blow: AttackInfo = AttackInfo.new(0.0, element, false)
	blow.source = i
	blow.leaves_mark = false
	blow.unbalance_seconds = element.state_seconds
	blow.unbalance_falls = 1
	blow.vfx = TechniqueData.Vfx.SHOCKWAVE
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, heavy.radius, blow)


# Entrata di scena: lancia gratis la prima delle sue mosse, come a riserva piena. Mira da sola: il
# nemico più vicino a lui.
func _make_entrance(i: int, at: Vector2) -> void:
	if with(i, Effect.STAGE_ENTRY) == null:
		return
	var slot: int = _squad._technique_owner.find(i)
	if slot == -1:
		return
	var move: TechniqueData = _squad._techniques[slot]
	if _squad._gauges.refusal(i, move, _squad._gauges.usual(i)) != "":
		return
	var near: Vector2 = _squad.horde.nearest_enemy_position(at, INF) if _squad.horde != null else Horde.NO_ENEMY
	var way: Vector2 = at.direction_to(near) if near.is_finite() and near.distance_squared_to(at) > 0.0001 else (at - _squad._tamer_pos).normalized()
	var long: bool = move.shape == TechniqueData.Shape.LINE or move.shape == TechniqueData.Shape.CONE
	var end: Vector2 = at + way * (move.attack_range if long or not near.is_finite() else minf(at.distance_to(near), move.attack_range))
	move.ally = TechniqueData.ALLY_TAMER
	_squad._repeat_later(slot, move, i, at if long else end, end, true)


# --- Angelo custode ----------------------------------------------------------

## Il giocatore ha scelto chi protegge la medusa (-1 = il domatore).
func guard(who: int) -> void:
	_guarded = who
	_squad._emit_rescue()


## Chi protegge adesso il mostro guardian (-1 = il domatore).
func guarded_by(guardian: int) -> int:
	if guardian < 0 or with(guardian, Effect.GUARDIAN_ANGEL) == null or _guarded == guardian:
		return -1
	return _guarded if _guarded >= 0 and _guarded < _squad.monsters.size() and not _squad._is_out(_guarded) and not _squad._is_down(_guarded) else -1


## Dice chi può scegliere chi proteggere (-1 = nessuno) e chi protegge.
func tell_guard() -> void:
	var guardian: int = _squad._rescuer()
	if with(guardian, Effect.GUARDIAN_ANGEL) == null:
		guardian = -1
	var state: Array = [guardian, guarded_by(guardian)]
	if state == _guard_told:
		return
	_guard_told = state
	var share: float = _squad.monsters[guardian].rescue_hp_fraction if guardian >= 0 else 0.0
	_squad.guard_changed.emit(state[0], state[1], share)


## La medusa ha salvato il compagno che proteggeva.
func rescued() -> void:
	_guarded = -1


# --- La zavorra (scorpione) --------------------------------------------------

## Dice a chi serve chi adesso perderebbe la corazza invece di cadere (Duro a cadere) e chi attira
## i nemici spinti (Attrazione).
func tell_weights() -> void:
	var tough: PackedInt32Array = PackedInt32Array()
	var drawing: PackedVector2Array = PackedVector2Array()
	var reach: float = 0.0
	for m: int in _told.size():
		if with(m, Effect.TOUGH) != null and _squad._gauges.share(m) >= _told[m].bonus - 0.001:
			tough.append(m)
		if with(m, Effect.ATTRACTION) != null and _squad._gauges.is_full(m):
			drawing.append(_squad._world_positions[m])
			reach = _told[m].radius
	if tough != _armored:
		_armored = tough
		_squad.armored_changed.emit(tough)
	if not drawing.is_empty() or _draws:
		_draws = not drawing.is_empty()
		_squad.attractors_changed.emit(drawing, reach)
