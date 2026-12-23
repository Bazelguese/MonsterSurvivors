class_name ZonesHorde
extends HordeLinks
## L'orda della prova sulla brughiera (docs/PIANO_ZONE.md): ogni nemico può stare
## in una banda (la guarnigione di una roccaforte, una pattuglia, una colonna).
## Una banda nasce nei posti che le dice ZonesWar, sta schierata o marcia finché
## non le si ordina di attaccare, e chi resta troppo lontano dal domatore sparisce
## senza contare come battuto. Dice per ogni banda chi nasce, chi cade e chi torna.

## Sono nati amount nemici della banda.
signal band_born(band: int, amount: int)
## Ne sono caduti amount (battuti dalla squadra), e ne sono spariti amount perché
## lontani: questi non danno esperienza e tornano nel numero.
signal band_lost(band: int, amount: int)
signal band_returned(band: int, amount: int)
## Travolti dalla sella: quanti, e dove.
signal trampled(count: int, center: Vector2)

@export var zones: ZonesConfig

## Di quanto chi viene travolto vola nel verso della corsa, oltre che di lato.
const ALONG: float = 0.9

# Per nemico: la banda (-1 = nessuna) e il suo posto rispetto al centro della banda.
var _band: PackedInt32Array = PackedInt32Array()
var _post: PackedVector2Array = PackedVector2Array()
# La velocità di chi è in volo, travolto (chi è sospeso il ciclo dell'orda lo tiene fermo).
var _toss: PackedVector2Array = PackedVector2Array()
# Per banda: il centro, e se attacca (1) o tiene il suo posto (0).
var _centers: Dictionary[int, Vector2] = {}
var _attacking: Dictionary[int, bool] = {}
# Dove nascono i prossimi, e di che banda sono (mentre si crea un gruppo).
var _spots: PackedVector2Array = PackedVector2Array()
var _spawning: int = -1
var _lost: Dictionary[int, int] = {}


func _ready() -> void:
	super()
	_band.resize(config.capacity)
	_post.resize(config.capacity)
	_toss.resize(config.capacity)
	_guided.resize(config.capacity)
	_guides.resize(config.capacity)


# --- Le bande -------------------------------------------------------------------------

## Da collegare al segnale band_wanted di ZonesWar: nascono tanti nemici quanti
## sono i posti (rispetto al centro della banda), e quello resta il posto di ognuno.
func on_band_wanted(band: int, center: Vector2, posts: PackedVector2Array, element: TypeData, share: float, stage_two_share: float) -> void:
	_centers[band] = center
	if not _attacking.has(band):
		_attacking[band] = false
	_spots = posts.duplicate()
	for k: int in _spots.size():
		_spots[k] += center
	_spawning = band
	var before: int = _count
	_spawn_many(posts.size(), -1, element, share, 1.0, stage_two_share)
	for i: int in range(before, _count):
		_post[i] = _pos[i] - center
	_spawning = -1
	_spots = PackedVector2Array()
	if _count > before:
		band_born.emit(band, _count - before)


## Da collegare al segnale band_ordered: attacca il domatore, o tiene il suo posto.
func on_band_ordered(band: int, attacks: bool) -> void:
	_attacking[band] = attacks


## Da collegare al segnale band_moved: il centro di una banda in marcia.
func on_band_moved(band: int, center: Vector2) -> void:
	_centers[band] = center


## Da collegare al segnale band_merged: chi è di una banda passa a un'altra.
func on_band_merged(from: int, to: int) -> void:
	for i: int in _count:
		if _band[i] == from:
			_band[i] = to
			_post[i] += _centers.get(from, Vector2.ZERO) - _centers.get(to, Vector2.ZERO)
	_attacking.erase(from)


## Quanti vivi ha una banda (per le prove).
func band_alive(band: int) -> int:
	var alive: int = 0
	for i: int in _count:
		if _band[i] == band and _hp[i] > 0.0:
			alive += 1
	return alive


func _random_spawn_offset() -> Vector2:
	if _spots.is_empty():
		return super()
	var spot: Vector2 = _spots[_spots.size() - 1]
	_spots.remove_at(_spots.size() - 1)
	return spot - _tamer_pos


func _m34_spawn(i: int) -> void:
	super(i)
	_band[i] = _spawning
	_toss[i] = Vector2.ZERO
	_guided[i] = 0


func _m34_copy(i: int, from: int) -> void:
	super(i, from)
	_band[i] = _band[from]
	_post[i] = _post[from]
	_toss[i] = _toss[from]
	_guided[i] = _guided[from]
	_guides[i] = _guides[from]


func _count_kill(i: int) -> void:
	if _band[i] >= 0:
		_lost[_band[i]] = int(_lost.get(_band[i], 0)) + 1
	super(i)


func _update_enemies(sim_delta: float) -> void:
	_guide_bands(sim_delta)
	super(sim_delta)
	if not _lost.is_empty():
		var lost: Dictionary[int, int] = _lost
		_lost = {}
		for band: int in lost:
			band_lost.emit(band, lost[band])


# Chi va al suo posto e chi dal domatore; chi è rimasto troppo lontano sparisce.
func _guide_bands(sim_delta: float) -> void:
	var notice: float = zones.notice_distance * zones.notice_distance
	var forget: float = zones.forget_distance * zones.forget_distance
	var returned: Dictionary[int, int] = {}
	for i: int in _count:
		if _toss[i] != Vector2.ZERO:
			if _lift_left[i] > 0.0:
				_pos[i] = _kept_inside(_pos[i] + _toss[i] * sim_delta, _radius[i])
			else:
				_toss[i] = Vector2.ZERO
		var band: int = _band[i]
		if band < 0 or _hp[i] <= 0.0:
			continue
		var far: float = _pos[i].distance_squared_to(_tamer_pos)
		if far > forget:
			# Vita a zero senza passare da _count_kill: esce dagli array e basta.
			_hp[i] = 0.0
			_dead_pending += 1
			returned[band] = int(returned.get(band, 0)) + 1
			continue
		_guided[i] = 0 if _attacking[band] or far < notice else 1
		_guides[i] = _centers[band] + _post[i]
	for band: int in returned:
		band_returned.emit(band, returned[band])


# --- Travolti dalla sella ---------------------------------------------------------------

## Da collegare al segnale trample_requested della sella: i nemici comuni in piedi
## dentro il cerchio prendono il colpo e volano via; ricadendo restano a terra.
func on_trample_requested(center: Vector2, way: Vector2, radius: float, damage: float, source: int) -> void:
	var count: int = 0
	_set_hitter(source, null)
	for i: int in _count:
		if _hp[i] <= 0.0 or _elite_id[i] >= 0 or _state[i] == STATE_DOWNED or _lift_left[i] > 0.0:
			continue
		var reach: float = radius + _radius[i]
		if _pos[i].distance_squared_to(center) > reach * reach:
			continue
		count += 1
		_apply_damage(i, damage, 0, false, 1.0, false)
		if _hp[i] <= 0.0:
			continue
		var away: Vector2 = (_pos[i] - center).normalized() + way * ALONG
		_m33a_on = true
		var seconds: float = randf_range(zones.fling_seconds.x, zones.fling_seconds.y)
		_toss[i] = away.normalized() * randf_range(zones.fling_push.x, zones.fling_push.y) / seconds
		_lift_left[i] = seconds
		_lift_total[i] = seconds
		_lift_rise[i] = seconds * 0.5
		_lift_height[i] = randf_range(zones.fling_height.x, zones.fling_height.y)
		_lift_source[i] = source
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	if count > 0:
		trampled.emit(count, center)
