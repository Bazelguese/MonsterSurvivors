class_name MapShape
extends Resource
## La forma della mappa: dove si sta, a che quota, e dove non si passa. Serve a chi
## cammina, non a chi disegna (MapLook). I valori li scrive il forno delle mappe
## (tools/map_bake.py) in data/maps/<mappa>_shape.tres.
## Le domande su dove si può stare sono di tre tipi. Sul bordo, esatte, per pochi
## (nearest_inside, walked, clipped): guardano solo la linea su cui ci si ferma. Sul bordo,
## svelte, per i tanti (is_outside, slid): risponde la griglia. Su bordo e ostacoli insieme,
## esatte, per pochi (is_free, nearest_free, stepped, reached, e shot_end per i proiettili):
## `floats` dice se chi chiede fluttua, cioè passa sopra l'acqua. Per l'orda, che è di tanti,
## c'è blocks: legge i segni della griglia e dice chi deve fare il passo esatto (stepped); e
## c'è la griglia delle strade (routes), più rada, su cui cercare la via. Senza linea le
## domande sul bordo rispondono "sì, dove vuoi", e gli ostacoli valgono lo stesso.
## Assi: x verso est, z verso sud (verso la camera); il centro del campo è
## vicino all'origine. Nei Vector2 la y è la z del mondo.

## In walk_image: oltre la linea su cui ci si ferma; vicino a una roccia o al bordo; vicino
## all'acqua. Dove non c'è niente di tutto questo c'è 0.
const OUTSIDE: int = 1
const NEAR_ROCK: int = 2
const NEAR_WATER: int = 3
## I bit di route_image: la casella è chiusa per chi cammina, o per chi fluttua.
const ROUTE_NO_WALK: int = 1
const ROUTE_NO_FLOAT: int = 2
## Quanto un punto può scostarsi dalla linea ed esserci ancora sopra (unità). Chi si ferma
## contro un ostacolo ne resta fuori di tanto.
const ON_LINE: float = 0.001
## Il lato di una casella dell'indice, in lunghezze medie di un pezzo: così in ogni casella
## ce ne sono pochi, per quanto fitti siano.
const BUCKET_PIECES: float = 2.0
## Le rive ricordate per la folla (pushed_free): il lato di un quadretto, e quanto si resta più in
## là dalla riva perché vada bene anche dove è un po' curva. In celle delle altezze.
const SHORE_SIDE: float = 0.5
const SHORE_GAP: float = 0.02
## In quante parti per lato si guarda un quadretto prima di fidarsi della sua riva; e il segno di
## quelli di cui non ci si fida (un verso nullo: nessuno ci è mai oltre).
const SHORE_LOOKS: int = 4
const NO_SHORE: Vector4 = Vector4.ZERO
## Quanto può allungarsi un pezzo di passo (stepped) scivolando attorno a un corpo tondo: un pezzo
## è al più mezzo raggio, e lì fa 1,035. Di più vuol dire che ha tagliato uno spigolo: lo si
## accorcia della metà, al più tante volte.
const SLIDE_MOST: float = 1.04
const SLIDE_HALVINGS: int = 5

## Tutto il terreno, in unità del mondo.
@export var rect: Rect2 = Rect2()
## Lato di una cella delle altezze.
@export var cell: float = 0.0
## Il riquadro del campo calpestabile.
@export var field: Rect2 = Rect2()
## Dove parte il domatore.
@export var start: Vector2 = Vector2.ZERO
## Le altezze: rosso = byte alto, verde = byte basso, fra height_min e
## height_max. Riga = z, colonna = x.
@export var height_image: Texture2D
@export var height_min: float = 0.0
@export var height_max: float = 0.0
## Il tetto: il più alto fra il terreno e la cima delle rocce (tutte, anche quelle
## dentro il campo). Scritto come height_image, fra roof_min e roof_max. Non sta mai
## sotto la pietra vera; attorno a ogni roccia è largo fino a una cella di più.
@export var roof_image: Texture2D
@export var roof_min: float = 0.0
@export var roof_max: float = 0.0
## Il pavimento dell'occhio, per la telecamera: il tetto con una falda che attorno a ogni cosa
## alta scende piano, così la quota non ha gradini. Scritto come height_image, fra
## eye_floor_min e eye_floor_max.
@export var eye_floor_image: Texture2D
@export var eye_floor_min: float = 0.0
@export var eye_floor_max: float = 0.0
## Dove si può stare, un byte per ognuna delle altezze: 1 (OUTSIDE) = oltre la linea su cui
## ci si ferma; dentro, 2 (NEAR_ROCK) o 3 (NEAR_WATER) = entro mezza diagonale di una cella
## c'è un punto vietato, spazio di chi cammina compreso; 0 = in tutta la cella si passa. Negli
## spigoli di acqua e guadi i segni sono un pelo più larghi del necessario.
@export var walk_image: Texture2D
## Le strade, per chi cerca la via: un byte per casella da route_side unità, coi bit
## ROUTE_NO_WALK e ROUTE_NO_FLOAT, giudicata al centro come is_free. Riga = z, colonna = x.
@export var route_image: Texture2D
@export var route_side: float = 0.0
@export var obstacles: Array[MapObstacle] = []
## I centri dei guadi.
@export var fords: PackedVector2Array = PackedVector2Array()
## Diametro del cerchio di un guado: si è "in acqua" entro il raggio
## dell'ostacolo d'acqua e più lontani di ford_width / 2 da ogni guado. Sulle
## rive il varco dove si passa è più stretto di così.
@export var ford_width: float = 0.0
## In quanto spazio, oltre il cerchio del guado, il letto torna profondo.
@export var ford_ramp: float = 0.0
## Quanto chi cammina o fluttua si tiene lontano dalla forma di una roccia, e chi cammina da
## quella dell'acqua. Il cerchio di un guado resta intero. Il bordo non ne ha bisogno: il suo
## spessore lo comprende già.
@export var rock_room: float = 0.0
@export var water_room: float = 0.0
## Punti di controllo scritti dal forno, con la loro altezza vera.
@export var probe_points: PackedVector2Array = PackedVector2Array()
@export var probe_heights: PackedFloat32Array = PackedFloat32Array()
## Lo stesso per il tetto: la prima metà dei punti sta sulle rocce.
@export var roof_probe_points: PackedVector2Array = PackedVector2Array()
@export var roof_probe_heights: PackedFloat32Array = PackedFloat32Array()

