class_name MapChecksProps
extends RefCounted
## I controlli degli oggetti disegnati (ciuffi secchi, rami, ossa) per la vetrina
## della mappa (map_view_test.gd, che li conta e li stampa). Guardano i dati, i
## riquadri che MapProps ha messo in piedi e i pixel del foglio: funzionano anche
## senza schermo. Con uno schermo rileggono i riquadri anche dal MultiMesh che si
## disegna (senza, il MultiMesh non tiene niente). Usano l'esito di MapChecksRocks.

const MIN_PROPS: int = 60
const MIN_CELLS_USED: int = 8
## Radi: in nessun riquadro largo così ce ne sono più di tanti.
const WINDOW: float = 10.0
const MAX_IN_WINDOW: int = 6
## La partenza resta sgombra per questo raggio.
const START_CLEAR: float = 6.0
## La vista con cui si prova che girano con la camera (gradi).
const TEST_TILT: float = 30.0
const TEST_TURN: float = 20.0
## Di quanto possono scostarsi i piedi dal terreno (unità).
const FEET_TOLERANCE: float = 0.02
## Un pixel del foglio fa parte del disegno da questa opacità in su (su 255).
const SOLID_ALPHA: int = 128
## Di quanti pixel il disegno può stare sopra il fondo della sua casella, e di quanto
## la sua cima può scostarsi da quella scritta nei dati.
const DRAWING_SLACK: int = 2
## Quanti posti sbagliati si scrivono, al massimo.
const MAX_LISTED: int = 6


static func run(map: MapData, props: MapProps) -> Array[MapChecksRocks.Result]:
	var results: Array[MapChecksRocks.Result] = [_check_list(map, props)]
	# Se l'elenco è rotto gli oggetti non si possono guardare: gli altri non passano.
	if not results[0].ok:
		for what: String in ["bassi nel campo", "liberi", "radi", "partenza pulita", "girati",
				"appoggiati"]:
			results.append(MapChecksRocks.Result.new(what, false,
					"senza oggetti non c'è niente da guardare"))
		return results
	var drawn: Array[Vector2i] = _drawn_rows(map)
	results.append_array([_check_low(map, props, drawn), _check_free(map), _check_sparse(map),
			_check_start(map), _check_turned(props), _check_seated(map, props, drawn)])
	return results


static func _check_list(map: MapData, props: MapProps) -> MapChecksRocks.Result:
	var whole: bool = map.props.size() % MapData.PROP_STRIDE == 0
	var cells: int = map.prop_cells.x * map.prop_cells.y
	var sheet: Vector2i = Vector2i(map.prop_sheet.get_size()) if map.prop_sheet != null else Vector2i.ZERO
	var sheet_ok: bool = (cells > 0 and sheet.x > 0 and sheet.x % map.prop_cells.x == 0
			and sheet.y % map.prop_cells.y == 0 and map.prop_cell_fill.size() == cells
			and map.prop_cell_sway.size() == cells)
	var used: Dictionary[int, bool] = {}
	var wrong: int = 0
	if whole and sheet_ok:
		for i: int in map.prop_count():
			var cell: int = map.prop_cell(i)
			if cell < 0 or cell >= cells or map.prop_height(i) <= 0.0 or map.prop_quad(i) == Vector2.ZERO:
				wrong += 1
			else:
				used[cell] = true
	var standing: int = props.prop_count() if props != null else -1
	return MapChecksRocks.Result.new("oggetti", whole and sheet_ok and wrong == 0
			and map.prop_count() >= MIN_PROPS and used.size() >= MIN_CELLS_USED
			and standing == map.prop_count(),
			"%d oggetti (almeno %d) di %d disegni diversi (almeno %d), %d numeri, foglio %s in %s caselle, %d senza disegno, %d messi in piedi" % [
			map.prop_count() if whole else 0, MIN_PROPS, used.size(), MIN_CELLS_USED, map.props.size(),
			sheet, map.prop_cells, wrong, standing])


## Dentro il campo la decorazione sta sotto il ginocchio di un mostro: si misura la
## cima vera di ogni disegno, dai pixel del foglio e dal riquadro messo in piedi.
static func _check_low(map: MapData, props: MapProps, drawn: Array[Vector2i]) -> MapChecksRocks.Result:
	var border: PackedVector2Array = _border_of(map)
	var side: int = _cell_side(map).y
	var inside: int = 0
	var highest: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	var misfilled: PackedStringArray = PackedStringArray()
	for cell: int in drawn.size():
		# La cima scritta nei dati è quella disegnata.
		var written: float = map.prop_cell_fill[cell] * side
		if drawn[cell].x >= 0 and absf(written - (side - drawn[cell].x)) > DRAWING_SLACK:
			misfilled.append("casella %d: scritto %.0f pixel, disegnati %d" % [cell, written,
					side - drawn[cell].x])
	for i: int in map.prop_count():
		var spot: Vector2 = map.prop_spot(i)
		if not _in_field(map, border, spot):
			continue
		inside += 1
		var top: float = _drawn_top(map, props, drawn, i)
		highest = maxf(highest, top)
		if top > map.max_decor_height or map.prop_height(i) > map.max_decor_height:
			wrong.append("%s alto %.2f" % [_place(spot), top])
	return MapChecksRocks.Result.new("bassi nel campo", inside > 0 and wrong.is_empty()
			and misfilled.is_empty(),
			"%d oggetti dentro il campo, il più alto %.2f (al massimo %.1f), %d fuori%s%s" % [inside,
			highest, map.max_decor_height, map.prop_count() - inside, _list(wrong), _list(misfilled)])


