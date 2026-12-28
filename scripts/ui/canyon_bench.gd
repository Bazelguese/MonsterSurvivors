extends Node
## Quanto costa il giro dell'orda (Horde._update_enemies) nella partita del canyon, con tanti
## nemici in campo: è il metro dei compiti del passo K4a (docs/PIANO_CANYON.md).
## scenes/tests/test_canyon_bench.tscn, senza schermo e con --fixed-fps 60. Opzioni, dopo --:
##   --count=N       quanti nemici tenere in campo (300; al massimo la capienza dell'orda)
##   --seconds=S     per quanti secondi di gioco si misura (10), dopo 2 di assestamento
##   --lean=0|1      1: il domatore fermo contro il torrente, e i nemici tutti dall'altra riva
##   --ford=N        la folla al guado N (1 = il primo): i nemici sull'altra riva, il domatore fermo
##                   di là, dietro una lingua d'acqua più sottile di una casella delle strade. È
##                   il posto dove la strada costa di più; ha la precedenza su --lean
##   --quit-at-end   alla fine si chiude
## Le righe da confrontare sono due, e l'ultima le mette insieme: domatore fermo, e domatore che
## corre (dopo, quindi anche con la folla più fitta).
## In più, ogni 10 secondi di gioco da quando i nemici sono in campo, e alla fine della misura col
## domatore fermo, la riga MUCCHIO: quanti ne stanno nel quadretto da 1 unità più pieno, e dove.
## E il giro nei primi e negli ultimi 10 secondi della misura col domatore fermo (con meno di 20
## le due finestre si accavallano): dice se una folla ferma costa sempre di più. Per l'obiettivo di
## K4b, 1000 nemici fermi 55 secondi: --seconds=53, che coi 2 di assestamento fanno 55.
## Come misura: spegne il giro dell'orda (set_process) e lo fa lei, a ogni fotogramma, con gli
## stessi passi di Horde._process: l'orologio è attorno al solo _update_enemies, e a parte
## attorno alla fetta di ricerca della strada (_advance_field). Nell'orda non c'è niente per la
## prova; i passi esatti li conta la forma della mappa, che qui è una copia che si segna le
## domande (un decimo di microsecondo ognuna). Le ondate sono staccate: chi cade lo rimpiazza lei.

const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const SETTLE_SECONDS: float = 2.0
const RUN_SEED: int = 20261225
## Contro il torrente: nemici per unità quadrata sull'altra riva, e il posto del domatore
## lontano almeno tanto dal bordo.
const CROWD: float = 1.0
const FROM_BORDER: float = 20.0
## Al guado: quanto ne dista il domatore, e fin dove nascono almeno i nemici.
const FORD_TAMER: float = 12.0
const FORD_REACH: float = 25.0
const PLACE_TRIES: int = 1000
## Alla fine il domatore corre in tondo: così la strada si cerca senza sosta, e si misura la fetta.
const RUN_SECONDS: float = 5.0
const RUN_ROUND: float = 6.0
const RUN_SPEED: float = 6.0
const PILE_EVERY: float = 10.0
const EDGE_SECONDS: float = 10.0

@onready var _horde: Horde = $Main/Horde
@onready var _tamer: Tamer = $Main/Tamer
@onready var _shape := CanyonChecksHorde.Counted.of(_horde.map_shape)

var _count: int = 300
var _seconds: float = 10.0
var _lean: bool = false
var _ford: int = 0
var _driving: bool = false
var _measuring: bool = false
var _clock: float = 0.0
var _dice := RandomNumberGenerator.new()
# Millisecondi di ogni fotogramma misurato: il giro dei nemici, e tutto il resto dell'orda.
var _update_ms := PackedFloat64Array()
var _rest_ms := PackedFloat64Array()
var _slice_ms := PackedFloat64Array()
var _running: bool = false
var _run_from: Vector2
var _run_angle: float = 0.0
# Quanti passi esatti (MapShape.stepped) si sono fatti finché si misurava; gli altri nemici
# pagano una lettura.
var _exact_total: int = 0
var _least_alive: int = 1 << 30
var _born_again: int = 0
# Secondi di gioco da quando i nemici sono in campo, e quando si conta il prossimo mucchio.
var _driven: float = 0.0
var _next_pile: float = PILE_EVERY
# Contro il torrente: un punto della sua mezzeria e il verso dell'altra riva.
var _stream := PackedVector2Array()
var _middle: Vector2
var _across: Vector2


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--count="):
			_count = clampi(arg.trim_prefix("--count=").to_int(), 1, _horde.config.capacity)
		elif arg.begins_with("--seconds="):
			_seconds = maxf(arg.trim_prefix("--seconds=").to_float(), 1.0)
		elif arg.begins_with("--lean="):
			_lean = arg.trim_prefix("--lean=") == "1"
		elif arg.begins_with("--ford="):
			_ford = clampi(arg.trim_prefix("--ford=").to_int(), 0, _shape.fords.size())
	_horde.map_shape = _shape
	seed(RUN_SEED)
	_dice.seed = RUN_SEED
	_run.call_deferred()


