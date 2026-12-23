class_name ZonesWar
extends Node
## Gli eserciti della prova sulla brughiera (docs/PIANO_ZONE.md): ogni roccaforte
## ha un numero che scende solo quando la squadra batte qualcuno. In campo c'è solo
## una parte dell'esercito, e solo se il domatore è vicino: i posti vuoti si
## riempiono dal numero. Pattuglie e colonne sono bande che marciano: le pattuglie
## fanno parte dell'esercito della loro roccaforte, una colonna si aggiunge a quello
## della roccaforte in cui arriva. Chi crea, muove e conta i nemici è ZonesHorde.

## Per l'orda: nascano nemici in questi posti (rispetto al centro della banda);
## attacchino o tengano il posto; il centro di una banda in marcia; due bande unite.
signal band_wanted(band: int, center: Vector2, posts: PackedVector2Array, element: TypeData, share: float, stage_two_share: float)
signal band_ordered(band: int, attacks: bool)
signal band_moved(band: int, center: Vector2)
signal band_merged(from: int, to: int)
## Il numero di ogni esercito, nell'ordine delle roccaforti (0 = libera).
signal armies_changed(armies: PackedInt32Array)
## Si è entrati in una roccaforte ancora nemica, o se ne è usciti.
signal stronghold_entered(index: int)
signal stronghold_left(index: int)
## L'esercito è finito: la roccaforte è libera.
signal stronghold_freed(index: int)
## Il domatore è su terra nemica (dentro una roccaforte non libera).
signal hostile_ground_changed(hostile: bool)
## Una colonna parte dalla tana verso una roccaforte; è arrivata, e quanti erano.
signal column_departed(target: int, size: int)
signal column_arrived(target: int, size: int)
## Le bande in marcia, per la mappa: dove, quanti, e se è una colonna (1) o una pattuglia (0).
signal marchers_changed(centers: PackedVector2Array, sizes: PackedInt32Array, columns: PackedByteArray)

@export var config: ZonesConfig

const FIRST_COLUMN: int = 100
## Quante volte si cerca un posto fuori dallo schermo prima di accontentarsi.
const SPOT_TRIES: int = 14
## Quanto deve stare fuori dallo schermo chi arriva (unità).
const VIEW_MARGIN: float = 2.5
const MARCHERS_EVERY: float = 0.25


## Una banda in marcia.
class March:
	var band: int = 0
	## La roccaforte di casa (pattuglia) o quella dove va (colonna).
	var place: int = 0
	var is_column: bool = false
	var size: int = 0
	var field: int = 0
	var center: Vector2 = Vector2.ZERO
	var angle: float = 0.0
	var attacks: bool = false


var _started: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _view: PackedVector2Array = PackedVector2Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _armies: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _freed: PackedByteArray = PackedByteArray()
var _attacks: PackedByteArray = PackedByteArray()
var _marches: Array[March] = []
var _inside: int = -1
var _refill_left: float = 0.0
var _column_left: float = 0.0
var _next_column: int = FIRST_COLUMN
var _marchers_left: float = 0.0


func _ready() -> void:
	_rng.randomize()
	_column_left = config.column_every
	for place: StrongholdData in config.strongholds:
		_armies.append(place.army)
	_field.resize(_armies.size())
	_freed.resize(_armies.size())
	_attacks.resize(_armies.size())
	for k: int in _armies.size():
		for n: int in config.patrols_per_stronghold:
			var march: March = March.new()
			march.band = _armies.size() + k * config.patrols_per_stronghold + n
			march.place = k
			march.size = mini(config.patrol_size, _armies[k])
			march.angle = TAU * n / config.patrols_per_stronghold + k
			march.center = _on_orbit(march)
			_marches.append(march)
	armies_changed.emit.call_deferred(_armies)


func _process(delta: float) -> void:
	if not _started:
		return
	var sim_delta: float = delta * _sim_speed
	_check_ground()
	_march(sim_delta)
	_column_left -= sim_delta
	if _column_left <= 0.0:
		_column_left += config.column_every
		_send_column()
	_refill_left -= sim_delta
	if _refill_left <= 0.0:
		_refill_left = config.refill_seconds
		for k: int in _armies.size():
			_refill(k)
	_marchers_left -= delta
	if _marchers_left <= 0.0:
		_marchers_left = MARCHERS_EVERY
		_tell_marchers()


# --- Collegamenti -----------------------------------------------------------------------

func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


## Da collegare al segnale ground_view_changed della camera: i rinforzi arrivano da
## dove non si vede.
func on_ground_view_changed(corners: PackedVector2Array) -> void:
	_view = PackedVector2Array()
	for corner: Vector2 in corners:
		_view.append(corner + corner.normalized() * VIEW_MARGIN)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_started = false