var _heights: PackedFloat32Array = PackedFloat32Array()
var _roofs: PackedFloat32Array = PackedFloat32Array()
var _eye_floors: PackedFloat32Array = PackedFloat32Array()
# La linea su cui ci si ferma, il suo riquadro e la griglia di dove si può stare. Possono
# essere vuote davvero: a parte, se sono già state lette.
var _line: PackedVector2Array = PackedVector2Array()
var _border: Border = null
var _bounds: Rect2 = Rect2()
var _line_read: bool = false
var _walk: PackedByteArray = PackedByteArray()
var _walk_read: bool = false
# Se nella griglia ci sono i segni di roccia e acqua, e quante celle ha in una riga.
var _marked: bool = false
var _walk_columns: int = 0
var _routes: PackedByteArray = PackedByteArray()
var _routes_read: bool = false
var _routes_size: Vector2i = Vector2i.ZERO
# Dove può stare chi cammina e chi fluttua, e dove può volare un proiettile. Si preparano
# alla prima domanda.
var _walkers: Ground = null
var _floaters: Ground = null
var _shots: Ground = null
var _shores: Dictionary[Vector3i, Vector4] = {}  # punto e verso della riva (pushed_free)


## Le altezze di tutta la griglia, riga dopo riga. Si decodificano alla prima
## richiesta e poi si tengono.
func heights() -> PackedFloat32Array:
	if _heights.is_empty():
		_heights = _decode_table(height_image, height_min, height_max, "delle altezze")
	return _heights


## Il tetto su tutta la griglia, nello stesso ordine.
func roofs() -> PackedFloat32Array:
	if _roofs.is_empty():
		_roofs = _decode_table(roof_image, roof_min, roof_max, "del tetto")
	return _roofs


## Quante altezze per riga (x) e quante righe (z), estremi compresi.
func grid_size() -> Vector2i:
	return Vector2i(roundi(rect.size.x / cell) + 1, roundi(rect.size.y / cell) + 1)


## L'altezza del terreno in un punto (x, z), mediata fra le quattro vicine.
## Fuori mappa vale il bordo più vicino.
func height_at(p: Vector2) -> float:
	return _read_table(heights(), p)


## La quota del tetto (terreno o roccia) in un punto (x, z). Fuori mappa vale il bordo
## più vicino.
func roof_at(p: Vector2) -> float:
	return _read_table(roofs(), p)


## Vero se la mappa ha il pavimento dell'occhio. Non legge nessuna immagine.
func has_eye_floor() -> bool:
	return eye_floor_image != null


## La quota sopra cui la telecamera deve stare in un punto (x, z), margine escluso. Fuori
## mappa vale il bordo più vicino. Senza la sua immagine (has_eye_floor falso) vale il tetto;
## senza nemmeno quello il terreno; senza niente 0.
func eye_floor_at(p: Vector2) -> float:
	if has_eye_floor():
		if _eye_floors.is_empty():
			_eye_floors = _decode_table(eye_floor_image, eye_floor_min, eye_floor_max, "del pavimento dell'occhio")
		return _read_table(_eye_floors, p)
	if roof_image != null:
		return roof_at(p)
	return height_at(p) if height_image != null else 0.0


## La linea su cui si ferma chi cammina: dentro il bordo, a un raggio da lui. È chiusa (il
## primo punto è ripetuto in fondo); vuota se non c'è bordo, o se rientrando si spezza in
## più pezzi.
func stop_line() -> PackedVector2Array:
	_read_line()
	return _line


## Il riquadro che contiene la linea su cui ci si ferma; senza linea, quello del campo.
func bounds() -> Rect2:
	_read_line()
	return field if _line.is_empty() else _bounds


## Vero se un punto (x, z) sta oltre la linea su cui ci si ferma, o fuori dalla mappa.
## Risponde la griglia (la cella più vicina): a ridosso della linea può sbagliare di
## mezza diagonale di una cella. Senza linea o senza griglia è sempre falso.
func is_outside(p: Vector2) -> bool:
	if not _walk_read:
		_read_walk()
	if _walk.is_empty():
		return false
	# Scritto così anche un punto senza numero (NAN) è fuori.
	if not (p.x >= rect.position.x and p.x <= rect.end.x
			and p.y >= rect.position.y and p.y <= rect.end.y):
		return true
	var column: int = roundi((p.x - rect.position.x) / cell)
	var row: int = roundi((p.y - rect.position.y) / cell)
	return _walk[row * grid_size().x + column] == OUTSIDE


## Vero se la griglia dice anche dove sono rocce e acqua. Falso senza la sua immagine, senza
## una linea su cui fermarsi, o con una griglia sfornata quando i segni non c'erano.
func has_marks() -> bool:
	if not _walk_read:
		_read_walk()
	return _marked


## La domanda dei tanti: una lettura sola. Falso = in quel punto si può stare di sicuro
## (is_free è vero). Vero = lì vicino c'è qualcosa che ferma, o si è fuori dalla mappa: chi
## ci va deve fare il passo esatto (stepped). Una griglia senza segni (has_marks falso) non
## sa niente, e la risposta è sempre vero.
func blocks(p: Vector2, floats: bool) -> bool:
	if not _walk_read:
		_read_walk()
	# Scritto così anche un punto senza numero (NAN) è fuori.
	if not (_marked and p.x >= rect.position.x and p.x <= rect.end.x
			and p.y >= rect.position.y and p.y <= rect.end.y):
		return true
	var mark: int = _walk[roundi((p.y - rect.position.y) / cell) * _walk_columns
			+ roundi((p.x - rect.position.x) / cell)]
	return mark != 0 and not (floats and mark == NEAR_WATER)


