class_name HordeField
extends RefCounted
## La strada verso il domatore sulla griglia delle strade della mappa (MapShape.routes), per
## tutta l'orda insieme: si cerca da lui verso fuori, un pezzetto per fotogramma, dentro un
## quadrato attorno a lui; poi ogni nemico legge la sua casella. Conti puri: la possiede
## Horde, che la fa avanzare e le chiede da che parte andare. Due strade, chi cammina e chi
## fluttua, cercate una dopo l'altra. Finché la ricerca nuova non è finita vale quella di
## prima, tutta intera.

## Quanto costa passare alla casella accanto, dritto e di sbieco (decimi di casella).
const STRAIGHT: int = 10
const SLANTED: int = 14
## In `next`: da questa casella si va dritti dal domatore; o la ricerca non ci è arrivata.
const GO_STRAIGHT: int = -1
const LOST: int = -(1 << 30)
const UNKNOWN: int = 1 << 30
## In `next`, per una casella chiusa: WAY_OUT meno la casella accanto da cui se ne esce.
const WAY_OUT: int = -2
## Quanto dev'essere sgombra la linea verso il domatore perché una casella lo veda (0-1): sotto,
## c'è un ostacolo a meno di una o due caselle dalla linea.
const CLEAR: float = 0.95
## In una casella della finestra: già presa dalla ricerca di chi cammina, o di chi fluttua.
const TAKEN: Array[int] = [64, 128]
## Le caselle chiuse a meno di tanto dal domatore (come i costi): di lì si va dritti da lui, che
## può stare appoggiato a una riva, in una casella chiusa.
const BESIDE: int = 20
## In una casella della finestra: al suo centro la mappa ha un segno (MapShape.marks)
## che conta per chi cammina, o per chi fluttua.
const MARKED: Array[int] = [16, 32]
## Se fra due caselle vicine si passa lo dicono i punti che dividono il tratto in tante parti; e
## chiederlo dura come guardare tante caselle.
const PASSAGE_PARTS: int = 8
const PASSAGE_CELLS: int = 6
## Per quanti giri attorno a un domatore in una casella chiusa si cerca da dove partire.
const SEED_RINGS: int = 3


# Una ricerca: da dove, e per ogni genere (0 cammina, 1 fluttua) quanto è lunga la strada da
# ogni casella e qual è la prossima.
class Tables:
	var goal := Vector2.INF
	var goal_cell := -Vector2i.ONE
	## L'angolo della finestra, in unità.
	var corner := Vector2.ZERO
	var costs: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	var nexts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]


var _shape: MapShape = null
var _reach: float = 0.0
var _cells_per_frame: int = 0
var _per_unit: float = 0.0
# Il lato della finestra in caselle, con una cornice chiusa attorno, e la casella di mezzo.
var _side: int = 0
var _middle: int = 0
var _inner: float = 0.0
# La direzione verso ognuna delle otto caselle attorno: al posto (altra - questa + lato + 1).
var _steps := PackedVector2Array()

# Quella che si legge, quella che si sta cercando (null = nessuna) e quella da riusare.
var _done: Tables = null
var _running: Tables = null
var _spare: Array[Tables] = []

# La ricerca in corso: genere, caselle chiuse (coi bit di MapShape), quanto è sgombra la linea
# verso il domatore, e chi è in attesa. Due file bastano per averli in ordine di strada: chi
# arriva di dritto e chi di sbieco costa sempre almeno quanto chi è già nella stessa fila.
var _kind: int = 0
var _cells := PackedByteArray()
var _sight := PackedFloat32Array()
var _queue := PackedInt32Array()
var _queue_at: int = 0
var _slanted := PackedInt32Array()
var _slanted_at: int = 0
# Le poche che hanno dovuto cambiare strada (vedi _passes) e costano più di chi è in fila.
var _late := PackedInt32Array()
var _slice_usec: int = 0
# Se fra due caselle aperte e vicine si passa davvero: uno spigolo più sottile di una casella
# può stare fra i due centri. Si chiede alla forma una volta sola, e solo dove c'è un segno.
var _passages: Dictionary[int, bool] = {}