func on_boss_requested(_elapsed: float) -> void:
	_started = false


## Dall'orda: quanti sono nati, caduti, o spariti perché lontani, banda per banda.
func on_band_born(band: int, amount: int) -> void:
	_change_field(band, amount)


func on_band_returned(band: int, amount: int) -> void:
	_change_field(band, -amount)


func on_band_lost(band: int, amount: int) -> void:
	_change_field(band, -amount)
	var place: int = band
	var march: March = _march_of(band)
	if march != null:
		march.size -= amount
		if march.size <= 0:
			_marches.erase(march)
		if march.is_column:
			return
		place = march.place
	if place < 0 or place >= _armies.size():
		return
	_armies[place] = maxi(_armies[place] - amount, 0)
	armies_changed.emit(_armies.duplicate())
	if _armies[place] == 0 and _freed[place] == 0:
		_free(place)


## Il numero di un esercito, quanti dei suoi sono in campo, quante roccaforti
## libere (per le prove e per chi deve saperlo una volta sola).
func army(index: int) -> int:
	return _armies[index]


func in_field(index: int) -> int:
	return _field[index]


func freed_count() -> int:
	return _freed.count(1)


func marches() -> Array[March]:
	return _marches


## Solo per le prove: cambia un esercito, o manda subito una colonna.
func debug_set_army(index: int, amount: int) -> void:
	_armies[index] = amount
	armies_changed.emit(_armies.duplicate())


func debug_send_column() -> void:
	_send_column()


# --- Roccaforti ---------------------------------------------------------------------------

func _check_ground() -> void:
	var now: int = -1
	for k: int in _armies.size():
		var place: StrongholdData = config.strongholds[k]
		var far: float = _tamer.distance_to(place.center)
		if _freed[k] == 0 and far <= place.radius:
			now = k
		if _freed[k] == 0 and _attacks[k] == 0 and far <= place.radius:
			_attacks[k] = 1
			band_ordered.emit(k, true)
			_call_patrols(k)
		elif _attacks[k] == 1 and far > place.radius + config.chase_beyond:
			_attacks[k] = 0
			band_ordered.emit(k, false)
	if now == _inside:
		return
	var before: int = _inside
	_inside = now
	if before >= 0:
		stronghold_left.emit(before)
	if now >= 0:
		stronghold_entered.emit(now)
	if (before >= 0) != (now >= 0):
		hostile_ground_changed.emit(now >= 0)


# Entrati: le pattuglie di quel luogo tornano a difenderlo.
func _call_patrols(place: int) -> void:
	for march: March in _marches.duplicate():
		if march.is_column or march.place != place:
			continue
		if march.field > 0:
			_field[place] += march.field
			band_merged.emit(march.band, place)
		_marches.erase(march)


func _free(place: int) -> void:
	_freed[place] = 1
	stronghold_freed.emit(place)
	_check_ground()


# Riempie i posti vuoti attorno a una roccaforte, se il domatore è vicino.
func _refill(k: int) -> void:
	var place: StrongholdData = config.strongholds[k]
	if _freed[k] == 1 or _tamer.distance_to(place.center) > place.radius + config.wake_distance:
		return
	var ready: int = _armies[k] - _field[k]
	for march: March in _marches:
		if march.place == k and not march.is_column:
			ready -= march.size
	var missing: int = mini(mini(ready, place.field - _field[k]), config.max_alive - _alive())
	if missing <= 0:
		return
	var posts: PackedVector2Array = PackedVector2Array()
	if _field[k] == 0 and _attacks[k] == 0:
		# Tutti insieme, mentre si è ancora lontani: una parte aspetta davanti.
		var front: float = (_tamer - place.center).angle()
		var spread: float = deg_to_rad(config.front_degrees)
		for n: int in missing:
			if n < missing * config.front_share:
				posts.append(Vector2.from_angle(front + _rng.randf_range(-spread, spread)) * place.radius * _rng.randf_range(0.6, 0.96))
			else:
				posts.append(_somewhere(place.radius * 0.95))
	else:
		for n: int in mini(missing, config.refill_amount):
			posts.append(_hidden_post(place))
	band_wanted.emit(k, place.center, posts, place.element, config.element_share, _stage_two())


# Un punto a caso dentro un cerchio, distribuito in modo uguale.
func _somewhere(radius: float) -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * radius