## I segni, riga dopo riga (grid_size), per chi ha troppi punti da chiedere per chiamare blocks
## a ognuno: 0 nella cella più vicina = in quel punto si può stare di sicuro, camminando e
## fluttuando; per tutto il resto risponde blocks. Vuoti se non ci sono (has_marks falso). Si
## leggono e basta.
func marks() -> PackedByteArray:
	return _walk if has_marks() else PackedByteArray()


## Vero se la mappa ha la griglia delle strade.
func has_routes() -> bool:
	return not routes().is_empty()


## La griglia delle strade, riga dopo riga, coi bit ROUTE_NO_WALK e ROUTE_NO_FLOAT. Vuota se
## la mappa non ce l'ha: vuol dire "non si sa", non "tutto aperto". Si legge e basta.
func routes() -> PackedByteArray:
	if not _routes_read:
		_read_routes()
	return _routes


## Quante caselle per riga (x) e quante righe (z); zero se la mappa non ha strade.
func route_size() -> Vector2i:
	if not _routes_read:
		_read_routes()
	return _routes_size


## Il lato di una casella delle strade, in unità.
func route_cell() -> float:
	return route_side


## L'angolo nord-ovest della prima casella delle strade: il suo centro è mezza casella più in
## là.
func route_origin() -> Vector2:
	return rect.position


## Il numero della casella delle strade in cui sta un punto; -1 fuori, o senza strade.
func route_index(p: Vector2) -> int:
	var size: Vector2i = route_size()
	var at: Vector2 = (p - route_origin()) / route_side if size.x > 0 else Vector2.INF
	# Scritto così anche un punto senza numero (NAN) è fuori.
	if not (at.x >= 0.0 and at.x < size.x and at.y >= 0.0 and at.y < size.y):
		return -1
	return int(at.y) * size.x + int(at.x)


## Il centro di una casella delle strade; senza strade non ce n'è nessuna, e torna INF.
func route_point(index: int) -> Vector2:
	var columns: int = route_size().x
	if columns == 0:
		return Vector2.INF
	return route_origin() + Vector2(index % columns + 0.5, index / columns + 0.5) * route_side


## Il punto stesso se è dentro la linea su cui ci si ferma, se no il punto più vicino della
## linea.
func nearest_inside(p: Vector2) -> Vector2:
	_read_line()
	return p if _border == null or _border.holds(p) else _border.nearest(p)


## Dove arriva chi cammina da `from` verso `to`: si ferma sulla linea, e spinto di sbieco
## ci scivola lungo. Un passo lungo si fa a pezzi di una cella, e a ogni pezzo chi esce
## torna sul punto più vicino della linea. Anche un passo lungo zero riporta dentro.
func walked(from: Vector2, to: Vector2) -> Vector2:
	if stop_line().is_empty():
		return to
	var step: Vector2 = to - from
	if step.is_zero_approx() or not step.is_finite():
		return nearest_inside(from)
	var pieces: int = ceili(step.length() / cell)
	var at: Vector2 = from
	for i: int in pieces:
		at = nearest_inside(at + step / pieces)
	return at


## Il passo dei tanti, sulla griglia: se `to` è oltre la linea si prova a muoversi solo
## lungo x, poi solo lungo z, e se no si resta dove si è.
## Metà dei punti della linea sta in celle segnate oltre: chi parte da lì resterebbe
## piantato, e fa il passo esatto (walked).
func slid(from: Vector2, to: Vector2) -> Vector2:
	if is_outside(from):
		return walked(from, to)
	if not is_outside(to):
		return to
	var along_x := Vector2(to.x, from.y)
	if not is_outside(along_x):
		return along_x
	var along_z := Vector2(from.x, to.y)
	return from if is_outside(along_z) else along_z


## `to` se andandoci dritti da `from` non si esce dalla linea, se no il primo punto in cui
## la si attraversa. Chi sta proprio sulla linea può andare verso dentro. Un `from` oltre
## la linea vale il suo punto più vicino.
func clipped(from: Vector2, to: Vector2) -> Vector2:
	_read_line()
	if _border == null:
		return to
	var start: Vector2 = nearest_inside(from)
	# Quanto è lontano da `start` ogni punto in cui il tratto tocca la linea, e la fine.
	var length: float = start.distance_to(to)
	var marks := PackedFloat32Array([length])
	for i: int in _border.near_segment(start, to):
		var hit: Variant = Geometry2D.segment_intersects_segment(start, to, _line[i], _line[i + 1])
		if hit != null:
			marks.append(start.distance_to(hit))
	marks.sort()
	# Fra un tocco e l'altro si è tutti dentro o tutti fuori: basta guardare a metà.
	var reached: float = 0.0
	for mark: float in marks:
		if mark - reached > ON_LINE:
			var middle: Vector2 = start.move_toward(to, (reached + mark) * 0.5)
			if nearest_inside(middle).distance_to(middle) > ON_LINE:
				return start.move_toward(to, reached)
		reached = mark
	return to


## Vero se in un punto (x, z) si può stare: dentro la linea su cui ci si ferma (o sopra la
## linea), fuori dalle rocce e, per chi non fluttua, fuori dall'acqua, guadi a parte.
func is_free(p: Vector2, floats: bool) -> bool:
	return _ground(floats).is_free(p)


## Il punto stesso se è libero, se no il punto libero più vicino, che può stare anche
## sull'altra riva. Da un punto senza numero si torna alla partenza. Se di libero non c'è
## niente torna il punto stesso.
func nearest_free(p: Vector2, floats: bool) -> Vector2:
	return _ground(floats).nearest(p if p.is_finite() else start)