## La mappa (con le strade), quanto lontano dal domatore si cerca, in unità, e quante caselle
## si guardano al massimo in un fotogramma.
func setup(shape: MapShape, reach: float, cells_per_frame: int) -> void:
	_shape = shape
	_reach = reach
	_cells_per_frame = cells_per_frame
	_per_unit = 1.0 / shape.route_cell()
	_middle = ceili(reach * _per_unit) + 1
	_side = _middle * 2 + 1
	_inner = _side - 1.0
	_steps.resize(_side * 2 + 3)
	for y: int in [-1, 0, 1]:
		for x: int in [-1, 0, 1]:
			_steps[y * _side + x + _side + 1] = Vector2(x, y).normalized()
	_passages.clear()
	_done = null
	_running = null
	_spare = [Tables.new(), Tables.new()]


## La mappa su cui si cerca.
func shape() -> MapShape:
	return _shape


## Una fetta di ricerca. Una volta per fotogramma vero.
func advance(goal: Vector2) -> void:
	var began: int = Time.get_ticks_usec()
	# Il domatore non è più lì: né quella vecchia né quella a metà servono.
	if _done != null and goal.distance_to(_done.goal) > _reach * 0.5:
		_spare.append(_done)
		_done = null
	if _running != null and goal.distance_to(_running.goal) > _reach * 0.5:
		_spare.append(_running)
		_running = null
	if _running != null:
		_search()
	elif _done == null or _done.goal_cell != _cell_at(goal):
		_begin(goal)
	_slice_usec = Time.get_ticks_usec() - began


## La direzione da prendere in p per arrivare dal domatore, lunga uno. Zero = si va dritti da
## lui: lo si vede, o si è fuori dalla finestra, o la strada non è pronta.
func heading(p: Vector2, floats: bool) -> Vector2:
	if _done == null:
		return Vector2.ZERO
	var at: Vector2 = (p - _done.corner) * _per_unit
	# Scritto così anche un punto senza numero (NAN) è fuori.
	if not (at.x >= 1.0 and at.y >= 1.0 and at.x < _inner and at.y < _inner):
		return Vector2.ZERO
	var next: int = _done.nexts[int(floats)][int(at.y) * _side + int(at.x)]
	if next == GO_STRAIGHT:
		return Vector2.ZERO
	if next == LOST:
		return _back_on_road(at, int(floats))
	# Da una casella chiusa si esce verso il centro di quella accanto, che è libero di sicuro.
	if next < GO_STRAIGHT:
		next = WAY_OUT - next
		return at.direction_to(Vector2(next % _side + 0.5, next / _side + 0.5))
	# Da una aperta si va nel verso della prossima, senza tirare al suo centro: contro uno
	# spigolo più piccolo di una casella ci si scivola, invece di restarci piantati.
	return _steps[next - (int(at.y) * _side + int(at.x)) + _side + 1]


# In fondo a un cuneo così stretto che le caselle attorno sono chiuse anche loro: verso quella di
# cui si sa la strada. Zero se non ce n'è nessuna.
func _back_on_road(at: Vector2, kind: int) -> Vector2:
	var cell: int = int(at.y) * _side + int(at.x)
	var best: int = cell
	for y: int in [-_side, 0, _side]:
		for x: int in [-1, 0, 1]:
			if _done.costs[kind][cell + y + x] < _done.costs[kind][best]:
				best = cell + y + x
	return Vector2.ZERO if best == cell else at.direction_to(Vector2(best % _side + 0.5, best / _side + 0.5))


