class_name HordeWiles
extends RefCounted
## Chi non fa quello che farebbe, per il sesto gruppo di mostri nuovi: gli ingannati del cuculo, che si
## fermano a imboccarlo; gli abbagliati della lucciola, che vagano a caso; chi va dietro a un richiamo
## (l'uovo nel nido, la falsa luce, lo specchietto per le allodole); e la stanza degli specchi del martin
## pescatore, dove le mosse dei compagni rimbalzano. È un pezzo dell'orda: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Cosa gli succede: niente, imbocca il cuculo, è abbagliato, va a un richiamo, guarda un incontro del grillo
## (Ringside), barcolla (Punch-Drunk), ha abboccato all'esca (Hook, Line and Sinker), è menato per il naso (Lead by
## the Nose).
enum Way { NONE, FOOLED, DAZZLED, BAITED, WATCHING, REELING, HOOKED, LED }
## I richiami, nell'ordine in cui li disegna WileView. PLANT: la testa finta, il fiore e i cactus del diavolo
## spinoso, che si disegnano altrove.
enum Bait { EGG, LIGHT, FEATHER, PLANT }
## Quanto va piano chi è abbagliato, e chi si guarda negli specchi.
const DAZZLED_PACE: float = 0.35
## E chi barcolla; chi va a prendersi il posto per guardare invece si sbriga.
const REELING_PACE: float = 0.7
const WATCHING_PACE: float = 1.6
const HOOKED_PACE: float = 0.3
const LED_PACE: float = 1.4
const MIRROR_PACE: float = 0.4
## Quanto si stringono al secondo verso il centro degli specchi, e quanto vicino si fermano.
const MIRROR_PULL: float = 1.1
const MIRROR_ROOM: float = 0.5
## Ogni quanto un abbagliato cambia strada.
const TURN_EVERY: float = 0.9
## Dopo quanto ci ricasca, se chi l'aveva ingannato non c'è più.
const REST: float = 8.0

class Nest:
	var at: Vector2
	var radius: float = 0.0
	var most: int = 0
	var seconds: float = 0.0
	var rest: float = REST
	var count: int = 0

class Lure:
	var kind: Bait = Bait.EGG
	var owner: int = -1
	var at: Vector2
	var radius: float = 0.0
	var left: float = INF

class Mirrors:
	var at: Vector2
	var radius: float = 0.0
	var left: float = 0.0
	var total: float = 1.0
	var share: float = 0.0
	var source: int = -1
	## Chi ha già visto rimbalzare ogni lancio: numero del lancio -> i suoi nemici.
	var seen: Dictionary[int, Dictionary] = {}

var _horde: Horde
## Vero se in questo fotogramma c'è qualcuno che non fa quello che farebbe.
var on: bool = false
var ways: PackedByteArray = PackedByteArray()
## Dove va, e quanto in fretta (1 = come sempre).
var goals: PackedVector2Array = PackedVector2Array()
var paces: PackedFloat32Array = PackedFloat32Array()
var _left: PackedFloat32Array = PackedFloat32Array()
var _owner: PackedInt32Array = PackedInt32Array()
var _rest_until: PackedFloat32Array = PackedFloat32Array()
## WATCHING: il numero di chi si batte, e quanto è largo il cerchio.
var _star: PackedInt32Array = PackedInt32Array()
var _ring: PackedFloat32Array = PackedFloat32Array()
var nests: Dictionary[int, Nest] = {}
var lures: Array[Lure] = []
var mirrors: Array[Mirrors] = []
## Rapace per finta: chi si sveglia scappa.
var raptors: Dictionary[int, PassiveData] = {}
var _any: bool = false
var _clock: float = 0.0
var _woken: Dictionary[int, int] = {}
var _told: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	ways.resize(capacity)
	goals.resize(capacity)
	paces.resize(capacity)
	_left.resize(capacity)
	_owner.resize(capacity)
	_rest_until.resize(capacity)
	_star.resize(capacity)
	_ring.resize(capacity)