## Come nearest_free, per la folla spinta contro una riva: `from` è il punto libero da cui p è
## partito, con un passo corto (mezzo sure_step al più). Lì vicino la riva è quasi dritta: si
## prova il lato trovato l'ultima volta in quel quadretto, che costa un quarto, e la domanda
## esatta (is_free) dice se va bene; se no si cerca davvero. Il punto che torna è sempre libero;
## di solito è SHORE_GAP più in là di quello più vicino, accanto a uno spigolo qualche centesimo.
func pushed_free(from: Vector2, p: Vector2, floats: bool) -> Vector2:
	var side: float = cell * SHORE_SIDE
	if not p.is_finite() or side <= 0.0:
		return nearest_free(p, floats)
	var key := Vector3i(floori(p.x / side), floori(p.y / side), int(floats))
	var shore: Variant = _shores.get(key)
	if shore != null:
		var line: Vector4 = shore
		var out := Vector2(line.z, line.w)
		var deep: float = (Vector2(line.x, line.y) - p).dot(out)
		if deep > 0.0:
			# Mai più in là di quanto è `from`: al di là di una lingua d'acqua non ci si finisce.
			var gap: float = cell * SHORE_GAP
			var moved: Vector2 = p + out * (deep + gap)
			if (deep + gap) <= from.distance_to(p) + gap * 2.0 and is_free(moved, floats):
				return moved
	var near: Vector2 = nearest_free(p, floats)
	if near != p and shore == null:
		var out: Vector2 = p.direction_to(near)
		_shores[key] = Vector4(near.x, near.y, out.x, out.y) if _is_shore(key, near, out) else NO_SHORE
	return near


# Vero se in tutto il quadretto, al di là di quella riva, non si può stare: se no (uno spigolo, il
# bordo di un guado) spingerebbe via anche chi è in un punto libero.
func _is_shore(key: Vector3i, near: Vector2, out: Vector2) -> bool:
	var side: float = cell * SHORE_SIDE
	for y: int in SHORE_LOOKS + 1:
		for x: int in SHORE_LOOKS + 1:
			var at: Vector2 = (Vector2(key.x, key.y) + Vector2(x, y) / SHORE_LOOKS) * side
			if (near - at).dot(out) > cell * SHORE_GAP and is_free(at, key.z == 1):
				return false
	return true


## Dove arriva chi va da `from` verso `to` coi suoi piedi, o fluttuando: si ferma contro
## bordo e ostacoli, e spinto di sbieco ci scivola lungo. Come walked, a pezzi di una cella
## al più: ogni pezzo finisce in un punto libero, e non è mai più lungo di quello chiesto (se
## non di poco, girando attorno a una roccia): accanto a uno spigolo si scivola fino alla
## punta e poi si gira, senza saltare di là. Se `from` non è libero parte dal punto libero più
## vicino.
func stepped(from: Vector2, to: Vector2, floats: bool) -> Vector2:
	var ground: Ground = _ground(floats)
	var at: Vector2 = nearest_free(from, floats)
	var step: Vector2 = to - at
	if step.is_zero_approx() or not step.is_finite():
		return at
	# Mai più di un quarto dell'ostacolo più sottile: così non lo si scavalca.
	var piece: float = ground.thinnest * 0.5
	if cell > 0.0:
		piece = minf(cell, piece)
	# Né griglia né corpi: non c'è una misura, si fa un passo solo.
	if not is_finite(piece):
		return ground.nearest(to)
	var pieces: int = ceili(step.length() / piece)
	for i: int in pieces:
		at = ground.paced(at, step / pieces)
	return at


## Un passo più corto di così, fra due punti liberi, non può aver scavalcato un ostacolo: è
## quanto è largo il più sottile, con lo spazio di chi cammina. INF se non ce ne sono.
func sure_step() -> float:
	return _ground(false).thinnest * 2.0


## Dove arriva uno scatto dritto da `from` a `to`: `to` se il tratto è tutto libero, se no
## l'ultimo punto libero prima di uscirne. Se `from` non è libero parte dal punto libero più
## vicino.
func reached(from: Vector2, to: Vector2, floats: bool) -> Vector2:
	var at: Vector2 = nearest_free(from, floats)
	return _ground(floats).straight(at, to) if to.is_finite() else at


## Dove arriva un proiettile da `from` verso `to`: il primo punto in cui entra nella forma di
## un ostacolo che ferma i tiri, senza lo spazio di chi cammina (per il bordo è la linea su
## cui ci si ferma), o `to`. Se `from` è già lì dentro non parte.
func shot_end(from: Vector2, to: Vector2) -> Vector2:
	if _shots == null:
		_shots = _read_ground(func(obstacle: MapObstacle) -> bool: return obstacle.stops_shots, 0.0, 0.0)
	return _shots.straight(from, to) if to.is_finite() and _shots.is_free(from) else from


## Il punto di una spezzata più vicino a `p`. Le guarda tutte: per la linea su cui ci si
## ferma c'è nearest_inside.
static func nearest_on(p: Vector2, line: PackedVector2Array) -> Vector2:
	var nearest := Vector2.INF
	for i: int in line.size() - 1:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		if p.distance_squared_to(near) < p.distance_squared_to(nearest):
			nearest = near
	return nearest


func _read_line() -> void:
	if _line_read:
		return
	_line_read = true
	for obstacle: MapObstacle in obstacles:
		if obstacle.kind != MapObstacle.Kind.BORDER:
			continue
		var lines: Array[PackedVector2Array] = Geometry2D.offset_polygon(obstacle.points,
				-obstacle.radius, Geometry2D.JOIN_ROUND)
		if lines.size() == 1:
			_line = lines[0]
			_line.append(_line[0])
			_bounds = Rect2(_line[0], Vector2.ZERO)
			for point: Vector2 in _line:
				_bounds = _bounds.expand(point)
			_border = Border.new(_line, _bounds, cell)
			return


