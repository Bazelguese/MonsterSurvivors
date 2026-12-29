extends Node
## Controlli del passo K3a di docs/PIANO_CANYON.md: le domande sugli ostacoli dentro la
## mappa (MapShape: is_free, nearest_free, stepped, reached, shot_end), rifatte qui a forza
## bruta, e quelle sul bordo, che con l'indice dei pezzi rispondono come prima. In più il
## pavimento dell'occhio (eye_floor_at), del passo K3b, e le domande svelte per l'orda, del
## passo K4a: i segni della griglia (blocks) e la griglia delle strade (routes).
## scenes/tests/test_map_obstacles.tscn, anche senza schermo. Con -- --quit-at-end si
## chiude da sola.

## Quanti sono i controlli: se uno script si interrompe a metà, ne mancano.
const EXPECTED_CHECKS: int = 74
const SHAPE: String = "res://data/maps/canyon_shape.tres"
const RULE_POINTS: int = 20000
const BLOCKED_POINTS: int = 2000
const K2_POINTS: int = 5000
## Quanto si guarda oltre il riquadro della linea su cui ci si ferma.
const AROUND: float = 12.0
## Ogni quanto si guarda, sull'anello attorno a un punto non libero.
const RING_STEP: float = 0.25
const WAYS: int = 8
const FAR: float = 200.0
const STEP: float = 0.1
## "Contro" un ostacolo o il bordo: c'è un punto non libero a tanto.
const AGAINST: float = 0.01
## Le prove attorno al torrente stanno lontane da guadi e bocche di tanto.
const STREAM_ROOM: float = 12.0
## Da quanto lontano, oltre la riva, si va verso l'acqua o verso una roccia.
const RUN_UP: float = 3.0
const PUSH: float = 6.0
const NEAR: float = 0.005
const DENSER: int = 8
const DENSER_WAVE: float = 0.002
const TIMES: int = 5
const TIMED_POINTS: int = 2000
const PROJECTILE: String = "res://data/config/projectile.tres"
const MOST_SLOWER: float = 2.0
## Il pavimento dell'occhio si legge fino a tanto oltre il terreno.
const PAST_EDGE: float = 5.0
## Le tabelle della forma sono a 16 bit: due letture della stessa quota differiscono al più di tanto.
const ROUNDING: float = 0.002
## I segni della griglia: su quanti punti si guardano, e da quanto lontano da ogni ostacolo una
## cella non può più essere segnata.
const MARK_POINTS: int = 100000
const MARK_REACH: float = 0.75
const MARK_SEED: int = 20261225
## Quante caselle della griglia delle strade devono dire come is_free al loro centro, almeno.
const ROUTES_ALIKE: float = 0.99
## Gli spigoli vivi (passo K4b) si trovano guardando un anello largo SPIKE_RING attorno a ogni
## punto dell'orlo: su un orlo dritto ne è chiusa metà, e uno spigolo se ne scosta di SPIKE_TURN.
const SPIKE_EVERY: float = 0.1
const SPIKE_RING: float = 0.15
const SPIKE_SPOTS: int = 36
const SPIKE_TURN: float = 0.08
## Due trovati più vicini di così sono lo stesso.
const SPIKE_APART: float = 0.5
const SPIKE_STEPS: int = 200
const SPIKE_STEP: float = 0.18
const SPIKE_REACH: float = 0.4
const SPIKE_MORE: float = 0.01
const SPIKE_SEED: int = 20261228
## I passi lontani dagli spigoli, e l'impronta di dove portavano prima della correzione: presa dal
## ramo principale a 62c8fafd, con questa stessa prova. Dipende dalla mappa: se si risforna
## con altri ostacoli si rifà sul codice di prima (il controllo scrive quella che trova).
const FAR_STEPS: int = 120000
const FAR_ROOM: float = 1.0
const FAR_LONGEST: float = 1.2
const FAR_BEFORE: String = "3d44cf64d2a6103594c35fc366ec970d30f392d672f76c110e3943be37a9305b"

## La strada corta (ShortPath, passo K4b): i numeri con cui la chiedono le creature evocate, quante
## coppie di punti attorno a ogni roccia, quanto lontani dal suo orlo, e a che passo si percorre.
const SUMMONS: SummonsConfig = preload("res://data/config/summons.tres")
const PATH_PAIRS: int = 40
const PATH_ROOM: Vector2 = Vector2(0.0, 3.0)
const PATH_STEP: float = 0.1
const PATH_SEED: int = 20261229
## Un passo è fermo se ne resta meno di questa parte.
const PATH_STOPPED: float = 0.5
## Da un guado più lontano di così (di sbieco) la zona in cui si cerca non lo contiene.
const PATH_NO_FORD: float = 24.0

var _shape: MapShape
var _line: PackedVector2Array
var _checks: int = 0
var _failures: int = 0
## Gli orli di dove si può stare e i loro spigoli vivi: per chi cammina, e per chi fluttua.
var _rims: Array[PackedVector2Array] = []
var _spikes: Array[PackedVector2Array] = []


func _ready() -> void:
	_shape = load(SHAPE) as MapShape
	_line = _shape.stop_line()
	_rule()
	_places()
	_nearest()
	_corners()
	_eight_ways()
	_along_bank()
	_fords()
	_find_spikes()
	_near_spikes()
	_far_from_spikes()
	_round_fords()
	_reached()
	_shots()
	_lone_rock()
	_no_numbers()
	_without_grid()
	_eye_floor()
	_no_eye_floor()
	_marks()
	_no_marks()
	_routes()
	_no_routes()
	_short_paths()
	_same_as_before("il contorno del canyon")
	_cost()
	# Lo stesso con un bordo di pochi lati lunghi, dove una casella ne tocca quasi tutti.
	var square := MapObstacle.new()
	square.kind = MapObstacle.Kind.BORDER
	square.closed = true
	square.radius = 1.0
	square.points = PackedVector2Array([Vector2(-20.0, -20.0), Vector2(25.0, -15.0), Vector2(5.0, 0.0), Vector2(18.0, 22.0), Vector2(-20.0, 20.0)])
	_shape = MapShape.new()
	_shape.rect = Rect2(-50.0, -50.0, 100.0, 100.0)
	_shape.cell = 0.5
	_shape.obstacles = [square]
	_line = _shape.stop_line()
	_same_as_before("un bordo di %d lati" % (_line.size() - 1))
	if _failures == 0 and _checks == EXPECTED_CHECKS:
		print("Ostacoli della mappa: tutto come previsto (%d controlli)." % _checks)
	elif _failures == 0:
		print("Ostacoli della mappa: non va: fatti %d controlli su %d." % [_checks, EXPECTED_CHECKS])
	else:
		print("Ostacoli della mappa: %d controlli, %d falliti." % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 and _checks == EXPECTED_CHECKS else 1)


# ---------------------------------------------------------------------------
# I controlli


func _rule() -> void:
	for floats: bool in [false, true]:
		var wrong: int = 0
		var free: int = 0
		var points: PackedVector2Array = _grid(_shape.bounds().grow(AROUND), RULE_POINTS)
		for p: Vector2 in points:
			var wanted: bool = _free_by_hand(_shape, p, floats)
			free += int(wanted)
			wrong += int(_shape.is_free(p, floats) != wanted)
		_check("is_free (%s) come la regola rifatta a mano: %d punti, %d liberi, %d diversi" % [
				_who(floats), points.size(), free, wrong],
				wrong == 0 and points.size() >= RULE_POINTS and free > 0 and free < points.size())


func _places() -> void:
	var fords: int = 0
	for ford: Vector2 in _shape.fords:
		fords += int(_shape.is_free(ford, false) and _shape.is_free(ford, true))
	_check("al centro di ogni guado si sta (%d su %d)" % [fords, _shape.fords.size()],
			fords == _shape.fords.size() and fords > 0)
	var wet: int = 0
	var wrong: int = 0
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.WATER):
		for p: Vector2 in _along(obstacle.points, 1.0):
			if not _is_in_line(p) or _from_fords(p) <= _shape.ford_width * 0.5:
				continue
			wet += 1
			wrong += int(_shape.is_free(p, false) or not _shape.is_free(p, true))
	_check("in mezzo all'acqua sta solo chi fluttua (%d punti, %d sbagliati)" % [wet, wrong], wet > 0 and wrong == 0)
	var stones: int = 0
	wrong = 0
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.ROCK):
		for p: Vector2 in _along(obstacle.points, 0.5):
			stones += 1
			wrong += int(_shape.is_free(p, false) or _shape.is_free(p, true))
	_check("dentro le rocce non sta nessuno (%d punti, %d sbagliati)" % [stones, wrong], stones > 0 and wrong == 0)
	# Chi si è fermato sul bordo ci sta: le domande sul bordo restituiscono quei punti.
	var on_line: int = 0
	wrong = 0
	for p: Vector2 in _along(_line, 1.0):
		on_line += 1
		wrong += int(not _shape.is_free(_shape.nearest_inside(p + (p - _shape.start).normalized() * 0.3), true))
	_check("sulla linea del bordo si sta (%d punti, %d sbagliati)" % [on_line, wrong], on_line > 0 and wrong == 0)