## Niente nell'acqua (dentro la forma dell'acqua e fuori dai guadi) né dentro la
## roccia della parete e dei massi.
static func _check_free(map: MapData) -> MapChecksRocks.Result:
	var border: PackedVector2Array = _border_of(map)
	var inside: int = 0
	var wet: PackedStringArray = PackedStringArray()
	var buried: PackedStringArray = PackedStringArray()
	for i: int in map.prop_count():
		var spot: Vector2 = map.prop_spot(i)
		if not _in_field(map, border, spot):
			continue
		inside += 1
		for obstacle: MapObstacle in map.obstacles:
			if MapChecksRocks.distance(spot, obstacle) > obstacle.radius:
				continue
			if obstacle.kind == MapObstacle.Kind.WATER and not _on_ford(map, spot):
				wet.append(_place(spot))
			elif obstacle.kind == MapObstacle.Kind.ROCK:
				buried.append(_place(spot))
	return MapChecksRocks.Result.new("liberi", inside > 0 and wet.is_empty() and buried.is_empty(),
			"%d oggetti dentro il campo: %d nell'acqua%s, %d dentro parete o massi%s" % [inside,
			wet.size(), _list(wet), buried.size(), _list(buried)])


## Pochi accenti, non un tappeto: si guarda ogni riquadro che comincia alla x di
## un oggetto e alla z di un altro (il più pieno è sempre uno di questi).
static func _check_sparse(map: MapData) -> MapChecksRocks.Result:
	var border: PackedVector2Array = _border_of(map)
	var spots := PackedVector2Array()
	for i: int in map.prop_count():
		if _in_field(map, border, map.prop_spot(i)):
			spots.append(map.prop_spot(i))
	var most: int = 0
	var where := Vector2.ZERO
	for left: Vector2 in spots:
		# Quelli nella striscia larga WINDOW che comincia qui.
		var strip := PackedFloat32Array()
		for spot: Vector2 in spots:
			if spot.x >= left.x and spot.x <= left.x + WINDOW:
				strip.append(spot.y)
		strip.sort()
		var first: int = 0
		for last: int in strip.size():
			while strip[last] - strip[first] > WINDOW:
				first += 1
			if last - first + 1 > most:
				most = last - first + 1
				where = Vector2(left.x, strip[first])
	return MapChecksRocks.Result.new("radi", not spots.is_empty() and most <= MAX_IN_WINDOW,
			"%d oggetti dentro il campo; il riquadro di %.0f×%.0f più pieno ne ha %d (al massimo %d), da %s" % [
			spots.size(), WINDOW, WINDOW, most, MAX_IN_WINDOW, _place(where)])


static func _check_start(map: MapData) -> MapChecksRocks.Result:
	var nearest: float = INF
	for i: int in map.prop_count():
		nearest = minf(nearest, map.prop_spot(i).distance_to(map.start))
	return MapChecksRocks.Result.new("partenza pulita", map.prop_count() > 0 and nearest > START_CLEAR,
			"l'oggetto più vicino alla partenza è a %.1f (più di %.0f)" % [nearest, START_CLEAR])


## Sono riquadri girati come la camera, mai billboard: dopo che la camera si è
## inclinata e girata, la base di ognuno è quella di CameraConfig.sprite_basis.
static func _check_turned(props: MapProps) -> MapChecksRocks.Result:
	var count: int = props.prop_count()
	var wanted: Basis = CameraConfig.sprite_basis(TEST_TILT, TEST_TURN)
	# Prima non devono già stare così: se no il confronto non proverebbe niente.
	var already: int = 0
	for i: int in count:
		if props.prop_transform(i).basis.is_equal_approx(wanted):
			already += 1
	var tilt_before: float = props.tilt_degrees()
	var turn_before: float = props.turn_degrees()
	props.on_tilt_changed(TEST_TILT)
	props.on_turn_changed(TEST_TURN)
	var wrong: int = 0
	for i: int in count:
		if not (props.prop_transform(i).basis.is_equal_approx(wanted) and _drawn_alike(props, i)):
			wrong += 1
	props.on_tilt_changed(tilt_before)
	props.on_turn_changed(turn_before)
	return MapChecksRocks.Result.new("girati", count > 0 and wrong == 0 and already == 0,
			"inclinazione %.0f e girata %.0f: %d riquadri su %d non hanno la base di sprite_basis (prima di girare ce l'avevano già in %d)" % [
			TEST_TILT, TEST_TURN, wrong, count, already])