func _ground(floats: bool) -> Ground:
	if floats:
		if _floaters == null:
			_floaters = _read_ground(func(obstacle: MapObstacle) -> bool: return obstacle.kind != MapObstacle.Kind.WATER,
					rock_room, water_room)
		return _floaters
	if _walkers == null:
		_walkers = _read_ground(func(_obstacle: MapObstacle) -> bool: return true, rock_room, water_room)
	return _walkers


# Il terreno di chi è fermato dagli ostacoli che `stops` sceglie, larghi della loro stanza.
func _read_ground(stops: Callable, around_rock: float, around_water: float) -> Ground:
	_read_line()
	var ground := Ground.new()
	for obstacle: MapObstacle in obstacles:
		if not stops.call(obstacle):
			continue
		match obstacle.kind:
			MapObstacle.Kind.BORDER:
				ground.border = _border
			MapObstacle.Kind.ROCK:
				ground.add_body(obstacle, obstacle.radius + around_rock)
			MapObstacle.Kind.WATER:
				ground.add_body(obstacle, obstacle.radius + around_water, fords, ford_width * 0.5)
	ground.build(cell)
	return ground


# La griglia arriva intera, coi byte dell'immagine: niente cicli sulle celle. Senza una
# linea su cui fermarsi non si legge: nessuno è fuori.
func _read_walk() -> void:
	_walk_read = true
	if walk_image == null or stop_line().is_empty():
		return
	_walk = _read_bytes(walk_image, grid_size(), "di dove si può stare")
	_walk_columns = grid_size().x
	_marked = _walk.has(NEAR_ROCK) or _walk.has(NEAR_WATER)


func _read_routes() -> void:
	_routes_read = true
	if route_image != null and route_side > 0.0:
		var size := Vector2i((rect.size / route_side).round())
		_routes = _read_bytes(route_image, size, "delle strade")
		_routes_size = Vector2i.ZERO if _routes.is_empty() else size


# I byte di un'immagine a un canale solo; vuoto, con un errore, se manca o non è di `size`.
func _read_bytes(texture: Texture2D, size: Vector2i, what: String) -> PackedByteArray:
	var image: Image = texture.get_image()
	if image == null or image.get_size() != size:
		push_error("MapShape '%s': immagine %s assente o di misura sbagliata." % [resource_path, what])
		return PackedByteArray()
	if image.get_format() != Image.FORMAT_R8:
		image.convert(Image.FORMAT_R8)
	return image.get_data()


func _read_table(table: PackedFloat32Array, p: Vector2) -> float:
	var size: Vector2i = grid_size()
	# Un punto senza numero (NAN) non ha un bordo vicino: vale l'angolo nord-ovest.
	var x: float = rect.position.x if is_nan(p.x) else p.x
	var z: float = rect.position.y if is_nan(p.y) else p.y
	var column: float = clampf((x - rect.position.x) / cell, 0.0, size.x - 1)
	var row: float = clampf((z - rect.position.y) / cell, 0.0, size.y - 1)
	var left: int = mini(int(column), size.x - 2)
	var top: int = mini(int(row), size.y - 2)
	var at: int = top * size.x + left
	var along: float = column - left
	return lerpf(lerpf(table[at], table[at + 1], along),
			lerpf(table[at + size.x], table[at + size.x + 1], along), row - top)


func _decode_table(texture: Texture2D, low: float, high: float, what: String) -> PackedFloat32Array:
	var size: Vector2i = grid_size()
	var table := PackedFloat32Array()
	table.resize(size.x * size.y)
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.get_size() != size:
		push_error("MapShape '%s': immagine %s assente o di misura sbagliata." % [resource_path, what])
		return table  # tutto piatto, ma il gioco non si rompe
	if image.get_format() != Image.FORMAT_RGB8:
		image.convert(Image.FORMAT_RGB8)
	var bytes: PackedByteArray = image.get_data()
	var step: float = (high - low) / 65535.0
	for i: int in table.size():
		table[i] = low + (bytes[i * 3] * 256 + bytes[i * 3 + 1]) * step
	return table


# ---------------------------------------------------------------------------
# L'indice dei pezzi


