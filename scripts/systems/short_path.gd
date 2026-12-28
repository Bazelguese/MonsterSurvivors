class_name ShortPath
extends RefCounted
## La strada corta a piedi fra due punti vicini, attorno a rocce e acqua, sulla griglia delle
## strade della mappa (MapShape.routes). Per chi ha una meta tutta sua e pochi passi da fare: le
## creature evocate (SummonSystem). L'orda, che va tutta dal domatore, ha HordeField. Si cerca prima
## dalla parte della meta (A*), così bastano poche caselle anche dietro una parete lunga. Conti
## puri: le stesse domande hanno sempre le stesse risposte. Siccome la mappa non cambia, quelle che
## costano di più si ricordano: fra quali caselle non c'è strada, e se fra due vicine si passa.

## Quanto costa passare alla casella accanto, dritto e di sbieco (decimi di casella).
const STRAIGHT: int = 10
const SLANTED: int = 14
const UNKNOWN: int = 1 << 30
## Una casella della zona in cui si cerca: aperta, chiusa, già presa.
const OPEN: int = 0
const SHUT: int = 1
const TAKEN: int = 2
## Per quanti giri di caselle attorno a un punto si cerca quella da cui entrare nella griglia: chi
## è appoggiato a una riva sta in una casella chiusa.
const DOOR_RINGS: int = 2
## Quante risposte si ricordano al più, per ognuna delle due domande: poi si ricomincia da capo.
const MOST_KNOWN: int = 20000

# La mappa a cui si riferisce ciò che si ricorda (il suo numero), con quale zona e quale tetto.
static var _known_shape: int = 0
static var _known_limits: Vector2i = Vector2i.ZERO
# La casella di chi chiede, quella da cui si parte e la meta, se non c'è strada.
static var _no_way: Dictionary[Vector3i, bool] = {}
# Se fra due caselle vicine si passa: la prima, e quale delle altre attorno.
static var _passes: Dictionary[int, bool] = {}


## I punti da toccare, in fila, per andare a piedi da `from` a `to` restando entro `window` caselle
## da `from`; vuoto = non c'è strada lì dentro. Non guarda più di `most_cells` caselle. L'ultimo
## punto è `to`, e fra uno e l'altro si va dritti.
static func find(shape: MapShape, from: Vector2, to: Vector2, window: int, most_cells: int) -> PackedVector2Array:
	var here: int = shape.route_index(from)
	var there: int = shape.route_index(to)
	if here < 0 or there < 0:
		return PackedVector2Array()
	var columns: int = shape.route_size().x
	var corner := Vector2i(here % columns - window - 1, here / columns - window - 1)
	# La zona, con una cornice chiusa attorno.
	var side: int = window * 2 + 3
	if not _is_within(there, columns, corner, side):
		return PackedVector2Array()
	var start: int = _door(shape, from)
	var goal: int = _door(shape, to)
	if start < 0 or goal < 0 or not _is_within(start, columns, corner, side) or not _is_within(goal, columns, corner, side):
		return PackedVector2Array()
	_remember_for(shape, window, most_cells)
	var asked := Vector3i(here, start, goal)
	if _no_way.has(asked):
		return PackedVector2Array()
	var line: PackedInt32Array = _search(shape, _cut(shape, corner, side), corner, side,
			_local(start, columns, corner, side), _local(goal, columns, corner, side), most_cells)
	if line.is_empty():
		_no_way[asked] = true
		return PackedVector2Array()
	# Solo i centri dove la direzione cambia, e poi la meta.
	var turns := PackedVector2Array()
	for i: int in line.size():
		if i == 0 or i == line.size() - 1 or line[i] - line[i - 1] != line[i + 1] - line[i]:
			turns.append(shape.route_point((corner.y + line[i] / side) * columns + corner.x + line[i] % side))
	turns.append(to)
	return _tightened(shape, from, turns)


# Con un'altra mappa, un'altra zona o un altro tetto le risposte ricordate non valgono.
static func _remember_for(shape: MapShape, window: int, most_cells: int) -> void:
	var limits := Vector2i(window, most_cells)
	if shape.get_instance_id() != _known_shape or limits != _known_limits:
		_known_shape = shape.get_instance_id()
		_known_limits = limits
		_no_way.clear()
		_passes.clear()
	if _no_way.size() >= MOST_KNOWN:
		_no_way.clear()
	if _passes.size() >= MOST_KNOWN:
		_passes.clear()


# Le caselle della zona, riga per riga: OPEN o SHUT.
static func _cut(shape: MapShape, corner: Vector2i, side: int) -> PackedByteArray:
	var routes: PackedByteArray = shape.routes()
	var size: Vector2i = shape.route_size()
	var cells := PackedByteArray()
	cells.resize(side * side)
	cells.fill(SHUT)
	for y: int in range(maxi(1, -corner.y), mini(side - 1, size.y - corner.y)):
		for x: int in range(maxi(1, -corner.x), mini(side - 1, size.x - corner.x)):
			if routes[(corner.y + y) * size.x + corner.x + x] & MapShape.ROUTE_NO_WALK == 0:
				cells[y * side + x] = OPEN
	return cells


static func _is_within(cell: int, columns: int, corner: Vector2i, side: int) -> bool:
	var x: int = cell % columns - corner.x
	var y: int = cell / columns - corner.y
	return x > 0 and y > 0 and x < side - 1 and y < side - 1