func born(i: int) -> void:
	ways[i] = Way.NONE
	paces[i] = 1.0
	_rest_until[i] = -INF


func copied(i: int, last: int) -> void:
	ways[i] = ways[last]
	goals[i] = goals[last]
	paces[i] = paces[last]
	_left[i] = _left[last]
	_owner[i] = _owner[last]
	_rest_until[i] = _rest_until[last]
	_star[i] = _star[last]
	_ring[i] = _ring[last]


## Fermo per un inganno o abbagliato: un élite così non lancia i suoi colpi.
func stops(i: int) -> bool:
	return ways[i] == Way.FOOLED or ways[i] == Way.DAZZLED or ways[i] == Way.HOOKED


# --- Da fuori -----------------------------------------------------------------

## Il cuculo m è in at: chi gli passa entro radius si ferma a imboccarlo, al più most per volta.
func nest(m: int, at: Vector2, radius: float, most: int, seconds: float, rest: float) -> void:
	if not nests.has(m):
		nests[m] = Nest.new()
	var made: Nest = nests[m]
	made.at = at
	made.radius = radius
	made.most = most
	made.seconds = seconds
	made.rest = rest


func nest_gone(m: int) -> void:
	nests.erase(m)


## Un richiamo: i nemici entro radius ci vanno, finché dura (INF = finché non lo si toglie).
func bait(kind: Bait, owner: int, at: Vector2, radius: float, seconds: float) -> void:
	var made: Lure = Lure.new()
	made.kind = kind
	made.owner = owner
	made.at = at
	made.radius = radius
	made.left = seconds
	lures.append(made)


func bait_gone(kind: Bait, owner: int) -> void:
	lures = lures.filter(func(lure: Lure) -> bool: return lure.kind != kind or lure.owner != owner)


## Il richiamo di quel genere che stava proprio in at non c'è più.
func bait_gone_at(kind: Bait, at: Vector2) -> void:
	lures = lures.filter(func(lure: Lure) -> bool: return lure.kind != kind or lure.at.distance_to(at) > 0.01)


## Il nemico i fa il cerchio attorno a chi ha quel numero, largo ring, e per seconds guarda e basta.
func watch(i: int, star: int, seconds: float, ring: float) -> void:
	ways[i] = Way.WATCHING
	_star[i] = star
	_ring[i] = ring
	_left[i] = seconds
	paces[i] = WATCHING_PACE
	goals[i] = _seat(i, _horde._pos[i])
	_any = true


func stop_watching(i: int) -> void:
	if ways[i] == Way.WATCHING:
		ways[i] = Way.NONE
		paces[i] = 1.0


## Il nemico i barcolla in mezzo agli altri per seconds.
func reel(i: int, m: int, seconds: float) -> void:
	if seconds <= 0.0:
		return
	ways[i] = Way.REELING
	_owner[i] = m
	_left[i] = seconds
	paces[i] = REELING_PACE
	_any = true


## Il nemico i ha abboccato: per seconds resta dov'è e guarda l'esca di m.
func bite(i: int, m: int, seconds: float) -> void:
	if seconds <= 0.0:
		return
	ways[i] = Way.HOOKED
	_owner[i] = m
	_left[i] = seconds
	goals[i] = _horde._pos[i]
	paces[i] = HOOKED_PACE
	_any = true


## Il nemico i è menato per il naso da m: per seconds va in to, e non attacca.
func lead(i: int, m: int, seconds: float, to: Vector2) -> void:
	if seconds <= 0.0:
		return
	ways[i] = Way.LED
	_owner[i] = m
	_left[i] = seconds
	goals[i] = to
	paces[i] = LED_PACE
	_any = true