func _process(delta: float) -> void:
	_clock += delta
	if not _driving:
		return
	_refill()
	if _running:
		_run_angle += RUN_SPEED / RUN_ROUND * delta
		_horde._tamer_pos = _shape.nearest_free(_run_from + Vector2.from_angle(_run_angle) * RUN_ROUND, false)
	var sliced: int = Time.get_ticks_usec()
	_horde._advance_field()
	var exact_before: int = _shape.exact
	var began: int = Time.get_ticks_usec()
	_horde._update_enemies(delta * _horde._sim_speed)
	var middle: int = Time.get_ticks_usec()
	_horde._update_magnets(delta * _horde._sim_speed)
	_horde._update_burst_view(delta)
	if _horde.radar != null:
		_horde._update_radar(delta)
	var end: int = Time.get_ticks_usec()
	if _measuring:
		_slice_ms.append((began - sliced) / 1000.0)
		_update_ms.append((middle - began) / 1000.0)
		_rest_ms.append((end - middle) / 1000.0)
		_least_alive = mini(_least_alive, _horde._count)
		_exact_total += _shape.exact - exact_before
	# Fuori dall'orologio: contare il mucchio non pesa sulle misure.
	_driven += delta * _horde._sim_speed
	if _driven >= _next_pile:
		_next_pile += PILE_EVERY
		print(_pile_line())


func _run() -> void:
	# Il domatore non cade, nessuna schermata di livello si apre, le ondate non aggiungono nessuno.
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		_unplug(system, [&"enemies_defeated", &"enemies_defeated_by"])
	_unplug(_horde, [&"spawn_requested", &"elite_requested"])
	await _wait(0.1)
	for code: Key in START_KEYS:
		await _key(code)
	if _ford > 0:
		_find_ford()
	elif _lean:
		_find_bank()
	await _wait(0.5)
	_horde.set_process(false)
	_horde._count = 0
	_driving = true
	await _wait(SETTLE_SECONDS)
	_born_again = 0
	var before: int = _across_count()
	_measuring = true
	await _wait(_seconds)
	_measuring = false
	_report(before)
	var still: float = _mean(_update_ms)
	_slice_ms.clear()
	_update_ms.clear()
	_rest_ms.clear()
	_run_from = _horde._tamer_pos
	_running = true
	_measuring = true
	await _wait(RUN_SECONDS)
	_measuring = false
	print("     col domatore che corre, la fetta di strada: %s" % _summary(_slice_ms))
	print("     col domatore che corre, _update_enemies: %s" % _summary(_update_ms))
	print("GIRO DELL'ORDA, %d nemici %s: fermo %.3f ms, che corre %.3f ms" % [_count, _where(), still, _mean(_update_ms)])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit()


# Rimette in campo chi manca, dalla porta dell'orda. Contro il torrente chi nasce va poi
# spostato sull'altra riva.
func _refill() -> void:
	var before: int = _horde._count
	if before >= _count:
		return
	_horde.spawn(_count - before)
	_born_again += _horde._count - before
	if _lean or _ford > 0:
		for i: int in range(before, _horde._count):
			_horde._pos[i] = _across_ford() if _ford > 0 else _other_bank()


# Il punto del torrente più lontano dai guadi (e abbastanza dal bordo): lì il domatore si
# appoggia alla riva.
func _find_bank() -> void:
	var farthest: float = -INF
	for obstacle: MapObstacle in _shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		for i: int in range(1, obstacle.points.size() - 1):
			var p: Vector2 = obstacle.points[i]
			var away: float = INF
			for ford: Vector2 in _shape.fords:
				away = minf(away, p.distance_to(ford))
			if (_shape.is_outside(p) or MapShape.nearest_on(p, _shape.stop_line()).distance_to(p) < FROM_BORDER
					or away <= farthest):
				continue
			farthest = away
			_stream = obstacle.points
			_middle = p
			_across = obstacle.points[i - 1].direction_to(obstacle.points[i + 1]).orthogonal()
	# Il domatore dalla parte della partenza.
	if _crossings(_shape.start, _middle - _across * FROM_BORDER) % 2 == 1:
		_across = -_across
	var at: Vector2 = _shape.reached(_middle - _across * FROM_BORDER * 0.5, _middle, false)
	_put_tamer(at)
	print("Contro il torrente: domatore in %s, il guado più vicino a %.0f" % [at, farthest])


func _put_tamer(at: Vector2) -> void:
	_tamer.global_position = TerrainData.ground(_tamer.terrain, at)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)