func _nearest() -> void:
	for floats: bool in [false, true]:
		var blocked := PackedVector2Array()
		var moved: int = 0
		for p: Vector2 in _grid(_shape.bounds().grow(AROUND), RULE_POINTS):
			if not _shape.is_free(p, floats):
				blocked.append(p)
			else:
				moved += int(_shape.nearest_free(p, floats) != p)
		var picked := PackedVector2Array()
		for i: int in mini(BLOCKED_POINTS, blocked.size()):
			picked.append(blocked[i * blocked.size() / mini(BLOCKED_POINTS, blocked.size())])
		_check_nearest("punti non liberi", picked, floats)
		_check("nearest_free (%s): un punto libero torna sé stesso (%d spostati)" % [_who(floats), moved], moved == 0)


# I posti scomodi: gli spigoli dei guadi, le bocche del torrente, il fondo della parete.
func _corners() -> void:
	var fords := PackedVector2Array()
	for ford: Vector2 in _shape.fords:
		for i: int in 180:
			for off: float in [0.0005, 0.02, 0.1, 0.3, 1.0]:
				fords.append(ford + Vector2.from_angle(TAU * i / 180.0) * (_shape.ford_width * 0.5 + off))
	var mouths := PackedVector2Array()
	var deep := PackedVector2Array()
	var edge: PackedVector2Array = _along(_line, 0.25)
	for k: int in edge.size():
		var p: Vector2 = edge[k]
		var bank: float = _to_water(p) - _shape.water_room
		var out: Vector2 = (_shape.nearest_inside(p) - _nearest_in(_line, p, 6.0)).normalized()
		if absf(bank) < 0.5:
			for i: int in 12:
				for far: float in [0.02, 0.4, 1.5]:
					mouths.append(p + Vector2.from_angle(TAU * i / 12.0) * far)
		if k % 4 == 0:
			deep.append(p + out * 25.0)
	for corner: Vector2 in [_shape.rect.position, _shape.rect.end, _shape.rect.position - Vector2.ONE * FAR]:
		deep.append(corner)
	for floats: bool in [false, true]:
		_check_nearest("bocche del torrente", _blocked(mouths, floats), floats)
		_check_nearest("fondo della parete", _blocked(deep, floats), floats)
	_check_nearest("spigoli dei guadi", _blocked(fords, false), false)


func _eight_ways() -> void:
	for floats: bool in [false, true]:
		var steps: int = 0
		var inside: int = 0
		var loose: int = 0
		var backwards: int = 0
		for way: int in WAYS:
			var toward := Vector2.from_angle(TAU * way / WAYS)
			var at: Vector2 = _shape.start
			for i: int in roundi(FAR / STEP):
				var next: Vector2 = _shape.stepped(at, at + toward * STEP, floats)
				steps += 1
				inside += int(not _free_by_hand(_shape, next, floats))
				backwards += int((next - at).dot(toward) < -MapShape.ON_LINE * 2.0)
				at = next
			loose += int(not _is_against(at, floats))
			# E in un passo solo.
			var once: Vector2 = _shape.stepped(_shape.start, _shape.start + toward * FAR, floats)
			inside += int(not _free_by_hand(_shape, once, floats))
			loose += int(not _is_against(once, floats))
		_check("stepped (%s) negli otto versi: %d passi, %d finiti in un punto non libero, %d all'indietro, %d arrivi non contro qualcosa" % [
				_who(floats), steps, inside, backwards, loose], inside == 0 and loose == 0 and backwards == 0)


func _along_bank() -> void:
	var tries: int = 0
	var stuck: int = 0
	var crossed: int = 0
	var least: float = INF
	for place: Transform2D in _bank_places():
		var bank: Vector2 = place.origin
		var along: Vector2 = place.x
		var to_water: Vector2 = place.y
		tries += 1
		var at: Vector2 = _shape.nearest_free(bank, false)
		var from: Vector2 = at
		for i: int in roundi(PUSH / STEP):
			at = _shape.stepped(at, at + (along + to_water).normalized() * STEP, false)
		least = minf(least, (at - from).dot(along))
		stuck += int((at - from).dot(along) < PUSH * 0.35)
		# Dritto contro l'acqua, a passi piccoli e in uno solo lungo: mai dall'altra parte.
		var other: Vector2 = bank + to_water * (_to_water_radius() * 2.0 + RUN_UP * 2.0)
		at = from
		for i: int in roundi(from.distance_to(other) / STEP):
			at = _shape.stepped(at, at + to_water * STEP, false)
			crossed += int(_is_across(from, at))
		crossed += int(_is_across(from, _shape.stepped(from, other, false)))
	_check("di sbieco contro la riva si va avanti lungo la riva (%d prove su %.0f unità di spinta, %d piantate, la più corta %.2f)" % [
			tries, PUSH, stuck, least], tries > 0 and stuck == 0)
	_check("dritto contro l'acqua non si passa mai (%d prove, %d passati)" % [tries, crossed], tries > 0 and crossed == 0)


func _fords() -> void:
	var tries: int = 0
	var missed: int = 0
	for ford: Vector2 in _shape.fords:
		var across: Vector2 = _stream_way(ford).orthogonal()
		for side: float in [-1.0, 1.0]:
			var from: Vector2 = ford + across * side * (_to_water_radius() + RUN_UP)
			var to: Vector2 = ford - across * side * (_to_water_radius() + RUN_UP)
			tries += 1
			var at: Vector2 = from
			for goal: Vector2 in [ford, to]:
				for i: int in ceili(from.distance_to(to) / STEP):
					at = _shape.stepped(at, at.move_toward(goal, STEP), false)
			missed += int(at.distance_to(to) > NEAR or _shape.stepped(from, to, false).distance_to(to) > NEAR
					or _shape.reached(from, to, false) != to)
	_check("dai guadi si passa da una riva all'altra (%d traversate, %d fallite)" % [tries, missed], tries > 0 and missed == 0)


func _find_spikes() -> void:
	for floats: bool in [false, true]:
		_rims.append(_rim(floats))
		_spikes.append(_spikes_of(_rims[-1], floats))


# Accanto a uno spigolo un passo corto non diventa lungo: l'angolo non si taglia. Per chi fluttua il
# difetto non c'è mai stato (l'acqua non lo ferma, e ai guadi non ha spigoli): quel controllo non si è
# mai visto rosso, e sta solo a guardia che non compaia.
func _near_spikes() -> void:
	for floats: bool in [false, true]:
		var dice := RandomNumberGenerator.new()
		dice.seed = SPIKE_SEED
		var longest: float = 0.0
		var at_longest := Vector2.ZERO
		var too_long: int = 0
		var inside: int = 0
		var bad_spikes: int = 0
		var spikes: PackedVector2Array = _spikes[int(floats)]
		for spike: Vector2 in spikes:
			var before: int = too_long
			for i: int in SPIKE_STEPS:
				var near: Vector2 = spike + Vector2.from_angle(dice.randf() * TAU) * dice.randf() * SPIKE_REACH
				var from: Vector2 = _shape.nearest_free(near, floats)
				var to: Vector2 = _shape.stepped(from, from + Vector2.from_angle(dice.randf() * TAU) * SPIKE_STEP, floats)
				inside += int(not _free_by_hand(_shape, to, floats))
				var moved: float = from.distance_to(to)
				too_long += int(moved > SPIKE_STEP + SPIKE_MORE)
				if moved > longest:
					longest = moved
					at_longest = from
			bad_spikes += int(too_long > before)
		_check("stepped (%s) accanto a %d spigoli vivi: su %d passi da %.2f, %d più lunghi di %.2f (accanto a %d spigoli), il più lungo %.3f da %s; %d finiti dove non si può" % [
				_who(floats), spikes.size(), spikes.size() * SPIKE_STEPS, SPIKE_STEP, too_long, SPIKE_STEP + SPIKE_MORE,
				bad_spikes, longest, at_longest, inside], spikes.size() > 0 and too_long == 0 and inside == 0)


