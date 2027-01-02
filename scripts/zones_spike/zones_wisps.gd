class_name ZonesWisps
extends Node
## I fuochi fatui (docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md, sezione 4): una scia di
## fiammelle che si spegne da dietro, tre bivi con una strada falsa (luci a coppie: sono occhi), e in fondo tre
## creature sane che dormono. Una viene via col domatore, senza prezzo. Quando cominciano lo dice ZonesEvents;
## il disegno è di ZonesWispsView. Parla solo a segnali.

## La scia di adesso (null = non c'è), a ogni fotogramma; e chi dorme in fondo.
signal trail_told(trail: Trail)
signal guests_told(guests: Array[Guest])
## Per ZonesEvents: il domatore è arrivato alla prima fiammella; a che punto è (la prossima luce, quanto resta,
## se si è perso, se è arrivato in fondo); com'è finita.
signal trail_entered
signal progressed(at: Vector2, left: float, strayed: bool, found: bool)
signal trail_ended(won: bool)
## In fondo alla strada falsa, per ZonesWar.
signal crowd_called(at: Vector2, amount: int, from: float)
## La creatura scelta, per il patto: il suo numero e il livello con cui arriva.
signal gift_offered(id: int, kind: EnemyData, offer: PactOfferData)
## Entrata in squadra: compare qui (per la Squadra, come un élite che torna piccolo).
signal companion_came(id: int, at: Vector2, height: float)
## Si può scegliere questa (null = nessuna a portata).
signal prompt_changed(guest: Guest)
signal told(what: String, more: String, color: Color)
signal sound_wanted(sound: SoundData)

enum State { NONE, WAITING, LIT, ARRIVED }

const COLOR: Color = Color(0.5, 0.86, 1.0)
const BAD_COLOR: Color = Color(1.0, 0.36, 0.3)
const GIFT_NAME: String = "Ti ha seguito"
## Il numero che ha per il patto la prima delle creature (gli élite li hanno da zero in su).
const GIFT_ID: int = -50
## Disegnando la scia: quante se ne provano, di quanti gradi può piegare a ogni passo, quanto lontano guarda
## avanti, e quanto deve stare lontana da sé stessa.
const TRIES: int = 14
const BENDS: Array[float] = [0.0, 12.0, -12.0, 24.0, -24.0, 40.0, -40.0]
const WANDER: float = 7.0
const LOOK: float = 24.0
const SELF_CLEAR: float = 18.0
## Quanto alla larga sta da roccaforti in piedi, attività e bordo della mappa.
const PLACE_CLEAR: float = 10.0
const ERRAND_CLEAR: float = 13.0
const EDGE_CLEAR: float = 10.0
## Oltre quanto dalla scia ci si è persi; quanto vicino alla fine della falsa scatta l'imboscata, e da che
## parte di lei in poi si è già dentro.
const LOST: float = 22.0
const SPRUNG: float = 7.0
const INSIDE: float = 0.55
## Quanto vicino alle creature si è arrivati, e da quanti passi avanti si cerca la fiammella più vicina.
const ARRIVES: float = 9.0
const SEARCH: int = 9


## Una strada falsa: da che fiammella parte, le sue luci, se si vede e se è già scattata.
class Branch:
	var fork: int = 0
	var spots: PackedVector2Array = PackedVector2Array()
	var is_shut: bool = false


class Trail:
	var spots: PackedVector2Array = PackedVector2Array()
	var wrong: Array[Branch] = []
	## Da che fiammella è ancora accesa (con la virgola: quella si sta spegnendo), e fin dove se ne vedono.
	var burnt: float = 0.0
	var lit: float = 0.0


## Una che dorme in fondo.
class Guest:
	var id: int = 0
	var kind: EnemyData
	var at: Vector2 = Vector2.ZERO
	var is_taken: bool = false
	var flees: bool = false


@export var config: ZonesConfig
@export var map_shape: MapShape
@export var start_sound: SoundData
@export var spark_sound: SoundData
@export var false_sound: SoundData
@export var found_sound: SoundData