## I piedi stanno sul terreno, sotto il posto scritto nei dati, e il disegno
## comincia dal fondo della sua casella: non resta sollevato dentro il riquadro.
static func _check_seated(map: MapData, props: MapProps, drawn: Array[Vector2i]) -> MapChecksRocks.Result:
	var side: int = _cell_side(map).y
	var worst: float = 0.0
	var moved: int = 0
	var lifted: int = 0
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.prop_count():
		var feet: Vector3 = props.prop_transform(i).origin
		var spot: Vector2 = map.prop_spot(i)
		var gap: float = absf(feet.y - map.height_at(spot))
		worst = maxf(worst, gap)
		if not (Vector2(feet.x, feet.z).is_equal_approx(spot) and _drawn_alike(props, i)):
			moved += 1
		var rows: Vector2i = drawn[map.prop_cell(i)]
		if rows.y < 0 or side - 1 - rows.y > DRAWING_SLACK:
			lifted += 1
		if gap > FEET_TOLERANCE:
			wrong.append("%s a %.2f" % [_place(spot), gap])
	return MapChecksRocks.Result.new("appoggiati", map.prop_count() > 0 and wrong.is_empty()
			and moved == 0 and lifted == 0,
			"%d oggetti, i piedi al massimo a %.3f dal terreno (limite %.2f), %d fuori posto, %d col disegno sollevato dal fondo della casella%s" % [
			map.prop_count(), worst, FEET_TOLERANCE, moved, lifted, _list(wrong)])


# ---------------------------------------------------------------------------


## Di ogni casella del foglio, la prima e l'ultima riga di pixel dove c'è il
## disegno, contate dall'alto della casella (-1: la casella è vuota).
static func _drawn_rows(map: MapData) -> Array[Vector2i]:
	var rows: Array[Vector2i] = []
	var image: Image = map.prop_sheet.get_image()
	var side: Vector2i = _cell_side(map)
	if image == null:
		rows.resize(map.prop_cells.x * map.prop_cells.y)
		rows.fill(Vector2i(-1, -1))
		return rows
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = image.get_data()
	var width: int = image.get_width()
	for cell: int in map.prop_cells.x * map.prop_cells.y:
		var from := Vector2i(cell % map.prop_cells.x, cell / map.prop_cells.x) * side
		var first: int = -1
		var last: int = -1
		for y: int in side.y:
			var at: int = ((from.y + y) * width + from.x) * 4 + 3
			for x: int in side.x:
				if bytes[at + x * 4] >= SOLID_ALPHA:
					first = y if first < 0 else first
					last = y
					break
		rows.append(Vector2i(first, last))
	return rows


## Vero se il MultiMesh che si disegna tiene il riquadro `index` dove MapProps dice
## di averlo messo, e grande uguale. Senza schermo non si può sapere: vale vero.
static func _drawn_alike(props: MapProps, index: int) -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var drawn: Transform3D = props.drawn_transform(index)
	var stated: Transform3D = props.prop_transform(index)
	return (drawn.basis.is_equal_approx(stated.basis)
			and drawn.origin.distance_to(stated.origin) <= FEET_TOLERANCE
			and props.drawn_quad(index).distance_to(props.prop_quad(index)) <= FEET_TOLERANCE)


## Quanto arriva in alto, lungo il suo riquadro, il disegno dell'oggetto `index`:
## dai pixel veri della sua casella e dal riquadro che MapProps ha messo in piedi.
static func _drawn_top(map: MapData, props: MapProps, drawn: Array[Vector2i], index: int) -> float:
	var rows: Vector2i = drawn[map.prop_cell(index)]
	if rows.x < 0:
		return INF
	var side: int = _cell_side(map).y
	return props.prop_quad(index).y * float(side - rows.x) / side


static func _cell_side(map: MapData) -> Vector2i:
	return Vector2i(map.prop_sheet.get_size()) / map.prop_cells


## Il contorno del campo: la linea del bordo, se c'è.
static func _border_of(map: MapData) -> PackedVector2Array:
	for obstacle: MapObstacle in map.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER and obstacle.closed:
			return obstacle.points
	return PackedVector2Array()


## Dentro il campo: nel suo riquadro, o dentro la linea del bordo.
static func _in_field(map: MapData, border: PackedVector2Array, spot: Vector2) -> bool:
	return map.field.has_point(spot) or (border.size() >= 3
			and Geometry2D.is_point_in_polygon(spot, border))


static func _on_ford(map: MapData, spot: Vector2) -> bool:
	for ford: Vector2 in map.fords:
		if spot.distance_to(ford) <= map.ford_width * 0.5:
			return true
	return false


static func _place(spot: Vector2) -> String:
	return "(%.1f, %.1f)" % [spot.x, spot.y]


static func _list(wrong: PackedStringArray) -> String:
	if wrong.is_empty():
		return ""
	return ": " + ", ".join(wrong.slice(0, MAX_LISTED)) + (", ..." if wrong.size() > MAX_LISTED else "")
