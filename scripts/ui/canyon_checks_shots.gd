class_name CanyonChecksShots
extends RefCounted
## Controlli del passo K3a di docs/PIANO_CANYON.md, compito 6: i proiettili si fermano
## contro parete, massi e bordo, e passano sopra l'acqua.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Tutto il resto è fermo:
## i proiettili vanno avanti a passi dati da qui. Dove finiscono si giudica con le forme
## degli ostacoli, misurate qui e non con la domanda che usa il gioco.

## Quanti sono: li somma EXPECTED_CHECKS di canyon_game_test.gd.
const CHECKS: int = 9
## Un fotogramma lungo: il proiettile lo fa a più passi.
const FRAME: float = 0.05
const MOST_FRAMES: int = 2000
## Da quanto prima della forma si spara, e quanto oltre sta il nemico dietro.
const BEFORE: float = 2.0
const BEHIND: float = 3.0
## Il testimone: un nemico alle spalle di chi spara, il più vicino a cui rimbalzare.
const WITNESS: float = 1.2
## Per il rimbalzo: si spara da qui, contro un nemico così vicino alla roccia che il tratto
## in cui il colpo non può ferire finisce contro di lei.
const CLOSE: float = 0.5
const BOUNCE_RANGE: float = 30.0
const HP: float = 1000.0
const DAMAGE: float = 10.0
const NEAR: float = 0.01
const SAMPLE: float = 0.1
## I tiri a raggiera contro il bordo, e i posti sulla linea da cui si spara verso dentro.
const FAN: int = 32
const PLACES: int = 48
const INWARD: float = 2.0


## Un tiro che attraversa un ostacolo: da dove, verso dove, e il nemico dall'altra parte.
class Crossing:
	var from: Vector2
	var way: Vector2
	var target: Vector2


## Com'è andato un tiro.
class Flight:
	var end: Vector2
	var frames: int = 0
	var landed: bool = false  # è finito prima dei fotogrammi concessi
	var blind: bool = false  # all'ultimo fotogramma in volo non poteva ferire
	var hurt: Array[bool] = []  # quali nemici ha ferito


## Un'orda finta che segna ogni domanda ricevuta.
class Listener extends Horde:
	var asked := PackedVector2Array()

	func hit_first_enemy(center: Vector2, _radius: float, _attack: AttackInfo) -> bool:
		asked.append(center)
		return false


static func run(test: CanyonGameTest) -> void:
	var shots: Projectiles = test.get_node(^"Main/Projectiles")
	var shape: MapShape = test._terrain.shape
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var speed: float = shots._sim_speed
	var magnets: PackedVector2Array = shots._magnet_pos
	shots._sim_speed = 1.0
	shots._magnet_pos = PackedVector2Array()
	test._check("i proiettili conoscono la forma della mappa", shots.map_shape == shape)
	_rock_checks(test, shots, shape)
	_water_check(test, shots, shape)
	_border_checks(test, shots, shape)
	_steps_check(test, shots, shape)
	shots._active = 0
	shots._has_target = false
	shots._sim_speed = speed
	shots._magnet_pos = magnets
	test._horde._count = 0
	test._horde._grid = test._horde._new_grid()
	for node: Node in modes:
		node.process_mode = modes[node]
	await test._frames(2)