# Lontano dagli spigoli stepped porta dove portava prima, bit per bit. Metà dei passi parte
# accanto a un orlo, dove si scivola.
func _far_from_spikes() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = SPIKE_SEED
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	var area: Rect2 = _shape.bounds().grow(1.0)
	var steps: int = 0
	var slides: int = 0
	var different: int = 0
	while steps < FAR_STEPS:
		var floats: bool = steps % 2 == 1
		var rim: PackedVector2Array = _rims[int(floats)]
		var spikes: PackedVector2Array = _spikes[int(floats)]
		var p := Vector2(dice.randf_range(area.position.x, area.end.x), dice.randf_range(area.position.y, area.end.y))
		if steps % 4 < 2:
			p = rim[dice.randi_range(0, rim.size() - 1)] + Vector2.from_angle(dice.randf() * TAU) * dice.randf() * SPIKE_REACH
		var from: Vector2 = _shape.nearest_free(p, floats)
		var to: Vector2 = from + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.01, FAR_LONGEST)
		var is_near: bool = false
		for spike: Vector2 in spikes:
			if Geometry2D.get_closest_point_to_segment(spike, from, to).distance_to(spike) <= FAR_ROOM:
				is_near = true
				break
		if is_near:
			continue
		steps += 1
		var now: Vector2 = _shape.stepped(from, to, floats)
		slides += int(now != to)
		different += int(now != _stepped_before(from, to, floats))
		sum.update(var_to_bytes(now))
	var found: String = sum.finish().hex_encode()
	_check("stepped a più di %.0f da ogni spigolo porta dove portava prima: %d passi, %d non liberi, %d diversi, impronta %s" % [
			FAR_ROOM, steps, slides, different, found], different == 0 and slides > 0 and found == FAR_BEFORE)


# Chi va verso un guado spingendo di sbieco contro la riva gira lo spigolo ed entra: non ci si
# pianta.
func _round_fords() -> void:
	var tries: int = 0
	var stuck: int = 0
	for ford: Vector2 in _shape.fords:
		var along: Vector2 = _stream_way(ford)
		for side: float in [-1.0, 1.0]:
			for back: float in [-1.0, 1.0]:
				for step: float in [0.04, STEP, SPIKE_STEP]:
					var start: Vector2 = ford + along * back * (_shape.ford_width * 0.5 + RUN_UP) + along.orthogonal() * side * (_to_water_radius() + 0.1)
					var at: Vector2 = _shape.nearest_free(start, false)
					tries += 1
					for i: int in ceili(at.distance_to(ford) * 3.0 / step):
						at = _shape.stepped(at, at.move_toward(ford, step), false)
					stuck += int(at.distance_to(ford) > NEAR)
	_check("di sbieco contro la riva si gira lo spigolo ed entra nel guado (%d prove, %d piantate)" % [tries, stuck],
			tries > 0 and stuck == 0)


func _reached() -> void:
	for floats: bool in [false, true]:
		var tries: int = 0
		var worst: float = 0.0
		var wrong: int = 0
		for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.ROCK):
			for i: int in obstacle.points.size() - 1:
				var middle: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
				var across: Vector2 = (obstacle.points[i + 1] - obstacle.points[i]).normalized().orthogonal()
				for side: float in [-1.0, 1.0]:
					var from: Vector2 = middle + across * side * (obstacle.radius + _shape.rock_room + RUN_UP)
					var end: Vector2 = _shape.reached(from, middle - across * side * 10.0, floats)
					tries += 1
					worst = maxf(worst, absf(_distance(end, obstacle.points) - obstacle.radius - _shape.rock_room))
					wrong += int(not _is_clear(from, end, floats) or not _is_against(end, floats))
		_check("reached (%s) si ferma davanti alle rocce (%d tratti, a %.4f dalla stanza al più, %d sbagliati)" % [
				_who(floats), tries, worst, wrong], tries > 0 and worst <= _shape.cell * 0.5 and wrong == 0)
		# Tratti qualunque, dai punti liberi: fin dove si arriva è libero, e se ci si ferma c'è un perché.
		tries = 0
		wrong = 0
		var whole: int = 0
		var spots: PackedVector2Array = _grid(_shape.bounds(), 300)
		for i: int in spots.size():
			if not _shape.is_free(spots[i], floats):
				continue
			var to: Vector2 = spots[i] + Vector2.from_angle(i * 2.4) * (4.0 + i % 30)
			var end: Vector2 = _shape.reached(spots[i], to, floats)
			tries += 1
			whole += int(end == to)
			wrong += int(not _is_clear(spots[i], end, floats) or (end != to and not _is_against(end, floats))
					or (end != to and _is_clear(spots[i], to, floats)))
		_check("reached (%s) su %d tratti qualunque: %d interi, %d sbagliati" % [_who(floats), tries, whole, wrong],
				whole > 0 and whole < tries and wrong == 0)
	var over: int = 0
	var places: Array[Transform2D] = _bank_places()
	var stopped: int = 0
	for place: Transform2D in places:
		var to: Vector2 = place.origin + place.y * (_to_water_radius() * 2.0 + RUN_UP * 2.0)
		over += int(_shape.reached(place.origin, to, true) == to)
		var end: Vector2 = _shape.reached(place.origin, to, false)
		stopped += int(absf(_to_water(end) - _shape.water_room) <= _shape.cell * 0.5 and not _is_across(place.origin, end))
	_check("sopra l'acqua chi fluttua passa intero (%d su %d), chi cammina si ferma alla riva (%d)" % [over, places.size(), stopped],
			over == places.size() and stopped == places.size() and over > 0)


func _shots() -> void:
	var tries: int = 0
	var worst: float = 0.0
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.ROCK):
		var middle: Vector2 = (obstacle.points[0] + obstacle.points[1]) * 0.5
		for way: int in WAYS:
			var toward := Vector2.from_angle(TAU * way / WAYS)
			var end: Vector2 = _shape.shot_end(middle - toward * 7.0, middle + toward * 7.0)
			tries += 1
			worst = maxf(worst, absf(_distance(end, obstacle.points) - obstacle.radius))
	_check("shot_end si ferma sulla forma nuda delle rocce (%d tiri, a %.4f al più)" % [tries, worst], tries > 0 and worst <= NEAR)
	var over: int = 0
	var places: Array[Transform2D] = _bank_places()
	for place: Transform2D in places:
		var to: Vector2 = place.origin + place.y * (_to_water_radius() * 2.0 + RUN_UP * 2.0)
		over += int(_shape.shot_end(place.origin, to) == to)
	_check("i tiri passano sopra l'acqua (%d su %d)" % [over, places.size()], over == places.size() and over > 0)
	tries = 0
	worst = 0.0
	for p: Vector2 in _along(_line, 5.0):
		var from: Vector2 = p.move_toward(_shape.start, 2.0)
		if not _is_in_line(from):
			continue
		var end: Vector2 = _shape.shot_end(from, p + (p - _shape.start).normalized() * 30.0)
		tries += 1
		worst = maxf(worst, _distance(end, _line))
	_check("oltre il bordo i tiri si fermano sulla linea (%d tiri, a %.4f al più)" % [tries, worst], tries > 0 and worst <= NEAR)
	var stone: Vector2 = _of_kind(MapObstacle.Kind.ROCK)[0].points[0]
	_check("un tiro che nasce già nella roccia non parte", _shape.shot_end(stone, _shape.start) == stone)