# Un posto della roccaforte che non si vede; se non se ne trovano, il più lontano.
func _hidden_post(place: StrongholdData) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var best_far: float = -1.0
	for n: int in SPOT_TRIES:
		var post: Vector2 = _somewhere(place.radius + 4.0)
		var from_tamer: Vector2 = place.center + post - _tamer
		if _view.size() < 3 or not Geometry2D.is_point_in_polygon(from_tamer, _view):
			return post
		if from_tamer.length() > best_far:
			best_far = from_tamer.length()
			best = post
	return best


func _stage_two() -> float:
	return minf(config.stage_two_start + config.stage_two_per_freed * freed_count(), config.stage_two_max)


func _alive() -> int:
	var total: int = 0
	for amount: int in _field:
		total += amount
	for march: March in _marches:
		total += march.field
	return total


func _change_field(band: int, amount: int) -> void:
	var march: March = _march_of(band)
	if march != null:
		march.field += amount
	elif band >= 0 and band < _field.size():
		_field[band] += amount


# --- Pattuglie e colonne --------------------------------------------------------------------

func _march_of(band: int) -> March:
	for march: March in _marches:
		if march.band == band:
			return march
	return null


func _on_orbit(march: March) -> Vector2:
	return config.strongholds[march.place].center + Vector2.from_angle(march.angle) * config.patrol_orbit


func _march(sim_delta: float) -> void:
	for march: March in _marches.duplicate():
		var far: float = march.center.distance_to(_tamer)
		if march.field > 0 and not march.attacks and far < config.band_notice:
			march.attacks = true
			band_ordered.emit(march.band, true)
		elif march.attacks and (far > config.band_give_up or march.field == 0):
			march.attacks = false
			band_ordered.emit(march.band, false)
		if march.attacks:
			continue  # combatte: il gruppo non va avanti
		if march.is_column:
			_move_column(march, sim_delta)
		else:
			march.angle += config.march_speed * sim_delta / config.patrol_orbit
			march.center = _on_orbit(march)
		if march.field > 0:
			band_moved.emit(march.band, march.center)
		elif far < config.band_wake and _marches.has(march):
			_wake(march)


func _move_column(march: March, sim_delta: float) -> void:
	if _freed[march.place] == 1:
		march.place = _nearest_standing(march.center)
		if march.place < 0:
			# Non c'è più niente da difendere: la colonna si scioglie.
			_marches.erase(march)
			band_ordered.emit(march.band, true)
			return
	var place: StrongholdData = config.strongholds[march.place]
	march.center = march.center.move_toward(place.center, config.march_speed * sim_delta)
	if march.center.distance_to(place.center) > place.radius * 0.6:
		return
	_marches.erase(march)
	_armies[march.place] += march.size
	if march.field > 0:
		_field[march.place] += march.field
		band_merged.emit(march.band, march.place)
	armies_changed.emit(_armies.duplicate())
	column_arrived.emit(march.place, march.size)


# Una banda compare tutta insieme, ancora lontana.
func _wake(march: March) -> void:
	var amount: int = mini(march.size, config.max_alive - _alive())
	if amount <= 0:
		return
	var place: StrongholdData = config.strongholds[march.place]
	var way: Vector2 = march.center.direction_to(place.center) if march.is_column else Vector2.from_angle(march.angle + PI * 0.5)
	var posts: PackedVector2Array = PackedVector2Array()
	for n: int in amount:
		if march.is_column:
			var across: float = _rng.randf_range(-config.column_spread.x, config.column_spread.x)
			var along: float = _rng.randf_range(-config.column_spread.y, config.column_spread.y)
			posts.append(way * along + way.orthogonal() * across)
		else:
			posts.append(_somewhere(config.patrol_spread))
	band_wanted.emit(march.band, march.center, posts, place.element, config.element_share, _stage_two())


func _send_column() -> void:
	var target: int = _nearest_standing(config.lair)
	if target < 0:
		return
	var march: March = March.new()
	march.band = _next_column
	_next_column += 1
	march.place = target
	march.is_column = true
	march.size = config.column_size
	march.center = config.lair
	_marches.append(march)
	column_departed.emit(target, march.size)


func _nearest_standing(from: Vector2) -> int:
	var best: int = -1
	for k: int in _armies.size():
		if _freed[k] == 0 and (best < 0 or from.distance_to(config.strongholds[k].center) < from.distance_to(config.strongholds[best].center)):
			best = k
	return best


func _tell_marchers() -> void:
	var centers: PackedVector2Array = PackedVector2Array()
	var sizes: PackedInt32Array = PackedInt32Array()
	var columns: PackedByteArray = PackedByteArray()
	for march: March in _marches:
		centers.append(march.center)
		sizes.append(march.size)
		columns.append(1 if march.is_column else 0)
	marchers_changed.emit(centers, sizes, columns)