# Contro ogni roccia: il colpo normale, quello che insegue un bersaglio lontano e quello
# appena rimbalzato. Senza la mappa lo stesso tiro arriva al nemico dietro.
static func _rock_checks(test: CanyonGameTest, shots: Projectiles, shape: MapShape) -> void:
	var rocks: int = 0
	var plain := PackedStringArray()
	var reachable := PackedStringArray()
	var homing := PackedStringArray()
	var bounced := PackedStringArray()
	for k: int in shape.obstacles.size():
		var rock: MapObstacle = shape.obstacles[k]
		if not rock.stops_shots or rock.kind == MapObstacle.Kind.BORDER:
			continue
		rocks += 1
		var line: Crossing = _across(shape, rock)
		if line == null:
			plain.append("%d: nessun tiro libero" % k)
			continue
		var behind_shooter: Vector2 = line.from - line.way * WITNESS
		var places: Array[Vector2] = [line.target, behind_shooter]
		var flight: Flight = _fly(test, shots, line.from, line.way, places, 1)
		if not _ends_on(flight, line, rock) or flight.hurt != [false, false]:
			plain.append("%d: %s" % [k, _told(flight, rock)])
		shots.map_shape = null
		flight = _fly(test, shots, line.from, line.way, places, 0)
		shots.map_shape = shape
		if flight.hurt != [true, false]:
			reachable.append("%d: %s" % [k, _told(flight, rock)])
		# Il secondo nemico sta sulla strada: chi insegue gli passa sopra, cioè non può ferire.
		places = [line.target, line.from + line.way * BEFORE * 0.5]
		flight = _fly(test, shots, line.from, line.way, places, 0, true)
		if not _ends_on(flight, line, rock) or flight.hurt != [false, false]:
			homing.append("%d: %s" % [k, _told(flight, rock)])
		var close: Vector2 = line.from + line.way * (BEFORE - CLOSE)
		places = [line.target, close]
		flight = _fly(test, shots, close, line.way, places, 1)
		if not _ends_on(flight, line, rock) or flight.hurt != [false, true] or not flight.blind:
			bounced.append("%d: %s" % [k, _told(flight, rock)])
	var count: String = "%d rocce; " % rocks
	test._check("un colpo si ferma sulla forma di ogni roccia e non ferisce chi sta dietro",
			rocks > 0 and plain.is_empty(), count + "; ".join(plain))
	test._check("e senza la mappa lo ferirebbe", rocks > 0 and reachable.is_empty(), count + "; ".join(reachable))
	test._check("un colpo che insegue un bersaglio lontano si ferma contro la roccia",
			rocks > 0 and homing.is_empty(), count + "; ".join(homing))
	test._check("e uno appena rimbalzato anche", rocks > 0 and bounced.is_empty(), count + "; ".join(bounced))


static func _water_check(test: CanyonGameTest, shots: Projectiles, shape: MapShape) -> void:
	var waters: int = 0
	var wrong := PackedStringArray()
	for k: int in shape.obstacles.size():
		var water: MapObstacle = shape.obstacles[k]
		if water.stops_shots:
			continue
		waters += 1
		var line: Crossing = _across(shape, water)
		if line == null:
			wrong.append("%d: nessun tiro libero" % k)
			continue
		var places: Array[Vector2] = [line.target]
		var flight: Flight = _fly(test, shots, line.from, line.way, places, 0)
		if flight.hurt != [true]:
			wrong.append("%d: %s" % [k, _told(flight, water)])
	test._check("sopra l'acqua un colpo passa e ferisce chi sta di là", waters > 0 and wrong.is_empty(),
			"%d; %s" % [waters, "; ".join(wrong)])