# Una griglia di caselle larghe: in ognuna i numeri dei pezzi che la toccano. Si riempie
# girando sui pezzi; le caselle vuote non esistono.
class Buckets:
	const NONE: PackedInt32Array = []

	var _side: float
	var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
	# Tutti i numeri, per quando le caselle vicine non bastano.
	var _all := PackedInt32Array()

	func _init(side: float) -> void:
		_side = side

	## Mette un pezzo in ogni casella che sta a meno di `pad` da lui (o poco più).
	func add(piece: int, a: Vector2, b: Vector2, pad: float) -> void:
		_all.append(piece)
		for key: Vector2i in _keys(a, b, pad):
			var pieces: PackedInt32Array = _cells.get(key, NONE).duplicate()
			pieces.append(piece)
			_cells[key] = pieces

	## Quanto largo cercare attorno a un tratto: i conti di Geometry2D sbagliano di una quota
	## della sua lunghezza.
	static func slack(a: Vector2, b: Vector2) -> float:
		return maxf(ON_LINE, a.distance_to(b) * 0.0001)

	func at(p: Vector2) -> PackedInt32Array:
		return _cells.get(Vector2i(floori(p.x / _side), floori(p.y / _side)), NONE)

	func lists() -> Array[PackedInt32Array]:
		return _cells.values()

	## I pezzi vicini a un tratto; uno può esserci più volte.
	func along(a: Vector2, b: Vector2, pad: float) -> PackedInt32Array:
		# Scritto così un tratto senza fine, o senza numero, guarda tutto.
		if not (a.distance_to(b) / _side < _all.size()):
			return _all
		var pieces := PackedInt32Array()
		for key: Vector2i in _keys(a, b, pad):
			if _cells.has(key):
				pieces.append_array(_cells[key])
		return pieces

	## I pezzi che arrivano a meno di `reach` da un punto; uno può esserci più volte.
	func around(p: Vector2, reach: float) -> PackedInt32Array:
		if not is_finite(reach):
			return _all
		var low := Vector2i(floori((p.x - reach) / _side), floori((p.y - reach) / _side))
		var high := Vector2i(floori((p.x + reach) / _side), floori((p.y + reach) / _side))
		if low == high:
			return _cells.get(low, NONE)
		if (high.x - low.x + 1) * (high.y - low.y + 1) > _all.size():
			return _all
		var pieces := PackedInt32Array()
		for y: int in range(low.y, high.y + 1):
			for x: int in range(low.x, high.x + 1):
				var key := Vector2i(x, y)
				if _cells.has(key):
					pieces.append_array(_cells[key])
		return pieces

	## Da dove cominciare a cercare il pezzo più vicino: la casella del punto, o quelle
	## attorno. Vuoto se lì non c'è niente (e `around` senza limite li dà tutti).
	func first_near(p: Vector2) -> PackedInt32Array:
		var pieces: PackedInt32Array = at(p)
		return around(p, _side) if pieces.is_empty() else pieces

	# Le caselle toccate da un tratto largo `pad` per parte, riga per riga.
	func _keys(a: Vector2, b: Vector2, pad: float) -> Array[Vector2i]:
		var keys: Array[Vector2i] = []
		for row: int in range(floori((minf(a.y, b.y) - pad) / _side), floori((maxf(a.y, b.y) + pad) / _side) + 1):
			var from: float = a.x
			var to: float = b.x
			if a.y != b.y:
				from = lerpf(a.x, b.x, clampf((row * _side - pad - a.y) / (b.y - a.y), 0.0, 1.0))
				to = lerpf(a.x, b.x, clampf(((row + 1) * _side + pad - a.y) / (b.y - a.y), 0.0, 1.0))
			for column: int in range(floori((minf(from, to) - pad) / _side), floori((maxf(from, to) + pad) / _side) + 1):
				keys.append(Vector2i(column, row))
		return keys


# La linea su cui ci si ferma, coi suoi lati nell'indice. Risponde come guardandoli tutti in
# fila, bit per bit.
class Border:
	var line: PackedVector2Array
	var _sides: Buckets
	# Per sapere se si è dentro bastano i lati alla stessa altezza (z): a fasce, tante quanti
	# i lati.
	var _bands: Array[PackedInt32Array] = []
	var _top: float
	var _bottom: float
	var _band: float

	func _init(closed_line: PackedVector2Array, box: Rect2, cell: float) -> void:
		line = closed_line
		var count: int = line.size() - 1
		var length: float = 0.0
		for i: int in count:
			length += line[i].distance_to(line[i + 1])
		_sides = Buckets.new(maxf(cell, BUCKET_PIECES * length / count))
		_top = box.position.y
		_bottom = box.end.y
		_band = box.size.y / count
		_bands.resize(floori(box.size.y / _band) + 2)
		for i: int in count:
			_sides.add(i, line[i], line[i + 1], ON_LINE * 2.0)
			for band: int in range(_band_of(minf(line[i].y, line[i + 1].y)), _band_of(maxf(line[i].y, line[i + 1].y)) + 1):
				_bands[band].append(i)

	## Vero se un punto sta dentro: verso est attraversa la linea un numero dispari di volte.
	## Non si usa Geometry2D.is_point_in_polygon: qualche volta su un milione sbaglia, e chi
	## sta in mezzo al campo finirebbe sul bordo.
	func holds(p: Vector2) -> bool:
		if not (p.y >= _top and p.y <= _bottom):
			return false
		var within: bool = false
		for i: int in _bands[_band_of(p.y)]:
			var from: Vector2 = line[i]
			var to: Vector2 = line[i + 1]
			if (from.y > p.y) != (to.y > p.y) and p.x < from.x + (p.y - from.y) * (to.x - from.x) / (to.y - from.y):
				within = not within
		return within

	func touches(p: Vector2) -> bool:
		for i: int in _sides.at(p):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) <= ON_LINE:
				return true
		return false

	## Il punto della linea più vicino.
	func nearest(p: Vector2) -> Vector2:
		if not p.is_finite():
			return MapShape.nearest_on(p, line)
		var first: PackedInt32Array = _sides.first_near(p)
		var near: Vector2 = _nearest_of(p, first)
		var wider: PackedInt32Array = _sides.around(p, p.distance_to(near) + ON_LINE)
		return near if wider == first else _nearest_of(p, wider)

	## I lati vicini a un tratto (a meno di `pad`), e quelli a meno di `reach` da un punto.
	func near_segment(from: Vector2, to: Vector2, pad: float = 0.0) -> PackedInt32Array:
		return _sides.along(from, to, maxf(pad, Buckets.slack(from, to)))

	func around(p: Vector2, reach: float) -> PackedInt32Array:
		return _sides.around(p, reach)

	# A pari distanza vince il primo della fila.
	func _nearest_of(p: Vector2, pieces: PackedInt32Array) -> Vector2:
		var nearest_point := Vector2.INF
		var least: float = INF
		var first: int = -1
		for i: int in pieces:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			var away: float = p.distance_squared_to(near)
			if away < least or (away == least and i < first):
				least = away
				nearest_point = near
				first = i
		return nearest_point

	func _band_of(y: float) -> int:
		return floori((y - _top) / _band)