# Il posto attorno al guado da cui la linea verso il suo centro passa più acqua, ma meno di una
# casella delle strade.
func _find_ford() -> void:
	_middle = _shape.fords[_ford - 1]
	for obstacle: MapObstacle in _shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			_stream = obstacle.points
	var at := Vector2.INF
	var most: float = 0.0
	var places: Dictionary[Vector2, float] = CanyonChecksHorde.tongues(_shape, _middle, FORD_TAMER)
	for place: Vector2 in places:
		if places[place] > most:
			most = places[place]
			at = place
	if not at.is_finite():
		push_error("Prova del canyon: al guado %d non trovo una lingua d'acqua." % _ford)
		at = _shape.nearest_free(_middle + Vector2.RIGHT * FORD_TAMER, false)
	_put_tamer(at)
	print("Al guado %d: domatore in %s, dietro %.2f d'acqua" % [_ford, at, most])


# Un punto libero a caso oltre il torrente, attorno al guado.
func _across_ford() -> Vector2:
	var reach: float = maxf(FORD_REACH, sqrt(_count / CROWD * 2.0 / PI))
	for k: int in PLACE_TRIES:
		var p: Vector2 = _middle + Vector2.from_angle(_dice.randf_range(0.0, TAU)) * reach * sqrt(_dice.randf())
		if _shape.is_free(p, false) and _crossings(p, _tamer_at()) % 2 == 1:
			return p
	push_error("Prova del canyon: non trovo posto oltre il guado.")
	return _middle


func _tamer_at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# Un punto libero a caso oltre il torrente, in un mezzo cerchio grande quanto serve alla folla.
func _other_bank() -> Vector2:
	var reach: float = sqrt(_count / CROWD * 2.0 / PI)
	for k: int in PLACE_TRIES:
		var p: Vector2 = _middle + _across.rotated(_dice.randf_range(-PI, PI) * 0.5) * reach * sqrt(_dice.randf())
		if _shape.is_free(p, false) and _crossings(p, _middle - _across * FROM_BORDER * 0.5) % 2 == 1:
			return p
	push_error("Prova del canyon: non trovo posto sull'altra riva.")
	return _middle


# Quante volte un tratto attraversa la mezzeria del torrente: dispari = le due rive.
func _crossings(from: Vector2, to: Vector2) -> int:
	var count: int = 0
	for i: int in _stream.size() - 1:
		count += int(Geometry2D.segment_intersects_segment(from, to, _stream[i], _stream[i + 1]) != null)
	return count


# Quanti nemici sono ancora sull'altra riva (0 se il domatore è alla partenza).
func _across_count() -> int:
	var count: int = 0
	for i: int in _horde._count if _lean or _ford > 0 else 0:
		count += _crossings(_horde._pos[i], _horde._tamer_pos) % 2
	return count


func _where() -> String:
	if _ford > 0:
		return "al guado %d" % _ford
	return "contro il torrente" if _lean else "alla partenza"


func _mean(times: PackedFloat64Array) -> float:
	var total: float = 0.0
	for time: float in times:
		total += time
	return total / maxi(1, times.size())


func _report(across_before: int) -> void:
	print("Orda nel canyon, domatore %s: %d nemici chiesti, da %d a %d vivi, %d rinati, %d fotogrammi" % [
			_where(), _count, _least_alive, _horde._count, _born_again, _update_ms.size()])
	print("     velocità del gioco alla fine %.2f; sull'altra riva %d all'inizio della misura e %d alla fine" % [
			_horde._sim_speed, across_before, _across_count()])
	print("     passi esatti: %.1f per fotogramma" % (float(_exact_total) / _update_ms.size()))
	print("     la fetta di strada: %s" % _summary(_slice_ms))
	print("     _update_enemies: %s" % _summary(_update_ms))
	var edge: int = mini(roundi(EDGE_SECONDS * _update_ms.size() / _seconds), _update_ms.size())
	var first: float = _mean(_update_ms.slice(0, edge))
	var last: float = _mean(_update_ms.slice(_update_ms.size() - edge))
	print("     _update_enemies, primi %d fotogrammi %.3f ms, ultimi %d %.3f ms: %+.0f%%" % [edge, first, edge, last, (last / first - 1.0) * 100.0])
	print("     il resto dell'orda: %s" % _summary(_rest_ms))
	print("     %s" % _pile_line())


func _pile_line() -> String:
	var fullest: Vector3i = CanyonChecksCrowd.fullest(_horde)
	return "MUCCHIO a %.0f s: al più %d in un quadretto da 1, in (%d, %d)" % [_driven, fullest.z, fullest.x, fullest.y]


func _summary(times: PackedFloat64Array) -> String:
	var sorted: PackedFloat64Array = times.duplicate()
	sorted.sort()
	return "media %.3f ms, mediana %.3f, 95 su 100 sotto %.3f, il peggiore %.3f" % [_mean(times),
			sorted[sorted.size() / 2], sorted[int((sorted.size() - 1) * 0.95)], sorted[-1]]


func _unplug(node: Node, signals: Array[StringName]) -> void:
	for link: Dictionary in node.get_incoming_connections():
		var from: Signal = link["signal"]
		if from.get_name() in signals:
			from.disconnect(link["callable"])


func _wait(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.05)