var _state: State = State.NONE
var _trail: Trail
var _guests: Array[Guest] = []
var _clock: float = 0.0
var _seconds: float = 50.0
var _reached: int = 0
var _near: Guest
var _offered: int = 0
var _sim_speed: float = 1.0
var _choosing: bool = false
var _busy: bool = false
var _pact_near: bool = false
var _tamer: Vector2 = Vector2.ZERO
var _squad: Array[MonsterData] = []
var _levels: Dictionary[int, int] = {}
var _field: PackedInt32Array = PackedInt32Array()
var _armies: PackedInt32Array = PackedInt32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _unhandled_input(event: InputEvent) -> void:
	if _near != null and not _choosing and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_offer(_near)


func _process(delta: float) -> void:
	var sim: float = delta * _sim_speed
	if _state == State.NONE or sim <= 0.0:
		return
	_clock += sim
	match _state:
		State.WAITING:
			_trail.lit = minf(_trail.lit + sim * 6.0, config.wisp_starts * 2.0 / config.wisp_step + 1.0)
			progressed.emit(_trail.spots[0], 0.0, false, false)
			if _tamer.distance_to(_trail.spots[0]) < config.wisp_starts:
				_state = State.LIT
				_clock = 0.0
				sound_wanted.emit(start_sound)
				trail_entered.emit()
		State.LIT:
			_follow()
		State.ARRIVED:
			_find_near()
			if _clock >= config.wisp_choose_seconds:
				_end(false)
				return
			progressed.emit(_trail.spots[-1], config.wisp_choose_seconds - _clock, false, true)
	trail_told.emit(_trail)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesEvents: la scia si accende davanti al domatore, e dura seconds secondi da quando la si segue.
func on_wisps_called(seconds: float) -> void:
	_seconds = seconds
	_clock = 0.0
	_reached = 0
	_trail = _trace()
	_guests = _pick_guests()
	_state = State.WAITING
	_tell_guests()
	trail_told.emit(_trail)


## Da ZonesEvents: finito (o lasciato stare), o si va nella tana (at_once).
func on_wisps_over(at_once: bool) -> void:
	if _state == State.NONE and not at_once:
		return
	_state = State.NONE
	_trail = null
	_set_near(null)
	if at_once:
		_guests = []
	else:
		_scatter()
	_tell_guests()
	trail_told.emit(null)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_busy = active


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_armies_changed(armies: PackedInt32Array) -> void:
	_armies = armies


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	_levels[monster] = level


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Dal patto: le sue mosse sono scelte, ed è in squadra. Le altre due si svegliano e scappano.
func on_pact_accepted(id: int, _kind: EnemyData, _offer_made: PactOfferData, _slot: int) -> void:
	for guest: Guest in _guests:
		if guest.id == id:
			guest.is_taken = true
			# Un attimo dopo: prima il mostro nuovo prende il suo posto in squadra.
			companion_came.emit.call_deferred(id, guest.at, 0.0)
			_end(true)
			return


# --- Per le prove e la partita automatica -------------------------------------------------

func state() -> State:
	return _state


func trail() -> Trail:
	return _trail


func guests() -> Array[Guest]:
	return _guests


## Dove conviene correre adesso: un po' avanti lungo la strada giusta.
func next_step() -> Vector2:
	if _state == State.WAITING:
		return _trail.spots[0]
	if _state == State.ARRIVED:
		return _guests[0].at
	return _trail.spots[mini(_reached + 2, _trail.spots.size() - 1)]


# --- La corsa -------------------------------------------------------------------------------

func _follow() -> void:
	var spots: PackedVector2Array = _trail.spots
	var last: int = spots.size() - 1
	# A che fiammella è: la più vicina fra quelle poco più avanti.
	var best: int = _reached
	for k: int in range(_reached, mini(_reached + SEARCH, last) + 1):
		if _tamer.distance_to(spots[k]) < _tamer.distance_to(spots[best]):
			best = k
	var strayed: bool = _tamer.distance_to(spots[best]) > LOST
	if best > _reached and not strayed:
		_reached = best
		sound_wanted.emit(spark_sound)
	_trail.lit = maxf(_trail.lit, minf(_reached + config.wisp_ahead / config.wisp_step, last + 1.0))
	var total: float = _seconds - config.wisp_head
	_trail.burnt = maxf(_clock - config.wisp_head, 0.0) / total * spots.size()
	for branch: Branch in _trail.wrong:
		_watch(branch)
	if _tamer.distance_to(spots[last]) < ARRIVES:
		_arrive()
	elif _trail.burnt >= spots.size():
		_end(false)
	else:
		progressed.emit(spots[mini(_reached + 1, last)], _seconds - _clock, strayed, false)