static func _border_checks(test: CanyonGameTest, shots: Projectiles, shape: MapShape) -> void:
	var line: PackedVector2Array = shape.stop_line()
	var none: Array[Vector2] = []
	var reach: float = shape.bounds().size.length()
	var on_line: int = 0
	var wrong := PackedStringArray()
	for k: int in FAN:
		var way: Vector2 = Vector2.from_angle(TAU * k / FAN)
		var flight: Flight = _fly(test, shots, shape.start, way, none, 0, false, reach)
		var on_border: bool = MapShape.nearest_on(flight.end, line).distance_to(flight.end) <= NEAR
		on_line += int(on_border)
		var stopped: bool = on_border or absf(_clearance(shape, flight.end)) <= NEAR
		if not flight.landed or not stopped or not _is_clear(shape, shape.start, flight.end, -NEAR):
			wrong.append("%.0f gradi: %s" % [rad_to_deg(way.angle()), flight.end])
	test._check("un colpo lungo finisce sul bordo, o su una roccia che incontra prima", on_line > 0 and wrong.is_empty(),
			"%d su %d sul bordo; %s" % [on_line, FAN, "; ".join(wrong)])
	# I mostri possono stare proprio sulla linea: da lì verso dentro il colpo parte.
	var length: float = 0.0
	for i: int in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	var fired: int = 0
	wrong.clear()
	for k: int in PLACES:
		var at: Vector2 = CanyonChecksBorder._on_line(line, length * k / PLACES)
		var next: Vector2 = CanyonChecksBorder._on_line(line, minf(length * k / PLACES + SAMPLE, length))
		var way: Vector2 = at.direction_to(next).orthogonal()
		if shape.nearest_inside(at + way * SAMPLE) != at + way * SAMPLE:
			way = -way
		if not _is_clear(shape, at + way * NEAR, at + way * INWARD, NEAR):
			continue
		fired += 1
		var flight: Flight = _fly(test, shots, at, way, none, 0, false, INWARD)
		if flight.end.distance_to(at + way * INWARD) > NEAR:
			wrong.append("%s: %s" % [at, flight.end])
	test._check("da chi sta sulla linea un colpo verso dentro parte", fired * 2 > PLACES and wrong.is_empty(),
			"%d; %s" % [fired, "; ".join(wrong)])


# Le domande all'orda, punto per punto: senza mappa sono quelle di sempre, anche attraverso
# una roccia; con la mappa e la strada libera pure.
static func _steps_check(test: CanyonGameTest, shots: Projectiles, shape: MapShape) -> void:
	var horde: Horde = shots.horde
	var listener := Listener.new()
	shots.horde = listener
	var same: int = 0
	var steps := PackedInt32Array()
	for with_map: bool in [false, true]:
		var line: Crossing = null
		for obstacle: MapObstacle in shape.obstacles:
			if line == null and obstacle.kind != MapObstacle.Kind.BORDER and obstacle.stops_shots != with_map:
				line = _across(shape, obstacle)
		if line == null:
			continue
		shots.map_shape = shape if with_map else null
		var reach: float = line.from.distance_to(line.target)
		listener.asked = PackedVector2Array()
		_launch(shots, line.from, line.way, 0, false, reach)
		var expected := PackedVector2Array()
		var at: Vector2 = line.from
		var left := PackedFloat32Array([reach])
		while left[0] > 0.0:
			var move: float = minf(shots.config.speed * FRAME, left[0])
			var pieces: int = maxi(ceili(move / (shots.config.radius * 2.0)), 1)
			for i: int in pieces:
				at += shots._dir[0] * (move / pieces)
				expected.append(at)
			left[0] -= move
			shots._process(FRAME)
		same += int(shots._active == 0 and listener.asked == expected)
		steps.append(listener.asked.size())
	shots.map_shape = shape
	shots.horde = horde
	listener.free()
	test._check("senza mappa, o con la strada libera, i passi sono quelli di sempre", same == 2, "%s" % steps)


# --- Aiuti ------------------------------------------------------------------------

# Un tiro dritto attraverso un ostacolo, a metà di un suo tratto, con la strada libera da
# ogni altra roccia fin lì (per l'acqua, fino al nemico, e lontano dai guadi).
static func _across(shape: MapShape, obstacle: MapObstacle) -> Crossing:
	var points: PackedVector2Array = obstacle.points
	for i: int in maxi(1, points.size() - 1):
		var next: Vector2 = points[mini(i + 1, points.size() - 1)]
		var middle: Vector2 = (points[i] + next) * 0.5
		var across: Vector2 = Vector2.RIGHT if next == points[i] else points[i].direction_to(next).orthogonal()
		for way: Vector2 in [across, -across]:
			var line := Crossing.new()
			line.way = way
			line.from = middle - way * (obstacle.radius + BEFORE)
			line.target = middle + way * (obstacle.radius + BEHIND)
			var free_to: Vector2 = middle - way * (obstacle.radius + NEAR)
			if not obstacle.stops_shots:
				if shape.is_free(middle, false):
					continue
				free_to = line.target
			if _is_clear(shape, line.from, free_to, 0.0):
				return line
	return null


