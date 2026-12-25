class_name ZonesTrail
extends Node
## La scia di fiori (docs/PIANO_STRADA.md, sezione 5): al galoppo, ogni tanto, una fila di fiori
## sani spunta davanti e piega verso un'attività vicina. Ogni fiore dà un po' di Focus. I fiori
## li tiene Pickups; qui si decide quando e dove.

signal flower_wanted(spot: Vector2, focus: float, seconds: float, petals: Color, heart: Color)

@export var config: ZonesConfig
@export var arena: ArenaConfig

## Più vicino di così a una roccaforte nemica, o fuori dal bordo, un fiore non spunta.
const CLEAR: float = 6.0
const EDGE: float = 6.0

var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.ZERO
var _full: bool = false
var _busy: bool = false
var _escaping: int = 0
var _freed: PackedByteArray = PackedByteArray()
var _spots: PackedVector2Array = PackedVector2Array()
var _done: PackedByteArray = PackedByteArray()
var _fits: PackedByteArray = PackedByteArray()
var _shown: Dictionary[int, bool] = {}  # attività a cui una scia ha già portato
var _wait: float = 0.0
var _galloped: float = 0.0


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if sim_delta <= 0.0 or _freed.is_empty():
		return
	_wait = maxf(_wait - sim_delta, 0.0)
	_galloped = _galloped + sim_delta if _full else 0.0
	if _wait > 0.0 or _galloped < config.trail_gallop or _busy or _escaping > 0:
		return
	var errand: int = _best()
	if errand >= 0:
		_sow(errand)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_freed.resize(config.strongholds.size())
	_freed.fill(0)
	_shown.clear()
	_wait = config.trail_first


func on_tamer_position_changed(at: Vector3) -> void:
	var now: Vector2 = Vector2(at.x, at.z)
	if now.distance_to(_tamer) > 0.01:
		_way = (_way * 0.9 + _tamer.direction_to(now) * 0.1).normalized() if _way != Vector2.ZERO else _tamer.direction_to(now)
	_tamer = now


func on_momentum_changed(share: float) -> void:
	_full = share >= config.full_momentum


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da ZonesErrands e ZonesPassages: dove sono le attività, quali sono finite, quali passaggi la
## squadra sa fare.
func on_spots_changed(spots: PackedVector2Array) -> void:
	_spots = spots


func on_states_changed(done: PackedByteArray) -> void:
	_done = done


func on_fits_changed(fits: PackedByteArray) -> void:
	_fits = fits


func on_event_changed(active: bool) -> void:
	_busy = active


func on_stronghold_freed(index: int) -> void:
	_freed[index] = 1
	_escaping = 0  # chi scappava da prima non conta più


func on_stronghold_retaken(index: int, _size: int) -> void:
	_freed[index] = 0


## I fuggiaschi corrono: si insegue loro, niente fiori finché non sono fermati o arrivati.
func on_fugitives_left(targets: PackedInt32Array, _each: int) -> void:
	_escaping = targets.size()


func on_fugitives_stopped(_target: int) -> void:
	_escaping = maxi(_escaping - 1, 0)


func on_alarm_raised(_target: int, _amount: int) -> void:
	_escaping = maxi(_escaping - 1, 0)


func on_arena_entered(_index: int) -> void:
	_wait = INF


# --- Dove porta ---------------------------------------------------------------------------

# L'attività ancora da fare più "davanti", alla distanza giusta (-1 = nessuna).
func _best() -> int:
	var best: int = -1
	var straight: float = cos(deg_to_rad(config.trail_degrees))
	for k: int in mini(_spots.size(), _done.size()):
		if _done[k] == 1 or _shown.has(k) or (config.errands[k].passage != null and (k >= _fits.size() or _fits[k] == 0)):
			continue
		var far: float = _tamer.distance_to(_spots[k])
		if far < config.trail_reach.x or far > config.trail_reach.y:
			continue
		var ahead: float = _way.dot(_tamer.direction_to(_spots[k]))
		if ahead > straight and not flowers(_tamer, _way, _spots[k]).is_empty():
			straight = ahead
			best = k
	return best


func _sow(errand: int) -> void:
	_shown[errand] = true
	_wait = config.trail_every
	for spot: Vector2 in flowers(_tamer, _way, _spots[errand]):
		flower_wanted.emit(spot, config.trail_focus, config.trail_seconds, config.trail_petals, Color.WHITE)


## I posti dei fiori: una curva che parte dritta davanti e finisce all'attività. Vuoto se passa da
## terra nemica o fuori dalla mappa.
func flowers(from: Vector2, way: Vector2, to: Vector2) -> PackedVector2Array:
	var far: float = from.distance_to(to)
	var bend: Vector2 = from + way * far * 0.5
	var spots: PackedVector2Array = PackedVector2Array()
	var count: int = clampi(roundi((far - config.trail_ahead) / config.trail_step), 3, config.trail_most)
	for n: int in count:
		var t: float = lerpf(config.trail_ahead / far, 1.0 - config.trail_stop / far, float(n) / (count - 1))
		var spot: Vector2 = from.lerp(bend, t).lerp(bend.lerp(to, t), t)
		if maxf(absf(spot.x), absf(spot.y)) > arena.size * 0.5 - EDGE:
			return PackedVector2Array()
		for k: int in _freed.size():
			if _freed[k] == 0 and config.strongholds[k].depth(spot) < CLEAR:
				return PackedVector2Array()
		spots.append(spot)
	return spots
