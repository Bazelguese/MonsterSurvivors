class_name HordeCastle
extends RefCounted
## Il castello del granchio scultore nell'orda (GaugeData.Fill.CASTLE): chi ci sbatte contro, chi cade lì vicino, l'élite
## che si ferma a guardare la sua statua; e la riga di A Line in the Sand, che fa inciampare chi la passa e stende chi ci
## viene spinto. Il muro è una barriera del combattimento. È un pezzo dell'orda: i segnali sono i suoi.

## Ogni quanto lo stesso nemico conta di nuovo come uno che sbatte.
const AGAIN: float = 4.0
## Quanto vicino alla riga si tiene d'occhio chi c'è.
const LINE_LOOK: float = 1.6
## Verso la riga più piano di così non ci va da sé: ce l'hanno spinto.
const OWN_PACE: float = 0.05

## Com'è adesso il castello di un granchio: lo dice la Squadra.
class Works:
	var stands: bool = false
	var at: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var bumps_each: float = 0.0
	## Vetro: cosa prende chi ci sbatte (null = niente).
	var glass: AttackInfo
	var portrait: PassiveData
	var scraps: PassiveData

var _horde: Horde
var works: Dictionary[int, Works] = {}
var lines: Array[SandLine] = []
var _now: float = 0.0
## Quanti ci hanno sbattuto dall'ultimo piano perso, quanti sono caduti lì vicino, e quando ognuno ha sbattuto.
var _bumps: Dictionary[int, int] = {}
var _fallen: Dictionary[int, int] = {}
var _since: Dictionary[int, float] = {}


func _init(horde: Horde) -> void:
	_horde = horde


func tended(m: int, now: Works) -> void:
	if not now.stands:
		_bumps.erase(m)
		_fallen.erase(m)
	works[m] = now


func dropped(m: int) -> void:
	works.erase(m)
	_bumps.erase(m)
	_fallen.erase(m)


func laid(now: Array[SandLine]) -> void:
	lines = now


## Il nemico i è appena caduto. Materiale di recupero.
func died(i: int) -> void:
	for m: int in works:
		var site: Works = works[m]
		if site.stands and site.scraps != null and _horde._pos[i].distance_to(site.at) <= site.scraps.radius:
			_fallen[m] = _fallen.get(m, 0) + 1


func advance(sim_delta: float) -> void:
	if works.is_empty() and lines.is_empty():
		return
	_now += sim_delta
	for m: int in works.keys():
		if works.has(m) and works[m].stands:
			_guard(m, works[m])
	for line: SandLine in lines:
		_watch(line)


func _guard(m: int, site: Works) -> void:
	if site.scraps != null and _fallen.get(m, 0) >= site.scraps.count:
		_fallen[m] = 0
		_horde.castle_fed.emit(m)
	for i: int in _horde._mixed.around(site.at, site.radius + 0.3):
		if i >= _horde._bar_blocked.size() or not _is_at(i, site.at):
			continue
		var uid: int = _horde._uid[i]
		if _now - _since.get(uid, -AGAIN) < AGAIN:
			continue
		_since[uid] = _now
		_bumps[m] = _bumps.get(m, 0) + 1
		if site.glass != null:
			_horde._thorn_strike(i, site.glass)
	if _bumps.get(m, 0) >= site.bumps_each:
		_bumps[m] = 0
		_since.clear()
		_horde.castle_worn.emit(m)
	if site.portrait == null:
		return
	for i: int in _horde._mixed.around(site.at, site.portrait.radius):
		if _horde._elite_id[i] >= 0:
			_horde._set_hitter(m, null)
			_horde._apply_statuses(i, 0.0, 0.0, site.portrait.seconds, true)
			_horde.statue_seen.emit(m, _horde._pos[i])
			return


# Se il nemico i è fermo contro il castello in at.
func _is_at(i: int, at: Vector2) -> bool:
	var wall: int = _horde._bar_blocked[i]
	return wall >= 0 and wall < _horde._bar_center.size() and _horde._bar_center[wall].is_equal_approx(at)


# Chi ha cambiato lato da un fotogramma all'altro è passato. Da sé perde l'equilibrio; se non ci stava andando ce
# l'hanno spinto, e va a terra.
func _watch(line: SandLine) -> void:
	var along: Vector2 = line.a.direction_to(line.b)
	var across: Vector2 = along.orthogonal()
	var half: float = line.a.distance_to(line.b) * 0.5
	var middle: Vector2 = line.a.lerp(line.b, 0.5)
	var sides: Dictionary[int, float] = {}
	for i: int in _horde._mixed.around(middle, half + LINE_LOOK):
		var rel: Vector2 = _horde._pos[i] - middle
		var side: float = rel.dot(across)
		if absf(side) > LINE_LOOK + _horde._radius[i] or _horde._is_airborne(i):
			continue
		var uid: int = _horde._uid[i]
		var before: float = line.sides.get(uid, 0.0)
		sides[uid] = side if side != 0.0 else before
		if before == 0.0 or before * side >= 0.0 or absf(rel.dot(along)) > half + _horde._radius[i] * 0.5:
			continue
		_trip(i, line, _horde._vel[i].dot(across) * signf(side) <= OWN_PACE)
	line.sides = sides


func _trip(i: int, line: SandLine, pushed: bool) -> void:
	var blow: AttackInfo = line.blow
	_horde._set_hitter(blow.source, blow.technique)
	if _horde._elite_id[i] >= 0:
		_horde._apply_statuses(i, blow.technique.slow_fraction, blow.technique.slow_seconds, 0.0)
	elif pushed:
		_horde._topple(i)
	else:
		_horde._apply_attack_states(i, blow)
	_horde.line_crossed.emit(_horde._pos[i], pushed)


func clear() -> void:
	_bumps.clear()
	_fallen.clear()
	_since.clear()