# Una roccia sola e nessun bordo: la roccia vale, le domande sul bordo lasciano passare.
func _lone_rock() -> void:
	var rock := MapObstacle.new()
	rock.points = PackedVector2Array([Vector2(10.0, 0.0), Vector2(12.0, 0.0)])
	rock.radius = 1.0
	rock.stops_shots = true
	var lone := MapShape.new()
	lone.rect = Rect2(-50.0, -50.0, 100.0, 100.0)
	lone.field = lone.rect
	lone.cell = 0.5
	lone.rock_room = 1.0
	lone.obstacles = [rock]
	var inside := Vector2(10.5, 0.3)
	var out: Vector2 = lone.nearest_free(inside, false)
	var stop: Vector2 = lone.reached(Vector2.ZERO, Vector2(20.0, 0.0), false)
	var shot: Vector2 = lone.shot_end(Vector2.ZERO, Vector2(20.0, 0.0))
	_check("senza bordo la roccia vale (%s, %s, %s)" % [out, stop, shot], not lone.is_free(inside, true)
			and lone.is_free(out, false) and out.distance_to(Vector2(10.5, 2.0)) <= NEAR
			and stop.distance_to(Vector2(8.0, 0.0)) <= NEAR and shot.distance_to(Vector2(9.0, 0.0)) <= NEAR)
	var away := Vector2(400.0, -300.0)
	_check("senza bordo non c'è linea, e fuori dalla roccia si va dove si vuole", lone.stop_line().is_empty()
			and lone.nearest_inside(inside) == inside and lone.nearest_inside(away) == away
			and lone.walked(Vector2.ZERO, away) == away and lone.is_free(away, false)
			and lone.stepped(Vector2.ZERO, Vector2(-30.0, 7.0), false).distance_to(Vector2(-30.0, 7.0)) <= NEAR)
	# Al centro di un masso tondo ogni parte è uguale: se ne sceglie una libera.
	rock.points = PackedVector2Array([Vector2(3.0, 3.0)])
	var round_rock: MapShape = lone.duplicate()
	var side: Vector2 = round_rock.nearest_free(Vector2(3.0, 3.0), false)
	_check("dal centro di un masso tondo si esce (%s)" % side, round_rock.is_free(side, false)
			and absf(side.distance_to(Vector2(3.0, 3.0)) - 2.0) <= NEAR)
	# Un muro sottile e senza stanza: nemmeno un passo lungo lo scavalca.
	var wall := MapObstacle.new()
	wall.points = PackedVector2Array([Vector2(5.0, -20.0), Vector2(5.0, 20.0)])
	wall.radius = 0.05
	lone.rock_room = 0.0
	lone.obstacles = [wall]
	var thin: MapShape = lone.duplicate()
	var small := Vector2.ZERO
	for i: int in 300:
		small = thin.stepped(small, small + Vector2(0.1, 0.001), true)
	var long: Vector2 = thin.stepped(Vector2.ZERO, Vector2(20.0, 0.2), true)
	_check("un muro sottile non si scavalca (a passi piccoli %s, in uno lungo %s)" % [small, long],
			small.x < 5.0 and small.x > 4.9 and long.x < 5.0 and long.x > 4.9)
	var empty := MapShape.new()
	empty.cell = 0.5
	_check("una mappa senza niente lascia passare tutto", empty.is_free(away, false) and empty.nearest_free(away, false) == away
			and empty.reached(Vector2.ZERO, away, false) == away and empty.shot_end(Vector2.ZERO, away) == away)


func _no_numbers() -> void:
	var wrong: int = 0
	for p: Vector2 in [Vector2(NAN, 0.0), Vector2(0.0, NAN), Vector2(INF, 0.0), Vector2(0.0, -INF)]:
		for floats: bool in [false, true]:
			wrong += int(_shape.is_free(p, floats) or not _shape.is_free(_shape.nearest_free(p, floats), floats)
					or not _shape.is_free(_shape.stepped(_shape.start, p, floats), floats)
					or not _shape.is_free(_shape.stepped(p, _shape.start, floats), floats)
					or not _shape.is_free(_shape.reached(_shape.start, p, floats), floats))
	_check("un punto senza numero non è libero e non porta fuori nessuno (%d sbagliati)" % wrong, wrong == 0)


# Una mappa fatta a mano, senza griglia (cell = 0): stepped va avanti lo stesso.
func _without_grid() -> void:
	var rock := MapObstacle.new()
	rock.kind = MapObstacle.Kind.ROCK
	rock.points = PackedVector2Array([Vector2(10.0, 0.0)])
	rock.radius = 1.0
	var lone := MapShape.new()
	lone.rock_room = 1.0
	lone.obstacles = [rock]
	var straight: Vector2 = lone.stepped(Vector2.ZERO, Vector2(20.0, 0.0), false)
	_check("senza griglia la roccia ferma (%s)" % straight, lone.is_free(straight, false)
			and straight.distance_to(Vector2(8.0, 0.0)) <= NEAR)
	var at := Vector2.ZERO
	var aside: Vector2 = Vector2(1.0, 0.15).normalized() * STEP
	var inside: int = 0
	for i: int in 200:
		at = lone.stepped(at, at + aside, false)
		inside += int(not lone.is_free(at, false))
	var once: Vector2 = lone.stepped(Vector2.ZERO, aside * 200.0, false)
	_check("senza griglia di sbieco si scivola lungo la roccia (a passi %s, in uno %s, %d dentro)" % [at, once, inside],
			inside == 0 and at.x > 11.0 and lone.is_free(once, false) and once.x > 11.0)
	var plain := MapShape.new()
	var wrong: int = 0
	for pair: PackedVector2Array in [[Vector2.ZERO, Vector2(3.0, 4.0)], [Vector2(-7.3, 2.1), Vector2(400.7, -300.3)],
			[Vector2(1000.1, 0.3), Vector2(0.7, 0.9)]]:
		for floats: bool in [false, true]:
			wrong += int(plain.stepped(pair[0], pair[1], floats) != pair[1])
	_check("una mappa vuota e senza griglia porta dove si chiede (%d sbagliati)" % wrong, wrong == 0)
	# Solo un bordo: nessuno spessore da cui prendere il pezzo, si fa un passo solo.
	var border := MapObstacle.new()
	border.kind = MapObstacle.Kind.BORDER
	border.closed = true
	border.radius = 1.0
	border.points = PackedVector2Array([Vector2(-20.0, -20.0), Vector2(20.0, -20.0), Vector2(20.0, 20.0), Vector2(-20.0, 20.0)])
	var fenced := MapShape.new()
	fenced.obstacles = [border]
	var near: Vector2 = fenced.stepped(Vector2.ZERO, Vector2(5.0, 3.0), false)
	var far: Vector2 = fenced.stepped(Vector2.ZERO, Vector2(50.0, 3.0), false)
	_check("senza griglia e col solo bordo si resta dentro (%s, %s)" % [near, far], near == Vector2(5.0, 3.0)
			and fenced.is_free(far, false) and far.distance_to(Vector2(19.0, 3.0)) <= NEAR)


# Le domande sul bordo danno gli stessi risultati di prima dell'indice, bit per bit.
func _same_as_before(what: String) -> void:
	var inputs: PackedVector2Array = _grid(_shape.bounds().grow(AROUND), K2_POINTS)
	for p: Vector2 in _along(_line, 2.0):
		inputs.append_array([p, _shape.nearest_inside(p + Vector2(0.4, 0.3)), p + (p - _shape.start) * 2.0])
	inputs.append_array([_shape.rect.position, _shape.rect.end * 3.0, Vector2(INF, 0.0), Vector2(0.0, -INF)])
	var near: int = 0
	var walks: int = 0
	var cuts: int = 0
	for i: int in inputs.size():
		var p: Vector2 = inputs[i]
		# A volte un passo, a volte un colpo, a volte da una parte all'altra del campo.
		var to: Vector2 = p + Vector2.from_angle(i * 2.4) * [0.1, 0.7, 6.0, 20.0, 60.0][i % 5]
		near += int(not _is_same(_shape.nearest_inside(p), _nearest_inside_before(p)))
		walks += int(not _is_same(_shape.walked(p, to), _walked_before(p, to)))
		cuts += int(not _is_same(_shape.clipped(p, to), _clipped_before(p, to)))
	_check("%s risponde come prima dell'indice su %d ingressi (diversi: nearest_inside %d, walked %d, clipped %d)" % [
			what, inputs.size(), near, walks, cuts], near + walks + cuts == 0 and inputs.size() >= K2_POINTS and not _line.is_empty())


func _cost() -> void:
	var denser: MapShape = _denser()
	var began: int = Time.get_ticks_usec()
	denser.nearest_free(denser.rect.position, false)
	var fresh: MapShape = _shape.duplicate()
	fresh.stop_line()
	var middle: int = Time.get_ticks_usec()
	fresh.nearest_free(fresh.rect.position, false)
	print("     indice costruito in %.1f ms (contorno infittito, %d punti: %.1f ms)" % [
			(Time.get_ticks_usec() - middle) / 1000.0, denser.stop_line().size(), (middle - began) / 1000.0])
	_check("il contorno infittito ha almeno %d volte i punti (%d e %d)" % [DENSER, _line.size(), denser.stop_line().size()],
			denser.stop_line().size() >= _line.size() * DENSER)
	# Chi sta sulla linea e spinge verso fuori: ogni passo finisce oltre.
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	for i: int in TIMED_POINTS:
		var p: Vector2 = _shape.nearest_free(_line[i % (_line.size() - 1)].lerp(_line[i % (_line.size() - 1) + 1], fposmod(i * 0.618, 1.0)), false)
		from.append(p)
		to.append(p + (p - _shape.start).normalized() * 0.4)
	var before: float = _timed(func(i: int) -> void: _walked_before(from[i], to[i]))
	for question: String in ["walked", "stepped"]:
		var now: float = _timed(_asks(_shape, question, from, to))
		var dense: float = _timed(_asks(denser, question, from, to))
		print("     %s oltre la linea: %.1f us (walked senza indice %.1f us)" % [question, now, before])
		_check("%s: col contorno infittito %.1f us invece di %.1f (al più %.0f volte)" % [question, dense, now, MOST_SLOWER],
				dense <= now * MOST_SLOWER)
	_cost_of_horde_questions(from, to)