## La domanda di tutti insieme, che costa molto meno di heading e way: per ognuno dei primi
## `count` punti, la direzione in `headings` e la strada in `ways`. `kinds` è la specie di
## ognuno, `floats` dice quali fluttuano (1). Dove la direzione è zero la strada non si scrive.
func look(points: PackedVector2Array, kinds: PackedInt32Array, floats: PackedByteArray, count: int,
		headings: PackedVector2Array, ways: PackedFloat32Array) -> void:
	var nexts: Array[PackedInt32Array] = _done.nexts
	var costs: Array[PackedInt32Array] = _done.costs
	var steps: PackedVector2Array = _steps
	var left: float = _done.corner.x
	var top: float = _done.corner.y
	var per_unit: float = _per_unit
	var per_cost: float = 1.0 / (_per_unit * STRAIGHT)
	var side: int = _side
	var inner: float = _inner
	var walk: PackedInt32Array = nexts[0]
	var over: PackedInt32Array = nexts[1]
	for i: int in count:
		var p: Vector2 = points[i]
		var x: float = (p.x - left) * per_unit
		var y: float = (p.y - top) * per_unit
		if not (x >= 1.0 and y >= 1.0 and x < inner and y < inner):
			headings[i] = Vector2.ZERO
			continue
		var cell: int = int(y) * side + int(x)
		var kind: int = floats[kinds[i]]
		var next: int = walk[cell] if kind == 0 else over[cell]
		if next == GO_STRAIGHT:
			headings[i] = Vector2.ZERO
			continue
		headings[i] = steps[next - cell + side + 1] if next >= 0 else heading(p, kind == 1)
		ways[i] = costs[kind][cell] * per_cost


## Quanta strada c'è da p al domatore, in unità, contata a caselle; INF se non si sa.
func way(p: Vector2, floats: bool) -> float:
	if _done == null:
		return INF
	var at: Vector2 = (p - _done.corner) * _per_unit
	if not (at.x >= 1.0 and at.y >= 1.0 and at.x < _inner and at.y < _inner):
		return INF
	var cost: int = _done.costs[int(floats)][int(at.y) * _side + int(at.x)]
	return INF if cost == UNKNOWN else cost / (_per_unit * STRAIGHT)


## Vero se c'è una strada da leggere.
func is_ready() -> bool:
	return _done != null


## Quanto è durata l'ultima fetta, in microsecondi.
func last_slice_usec() -> int:
	return _slice_usec


func _cell_at(p: Vector2) -> Vector2i:
	var index: int = _shape.route_index(p)
	var columns: int = _shape.route_size().x
	return Vector2i(index % columns, index / columns) if index >= 0 else -Vector2i.ONE


# Prepara la finestra attorno al domatore; si cerca dal fotogramma dopo.
func _begin(goal: Vector2) -> void:
	var cell: Vector2i = _cell_at(goal)
	if cell.x < 0:
		return
	_running = _spare.pop_back()
	_running.goal = goal
	_running.goal_cell = cell
	_running.corner = _shape.route_origin() + Vector2(cell - Vector2i.ONE * _middle) * _shape.route_cell()
	_cut_window(cell - Vector2i.ONE * _middle)
	_seed(0)


# Le caselle della finestra, riga per riga: chiuse la cornice e ciò che è fuori dalla mappa.
func _cut_window(from: Vector2i) -> void:
	var routes: PackedByteArray = _shape.routes()
	var size: Vector2i = _shape.route_size()
	var wall := PackedByteArray()
	wall.resize(_side)
	wall.fill(MapShape.ROUTE_NO_WALK | MapShape.ROUTE_NO_FLOAT)
	var left: int = clampi(from.x + 1, 0, size.x)
	var right: int = clampi(from.x + _side - 1, left, size.x)
	_cells = PackedByteArray()
	for row: int in range(from.y, from.y + _side):
		if row <= from.y or row >= from.y + _side - 1 or row < 0 or row >= size.y:
			_cells.append_array(wall)
			continue
		_cells.append_array(wall.slice(0, left - from.x))
		_cells.append_array(routes.slice(row * size.x + left, row * size.x + right))
		_cells.append_array(wall.slice(0, from.x + _side - right))


