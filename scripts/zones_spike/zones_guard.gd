class_name ZonesGuard
extends Node
## Il guardiano di una roccaforte (prova sulla brughiera, docs/PIANO_ZONE.md): quando
## del suo esercito resta poco e il domatore è dentro, esce un élite dell'elemento
## del luogo, più resistente per ogni roccaforte già libera. Battuto lui il luogo è
## libero; i superstiti scappano quando il patto è deciso, o il corpo è sparito.

## Sta per uscire: chi è, e fra quanti secondi di gioco.
signal guardian_announced(kind: EnemyData, seconds: float)
signal guardian_called(index: int)
## Nella nebbia, o con l'esercito davanti alla tana, il domatore gli è arrivato davanti.
signal guardian_surprised(index: int)
## Per l'orda: nasca qui, con la vita moltiplicata. shown: il botto per terra.
signal guardian_wanted(index: int, kind: EnemyData, at: Vector2, life: float)
signal guardian_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx)
## È caduto: la roccaforte è libera. Poi: i superstiti si mettono a correre.
signal guardian_fell(index: int)
signal escape_started(index: int)
## Il patto è deciso, o non si può più fare: si accende il premio.
signal guardian_settled(index: int)
## Il guardiano di questa roccaforte è caduto qui (due volte, se erano in due).
signal guardian_down(index: int, at: Vector2)
## La caccia (ZonesEvents): è uscito a cercare il domatore; è caduto; il patto con lui è
## deciso; torna a casa (l'orda lo riporta e lo toglie).
signal hunter_called(index: int)
signal hunter_wanted(index: int)
signal hunter_fell(index: int)
signal hunter_settled(index: int)
signal hunter_recalled(index: int)
## Per l'orda: esce il Colosso che si è ripreso questa roccaforte, con la vita che gli resta.
signal lord_wanted(index: int, kind: EnemyData, at: Vector2, share: float)
## Per l'orda, la guerra fra corrotti: questo guardiano nasce per battersi qui; ferito, gli resta al
## massimo questa parte di vita.
signal duelist_wanted(index: int, spot: Vector2)
signal guardian_worn(index: int, share: float)
## Uno dei guardiani non è più in campo, ma la roccaforte non è libera.
signal guard_left(index: int)
## Caduto lui fuori casa, dentro sono rimasti in pochi: libera senza altri guardiani.
signal stronghold_emptied(index: int)
## Quali roccaforti hanno il guardiano che aspetta, e quali ne sono senza, per quanto ancora.
signal holding_changed(indexes: PackedInt32Array)
signal empties_changed(left: Dictionary[int, float])
signal told(what: String, more: String, color: Color)

enum State { HOLDING, COMING, FIGHTING, HUNTING, WARRING, EMPTY, FALLEN, DONE }

@export var config: ZonesConfig

## Non nasce addosso al domatore: almeno a questa distanza.
const CLEAR: float = 8.0
const BURST_RADIUS: float = 5.0
## In due: quanto lontani uno dall'altro.
const PAIR_APART: float = 5.0
## In guerra: quanto lontano dal mezzo sta ognuno dei due.
const DUEL_APART: float = 1.2

var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _inside: int = -1
var _armies: PackedInt32Array = PackedInt32Array()
var _states: PackedInt32Array = PackedInt32Array()
var _left: PackedFloat32Array = PackedFloat32Array()
# Numero dell'élite -> roccaforte; e chi è caduto e non è ancora stato detto.
var _guardians: Dictionary[int, int] = {}
var _just_fell: PackedInt32Array = PackedInt32Array()
# Dove la caccia non è riuscita i guardiani saranno due; quanti sono in piedi adesso; di chi
# si aspetta il patto; dove la roccaforte è senza guardiano, per quanto ancora.
var _doubled: Dictionary[int, bool] = {}
var _standing: Dictionary[int, int] = {}
var _last: Dictionary[int, int] = {}
var _empties: Dictionary[int, float] = {}
var _fog: bool = false
# Dove comanda il Colosso: di che linea è [EnemyData] e quanta vita gli resta. Quanti erano i nemici
# di ogni roccaforte.
var _lords: Dictionary[int, Array] = {}
var _full: PackedInt32Array = PackedInt32Array()
# Le roccaforti con l'esercito davanti alla tana (l'ultimo schieramento).
var _away: PackedInt32Array = PackedInt32Array()
# La guerra fra corrotti: dove si batte ognuno dei due, se si vede, se si combatte davvero; e quanta
# vita resta a chi ci è stato.
var _duels: Dictionary[int, Vector2] = {}
var _rivals: Vector2i = Vector2i(-1, -1)
var _shown: Dictionary[int, bool] = {}
var _war: bool = false
var _wounds: Dictionary[int, float] = {}
# È sbucato il gigante: nessun guardiano esce più. Chi è già a terra finisce il suo patto.
var _over: bool = false