# Quanto costano le domande che farà l'orda. Si stampa e basta: dipende dalla macchina.
func _cost_of_horde_questions(on_line: PackedVector2Array, beyond: PackedVector2Array) -> void:
	# Passi liberi in campo aperto, e passi contro la riva del torrente.
	var open_from := PackedVector2Array()
	var open_to := PackedVector2Array()
	var bank_from := PackedVector2Array()
	var bank_to := PackedVector2Array()
	var banks: Array[Transform2D] = _bank_places()
	for i: int in TIMED_POINTS:
		var way := Vector2.from_angle(i * 2.4)
		open_from.append(_shape.start + way * (i % 20) * 0.1)
		open_to.append(open_from[i] + way * 0.04)
		var place: Transform2D = banks[i % banks.size()]
		var bank: Vector2 = place.origin + place.y * (_to_water(place.origin) - _shape.water_room)
		bank_from.append(_shape.nearest_free(bank, false))
		bank_to.append(bank_from[i] + (place.x + place.y).normalized() * 0.04)
	var idle: float = _timed(func(_i: int) -> void: pass)
	print("     giro a vuoto della misura: %.2f us, già tolto dai numeri qui sotto" % idle)
	for asked: Array in [["libero, in campo aperto", open_from, open_to], ["contro la riva", bank_from, bank_to],
			["oltre la linea del bordo", on_line, beyond]]:
		var from: PackedVector2Array = asked[1]
		var to: PackedVector2Array = asked[2]
		var step: float = _timed(func(i: int) -> void: _shape.stepped(from[i], to[i], false)) - idle
		var read: float = _timed(func(i: int) -> void: _shape.blocks(to[i], false)) - idle
		print("     passo %s: stepped %.2f us, blocks %.2f us" % [asked[0], step, read])
	_cost_of_shots(on_line, idle)


# Quanto costa chiedere dove si ferma un proiettile (shot_end), su tiri lunghi quanto la gittata, e
# quanto costerebbe leggere prima i segni lungo tutta la strada. Si stampa e basta.
func _cost_of_shots(on_line: PackedVector2Array, idle: float) -> void:
	var length: float = (load(PROJECTILE) as ProjectileConfig).attack_range
	var rocks: Array[MapObstacle] = _shape.obstacles.filter(func(obstacle: MapObstacle) -> bool:
		return obstacle.kind == MapObstacle.Kind.ROCK)
	# [da dove, verso dove]: in ogni gruppo le direzioni girano tutto attorno.
	var places: Dictionary[String, Array] = {"in campo aperto": [], "accanto a una roccia": [], "lungo il bordo": []}
	for i: int in TIMED_POINTS:
		var way := Vector2.from_angle(i * 2.4)
		var rock: MapObstacle = rocks[i % rocks.size()]
		places["in campo aperto"].append(_shape.start + way * (i % 20) * 0.1)
		places["accanto a una roccia"].append(_shape.nearest_free(rock.points[i % rock.points.size()] + way * rock.radius, false))
		places["lungo il bordo"].append(on_line[i])
	for title: String in places:
		var from := PackedVector2Array(places[title])
		var to := PackedVector2Array()
		var stopped: int = 0
		for i: int in TIMED_POINTS:
			to.append(from[i] + Vector2.from_angle(i * 1.7) * length)
			stopped += int(_shape.shot_end(from[i], to[i]) != to[i])
		var exact: float = _timed(func(i: int) -> void: _shape.shot_end(from[i], to[i])) - idle
		var read: float = _timed(func(i: int) -> void: _is_marked_free(from[i], to[i])) - idle
		print("     tiro lungo %.0f %s: shot_end %.2f us (%d%% fermati), i segni lungo la strada %.2f us"
				% [length, title, exact, stopped * 100 / TIMED_POINTS, read])


# Vero se per i segni della griglia si può stare in ogni punto della strada.
func _is_marked_free(from: Vector2, to: Vector2) -> bool:
	var pieces: int = ceili(from.distance_to(to) / _shape.cell)
	for i: int in pieces + 1:
		if _shape.blocks(from.lerp(to, float(i) / pieces), true):
			return false
	return true


# ---------------------------------------------------------------------------
# Le domande sul bordo com'erano prima dell'indice (passo K2).


func _nearest_inside_before(p: Vector2) -> Vector2:
	if _line.is_empty() or _is_within_before(p, _line):
		return p
	return MapShape.nearest_on(p, _line)


func _walked_before(from: Vector2, to: Vector2) -> Vector2:
	if _line.is_empty():
		return to
	var step: Vector2 = to - from
	if step.is_zero_approx() or not step.is_finite():
		return _nearest_inside_before(from)
	var pieces: int = ceili(step.length() / _shape.cell)
	var at: Vector2 = from
	for i: int in pieces:
		at = _nearest_inside_before(at + step / pieces)
	return at


func _clipped_before(from: Vector2, to: Vector2) -> Vector2:
	if _line.is_empty():
		return to
	var start: Vector2 = _nearest_inside_before(from)
	var length: float = start.distance_to(to)
	var marks := PackedFloat32Array([length])
	for i: int in _line.size() - 1:
		var hit: Variant = Geometry2D.segment_intersects_segment(start, to, _line[i], _line[i + 1])
		if hit != null:
			marks.append(start.distance_to(hit))
	marks.sort()
	var reached: float = 0.0
	for mark: float in marks:
		if mark - reached > MapShape.ON_LINE:
			var middle: Vector2 = start.move_toward(to, (reached + mark) * 0.5)
			if _nearest_inside_before(middle).distance_to(middle) > MapShape.ON_LINE:
				return start.move_toward(to, reached)
		reached = mark
	return to


# Il passo a piedi com'era prima della correzione dello spigolo (passo K4b), nel canyon.
func _stepped_before(from: Vector2, to: Vector2, floats: bool) -> Vector2:
	var at: Vector2 = _shape.nearest_free(from, floats)
	var step: Vector2 = to - at
	if step.is_zero_approx():
		return at
	var pieces: int = ceili(step.length() / minf(_shape.cell, _shape.sure_step() * 0.25))
	for i: int in pieces:
		at = _shape.nearest_free(at + step / pieces, floats)
	return at


static func _is_within_before(p: Vector2, line: PackedVector2Array) -> bool:
	var within: bool = false
	var from: Vector2 = line[0]
	for to: Vector2 in line:
		if (from.y > p.y) != (to.y > p.y) and p.x < from.x + (p.y - from.y) * (to.x - from.x) / (to.y - from.y):
			within = not within
		from = to
	return within


# ---------------------------------------------------------------------------
# Il pavimento dell'occhio


# La tabella riletta qui dall'immagine, sulle sonde del tetto (metà stanno sulle rocce) e su
# una griglia di punti che esce dalla mappa.
func _eye_floor() -> void:
	_check("il canyon ha il pavimento dell'occhio", _shape.has_eye_floor())
	if not _shape.has_eye_floor():
		return
	var points: PackedVector2Array = _shape.roof_probe_points.duplicate()
	points.append_array(_grid(_shape.rect.grow(PAST_EDGE), RULE_POINTS))
	var image: Image = _shape.eye_floor_image.get_image()
	var worst: float = 0.0
	var under: float = 0.0
	var raised: int = 0
	for p: Vector2 in points:
		var level: float = _shape.eye_floor_at(p)
		worst = maxf(worst, absf(level - _eye_floor_by_hand(image, p)))
		under = maxf(under, _shape.roof_at(p) - level)
		raised += int(level > _shape.roof_at(p) + ROUNDING)
	_check("eye_floor_at come l'immagine riletta a mano: %d punti, differenza al più %.4f" % [points.size(), worst],
			points.size() > RULE_POINTS and worst <= ROUNDING)
	_check("il pavimento dell'occhio non sta mai sotto il tetto (al più %.4f), e la falda lo alza (%d punti)" % [under, raised],
			under <= ROUNDING and raised > 0)
	var start: float = _shape.eye_floor_at(_shape.start) - _shape.height_at(_shape.start)
	_check("alla partenza, lontano dalle rocce, è il terreno (differenza %.4f)" % start, absf(start) <= ROUNDING)