# Vero se lungo un tratto si resta dentro il bordo e a più di `room` da ogni roccia.
static func _is_clear(shape: MapShape, from: Vector2, to: Vector2, room: float) -> bool:
	var pieces: int = maxi(1, ceili(from.distance_to(to) / SAMPLE))
	for i: int in pieces + 1:
		var p: Vector2 = from.lerp(to, float(i) / pieces)
		if _clearance(shape, p) < room or shape.nearest_inside(p).distance_to(p) > NEAR:
			return false
	return true


# Quanto manca alla roccia più vicina (sotto zero = ci si è dentro).
static func _clearance(shape: MapShape, p: Vector2) -> float:
	var least: float = INF
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.stops_shots and obstacle.kind != MapObstacle.Kind.BORDER:
			least = minf(least, _from_form(obstacle, p))
	return least


static func _from_form(obstacle: MapObstacle, p: Vector2) -> float:
	var spine: PackedVector2Array = obstacle.points.duplicate()
	if obstacle.closed or spine.size() == 1:
		spine.append(spine[0])
	return MapShape.nearest_on(p, spine).distance_to(p) - obstacle.radius


# Finito sull'orlo di quella roccia, dalla parte di chi ha sparato e sulla linea del tiro.
static func _ends_on(flight: Flight, line: Crossing, rock: MapObstacle) -> bool:
	var along: Vector2 = flight.end - line.from
	return flight.landed and absf(_from_form(rock, flight.end)) <= NEAR and absf(along.cross(line.way)) <= NEAR \
			and absf(along.dot(line.way) - BEFORE) <= NEAR


static func _told(flight: Flight, obstacle: MapObstacle) -> String:
	return "finito in %s, a %.3f dalla forma, feriti %s" % [flight.end, _from_form(obstacle, flight.end), flight.hurt]


static func _fly(test: CanyonGameTest, shots: Projectiles, from: Vector2, way: Vector2, enemies: Array[Vector2],
		bounces: int, homing: bool = false, reach: float = BOUNCE_RANGE) -> Flight:
	var horde: Horde = test._horde
	_place(horde, enemies)
	# Chi insegue ha come bersaglio il primo nemico.
	shots._has_target = homing
	if homing:
		shots._target = enemies[0]
	_launch(shots, from, way, bounces, homing, reach)
	var flight := Flight.new()
	while shots._active > 0 and flight.frames < MOST_FRAMES:
		flight.blind = shots._blind_left[0] > 0.0
		shots._process(FRAME)
		flight.frames += 1
	flight.landed = shots._active == 0
	flight.end = shots._pos[0]
	for i: int in enemies.size():
		flight.hurt.append(horde._hp[i] < HP)
	return flight


# Il proiettile è uno solo: sta nel primo posto, e il suo ultimo punto ci resta scritto.
static func _launch(shots: Projectiles, from: Vector2, way: Vector2, bounces: int, homing: bool, reach: float) -> void:
	shots._active = 0
	var attack := AttackInfo.new()
	attack.damage = DAMAGE
	shots.on_base_attack_fired(from, way, attack, homing, reach, bounces, BOUNCE_RANGE)


static func _place(horde: Horde, places: Array[Vector2]) -> void:
	horde._count = 0
	if not places.is_empty():
		horde.spawn(places.size())
	horde._grid = horde._new_grid()
	horde._grid.clear()
	for i: int in places.size():
		horde._pos[i] = places[i]
		horde._hp[i] = HP
		horde._cell[i] = horde._grid.cell_of(places[i])
		horde._grid.next[i] = horde._grid.head[horde._cell[i]]
		horde._grid.head[horde._cell[i]] = i