# Il posto nel cerchio di chi guarda: dalla parte in cui si trova.
func _seat(i: int, fallback: Vector2) -> Vector2:
	var star: int = _horde._uid.find(_star[i])
	if star < 0 or star >= _horde._count or _horde._hp[star] <= 0.0:
		return fallback
	var out: Vector2 = _horde._pos[i] - _horde._pos[star]
	return _horde._pos[star] + (out.normalized() if out.length_squared() > 0.0001 else Vector2.from_angle(_horde._uid[i] * 0.7)) * _ring[i]


## Il cuculo m esce dal guscio in at: chi covava l'uovo lo sta già imboccando.
func hatched(m: int, at: Vector2, seconds: float) -> void:
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and ways[i] == Way.BAITED and _horde._elite_id[i] < 0 and goals[i].distance_to(at) < 0.5:
			_fool(i, m, seconds, false)
	bait_gone(Bait.EGG, m)


## Gli ingannati di m prendono damage al suo posto, e si svegliano (Genitori premurosi).
func sacrifice(m: int, damage: float) -> void:
	_horde._set_hitter(m, null)
	for i: int in range(_horde._count - 1, -1, -1):
		if _horde._hp[i] > 0.0 and ways[i] == Way.FOOLED and _owner[i] == m:
			_horde._apply_damage(i, damage, 0, false, 1.0, false)
			if _horde._hp[i] > 0.0:
				_wake(i)
	_tell_woken()


func raise_mirrors(at: Vector2, radius: float, seconds: float, share: float, source: int) -> void:
	mirrors = mirrors.filter(func(hall: Mirrors) -> bool: return hall.source != source)
	var made: Mirrors = Mirrors.new()
	made.at = at
	made.radius = radius
	made.left = seconds
	made.total = seconds
	made.share = share
	made.source = source
	mirrors.append(made)


# --- I colpi ------------------------------------------------------------------