# Comincia un genere: dalla casella del domatore, o, se lui è appoggiato a una riva e la sua è
# chiusa, dalle prime aperte attorno a cui arriva dritto.
func _seed(kind: int) -> void:
	_kind = kind
	for table: PackedInt32Array in [_running.costs[kind], _running.nexts[kind]]:
		table.resize(_side * _side)
	_running.costs[kind].fill(UNKNOWN)
	_running.nexts[kind].fill(LOST)
	_sight.resize(_side * _side)
	_sight.fill(0.0)
	_queue.clear()
	_queue_at = 0
	_slanted.clear()
	_late.clear()
	_slanted_at = 0
	var shut: int = _shut_bit()
	var root: int = _middle * _side + _middle
	_running.costs[kind][root] = 0
	_running.nexts[kind][root] = GO_STRAIGHT
	_sight[root] = 1.0
	if _cells[root] & shut == 0:
		_queue.append(root)
		return
	for ring: int in range(1, mini(SEED_RINGS, _middle - 1) + 1):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				var cell: int = root + y * _side + x
				if maxi(absi(x), absi(y)) != ring or _cells[cell] & shut != 0:
					continue
				var center: Vector2 = _running.corner + Vector2(_middle + x + 0.5, _middle + y + 0.5) / _per_unit
				if _shape.reached(_running.goal, center, kind == 1) == center:
					_running.costs[kind][cell] = ring * STRAIGHT
					_running.nexts[kind][cell] = GO_STRAIGHT
					_queue.append(cell)
		if not _queue.is_empty():
			break
	# Da qui in poi la sua casella non fa ombra.
	_cells[root] &= ~shut


func _shut_bit() -> int:
	return MapShape.ROUTE_NO_FLOAT if _kind == 1 else MapShape.ROUTE_NO_WALK


# Vero se una di quelle che hanno cambiato strada viene prima dei primi delle due file (-1 = fila
# vuota); la mette in fondo.
func _late_first(first: int, second: int) -> bool:
	var cost: PackedInt32Array = _running.costs[_kind]
	var best: int = 0
	for i: int in _late.size():
		if cost[_late[i]] < cost[_late[best]]:
			best = i
	var cell: int = _late[best]
	_late[best] = _late[-1]
	_late[-1] = cell
	return (first < 0 or cost[cell] <= cost[first]) and (second < 0 or cost[cell] <= cost[second])


# Quanto costa andare da una casella a una delle otto attorno.
func _step(c: int, n: int) -> int:
	return STRAIGHT if absi(n - c) == 1 or absi(n - c) == _side else SLANTED


# Vero se fra due caselle vicine si passa: di sbieco, solo se si passa anche per le due ai lati.
func _passes(c: int, n: int) -> bool:
	var across: int = n % _side - c % _side
	var down: int = n / _side - c / _side
	if across != 0 and down != 0 and not (_passes(c, c + across) and _passes(c + across, n)
			and _passes(c, n - across) and _passes(n - across, n)):
		return false
	var first: int = mini(c, n)
	var from: Vector2 = _running.corner + Vector2(first % _side + 0.5, first / _side + 0.5) / _per_unit
	var key: int = (_shape.route_index(from) * 9 + (absi(down) + 1) * 3 + across * down + (absi(across) if down == 0 else 0) + 1) * 2 + _kind
	if not _passages.has(key):
		var to: Vector2 = from + Vector2(across, down) * (1.0 if first == c else -1.0) / _per_unit
		var free: bool = true
		for k: int in range(1, PASSAGE_PARTS):
			var at: Vector2 = from.lerp(to, float(k) / PASSAGE_PARTS)
			free = free and (not _shape.blocks(at, _kind == 1) or _shape.is_free(at, _kind == 1))
		_passages[key] = free
	return _passages[key]