static func _local(cell: int, columns: int, corner: Vector2i, side: int) -> int:
	return (cell / columns - corner.y) * side + cell % columns - corner.x


# La casella aperta più vicina a un punto fra quelle dal cui centro ci si arriva dritti; -1 se
# non ce n'è.
static func _door(shape: MapShape, p: Vector2) -> int:
	var columns: int = shape.route_size().x
	var middle: int = shape.route_index(p)
	for ring: int in DOOR_RINGS + 1:
		var best: int = -1
		var least: float = INF
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var center: Vector2 = shape.route_point(middle) + Vector2(x, y) * shape.route_cell()
				var cell: int = shape.route_index(center)
				var away: float = p.distance_squared_to(center)
				if cell >= 0 and away < least and shape.routes()[cell] & MapShape.ROUTE_NO_WALK == 0 \
						and _is_open_line(shape, p, center):
					least = away
					best = cell
		if best >= 0:
			return best
	return -1


static func _is_open_line(shape: MapShape, from: Vector2, to: Vector2) -> bool:
	return shape.reached(from, to, false) == to


# Le caselle da start a goal; vuoto se non ci si arriva. Si prende sempre quella da cui la strada
# già fatta più quella che manca, a dir poco, è più corta: le attese stanno in file, una per
# lunghezza, e la prima fila non vuota va solo avanti. Di sbieco si passa solo fra due caselle
# aperte, e accanto a un ostacolo si chiede alla forma se fra i due centri si passa davvero: uno
# spigolo più sottile di una casella può stare in mezzo.
static func _search(shape: MapShape, cells: PackedByteArray, corner: Vector2i, side: int, start: int, goal: int,
		most_cells: int) -> PackedInt32Array:
	var cost := PackedInt32Array()
	cost.resize(side * side)
	cost.fill(UNKNOWN)
	var before := PackedInt32Array()
	before.resize(side * side)
	cost[start] = 0
	before[start] = start
	var goal_x: int = goal % side
	var goal_y: int = goal / side
	# I costi sono pari: una fila ogni due.
	var least: int = _to_go(start % side - goal_x, start / side - goal_y)
	var queues: Array[PackedInt32Array] = [PackedInt32Array([start])]
	var at: int = 0
	var columns: int = shape.route_size().x
	# I segni della mappa: se la casella delle altezze è mezza di queste, tre letture coprono il
	# tratto fra due centri, e se non ce n'è nessuno si passa di sicuro.
	var marks: PackedByteArray = shape.marks()
	var marks_columns: int = shape.grid_size().x
	var reads: bool = not marks.is_empty() and is_equal_approx(shape.route_cell(), shape.cell * 2.0)
	var left: int = most_cells
	while left > 0 and at < queues.size():
		if queues[at].is_empty():
			at += 1
			continue
		var c: int = queues[at][-1]
		queues[at].remove_at(queues[at].size() - 1)
		if cells[c] == TAKEN:
			continue  # era in più di una fila
		cells[c] = TAKEN
		if c == goal:
			break
		left -= 1
		var column: int = corner.x + c % side
		var row: int = corner.y + c / side
		var mark: int = (row * 2 + 1) * marks_columns + column * 2 + 1
		for y: int in [-1, 0, 1]:
			for x: int in [-1, 0, 1]:
				var n: int = c + y * side + x
				if cells[n] != OPEN:
					continue
				var is_slanted: bool = x != 0 and y != 0
				var total: int = cost[c] + (SLANTED if is_slanted else STRAIGHT)
				if total >= cost[n] or (is_slanted and (cells[c + x] == SHUT or cells[c + y * side] == SHUT)):
					continue
				var half: int = y * marks_columns + x
				if not (reads and marks[mark] | marks[mark + half] | marks[mark + half * 2] == 0):
					var cell: int = row * columns + column
					var key: int = cell * 9 + (y + 1) * 3 + x + 1
					if not _passes.has(key):
						_passes[key] = _is_open_line(shape, shape.route_point(cell), shape.route_point(cell + y * columns + x))
					if not _passes[key]:
						continue
				cost[n] = total
				before[n] = c
				var queue: int = (total + _to_go(n % side - goal_x, n / side - goal_y) - least) / 2
				while queues.size() <= queue:
					queues.append(PackedInt32Array())
				queues[queue].append(n)
	var line := PackedInt32Array()
	if cells[goal] != TAKEN:
		return line
	var cell: int = goal
	while cell != start:
		line.append(cell)
		cell = before[cell]
	line.append(start)
	line.reverse()
	return line


# Quanta strada manca a dir poco, se in mezzo non c'è niente.
static func _to_go(across: int, down: int) -> int:
	var longer: int = maxi(absi(across), absi(down))
	return longer * STRAIGHT + (absi(across) + absi(down) - longer) * (SLANTED - STRAIGHT)


# Toglie i punti che si possono saltare: da ognuno si va dritti al più lontano dei prossimi che si
# vede.
static func _tightened(shape: MapShape, from: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array()
	var at: Vector2 = from
	for i: int in points.size() - 1:
		if not _is_open_line(shape, at, points[i + 1]):
			kept.append(points[i])
			at = points[i]
	kept.append(points[-1])
	return kept