# Senza immagine la risposta è il meglio che la forma sa, e non parte nessun errore (qui non
# si può contare: si legge nel log).
func _no_eye_floor() -> void:
	var bare := MapShape.new()
	_check("una forma senza immagini non ha il pavimento dell'occhio, e risponde 0",
			not bare.has_eye_floor() and bare.eye_floor_at(Vector2(3.0, -4.0)) == 0.0)
	var on_rock: Vector2 = _shape.roof_probe_points[0]
	var roofed: MapShape = _shape.duplicate()
	roofed.eye_floor_image = null
	_check("senza la sua immagine il pavimento dell'occhio è il tetto",
			not roofed.has_eye_floor() and roofed.eye_floor_at(on_rock) == _shape.roof_at(on_rock))
	var ground: MapShape = roofed.duplicate()
	ground.roof_image = null
	_check("e senza nemmeno il tetto è il terreno",
			not ground.has_eye_floor() and ground.eye_floor_at(on_rock) == _shape.height_at(on_rock)
			and _shape.height_at(on_rock) < _shape.roof_at(on_rock))


# Fuori mappa vale il punto più vicino del bordo; dentro, la media fra i quattro vicini.
func _eye_floor_by_hand(image: Image, p: Vector2) -> float:
	var at: Vector2 = (p.clamp(_shape.rect.position, _shape.rect.end) - _shape.rect.position) / _shape.cell
	var corner := Vector2i(at.floor())
	var level: float = 0.0
	for away: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var share: Vector2 = Vector2.ONE - (at - Vector2(corner + away)).abs()
		if share.x <= 0.0 or share.y <= 0.0:
			continue
		var pixel: Color = image.get_pixelv(corner + away)
		var code: float = (pixel.r8 * 256 + pixel.g8) / 65535.0
		level += lerpf(_shape.eye_floor_min, _shape.eye_floor_max, code) * share.x * share.y
	return level


# ---------------------------------------------------------------------------
# Le domande svelte per l'orda


# I segni della griglia non sono mai ottimisti: dove blocks dice "passa pure" ci si può
# stare davvero, su una griglia fitta, a caso, e negli angoli di ogni cella senza segno.
func _marks() -> void:
	_check("il canyon ha i segni di roccia e acqua", _shape.has_marks())
	var dice := RandomNumberGenerator.new()
	dice.seed = MARK_SEED
	var area: Rect2 = _shape.bounds().grow(AROUND)
	var points: PackedVector2Array = _grid(area, MARK_POINTS)
	for i: int in MARK_POINTS:
		points.append(area.position + Vector2(dice.randf(), dice.randf()) * area.size)
	var size: Vector2i = _shape.grid_size()
	for i: int in size.x * size.y:
		var center: Vector2 = _shape.rect.position + Vector2(i % size.x, i / size.x) * _shape.cell
		if not _shape.blocks(center, false):
			for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2.ONE]:
				points.append(center + corner * _shape.cell * 0.4999)
	for floats: bool in [false, true]:
		var free: int = 0
		var optimist: int = 0
		var far: int = 0
		var shy: int = 0
		for p: Vector2 in points:
			var marked: bool = _shape.blocks(p, floats)
			if _shape.is_free(p, floats):
				free += 1
				if marked and _is_far_from_all(p, floats):
					shy += 1
				far += int(not marked)
			elif not marked:
				optimist += 1
		_check("blocks (%s) non dice mai libero dove non si sta: %d punti, %d liberi, %d sbagliati" % [
				_who(floats), points.size(), free, optimist], optimist == 0 and free > 0 and free < points.size())
		_check("blocks (%s) è falso a %.2f da ogni ostacolo: %d segnati per niente (%d punti senza segno)" % [
				_who(floats), MARK_REACH, shy, far], shy == 0 and far > 0)
	var wet: int = 0
	var wrong: int = 0
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.WATER):
		for p: Vector2 in _along(obstacle.points, 1.0):
			if _is_in_line(p) and _distance(p, _line) > MARK_REACH and _from_fords(p) > _shape.ford_width * 0.5:
				wet += 1
				wrong += int(not _shape.blocks(p, false) or _shape.blocks(p, true))
	_check("in mezzo all'acqua blocks ferma solo chi cammina (%d punti, %d sbagliati)" % [wet, wrong], wet > 0 and wrong == 0)
	wrong = 0
	for p: Vector2 in [_shape.rect.position - Vector2.ONE, _shape.rect.end + Vector2.ONE, Vector2(NAN, 0.0), Vector2(0.0, INF)]:
		wrong += int(not _shape.blocks(p, false) or not _shape.blocks(p, true))
	_check("fuori dalla mappa, o senza numero, blocks è vero (%d sbagliati)" % wrong, wrong == 0)


# Una forma che non sa dove sono rocce e acqua non dice mai "passa pure".
func _no_marks() -> void:
	var bare := MapShape.new()
	_check("una forma senza immagini non ha segni, e blocks è vero dappertutto",
			not bare.has_marks() and bare.blocks(Vector2(3.0, -4.0), false) and bare.blocks(Vector2(3.0, -4.0), true))
	# Una sfornata vecchia: solo dentro e fuori.
	var size: Vector2i = _shape.grid_size()
	var bytes: PackedByteArray = _shape.walk_image.get_image().get_data()
	for i: int in bytes.size():
		bytes[i] = int(bytes[i] == MapShape.OUTSIDE)
	var old: MapShape = _shape.duplicate()
	old.walk_image = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, bytes))
	_check("una griglia vecchia, senza rocce né acqua, non ha segni: blocks è vero, il bordo risponde come prima",
			not old.has_marks() and old.blocks(_shape.start, false) and not old.is_outside(_shape.start)
			and old.is_outside(_shape.rect.position))


# La griglia delle strade dice al centro di ogni casella quello che dice is_free.
func _routes() -> void:
	_check("il canyon ha la griglia delle strade", _shape.has_routes())
	if not _shape.has_routes():
		return
	var size: Vector2i = _shape.route_size()
	var routes: PackedByteArray = _shape.routes()
	var lost: int = 0
	for i: int in routes.size():
		lost += int(_shape.route_index(_shape.route_point(i)) != i)
	var side: float = _shape.route_cell()
	var corner: Vector2 = _shape.route_origin()
	_check("ogni casella delle strade ritrova il suo numero (%d x %d da %.1f, %d perse), e fuori non ce n'è" % [
			size.x, size.y, side, lost], routes.size() == size.x * size.y and routes.size() > 0 and lost == 0
			and _shape.route_point(0).is_equal_approx(corner + Vector2.ONE * side * 0.5)
			and _shape.route_index(corner - Vector2.ONE * 0.01) == -1
			and _shape.route_index(corner + Vector2(size) * side + Vector2.ONE * 0.01) == -1
			and _shape.route_index(Vector2(NAN, 0.0)) == -1)
	for floats: bool in [false, true]:
		var shut: int = MapShape.ROUTE_NO_FLOAT if floats else MapShape.ROUTE_NO_WALK
		var alike: int = 0
		var open: int = 0
		var wrong: int = 0
		for i: int in routes.size():
			var is_open: bool = routes[i] & shut == 0
			var free: bool = _shape.is_free(_shape.route_point(i), floats)
			alike += int(is_open == free)
			open += int(is_open)
			wrong += int(is_open and not free)
		_check("strade (%s): %d caselle aperte, %.2f%% come is_free, %d aperte col centro non libero" % [
				_who(floats), open, 100.0 * alike / routes.size(), wrong],
				open > 0 and wrong == 0 and alike >= routes.size() * ROUTES_ALIKE)


func _no_routes() -> void:
	var bare := MapShape.new()
	_check("una forma senza la sua immagine non ha strade",
			not bare.has_routes() and bare.routes().is_empty() and bare.route_index(Vector2.ZERO) == -1
			and bare.route_size() == Vector2i.ZERO)


# ---------------------------------------------------------------------------
# Gli attrezzi


