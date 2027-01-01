class_name HordeScrapes
extends RefCounted
## Il chitone nell'orda (GaugeData.Fill.FILINGS): quante scaglie sono state grattate a ognuno e chi è nudo, cioè
## non resiste più a niente. Con lui Get the Ball Rolling (TechniqueData.Effect.ROLL), che rimbalza da un nudo
## all'altro, e Carta vetrata. È un pezzo dell'orda: i segnali sono i suoi.

## Nudo: non resiste a nessun elemento.
const EVERY_ELEMENT: int = 0x7fffffff
## Quanto vicino conta come toccarlo.
const TOUCH: float = 0.15
## La rotolata non dura mai di più, e quanto vicino deve arrivare per passare al prossimo.
const LONGEST: float = 8.0
const THERE: float = 0.15

class Rasp:
	var needs: int = 3
	var elite_needs: int = 10
	var elite_worth: int = 1
	var bonus: float = 0.0

class Roll:
	var source: int = -1
	## Il primo tratto può fare reazione, gli altri no. Chi è già stato preso prende again.
	var attack: AttackInfo
	var later: AttackInfo
	var again: AttackInfo
	var at: Vector2
	var goal: Vector2
	var speed: float = 18.0
	var width: float = 0.75
	var bounces: int = 0
	var reach: float = 0.0
	var time: float = 0.0
	var first: bool = true
	## Chi ha già preso in questo tratto, chi in tutta la rotolata, e verso chi è già rimbalzato.
	var leg: Dictionary[int, bool] = {}
	var struck: Dictionary[int, bool] = {}
	var visited: Dictionary[int, bool] = {}

var _horde: Horde
var _scraped: PackedByteArray = PackedByteArray()
var naked: PackedByteArray = PackedByteArray()
## Chi è stato grattato in questo fotogramma.
var _licked: Dictionary[int, bool] = {}
var _touch_until: PackedFloat32Array = PackedFloat32Array()
## Se in campo c'è, o c'è stato, qualcuno che gratta: se no niente conti.
var on: bool = false
var rasps: Dictionary[int, Rasp] = {}
## Carta vetrata: dove sta chi ce l'ha, e se il domatore gli è vicino.
var sanders: Dictionary[int, PassiveData] = {}
var _spots: Dictionary[int, Vector2] = {}
var _by_tamer: Dictionary[int, bool] = {}
var _rolls: Array[Roll] = []
var _clock: float = 0.0
var _seen: bool = false
## Quanto male fa in più un colpo normale a chi è nudo.
var _bonus: float = 0.0


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_scraped.resize(capacity)
	naked.resize(capacity)
	_touch_until.resize(capacity)


func born(i: int) -> void:
	_scraped[i] = 0
	naked[i] = 0
	_touch_until[i] = -INF


func copied(i: int, last: int) -> void:
	_scraped[i] = _scraped[last]
	naked[i] = naked[last]
	_touch_until[i] = _touch_until[last]


## Il chitone m è in campo: quante scaglie bastano, e quanto vale metterne a nudo uno.
func taught(m: int, needs: int, elite_needs: int, elite_worth: int, bonus: float) -> void:
	var rasp: Rasp = Rasp.new()
	rasp.needs = needs
	rasp.elite_needs = elite_needs
	rasp.elite_worth = elite_worth
	rasp.bonus = bonus
	rasps[m] = rasp
	_bonus = maxf(_bonus, bonus)
	on = true


func forget(m: int) -> void:
	rasps.erase(m)
	_spots.erase(m)
	_by_tamer.erase(m)
	stop(m)


## Quante volte vale il danno sul nemico i.
func taken(i: int) -> float:
	return 1.0 + _bonus if naked[i] == 1 else 1.0


# --- Grattare -----------------------------------------------------------------

## Il colpo attack ha preso il nemico i, che è vivo.
func struck(i: int, attack: AttackInfo) -> void:
	if attack.tick_seconds > 0.0:
		return
	var many: int = attack.scrapes
	if attack.technique != null and attack.can_react:
		many += attack.technique.scrapes
	if many > 0:
		scrape(i, attack.source, many)