# La casella attorno a c, fra quelle già prese, da cui la strada è più corta e si passa; se non
# ce n'è, GO_STRAIGHT.
func _other_way(c: int) -> int:
	var cost: PackedInt32Array = _running.costs[_kind]
	var best: int = GO_STRAIGHT
	var least: int = UNKNOWN
	for y: int in [-_side, 0, _side]:
		for x: int in [-1, 0, 1]:
			var n: int = c + x + y
			if n == c or _cells[n] & TAKEN[_kind] == 0 or cost[n] + _step(c, n) >= least:
				continue
			if x != 0 and y != 0 and (_cells[c + x] | _cells[c + y]) & _shut_bit() != 0:
				continue
			if _passes(c, n):
				best = n
				least = cost[n] + _step(c, n)
	return best


# Una fetta: prende le caselle in ordine di strada, e da ognuna guarda le otto attorno. Di
# sbieco solo se sono aperte anche le due ai lati, così non si taglia mai uno spigolo. Una
# casella chiusa accanto a una aperta impara da che parte uscirne, ma di lì non si passa.
func _search() -> void:
	var left: int = _cells_per_frame
	var side: int = _side
	var middle: int = _middle
	var shut: int = _shut_bit()
	var taken: int = TAKEN[_kind]
	var marked: int = MARKED[_kind]
	var cells: PackedByteArray = _cells
	var sight: PackedFloat32Array = _sight
	var cost: PackedInt32Array = _running.costs[_kind]
	var next: PackedInt32Array = _running.nexts[_kind]
	var queue: PackedInt32Array = _queue
	var slanted: PackedInt32Array = _slanted
	var queue_at: int = _queue_at
	var slanted_at: int = _slanted_at
	# Dai numeri di una casella della finestra alla cella dei segni.
	var marks: PackedByteArray = _shape.marks()
	var has_marks: bool = not marks.is_empty()
	var marks_cols: int = _shape.grid_size().x
	# Per chi cammina conta ogni segno, per chi fluttua non quello dell'acqua.
	var unmarked: int = MapShape.NEAR_WATER if _kind == 1 else 0
	var per_cell: float = 1.0 / (_per_unit * _shape.cell)
	var marks_left: float = (_running.corner.x - _shape.rect.position.x) / _shape.cell + per_cell * 0.5 + 0.5
	var marks_top: float = (_running.corner.y - _shape.rect.position.y) / _shape.cell + per_cell * 0.5 + 0.5
	var late: PackedInt32Array = _late
	while left > 0:
		var c: int
		if late and _late_first(queue[queue_at] if queue_at < queue.size() else -1,
				slanted[slanted_at] if slanted_at < slanted.size() else -1):
			c = late[-1]
			late.remove_at(late.size() - 1)
		elif queue_at < queue.size():
			c = queue[queue_at]
			if slanted_at < slanted.size() and cost[slanted[slanted_at]] < cost[c]:
				c = slanted[slanted_at]
				slanted_at += 1
			else:
				queue_at += 1
		elif slanted_at < slanted.size():
			c = slanted[slanted_at]
			slanted_at += 1
		else:
			break
		if cells[c] & taken != 0:
			continue  # era in tutte e due le file
		cells[c] |= taken
		left -= 1
		# Se fra questa e la prossima c'è uno spigolo di mezzo, si passa da un'altra.
		var parent: int = next[c]
		var column: int = c % side
		var row: int = c / side
		if has_marks:
			var mark: int = marks[int(marks_top + row * per_cell) * marks_cols + int(marks_left + column * per_cell)]
			if mark != 0 and mark != unmarked:
				cells[c] |= marked
			if parent >= 0:
				mark = marks[int(marks_top + (row + parent / side) * 0.5 * per_cell) * marks_cols
						+ int(marks_left + (column + parent % side) * 0.5 * per_cell)]
			if parent >= 0 and ((mark != 0 and mark != unmarked) or (cells[c] | cells[parent]) & marked != 0):
				var asked: int = _passages.size()
				var passes: bool = _passes(c, parent)
				if not passes:
					# Torna in attesa col costo dell'altra strada; se non ce n'è ancora una, ci si
					# arriverà da un'altra parte.
					parent = _other_way(c)
					next[c] = LOST if parent == GO_STRAIGHT else parent
					cost[c] = UNKNOWN if parent == GO_STRAIGHT else cost[parent] + _step(c, parent)
					cells[c] &= ~taken
					if parent != GO_STRAIGHT:
						_late.append(c)
				left -= (_passages.size() - asked) * PASSAGE_CELLS
				if not passes:
					continue
		# Il domatore si vede da qui? Lo dicono le due caselle da cui passa la linea verso di
		# lui, già prese, ognuna per quanto la linea le è vicina.
		var x: int = column - middle
		var y: int = row - middle
		var sees: bool = true
		if x != 0 or y != 0:
			var by_x: int = signi(x)
			var by_y: int = signi(y) * side
			var clear: float = 0.0
			if (cells[c - by_x] | cells[c - by_y] | cells[c - by_x - by_y]) & shut == 0 or x == 0 or y == 0:
				var wide: int = absi(x)
				var deep: int = absi(y)
				if wide >= deep:
					clear = lerpf(sight[c - by_x], sight[c - by_x - by_y], float(deep) / wide)
				else:
					clear = lerpf(sight[c - by_y], sight[c - by_x - by_y], float(wide) / deep)
			sight[c] = clear
			sees = clear >= CLEAR
			if sees:
				next[c] = GO_STRAIGHT
		# Le quattro accanto.
		var from: int = GO_STRAIGHT if cost[c] < BESIDE else WAY_OUT - c
		var here: int = cost[c] + STRAIGHT
		var n: int = c - 1
		var west: bool = cells[n] & shut == 0
		if here < cost[n]:
			cost[n] = here
			next[n] = c if west else from
			if west:
				queue.append(n)
		n = c + 1
		var east: bool = cells[n] & shut == 0
		if here < cost[n]:
			cost[n] = here
			next[n] = c if east else from
			if east:
				queue.append(n)
		n = c - side
		var north: bool = cells[n] & shut == 0
		if here < cost[n]:
			cost[n] = here
			next[n] = c if north else from
			if north:
				queue.append(n)
		n = c + side
		var south: bool = cells[n] & shut == 0
		if here < cost[n]:
			cost[n] = here
			next[n] = c if south else from
			if south:
				queue.append(n)
		# E le quattro di sbieco.
		here += SLANTED - STRAIGHT
		if north:
			n = c - side - 1
			if west and here < cost[n]:
				cost[n] = here
				if cells[n] & shut == 0:
					next[n] = c
					slanted.append(n)
				else:
					next[n] = from
			n = c - side + 1
			if east and here < cost[n]:
				cost[n] = here
				if cells[n] & shut == 0:
					next[n] = c
					slanted.append(n)
				else:
					next[n] = from
		if south:
			n = c + side - 1
			if west and here < cost[n]:
				cost[n] = here
				if cells[n] & shut == 0:
					next[n] = c
					slanted.append(n)
				else:
					next[n] = from
			n = c + side + 1
			if east and here < cost[n]:
				cost[n] = here
				if cells[n] & shut == 0:
					next[n] = c
					slanted.append(n)
				else:
					next[n] = from
	_queue_at = queue_at
	_slanted_at = slanted_at
	if queue_at < queue.size() or slanted_at < slanted.size() or not _late.is_empty():
		return
	if _kind == 0:
		_seed(1)
		return
	if _done != null:
		_spare.append(_done)
	_done = _running
	_running = null