## Il colpo attack ha preso il nemico i, che è vivo: Big Mouth lo inganna, Spotlight lo abbaglia.
func struck(i: int, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	if move.fool_seconds > 0.0:
		_fool(i, attack.source, (move.fool_elite_seconds if _horde._elite_id[i] >= 0 else move.fool_seconds) * move.affinity_time, true)
	if move.dazzle_seconds > 0.0 and (move.dazzle_elite_every <= 0.0 or _horde._elite_id[i] < 0 or _horde._hopper.blinds(i, move)):
		_dazzle(i, attack.source, (move.dazzle_elite_seconds if _horde._elite_id[i] >= 0 else move.dazzle_seconds) * move.affinity_time, move.is_lit)


## Il colpo di un compagno, che ha appena fatto damage al nemico i, rimbalza se c'è uno specchio.
func mirrored(i: int, attack: AttackInfo, damage: float, attack_bit: int) -> void:
	if attack.launch == 0 or attack.tick_seconds > 0.0 or damage <= 0.0 or attack.source < 0:
		return
	var at: Vector2 = _horde._pos[i]
	for hall: Mirrors in mirrors:
		if hall.source == attack.source or at.distance_to(hall.at) > hall.radius + _horde._radius[i]:
			continue
		var seen: Dictionary = hall.seen.get_or_add(attack.launch, {})
		if seen.has(_horde._uid[i]):
			continue
		seen[_horde._uid[i]] = true
		_horde._apply_damage(i, damage * hall.share, attack_bit, false, attack.downed_multiplier, false)
		_horde.mirror_flashed.emit(at, hall.at, attack.attack_type)
		return


# Il nemico i comincia a imboccare m (loud = con Big Mouth).
func _fool(i: int, m: int, seconds: float, loud: bool) -> void:
	if seconds <= 0.0:
		return
	if ways[i] == Way.FOOLED and _owner[i] == m:
		_left[i] = maxf(_left[i], seconds)
		return
	ways[i] = Way.FOOLED
	_owner[i] = m
	_left[i] = seconds
	goals[i] = nests[m].at if nests.has(m) else _horde._pos[i]
	paces[i] = 1.0
	_any = true
	_horde._notes.count(&"FOOLED", m)
	if loud:
		_horde._notes.count(&"FOOLED_LOUD", m)


func _dazzle(i: int, m: int, seconds: float, lit: bool) -> void:
	if seconds <= 0.0:
		return
	if ways[i] == Way.DAZZLED:
		_left[i] = maxf(_left[i], seconds)
		return
	ways[i] = Way.DAZZLED
	_owner[i] = m
	_left[i] = seconds
	paces[i] = DAZZLED_PACE
	_any = true
	_horde._notes.count(&"DAZZLED", m)
	if lit:
		_horde._notes.count(&"DAZZLED_LIT", m)


## Il nemico i smette di imboccare: per un po' non ci ricasca. Con Rapace per finta scappa.
func _wake(i: int) -> void:
	var m: int = _owner[i]
	ways[i] = Way.NONE
	paces[i] = 1.0
	_rest_until[i] = _clock + (nests[m].rest if nests.has(m) else REST)
	if raptors.has(m):
		_woken[i] = m


# Chi si è svegliato e ha visto il rapace: fuori dal giro, perché il terrore passa dagli stati di tutti.
func _tell_woken() -> void:
	if _woken.is_empty():
		return
	var woken: Dictionary[int, int] = _woken
	_woken = {}
	var scared: Dictionary[int, int] = {}
	for i: int in woken:
		var m: int = woken[i]
		if _horde._hp[i] <= 0.0:
			continue
		var fright: AttackInfo = AttackInfo.new(0.0, null, false)
		fright.leaves_mark = false
		fright.source = m
		fright.terror_seconds = raptors[m].seconds
		_horde._set_hitter(m, null)
		_horde._apply_attack_states(i, fright)
		_horde._write_look(i)
		scared[m] = scared.get(m, 0) + 1
	for m: int in scared:
		_horde.enemies_terrified.emit(scared[m], m)


## Chi sta imboccando m adesso, senza chi è in volo.
func fooled_by(m: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and ways[i] == Way.FOOLED and _owner[i] == m:
			out.append(i)
	return out


## Chi imboccava non lo fa più, senza vedere nessun rapace (Empty Nest: vola via).
func release(i: int) -> void:
	var m: int = _owner[i]
	ways[i] = Way.NONE
	paces[i] = 1.0
	_rest_until[i] = _clock + (nests[m].rest if nests.has(m) else REST)


# --- Il giro ------------------------------------------------------------------

## Prima del giro dell'orda: chi è di chi, dove va, e quanto in fretta.
func advance(sim_delta: float) -> void:
	_clock += sim_delta
	on = _any or not nests.is_empty() or not lures.is_empty() or not mirrors.is_empty()
	if not on:
		if _told:
			_told = false
			ways.fill(Way.NONE)
			_horde.wiles_told.emit([] as Array[Array], lures, mirrors)
		return
	for k: int in range(lures.size() - 1, -1, -1):
		lures[k].left -= sim_delta
		if lures[k].left <= 0.0:
			lures.remove_at(k)
	for k: int in range(mirrors.size() - 1, -1, -1):
		mirrors[k].left -= sim_delta
		if mirrors[k].left <= 0.0:
			mirrors.remove_at(k)
	for m: int in nests:
		nests[m].count = 0
	_any = false
	var marks: Array[Array] = []
	# Prima chi c'è già, così il massimo conta loro; poi chi ci casca adesso.
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0:
			ways[i] = Way.NONE
			continue
		if ways[i] == Way.WATCHING or ways[i] == Way.REELING or ways[i] == Way.HOOKED or ways[i] == Way.LED:
			_left[i] -= sim_delta
			if _left[i] <= 0.0:
				ways[i] = Way.NONE
				paces[i] = 1.0
			elif ways[i] != Way.HOOKED and ways[i] != Way.LED:
				goals[i] = _wander(i) if ways[i] == Way.REELING else _seat(i, _horde._pos[i])
		elif ways[i] == Way.FOOLED or ways[i] == Way.DAZZLED:
			_left[i] -= sim_delta
			if ways[i] == Way.FOOLED:
				if _left[i] <= 0.0 or not nests.has(_owner[i]):
					_wake(i)
				else:
					nests[_owner[i]].count += 1
					goals[i] = nests[_owner[i]].at
			elif _left[i] <= 0.0:
				ways[i] = Way.NONE
				paces[i] = 1.0
			else:
				goals[i] = _wander(i)
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0:
			continue
		if ways[i] == Way.NONE or ways[i] == Way.BAITED:
			ways[i] = Way.NONE
			paces[i] = 1.0
			if _horde._elite_id[i] < 0 and _horde._state[i] != Horde.STATE_DOWNED:
				if not _falls_for(i) and not lures.is_empty():
					_go_to_bait(i)
		if not mirrors.is_empty():
			_look_in_mirrors(i, sim_delta)
		if ways[i] == Way.FOOLED or ways[i] == Way.DAZZLED:
			_any = true
			marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, ways[i]])
		elif ways[i] == Way.REELING:
			_any = true
			marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, Way.DAZZLED])
		elif ways[i] == Way.WATCHING or ways[i] == Way.HOOKED or ways[i] == Way.LED:
			_any = true
	_tell_woken()
	for m: int in nests:
		_horde.nest_told.emit(m, nests[m].count)
	_told = true
	_horde.wiles_told.emit(marks, lures, mirrors)