# Dove si può stare: dentro il bordo (se c'è) e fuori dai corpi, cioè dai tratti larghi delle
# spezzate degli ostacoli; un corpo d'acqua non vale nei cerchi dei suoi guadi.
# Il punto libero più vicino a uno che non lo è sta sull'orlo di un corpo, su un guado o sul
# bordo, oppure in uno spigolo dove due di questi si incontrano: basta provare quelli.
class Ground:
	var border: Border = null
	## Metà spessore del corpo più sottile.
	var thinnest: float = INF

	var _froms := PackedVector2Array()
	var _tos := PackedVector2Array()
	var _reaches := PackedFloat64Array()
	var _wet: Array[bool] = []
	var _bodies: Buckets
	var _fords := PackedVector2Array()
	var _ford_reach: float = 0.0
	# Gli orli di corpi e guadi, scostati di ON_LINE dalla parte libera, e gli spigoli (il
	# bordo ha già i suoi lati): tratti (raggio 0; uno spigolo è un tratto lungo zero) e
	# cerchi (il centro è in tutti e due i capi).
	var _edge_froms := PackedVector2Array()
	var _edge_tos := PackedVector2Array()
	var _edge_radii := PackedFloat64Array()
	var _edges: Buckets
	var _corners_read: bool = false

	func add_body(obstacle: MapObstacle, reach: float, fords := PackedVector2Array(), ford_reach: float = 0.0) -> void:
		var points: PackedVector2Array = obstacle.points.duplicate()
		if points.is_empty() or reach <= 0.0:
			return
		if obstacle.closed or points.size() == 1:
			points.append(points[0])
		thinnest = minf(thinnest, reach)
		var edge: float = reach + ON_LINE
		for i: int in points.size() - 1:
			_froms.append(points[i])
			_tos.append(points[i + 1])
			_reaches.append(reach)
			_wet.append(obstacle.kind == MapObstacle.Kind.WATER)
			var side: Vector2 = (points[i + 1] - points[i]).normalized().orthogonal() * edge
			if side != Vector2.ZERO:
				_add_edge(points[i] + side, points[i + 1] + side, 0.0)
				_add_edge(points[i] - side, points[i + 1] - side, 0.0)
			_add_edge(points[i], points[i], edge)
		if not obstacle.closed and points[-1] != points[-2]:
			_add_edge(points[-1], points[-1], edge)
		if _fords.is_empty() and ford_reach > ON_LINE:
			_fords = fords
			_ford_reach = ford_reach
			for ford: Vector2 in fords:
				_add_edge(ford, ford, ford_reach - ON_LINE)

	func build(cell: float) -> void:
		var length: float = 0.0
		for i: int in _edge_radii.size():
			length += _edge_froms[i].distance_to(_edge_tos[i]) + _edge_radii[i] * 2.0
		var side: float = maxf(maxf(cell, ON_LINE), BUCKET_PIECES * length / maxi(1, _edge_radii.size()))
		_edges = Buckets.new(side)
		_bodies = Buckets.new(side)
		for i: int in _edge_radii.size():
			_edges.add(i, _edge_froms[i], _edge_tos[i], _edge_radii[i] + ON_LINE * 2.0)
		for i: int in _reaches.size():
			_bodies.add(i, _froms[i], _tos[i], _reaches[i] + ON_LINE * 2.0)

	func is_free(p: Vector2) -> bool:
		return p.is_finite() and _is_open(p, 0.0)

	func nearest(p: Vector2) -> Vector2:
		if is_free(p):
			return p
		if not _corners_read:
			_read_corners()
		# Chi è oltre il bordo di solito torna sulla linea; resta da vedere se un corpo, lì,
		# ha un posto più vicino.
		if border != null and not border.holds(p):
			var on_line: Vector2 = border.nearest(p)
			if _is_open(on_line, 0.0):
				return _closer(p, on_line, _nearest_of(p, _edges.around(p, p.distance_to(on_line))))
		var first: PackedInt32Array = _edges.first_near(p)
		var near: Vector2 = _nearest_of(p, first)
		# Chi è appena dentro di solito ritrova gli stessi pezzi: la risposta è già quella.
		var wider: PackedInt32Array = _edges.around(p, p.distance_to(near))
		if wider != first:
			near = _nearest_of(p, wider)
		if border != null:
			near = _closer(p, near, _nearest_side(p, border.around(p, p.distance_to(near))))
		return near if near.is_finite() else p

	## Dove porta un pezzo di passo da `from`, che è libero: il punto libero più vicino a dove
	## si voleva andare. Dentro una punta stretta (la riva contro il cerchio di un guado) quel
	## punto può stare sull'altro lato, più lontano del passo: allora si va avanti di meno,
	## restando sul proprio.
	func paced(from: Vector2, step: Vector2) -> Vector2:
		for i: int in SLIDE_HALVINGS + 1:
			var to: Vector2 = nearest(from + step)
			if from.distance_to(to) <= step.length() * SLIDE_MOST + ON_LINE * 2.0:
				return to
			step *= 0.5
		return from

	## `to` se da `from`, che è libero, ci si va dritti senza uscire, se no l'ultimo punto
	## prima di uscire.
	func straight(from: Vector2, to: Vector2) -> Vector2:
		var length: float = from.distance_to(to)
		var marks := PackedFloat32Array([length])
		var way: Vector2 = from.direction_to(to)
		for i: int in _edges.along(from, to, Buckets.slack(from, to)):
			var radius: float = _edge_radii[i]
			if radius > 0.0:
				var center: Vector2 = _edge_froms[i] - from
				var aside: float = center.cross(way)
				if absf(aside) < radius:
					var half: float = sqrt(radius * radius - aside * aside)
					for mark: float in [center.dot(way) - half, center.dot(way) + half]:
						if mark > 0.0 and mark < length:
							marks.append(mark)
			else:
				var hit: Variant = Geometry2D.segment_intersects_segment(from, to, _edge_froms[i], _edge_tos[i])
				if hit != null:
					marks.append(from.distance_to(hit))
		if border != null:
			for i: int in border.near_segment(from, to):
				var hit: Variant = Geometry2D.segment_intersects_segment(from, to, border.line[i], border.line[i + 1])
				if hit != null:
					marks.append(from.distance_to(hit))
		marks.sort()
		# Fra un orlo e l'altro si è tutti dentro o tutti fuori: basta guardare a metà. Gli
		# orli stanno a ON_LINE dai corpi, e "dentro" si giudica a metà strada: chi va lungo
		# l'orlo non risulta dentro per l'arrotondamento.
		var before: float = 0.0
		var done: float = 0.0
		for mark: float in marks:
			if mark - done > ON_LINE and not _is_open(from.move_toward(to, (done + mark) * 0.5), ON_LINE * 0.5):
				return from.move_toward(to, done)
			before = done
			done = mark
		return to if is_free(to) else from.move_toward(to, before)

	# Vero se un punto sta dentro il bordo e a più di `skin` da ogni corpo.
	func _is_open(p: Vector2, skin: float) -> bool:
		for i: int in _bodies.at(p):
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, _froms[i], _tos[i])
			if p.distance_to(near) <= _reaches[i] + skin and not (_wet[i] and _is_on_ford(p, skin)):
				return false
		return border == null or border.holds(p) or border.touches(p)

	func _is_on_ford(p: Vector2, skin: float) -> bool:
		for ford: Vector2 in _fords:
			if p.distance_to(ford) <= _ford_reach - skin:
				return true
		return false

	# Il punto libero più vicino fra quelli di questi orli (INF se non ce n'è). Quasi sempre
	# il più vicino è libero: si guarda prima lui, e solo se no li si prova uno per uno.
	func _nearest_of(p: Vector2, pieces: PackedInt32Array) -> Vector2:
		for proving: bool in [false, true]:
			var nearest_point := Vector2.INF
			var least: float = INF
			for i: int in pieces:
				var near: Vector2 = _on_edge(p, i)
				var away: float = p.distance_squared_to(near)
				if away < least and (not proving or _is_open(near, 0.0)):
					least = away
					nearest_point = near
			if proving or (nearest_point.is_finite() and _is_open(nearest_point, 0.0)):
				return nearest_point
		return Vector2.INF

	# Lo stesso, fra questi lati del bordo.
	func _nearest_side(p: Vector2, sides: PackedInt32Array) -> Vector2:
		var nearest_point := Vector2.INF
		var least: float = INF
		for i: int in sides:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, border.line[i], border.line[i + 1])
			var away: float = p.distance_squared_to(near)
			if away < least and _is_open(near, 0.0):
				least = away
				nearest_point = near
		return nearest_point

	static func _closer(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
		return b if p.distance_squared_to(b) < p.distance_squared_to(a) else a

	# Il punto di un orlo più vicino a `p`.
	func _on_edge(p: Vector2, i: int) -> Vector2:
		if _edge_radii[i] == 0.0:
			return Geometry2D.get_closest_point_to_segment(p, _edge_froms[i], _edge_tos[i])
		var out: Vector2 = _edge_froms[i].direction_to(p)
		return _edge_froms[i] + (Vector2.RIGHT if out == Vector2.ZERO else out) * _edge_radii[i]

	func _add_edge(from: Vector2, to: Vector2, radius: float) -> void:
		_edge_froms.append(from)
		_edge_tos.append(to)
		_edge_radii.append(radius)

	# Gli spigoli: dove due orli, o un orlo e il bordo, si incrociano in un punto libero.
	# Quelli fra due lati del bordo sono già i loro capi.
	func _read_corners() -> void:
		_corners_read = true
		var count: int = _edge_radii.size()
		var seen: Dictionary[int, bool] = {}
		var corners := PackedVector2Array()
		for pieces: PackedInt32Array in _edges.lists():
			for i: int in pieces:
				for j: int in pieces:
					if j > i and not seen.has(i * count + j):
						seen[i * count + j] = true
						corners.append_array(_crossings(i, _edge_froms[j], _edge_tos[j], _edge_radii[j]))
		if border != null:
			for i: int in count:
				for side: int in border.near_segment(_edge_froms[i], _edge_tos[i], _edge_radii[i] + ON_LINE):
					corners.append_array(_crossings(i, border.line[side], border.line[side + 1], 0.0))
		for corner: Vector2 in corners:
			if _is_open(corner, 0.0):
				_add_edge(corner, corner, 0.0)
				_edges.add(_edge_radii.size() - 1, corner, corner, ON_LINE)

	# Dove l'orlo `i` incontra un altro orlo.
	func _crossings(i: int, from: Vector2, to: Vector2, radius: float) -> PackedVector2Array:
		var center: Vector2 = _edge_froms[i]
		var own: float = _edge_radii[i]
		if own > 0.0 and radius > 0.0:
			var apart: float = center.distance_to(from)
			if apart <= 0.0 or apart > own + radius or apart < absf(own - radius):
				return []
			var along: float = (apart * apart + own * own - radius * radius) / (2.0 * apart)
			var way: Vector2 = center.direction_to(from)
			var side: Vector2 = way.orthogonal() * sqrt(maxf(0.0, own * own - along * along))
			return [center + way * along + side, center + way * along - side]
		if own > 0.0:
			return _on_circle(from, to, center, own)
		if radius > 0.0:
			return _on_circle(_edge_froms[i], _edge_tos[i], from, radius)
		var hit: Variant = Geometry2D.segment_intersects_segment(_edge_froms[i], _edge_tos[i], from, to)
		return [] if hit == null else [hit]

	# Dove un tratto incontra un cerchio.
	func _on_circle(from: Vector2, to: Vector2, center: Vector2, radius: float) -> PackedVector2Array:
		var way: Vector2 = from.direction_to(to)
		var aside: float = (center - from).cross(way)
		var hits := PackedVector2Array()
		if absf(aside) > radius:
			return hits
		var half: float = sqrt(radius * radius - aside * aside)
		for mark: float in [(center - from).dot(way) - half, (center - from).dot(way) + half]:
			if mark >= 0.0 and mark <= from.distance_to(to):
				hits.append(from + way * mark)
		return hits