func _process(delta: float) -> void:
	# Un fotogramma dopo la caduta: così gli ultimi battuti sono già contati.
	var fell: PackedInt32Array = _just_fell
	_just_fell = PackedInt32Array()
	for index: int in fell:
		guardian_fell.emit(index)
	var sim_delta: float = delta * _sim_speed
	for k: int in _states.size():
		if _over and _states[k] != State.FALLEN:
			continue
		match _states[k]:
			State.HOLDING:
				if _inside == k and _armies[k] <= _full[k] * config.guardian_share:
					_call(k)
				elif _inside == k and _away.has(k):
					guardian_surprised.emit(k)
					_call(k)
				elif _fog and _inside == k and _tamer.distance_to(config.strongholds[k].center) <= config.fog_heart:
					guardian_surprised.emit(k)
					_call(k)
			State.COMING:
				_left[k] -= sim_delta
				if _left[k] <= 0.0:
					_send(k)
			State.FALLEN:
				_left[k] -= sim_delta
				if _left[k] <= 0.0:
					_states[k] = State.DONE
					escape_started.emit(k)
			State.WARRING:
				if _war and not _shown.has(k) and _tamer.distance_to(_duels[k]) < config.elite_wake:
					_show_duelist(k)
			State.EMPTY:
				_wait_empty(k, sim_delta)


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_states.resize(config.strongholds.size())
	_left.resize(config.strongholds.size())
	for place: StrongholdData in config.strongholds:
		_armies.append(place.army)
		_full.append(place.army)
	_tell_holding()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_armies_changed(armies: PackedInt32Array) -> void:
	_armies = armies


func on_stronghold_entered(index: int) -> void:
	_inside = index


func on_stronghold_left(index: int) -> void:
	if _inside == index:
		_inside = -1


## Da ZonesEvents: il Colosso ci si è chiuso dentro. Aspetta come un guardiano, uno solo.
func on_stronghold_seized(index: int, kind: EnemyData, life: float) -> void:
	_lords[index] = [kind, life]
	_doubled.erase(index)
	_last.erase(index)
	_wounds.erase(index)
	_states[index] = State.HOLDING
	_full[index] = config.colossus_army
	_tell_holding()


## Da ZonesEvents: nella nebbia basta arrivare al centro.
func on_fog_changed(active: bool) -> void:
	_fog = active


## Da ZonesWar: chi ha l'esercito fuori casa. Appena si entra, il guardiano esce da solo.
func on_aways_changed(indexes: PackedInt32Array) -> void:
	_away = indexes


## Da ZonesGiant.
func on_giant_surfaced(_center: Vector2) -> void:
	_over = true


## Dall'orda: il guardiano di questa roccaforte è l'élite numero id.
func on_guardian_born(id: int, index: int) -> void:
	_guardians[id] = index


func on_elite_defeated(id: int, at: Vector2, _kind: EnemyData, _source: int, _seconds: float) -> void:
	if not _guardians.has(id):
		return
	var index: int = _guardians[id]
	guardian_down.emit(index, at)
	_left[index] = INF
	if _states[index] in [State.HUNTING, State.WARRING]:
		_states[index] = State.EMPTY
		_forget_duel(index)
		_wounds.erase(index)
		_last[index] = id
		hunter_fell.emit(index)
		return
	_standing[index] = _standing.get(index, 1) - 1
	if _standing[index] > 0:
		guard_left.emit(index)
		told.emit("Ne resta uno!", "Battilo e la roccaforte è libera", config.strongholds[index].element.color)
		return
	_last[index] = id
	_states[index] = State.FALLEN
	_just_fell.append(index)