func _short_paths() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = PATH_SEED
	var pairs: int = 0
	var found: int = 0
	var bent: int = 0
	var stuck: int = 0
	for rock: MapObstacle in _of_kind(MapObstacle.Kind.ROCK):
		for k: int in PATH_PAIRS:
			var from: Vector2 = _beside(rock, dice)
			var to: Vector2 = _beside(rock, dice)
			while from.distance_to(to) >= SUMMONS.path_window * _shape.route_cell():
				to = _beside(rock, dice)  # la parete è più lunga della zona in cui si cerca
			pairs += 1
			var line: PackedVector2Array = _short_path(from, to)
			found += int(not line.is_empty() and line[-1] == to)
			bent += int(line.size() > 1)
			stuck += int(not _walks(from, line))
	_check("attorno alle rocce la strada corta c'è sempre (%d su %d, %d con una curva)" % [found, pairs, bent],
			pairs > 0 and found == pairs and bent > 0)
	_check("e si percorre a piedi senza fermarsi (%d ferme su %d)" % [stuck, pairs], pairs > 0 and stuck == 0)
	# Da una riva all'altra: accanto a un guado ci si passa, lontano no.
	var over: int = 0
	var good: int = 0
	for ford: Vector2 in _shape.fords:
		var along: Vector2 = _stream_way(ford)
		var room: float = _to_water_radius()
		for aside: float in [-8.0, -6.5, 6.5, 8.0]:
			for out: float in [room + 0.5, room + 2.0]:
				var from: Vector2 = _shape.nearest_free(ford + along * aside + along.orthogonal() * out, false)
				var to: Vector2 = _shape.nearest_free(ford + along * aside - along.orthogonal() * out, false)
				if not _is_across(from, to) or _shape.reached(from, to, false) == to:
					continue
				over += 1
				var line: PackedVector2Array = _short_path(from, to)
				good += int(line.size() > 1 and line[-1] == to and _walks(from, line))
	_check("accanto a un guado si passa sull'altra riva (%d su %d)" % [good, over], over > 0 and good == over)
	var far: int = 0
	var none: int = 0
	var longest: int = 0
	for place: Transform2D in _bank_places():
		var to: Vector2 = place.origin + place.y * (_to_water_radius() + RUN_UP) * 2.0
		if _from_fords(place.origin) < PATH_NO_FORD or not _shape.is_free(to, false) or not _is_across(place.origin, to):
			continue
		far += 1
		var began: int = Time.get_ticks_usec()
		none += int(_short_path(place.origin, to).is_empty())
		longest = maxi(longest, Time.get_ticks_usec() - began)
	_check("lontano dai guadi non c'è strada (%d su %d)" % [none, far], far > 0 and none == far)
	print("     la ricerca più lunga che non trova niente: %d us" % longest)
	# Con le risposte già ricordate, e nell'ordine contrario, le strade sono le stesse di quelle
	# cercate da capo. Le mete sono vicine fra loro: qualcuna c'è, qualcuna no.
	var asked: Array[PackedVector2Array] = []
	for place: Transform2D in _bank_places():
		for k: int in WAYS:
			var way := Vector2.from_angle(TAU * k / WAYS) * RUN_UP * 2.0
			asked.append(PackedVector2Array([place.origin, _shape.nearest_free(place.origin + place.y * RUN_UP * 3.0 + way, false)]))
	var fresh: Array[PackedVector2Array] = []
	var empty: int = 0
	for pair: PackedVector2Array in asked:
		ShortPath._known_shape = 0
		fresh.append(_short_path(pair[0], pair[1]))
		empty += int(fresh[-1].is_empty())
	var other: int = 0
	for turn: int in 2:
		for i: int in range(asked.size() - 1, -1, -1):
			other += int(_short_path(asked[i][0], asked[i][1]) != fresh[i])
	_check("ricordando le risposte le strade non cambiano (%d domande, %d senza strada, %d diverse)" % [asked.size(), empty, other],
			empty > 0 and empty < asked.size() and other == 0)


func _short_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	return ShortPath.find(_shape, from, to, SUMMONS.path_window, SUMMONS.path_cells_most)


# Un punto libero accanto a una roccia.
func _beside(rock: MapObstacle, dice: RandomNumberGenerator) -> Vector2:
	var i: int = dice.randi_range(0, rock.points.size() - 2)
	var on: Vector2 = rock.points[i].lerp(rock.points[i + 1], dice.randf())
	var out: float = rock.radius + _shape.rock_room + dice.randf_range(PATH_ROOM.x, PATH_ROOM.y)
	return _shape.nearest_free(on + Vector2.from_angle(dice.randf_range(0.0, TAU)) * out, false)


# Vero se da `from` si toccano tutti i punti della strada, a passi, senza mai fermarsi.
func _walks(from: Vector2, line: PackedVector2Array) -> bool:
	var at: Vector2 = from
	for point: Vector2 in line:
		while at.distance_to(point) > NEAR:
			var to: Vector2 = _shape.stepped(at, at.move_toward(point, PATH_STEP), false)
			if at.distance_to(to) < minf(PATH_STEP, at.distance_to(point)) * PATH_STOPPED:
				return false
			at = to
	return not line.is_empty()


# Vero se un punto sta a più di MARK_REACH da dove non si può stare, misurato dalle forme.
func _is_far_from_all(p: Vector2, floats: bool) -> bool:
	for obstacle: MapObstacle in _shape.obstacles:
		var line: PackedVector2Array = obstacle.points.duplicate()
		if obstacle.closed:
			line.append(line[0])
		var room: float = 0.0
		if obstacle.kind == MapObstacle.Kind.ROCK:
			room = _shape.rock_room
		elif obstacle.kind == MapObstacle.Kind.WATER:
			if floats or _from_fords(p) < _shape.ford_width * 0.5 - MARK_REACH:
				continue
			room = _shape.water_room
		if _distance(p, line) - obstacle.radius - room < MARK_REACH:
			return false
	return true


# Un punto senza numero non è uguale nemmeno a sé stesso.
func _is_same(a: Vector2, b: Vector2) -> bool:
	return a == b or not (a.is_finite() or b.is_finite())


# Punti fitti lungo tutto l'orlo di dove si può stare, dalla parte libera.
func _rim(floats: bool) -> PackedVector2Array:
	var skin: float = MapShape.ON_LINE * 2.0
	var outlines: PackedVector2Array = _along(_line, SPIKE_EVERY)
	for obstacle: MapObstacle in _shape.obstacles:
		var is_water: bool = obstacle.kind == MapObstacle.Kind.WATER
		if obstacle.kind == MapObstacle.Kind.BORDER or (is_water and floats):
			continue
		var reach: float = obstacle.radius + skin + (_shape.water_room if is_water else _shape.rock_room)
		var line: PackedVector2Array = obstacle.points
		for i: int in line.size():
			outlines.append_array(_ring(line[i], reach))
			if i > 0:
				var aside: Vector2 = line[i - 1].direction_to(line[i]).orthogonal() * reach
				outlines.append_array(_along(PackedVector2Array([line[i - 1] + aside, line[i] + aside]), SPIKE_EVERY))
				outlines.append_array(_along(PackedVector2Array([line[i - 1] - aside, line[i] - aside]), SPIKE_EVERY))
	if not floats:
		for ford: Vector2 in _shape.fords:
			outlines.append_array(_ring(ford, _shape.ford_width * 0.5 - skin))
	var rim := PackedVector2Array()
	for p: Vector2 in outlines:
		if _shape.is_free(p, floats) and _closed_around(p, AGAINST, floats) > 0.0:
			rim.append(p)
	return rim