# Se il nemico i passa accanto a un cuculo che ha ancora posto.
func _falls_for(i: int) -> bool:
	if nests.is_empty() or _clock < _rest_until[i] or _horde._status[i] & (Horde.STATUS_TERROR | Horde.STATUS_CONFUSED) != 0 or _horde._is_airborne(i):
		return false
	for m: int in nests:
		var made: Nest = nests[m]
		if made.count >= made.most or _horde._pos[i].distance_to(made.at) - _horde._radius[i] > made.radius:
			continue
		_fool(i, m, made.seconds, false)
		made.count += 1
		return true
	return false


func _go_to_bait(i: int) -> void:
	var nearest: float = INF
	for lure: Lure in lures:
		var gap: float = _horde._pos[i].distance_to(lure.at)
		if gap - _horde._radius[i] <= lure.radius and gap < nearest:
			nearest = gap
			ways[i] = Way.BAITED
			goals[i] = lure.at


# Dove va un abbagliato: una direzione sua, che cambia ogni tanto.
func _wander(i: int) -> Vector2:
	var step: float = floorf(_clock / TURN_EVERY + (_horde._uid[i] % 97) * 0.13)
	return _horde._pos[i] + Vector2.from_angle(fposmod(sin(step * 12.9898 + (_horde._uid[i] % 1009) * 4.1414) * 43758.5453, TAU)) * 6.0


# Dentro gli specchi si va piano, e ci si stringe verso il centro.
func _look_in_mirrors(i: int, sim_delta: float) -> void:
	for hall: Mirrors in mirrors:
		var gap: float = _horde._pos[i].distance_to(hall.at)
		if gap > hall.radius + _horde._radius[i]:
			continue
		paces[i] = minf(paces[i], MIRROR_PACE)
		if gap > MIRROR_ROOM and _horde._knock[i] == Vector2.ZERO and _horde._pin_left[i] <= 0.0 and not _horde._is_airborne(i):
			var to: Vector2 = _horde._pos[i].move_toward(hall.at, minf(MIRROR_PULL * _horde._effect_share(i) * sim_delta, gap - MIRROR_ROOM))
			_horde._pos[i] = _horde._kept_free(to, _horde._radius[i], _horde._floats(i))
		return


## Quante cose sono, per chi conta le cose della squadra sul campo.
func things() -> int:
	return lures.filter(func(lure: Lure) -> bool: return lure.kind != Bait.PLANT).size() + mirrors.size()


func clear() -> void:
	nests.clear()
	lures.clear()
	mirrors.clear()
	ways.fill(Way.NONE)
	paces.fill(1.0)
	_any = false