## Il patto è deciso, o non si può più fare: fra poco i superstiti scappano.
func on_elite_removed(id: int, _at: Vector2) -> void:
	_decided(id)


func on_pact_accepted(id: int, _kind: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	_decided(id)


func on_pact_declined(id: int) -> void:
	_decided(id)


## A che punto è una roccaforte (per le prove).
func state_of(index: int) -> State:
	return _states[index] as State


func _decided(id: int) -> void:
	var k: int = _guardians.get(id, -1)
	if k < 0 or _last.get(k, -1) != id or _left[k] != INF:
		return
	if _states[k] == State.FALLEN:
		_left[k] = config.escape_delay
		guardian_settled.emit(k)
	elif _states[k] == State.EMPTY:
		_left[k] = config.empty_seconds
		hunter_settled.emit(k)


func _call(k: int) -> void:
	_states[k] = State.COMING
	_left[k] = config.guardian_seconds
	_standing[k] = 2 if _doubled.has(k) else 1
	for n: int in _standing[k]:
		guardian_called.emit(k)
	guardian_announced.emit(_lords[k][0] if _lords.has(k) else config.strongholds[k].guardian, config.guardian_seconds)
	if _lords.has(k):
		told.emit("Esce il Colosso!", "Con la vita che gli hai lasciato: %d%%" % ceili(_lords[k][1] * 100.0), config.strongholds[k].element.color)
	elif _wounds.has(k):
		told.emit("Esce il guardiano, ferito", "Dalla guerra gli resta il %d%% della vita" % ceili(_wounds[k] * 100.0), config.strongholds[k].element.color)
	elif _standing[k] > 1:
		told.emit("Escono in due!", "La caccia non è riuscita: vanno battuti tutti e due", config.strongholds[k].element.color)
	_tell_holding()


func _send(k: int) -> void:
	_states[k] = State.FIGHTING
	var place: StrongholdData = config.strongholds[k]
	var at: Vector2 = place.center
	if at.distance_to(_tamer) < CLEAR:
		var way: Vector2 = _tamer.direction_to(at)
		at = _tamer + (way if way != Vector2.ZERO else Vector2.UP) * CLEAR
	if _lords.has(k):
		var kind: EnemyData = _lords[k][0]
		guardian_shown.emit(TechniqueData.Shape.CIRCLE, at, at, BURST_RADIUS, kind.types[0].color, TechniqueData.Vfx.SHOCKWAVE)
		lord_wanted.emit(k, kind, at, _lords[k][1])
		_lords.erase(k)
		return
	_show_up(k, place.guardian, at)
	_wear(k)
	if _standing[k] > 1:
		_show_up(k, _second(k), at + _tamer.direction_to(at).orthogonal() * PAIR_APART)


func _show_up(k: int, kind: EnemyData, at: Vector2) -> void:
	guardian_shown.emit(TechniqueData.Shape.CIRCLE, at, at, BURST_RADIUS, kind.types[0].color, TechniqueData.Vfx.SHOCKWAVE)
	guardian_wanted.emit(k, kind, at, _life())


# Più resistente per ogni roccaforte già caduta.
func _life() -> float:
	var beaten: int = 0
	for state: int in _states:
		beaten += 1 if state >= State.FALLEN else 0
	return config.guardian_life[mini(beaten, config.guardian_life.size() - 1)]


# Il secondo guardiano: di una specie che nessuna roccaforte ha.
func _second(k: int) -> EnemyData:
	var taken: Array[EnemyData] = []
	for place: StrongholdData in config.strongholds:
		taken.append(place.guardian)
	for n: int in config.guardians.size():
		var kind: EnemyData = config.guardians[(k + n) % config.guardians.size()]
		if not taken.has(kind):
			return kind
	return config.strongholds[k].guardian


# --- La caccia -----------------------------------------------------------------------------

## Da ZonesEvents: esce, da fuori dallo schermo dalla parte di casa sua.
func on_hunt_called(k: int) -> void:
	if _states[k] != State.HOLDING:
		return
	_states[k] = State.HUNTING
	_tell_holding()
	hunter_called.emit(k)
	hunter_wanted.emit(k)
	var place: StrongholdData = config.strongholds[k]
	var way: Vector2 = _tamer.direction_to(place.center)
	var at: Vector2 = _tamer + (way if way != Vector2.ZERO else Vector2.UP) * config.hunt_from
	guardian_wanted.emit(k, place.guardian, at, _life())
	_wear(k)
	guardian_announced.emit(place.guardian, 0.0)


func on_hunt_ended(k: int) -> void:
	if _states[k] == State.HUNTING:
		hunter_recalled.emit(k)


## Dall'orda: è tornato a casa.
func on_hunter_left(k: int) -> void:
	guard_left.emit(k)
	if _states[k] == State.WARRING:
		_shown.erase(k)
		if not _war:
			_go_home(k)
		return
	_states[k] = State.HOLDING
	_doubled[k] = true
	_tell_holding()


# --- La guerra fra corrotti ------------------------------------------------------------------

## Da ZonesEvents: questi due vanno a battersi qui, coi loro eserciti.
func on_war_called(rivals: Vector2i, at: Vector2, _seconds: float) -> void:
	_war = false
	_rivals = rivals
	for k: int in [rivals.x, rivals.y]:
		_states[k] = State.WARRING
		_duels[k] = at + at.direction_to(config.strongholds[k].center) * DUEL_APART
	_tell_holding()


## Si combatte da tanto (0-1 per parte; chi il domatore ha scelto di battere può andare oltre): perdono vita.
func on_war_worn(shares: Vector2) -> void:
	_war = true
	for k: int in _duels:
		var share: float = minf(shares.x if k == _rivals.x else shares.y, 1.0)
		_wounds[k] = minf(_wounds.get(k, 1.0), lerpf(1.0, config.war_life, share))
		_wear(k)


## Non si combattono più: tornano a casa, con la vita che gli resta.
func on_war_broken() -> void:
	_war = false
	for k: int in _duels.keys():
		if _shown.has(k):
			hunter_recalled.emit(k)
		else:
			_go_home(k)


## Chi ha vinto da solo, o con l'aiuto del domatore (-1 = nessuno), si è ripreso.
func on_war_ended(_won: bool, winner: int, _loser: int) -> void:
	_wounds.erase(winner)


func _show_duelist(k: int) -> void:
	_shown[k] = true
	hunter_called.emit(k)
	duelist_wanted.emit(k, _duels[k])
	_show_up(k, config.strongholds[k].guardian, _duels[k])
	_wear(k)


func _go_home(k: int) -> void:
	_forget_duel(k)
	_states[k] = State.HOLDING
	_tell_holding()


func _forget_duel(k: int) -> void:
	_duels.erase(k)
	_shown.erase(k)


func _wear(k: int) -> void:
	if _wounds.has(k):
		guardian_worn.emit(k, _wounds[k])


# Senza guardiano: libera appena dentro restano in pochi; passato il tempo ne torna uno.
func _wait_empty(k: int, sim_delta: float) -> void:
	if _left[k] == INF:
		return
	_left[k] -= sim_delta
	if _inside == k and (_away.has(k) or _armies[k] <= _full[k] * config.guardian_share):
		if _away.has(k):
			guardian_surprised.emit(k)
		_empties.erase(k)
		empties_changed.emit(_empties)
		_states[k] = State.FALLEN
		_left[k] = config.escape_delay
		stronghold_emptied.emit(k)
		guardian_settled.emit(k)
		return
	_empties[k] = _left[k]
	if _left[k] <= 0.0:
		_empties.erase(k)
		_states[k] = State.HOLDING
		told.emit("%s ha un altro guardiano" % config.strongholds[k].display_name, "Il tempo è scaduto", config.strongholds[k].element.color)
		_tell_holding()
	empties_changed.emit(_empties)


# Il Colosso non esce a caccia: chi cerca un guardiano in casa non conta il suo.
func _tell_holding() -> void:
	var indexes: PackedInt32Array = PackedInt32Array()
	for k: int in _states.size():
		if _states[k] == State.HOLDING and not _lords.has(k):
			indexes.append(k)
	holding_changed.emit(indexes)