## Al nemico i cadono many scaglie, grattate dal mostro m.
func scrape(i: int, m: int, many: int) -> void:
	if naked[i] == 1 or many <= 0 or _horde._hp[i] <= 0.0:
		return
	var elite: bool = _horde._elite_id[i] >= 0
	var rasp: Rasp = rasps.get(m, _any_rasp)
	_scraped[i] = mini(_scraped[i] + many, 255)
	_licked[_horde._uid[i]] = true
	if _scraped[i] < (rasp.elite_needs if elite else rasp.needs):
		return
	naked[i] = 1
	_horde._notes.stripped[i] = EVERY_ELEMENT
	_horde._notes.count(&"STRIPPED", m)
	_bared[m] = _bared.get(m, 0) + (rasp.elite_worth if elite else 1)


## Chi gratta senza essere un chitone (Scratch the Surface in altre mani) fa come il primo stadio.
var _any_rasp: Rasp = Rasp.new()
var _bared: Dictionary[int, int] = {}


## Il chitone m è in at, e se il domatore gli sta vicino.
func placed(m: int, at: Vector2, by_tamer: bool) -> void:
	_spots[m] = at
	_by_tamer[m] = by_tamer


func _sand() -> void:
	for m: int in sanders:
		if not _spots.has(m):
			continue
		var passive: PassiveData = sanders[m]
		var spots: PackedVector2Array = [_spots[m]]
		if _by_tamer.get(m, false):
			spots.append(_horde._tamer_pos)
		for spot: Vector2 in spots:
			for i: int in _horde._mixed.around(spot, BODY + TOUCH):
				if _clock >= _touch_until[i] and _horde._state[i] != Horde.STATE_DOWNED:
					_touch_until[i] = _clock + passive.interval
					scrape(i, m, passive.count)


## Quanto sono larghi lui e il domatore, da cui si conta il tocco.
const BODY: float = 0.6


# --- Get the Ball Rolling -----------------------------------------------------

## Il mostro source parte rotolando da from verso to, poi rimbalza bounces volte.
func start(source: int, attack: AttackInfo, from: Vector2, to: Vector2, width: float, speed: float, bounces: int, reach: float, again: float) -> void:
	stop(source)
	var roll: Roll = Roll.new()
	roll.source = source
	roll.attack = attack
	roll.attack.single_target = true
	roll.later = attack.with_damage(attack.damage)
	roll.later.can_react = false
	roll.later.single_target = true
	roll.later.technique = attack.technique
	roll.again = attack.with_damage(attack.damage * again)
	roll.again.can_react = false
	roll.again.single_target = true
	roll.again.technique = attack.technique
	roll.at = from
	roll.goal = to
	roll.speed = maxf(speed, 1.0)
	roll.width = width * 0.5
	roll.bounces = bounces
	roll.reach = reach
	_rolls.append(roll)


func stop(source: int) -> void:
	_rolls = _rolls.filter(func(roll: Roll) -> bool: return roll.source != source)


func _advance_roll(roll: Roll, sim_delta: float) -> void:
	roll.time += sim_delta
	var from: Vector2 = roll.at
	roll.at = roll.at.move_toward(roll.goal, roll.speed * sim_delta)
	for i: int in _horde._mixed.around((from + roll.at) * 0.5, from.distance_to(roll.at) * 0.5 + roll.width):
		var uid: int = _horde._uid[i]
		if roll.leg.has(uid) or _horde._is_airborne(i) or Geometry2D.get_closest_point_to_segment(_horde._pos[i], from, roll.at).distance_to(_horde._pos[i]) > roll.width + _horde._radius[i]:
			continue
		roll.leg[uid] = true
		var bare: bool = naked[i] == 1
		var hit: AttackInfo = roll.again if roll.struck.has(uid) else roll.attack if roll.first else roll.later
		roll.struck[uid] = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, hit)
		if bare and _index_of(uid) >= 0:
			# Chi è nudo viene travolto.
			_horde._set_hitter(roll.source, hit.technique)
			_horde._topple(_index_of(uid))
			_horde._write_look(_index_of(uid))
	_horde.roll_moved.emit(roll.source, roll.at)
	if roll.at.distance_to(roll.goal) > THERE and roll.time < LONGEST:
		return
	var next: int = _next_naked(roll) if roll.bounces > 0 and roll.time < LONGEST else -1
	if next < 0:
		_rolls.erase(roll)
		_horde.roll_ended.emit(roll.source, roll.at)
		return
	roll.bounces -= 1
	roll.first = false
	roll.leg.clear()
	roll.visited[_horde._uid[next]] = true
	roll.goal = _horde._pos[next]
	_horde.roll_bounced.emit(roll.at)