# Chi entra nella falsa se ne accorge tardi: le luci si chiudono e arrivano.
func _watch(branch: Branch) -> void:
	if branch.is_shut:
		return
	var count: int = branch.spots.size()
	for k: int in count:
		if _tamer.distance_to(branch.spots[k]) < (SPRUNG if k == count - 1 else config.wisp_step) and k >= floori(count * INSIDE):
			branch.is_shut = true
			told.emit("Erano occhi!", "Torna alle fiammelle azzurre: in coppia non ce n'è mai", BAD_COLOR)
			sound_wanted.emit(false_sound)
			crowd_called.emit(_tamer, config.wisp_ambush, config.wisp_ambush_from)
			return
	# Passato il bivio, o spento: non c'è più.
	if _trail.burnt > branch.fork + 1 or _reached > branch.fork + 5:
		branch.is_shut = true


func _arrive() -> void:
	_state = State.ARRIVED
	_clock = 0.0
	_trail.burnt = _trail.spots.size()  # la luce adesso è quella di chi dorme
	for branch: Branch in _trail.wrong:
		branch.is_shut = true
	told.emit("Dormono", "Non sono corrotte: scegline una, viene con te", COLOR)
	sound_wanted.emit(found_sound)


func _end(won: bool) -> void:
	_set_near(null)
	_state = State.NONE
	_trail = null
	_scatter()
	_tell_guests()
	trail_told.emit(null)
	trail_ended.emit(won)


func _scatter() -> void:
	for guest: Guest in _guests:
		guest.flees = not guest.is_taken


func _tell_guests() -> void:
	guests_told.emit(_guests)


func _find_near() -> void:
	var best: Guest = null
	if not _choosing and not _busy and not _pact_near:
		for guest: Guest in _guests:
			var far: float = _tamer.distance_to(guest.at)
			if far <= config.wisp_reach and (best == null or far < _tamer.distance_to(best.at)):
				best = guest
	_set_near(best)


func _set_near(guest: Guest) -> void:
	if guest != _near:
		_near = guest
		prompt_changed.emit(guest)


# Arriva col livello medio di chi è in campo.
func _offer(guest: Guest) -> void:
	var offer: PactOfferData = PactOfferData.new()
	offer.display_name = GIFT_NAME
	offer.effect = PactOfferData.Effect.RECRUIT_LEVEL
	offer.amount = maxi(roundi(mean_level()), 1)
	_set_near(null)
	gift_offered.emit(guest.id, guest.kind, offer)


func mean_level() -> float:
	var sum: float = 0.0
	var count: int = 0
	for monster: int in _levels:
		if not ReserveSystem.is_out(_field, monster):
			sum += _levels[monster]
			count += 1
	return sum / maxi(count, 1)


# --- La strada ------------------------------------------------------------------------------

# La più libera fra quelle provate: gira a caso ma si scansa da roccaforti, attività e bordi, e non torna su
# sé stessa.
func _trace() -> Trail:
	var best: Trail = null
	var least: float = INF
	for n: int in TRIES:
		var made: Trail = Trail.new()
		var fault: float = _walk(made)
		if fault < least:
			least = fault
			best = made
		if least <= 0.0:
			break
	return best