func _ring(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var count: int = ceili(TAU * radius / SPIKE_EVERY)
	for i: int in count:
		points.append(center + Vector2.from_angle(TAU * i / count) * radius)
	return points


# Quanta parte di un anello attorno a un punto è chiusa.
func _closed_around(p: Vector2, ring: float, floats: bool) -> float:
	var closed: int = 0
	for i: int in SPIKE_SPOTS:
		closed += int(not _shape.is_free(p + Vector2.from_angle(TAU * i / SPIKE_SPOTS) * ring, floats))
	return float(closed) / SPIKE_SPOTS


# Dove l'orlo gira di colpo, da una parte o dall'altra; di quelli vicini il più netto.
func _spikes_of(rim: PackedVector2Array, floats: bool) -> PackedVector2Array:
	var found: Array[Vector3] = []
	for p: Vector2 in rim:
		var turn: float = absf(_closed_around(p, SPIKE_RING, floats) - 0.5)
		if turn > SPIKE_TURN:
			found.append(Vector3(turn, p.x, p.y))
	found.sort()
	found.reverse()
	var spikes := PackedVector2Array()
	for spot: Vector3 in found:
		var p := Vector2(spot.y, spot.z)
		if spikes.is_empty() or _apart(p, spikes) > SPIKE_APART:
			spikes.append(p)
	return spikes


func _apart(p: Vector2, points: PackedVector2Array) -> float:
	var least: float = INF
	for point: Vector2 in points:
		least = minf(least, p.distance_to(point))
	return least


# La regola di is_free, guardando ogni pezzo di ogni ostacolo.
func _free_by_hand(shape: MapShape, p: Vector2, floats: bool) -> bool:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.ROCK:
			if _distance(p, obstacle.points) <= obstacle.radius + shape.rock_room:
				return false
		elif obstacle.kind == MapObstacle.Kind.WATER and not floats:
			if _distance(p, obstacle.points) <= obstacle.radius + shape.water_room and _from_fords(p) > shape.ford_width * 0.5:
				return false
	return _is_in_line(p) or _distance(p, _line) <= MapShape.ON_LINE


func _is_in_line(p: Vector2) -> bool:
	return _is_within_before(p, _line)


# Il punto dato è libero, e a più di una cella in meno non ce n'è un altro: i pezzi di campo
# libero sono grandi, e se ce ne fosse uno più vicino attraverserebbe l'anello.
func _check_nearest(what: String, points: PackedVector2Array, floats: bool) -> void:
	var blocked: int = 0
	var beaten: int = 0
	var farthest: float = 0.0
	for p: Vector2 in points:
		var near: Vector2 = _shape.nearest_free(p, floats)
		blocked += int(not _free_by_hand(_shape, near, floats))
		var away: float = near.distance_to(p)
		farthest = maxf(farthest, away)
		var ring: float = away - _shape.cell
		if ring <= 0.0:
			continue
		var spots: int = ceili(TAU * ring / RING_STEP)
		for i: int in spots:
			if _shape.is_free(p + Vector2.from_angle(TAU * i / spots) * ring, floats):
				beaten += 1
				break
	_check("nearest_free (%s), %s: %d punti, %d finiti in un punto non libero, %d con un libero più vicino di una cella (il più lontano a %.1f)" % [
			_who(floats), what, points.size(), blocked, beaten, farthest], points.size() > 0 and blocked == 0 and beaten == 0)


func _blocked(points: PackedVector2Array, floats: bool) -> PackedVector2Array:
	var blocked := PackedVector2Array()
	for p: Vector2 in points:
		if not _shape.is_free(p, floats):
			blocked.append(p)
	return blocked


func _is_against(p: Vector2, floats: bool) -> bool:
	for i: int in 32:
		if not _free_by_hand(_shape, p + Vector2.from_angle(TAU * i / 32.0) * AGAINST, floats):
			return true
	return false


func _is_clear(from: Vector2, to: Vector2, floats: bool) -> bool:
	var count: int = ceili(from.distance_to(to) / 0.1) + 1
	for i: int in count + 1:
		if not _free_by_hand(_shape, from.lerp(to, float(i) / count), floats):
			return false
	return true


# I posti sulle due rive, lontano da guadi e bocche: il punto, il verso della corrente e
# quello dell'acqua.
func _bank_places() -> Array[Transform2D]:
	var places: Array[Transform2D] = []
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.WATER):
		for p: Vector2 in _along(obstacle.points, 4.0):
			if not _is_in_line(p) or _distance(p, _line) < STREAM_ROOM or _from_fords(p) < STREAM_ROOM:
				continue
			var along: Vector2 = _stream_way(p)
			for side: float in [-1.0, 1.0]:
				var out: Vector2 = along.orthogonal() * side
				places.append(Transform2D(along, -out, p + out * (obstacle.radius + _shape.water_room + RUN_UP)))
	return places


# Vero se fra due punti c'è in mezzo la corrente.
func _is_across(from: Vector2, to: Vector2) -> bool:
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.WATER):
		for i: int in obstacle.points.size() - 1:
			if Geometry2D.segment_intersects_segment(from, to, obstacle.points[i], obstacle.points[i + 1]) != null:
				return true
	return false


func _stream_way(p: Vector2) -> Vector2:
	var way: Vector2 = Vector2.RIGHT
	var least: float = INF
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.WATER):
		for i: int in obstacle.points.size() - 1:
			var away: float = Geometry2D.get_closest_point_to_segment(p, obstacle.points[i], obstacle.points[i + 1]).distance_to(p)
			if away < least:
				least = away
				way = (obstacle.points[i + 1] - obstacle.points[i]).normalized()
	return way


# Quanto un punto è lontano dalla forma nuda dell'acqua (negativo: è dentro).
func _to_water(p: Vector2) -> float:
	var least: float = INF
	for obstacle: MapObstacle in _of_kind(MapObstacle.Kind.WATER):
		least = minf(least, _distance(p, obstacle.points) - obstacle.radius)
	return least


func _to_water_radius() -> float:
	return _of_kind(MapObstacle.Kind.WATER)[0].radius + _shape.water_room


func _from_fords(p: Vector2) -> float:
	var least: float = INF
	for ford: Vector2 in _shape.fords:
		least = minf(least, p.distance_to(ford))
	return least


# Un punto dentro la linea, a circa `room` da `p` che le sta sopra.
func _nearest_in(line: PackedVector2Array, p: Vector2, room: float) -> Vector2:
	for i: int in 16:
		var spot: Vector2 = p + Vector2.from_angle(TAU * i / 16.0) * room
		if _is_within_before(spot, line) and _distance(spot, line) > room * 0.9:
			return spot
	return p.move_toward(_shape.start, room)


# La stessa mappa col contorno in pezzi tanto più corti. Un'onda che non si vede tiene i
# punti nuovi: quelli in fila il rientro del bordo li butterebbe.
func _denser() -> MapShape:
	var denser: MapShape = _shape.duplicate()
	var obstacles: Array[MapObstacle] = []
	for obstacle: MapObstacle in _shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.BORDER:
			obstacles.append(obstacle)
			continue
		var fine: MapObstacle = obstacle.duplicate()
		fine.points = PackedVector2Array()
		var pieces: int = ceili(DENSER * 1.5)  # il rientro del bordo aggiunge punti suoi, ai vertici
		for i: int in obstacle.points.size():
			var a: Vector2 = obstacle.points[i]
			var b: Vector2 = obstacle.points[(i + 1) % obstacle.points.size()]
			for k: int in pieces:
				var wave: float = DENSER_WAVE * (k % 2)
				fine.points.append(a.lerp(b, float(k) / pieces) + (b - a).normalized().orthogonal() * wave)
		obstacles.append(fine)
	denser.obstacles = obstacles
	return denser


func _asks(shape: MapShape, question: String, from: PackedVector2Array, to: PackedVector2Array) -> Callable:
	if question == "walked":
		return func(i: int) -> void: shape.walked(from[i], to[i])
	return func(i: int) -> void: shape.stepped(from[i], to[i], false)


# Microsecondi per domanda: la mediana di più misure.
func _timed(ask: Callable) -> float:
	var times: Array[float] = []
	for k: int in TIMES:
		var began: int = Time.get_ticks_usec()
		for i: int in TIMED_POINTS:
			ask.call(i)
		times.append(float(Time.get_ticks_usec() - began) / TIMED_POINTS)
	times.sort()
	return times[TIMES / 2]


func _grid(area: Rect2, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var step: float = sqrt(area.get_area() / count) * 0.99
	for row: int in ceili(area.size.y / step):
		for column: int in ceili(area.size.x / step):
			points.append(area.position + Vector2(column + 0.37, row + 0.41) * step)
	return points


# Un punto ogni `every` unità circa, lungo una spezzata.
func _along(points: PackedVector2Array, every: float) -> PackedVector2Array:
	var places := PackedVector2Array()
	for i: int in points.size() - 1:
		var count: int = maxi(1, ceili(points[i].distance_to(points[i + 1]) / every))
		for k: int in count:
			places.append(points[i].lerp(points[i + 1], float(k) / count))
	return places


func _of_kind(kind: MapObstacle.Kind) -> Array[MapObstacle]:
	return _shape.obstacles.filter(func(obstacle: MapObstacle) -> bool: return obstacle.kind == kind)


func _distance(p: Vector2, points: PackedVector2Array) -> float:
	return MapShape.nearest_on(p, points).distance_to(p)


func _who(floats: bool) -> String:
	return "chi fluttua" if floats else "chi cammina"


func _check(what: String, good: bool) -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("%s %s" % ["[ok]" if good else "[NO]", what])