## Dove finirebbe la rotolata dell'ultimo path.
var path_end: Vector2


## Chi travolgerebbe Get the Ball Rolling da from a to, e quando: [chi, fra quanto, dove], dal primo. Dopo la corsa
## rimbalza dai nudi, come _advance_roll; chi si spoglia per strada non si sa ancora.
func path(from: Vector2, to: Vector2, width: float, speed: float, bounces: int, reach: float) -> Array[Array]:
	var out: Array[Array] = []
	var roll: Roll = Roll.new()
	roll.at = from
	roll.goal = to
	roll.width = width * 0.5
	roll.reach = reach
	var seen: Dictionary[int, bool] = {}
	var time: float = 0.0
	for leg: int in bounces + 1:
		var road: float = roll.at.distance_to(roll.goal)
		var way: Vector2 = roll.at.direction_to(roll.goal)
		for i: int in _horde._mixed.around((roll.at + roll.goal) * 0.5, road * 0.5 + roll.width):
			var along: float = clampf((_horde._pos[i] - roll.at).dot(way), 0.0, road)
			if not seen.has(i) and not _horde._is_airborne(i) and _horde._pos[i].distance_to(roll.at + way * along) <= roll.width + _horde._radius[i]:
				seen[i] = true
				out.append([i, time + along / maxf(speed, 1.0), _horde._pos[i]])
		time += road / maxf(speed, 1.0)
		roll.at = roll.goal
		var next: int = _next_naked(roll) if leg < bounces else -1
		if next < 0:
			break
		roll.visited[_horde._uid[next]] = true
		roll.goal = _horde._pos[next]
	path_end = roll.at
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out


func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


# Il nudo più vicino a cui non è ancora andato.
func _next_naked(roll: Roll) -> int:
	var best: int = -1
	for i: int in _horde._mixed.around(roll.at, roll.reach):
		if naked[i] == 0 or _horde._hp[i] <= 0.0 or roll.visited.has(_horde._uid[i]) or _horde._is_airborne(i):
			continue
		if best < 0 or _horde._pos[i].distance_squared_to(roll.at) < _horde._pos[best].distance_squared_to(roll.at):
			best = i
	return best


# --- Da fuori -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if not on and _rolls.is_empty():
		return
	_clock += sim_delta
	if sim_delta > 0.0:
		if not sanders.is_empty():
			_sand()
		for roll: Roll in _rolls.duplicate():
			_advance_roll(roll, sim_delta)
	var bared: Dictionary[int, int] = _bared
	_bared = {}
	for m: int in bared:
		_horde.filings_gained.emit(m, bared[m])
	_tell()


# Chi ha già perso qualche scaglia: [dove, quanto è alto, che parte ne ha persa (1 = nudo), se ne ha
# persa una adesso].
func _tell() -> void:
	var marks: Array[Array] = []
	for i: int in _horde._count:
		if _scraped[i] == 0 or _horde._hp[i] <= 0.0:
			continue
		var needs: int = _least_needed(_horde._elite_id[i] >= 0)
		marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, 1.0 if naked[i] == 1 else minf(float(_scraped[i]) / needs, 0.99), _licked.has(_horde._uid[i])])
	_licked.clear()
	if _seen or not marks.is_empty():
		_horde.scrapes_told.emit(marks)
	_seen = not marks.is_empty()


func _least_needed(elite: bool) -> int:
	var least: int = _any_rasp.elite_needs if elite else _any_rasp.needs
	for m: int in rasps:
		least = mini(least, rasps[m].elite_needs if elite else rasps[m].needs)
	return maxi(least, 1)


func clear() -> void:
	_scraped.fill(0)
	naked.fill(0)
	_rolls.clear()
	_bared.clear()