func _walk(made: Trail) -> float:
	var step: float = config.wisp_step
	var many: int = roundi(config.wisp_length / step)
	var way: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
	var at: Vector2 = _tamer + way * config.wisp_from
	var fault: float = _fault(at)
	var bend: float = 0.0
	var forks: PackedInt32Array = PackedInt32Array()
	for share: float in config.wisp_forks:
		forks.append(roundi(share * many))
	made.spots.append(at)
	for k: int in range(1, many + 1):
		if forks.has(k - 1):
			var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
			fault += _add_branch(made, k - 1, at, way.rotated(deg_to_rad(-side * config.wisp_turn.y)), -side)
			way = way.rotated(deg_to_rad(side * config.wisp_turn.x))
			bend = side * 1.5
		else:
			bend = clampf(bend + _rng.randf_range(-WANDER, WANDER) * 0.35, -WANDER, WANDER)
			var best: float = INF
			var picked: Vector2 = way
			for turn: float in BENDS:
				var toward: Vector2 = way.rotated(deg_to_rad(bend + turn))
				var cost: float = _fault(at + toward * step) * 4.0 + _fault(at + toward * LOOK * 0.5) * 2.0 + _fault(at + toward * LOOK) + absf(turn) * 0.004
				if cost < best:
					best = cost
					picked = toward
			way = picked
		at += way * step
		fault += _fault(at)
		# Ogni tanto, che non ripassi dov'è già stata.
		if k % 3 == 0:
			for j: int in range(0, k - 8, 2):
				fault += 1.0 if made.spots[j].distance_to(at) < SELF_CLEAR else 0.0
		made.spots.append(at)
	for branch: Branch in made.wrong:
		for k: int in range(branch.fork + 6, mini(branch.fork + 20, made.spots.size())):
			fault += 1.0 if made.spots[k].distance_to(branch.spots[-1]) < SELF_CLEAR else 0.0
	return fault


func _add_branch(made: Trail, fork: int, from: Vector2, way: Vector2, side: float) -> float:
	var branch: Branch = Branch.new()
	branch.fork = fork
	var fault: float = 0.0
	var at: Vector2 = from
	for k: int in roundi(config.wisp_false / config.wisp_step):
		at += way * config.wisp_step
		way = way.rotated(deg_to_rad(side * 2.0))
		branch.spots.append(at)
		fault += _fault(at)
	made.wrong.append(branch)
	return fault


# Quanto non ci si può passare (0 = libero).
func _fault(at: Vector2) -> float:
	var fault: float = 0.0
	if not config.roam_area().grow(-EDGE_CLEAR).has_point(at) or (map_shape != null and not map_shape.is_free(at, false)):
		fault += 3.0
	for k: int in config.strongholds.size():
		if (k >= _armies.size() or _armies[k] > 0) and config.strongholds[k].depth(at) < PLACE_CLEAR:
			fault += 1.0
	if at.distance_to(config.lair) < config.lair_radius + PLACE_CLEAR:
		fault += 1.0
	for errand: ZonesErrandData in config.errands:
		if errand.at.distance_to(at) < ERRAND_CLEAR:
			fault += 0.5
	return fault


# Tre di linee che non si hanno, di elementi diversi, a semicerchio in fondo alla scia.
func _pick_guests() -> Array[Guest]:
	var kinds: Array[EnemyData] = config.guardians.filter(func(kind: EnemyData) -> bool: return not _squad.has(kind.monster))
	if kinds.size() < config.wisp_guests:
		kinds = config.guardians.duplicate()
	var found: Array[Guest] = []
	var spots: PackedVector2Array = _trail.spots
	var end: Vector2 = spots[-1]
	var way: Vector2 = spots[-2].direction_to(end)
	while found.size() < config.wisp_guests and not kinds.is_empty():
		var kind: EnemyData = kinds[_rng.randi() % kinds.size()]
		var guest: Guest = Guest.new()
		guest.kind = kind
		guest.id = GIFT_ID - _offered
		_offered += 1
		guest.at = end + way * 1.5 + way.orthogonal() * (found.size() - (config.wisp_guests - 1) * 0.5) * config.wisp_guests_apart
		guest.at += way * (1.6 if found.size() != 0 and found.size() != config.wisp_guests - 1 else 0.0)
		if map_shape != null:
			guest.at = map_shape.nearest_free(guest.at, false)
		found.append(guest)
		var others: Array[EnemyData] = kinds.filter(func(other: EnemyData) -> bool: return other.types[0] != kind.types[0])
		kinds = others if not others.is_empty() else kinds.filter(func(other: EnemyData) -> bool: return other != kind)
	return found
