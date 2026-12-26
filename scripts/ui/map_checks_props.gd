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
## "Si vedono": quanti oggetti si guardano, uno per uno, e quanto devono stare lontani
## da rocce e bordo (unità), perché niente li possa coprire. Di ognuno si guarda un
## riquadro di schermo largo FEET_WINDOW pixel, FEET_ABOVE unità sopra i piedi: quanti
## suoi pixel devono cambiare, togliendo gli oggetti, e di quanto (su 255).
const SHOWN_SAMPLES: int = 12
const OPEN_GROUND: float = 5.0
const FEET_WINDOW: int = 11
const FEET_ABOVE: float = 0.07
const MIN_CHANGED: int = 30
const PIXEL_CHANGE: int = 10
## Un pixel del foglio fa parte del disegno da questa opacità in su (su 255).
const SOLID_ALPHA: int = 128
## Di quanti pixel il disegno può stare sopra il fondo della sua casella, e di quanto
## la sua cima può scostarsi da quella scritta nei dati.
const DRAWING_SLACK: int = 2
## Quanti posti sbagliati si scrivono, al massimo.
const MAX_LISTED: int = 6


static func run(map: MapData, props: MapProps) -> Array[MapChecksRocks.Result]:
	var results: Array[MapChecksRocks.Result] = [_check_list(map.look, props)]
	# Se l'elenco è rotto gli oggetti non si possono guardare: gli altri non passano.
	if not results[0].ok:
		for what: String in ["bassi nel campo", "liberi", "radi", "partenza pulita", "girati",
				"appoggiati", "sfondo"]:
			results.append(MapChecksRocks.Result.new(what, false,
					"senza oggetti non c'è niente da guardare"))
		return results
	var drawn: Array[Vector2i] = _drawn_rows(map.look)
	results.append_array([_check_low(map, props, drawn), _check_free(map), _check_sparse(map),
			_check_start(map), _check_turned(props), _check_seated(map, props, drawn),
			_check_dim(map)])
	return results


static func _check_list(look: MapLook, props: MapProps) -> MapChecksRocks.Result:
	var whole: bool = look.props.size() % MapLook.PROP_STRIDE == 0
	var cells: int = look.prop_cells.x * look.prop_cells.y
	var sheet: Vector2i = Vector2i(look.prop_sheet.get_size()) if look.prop_sheet != null else Vector2i.ZERO
	var sheet_ok: bool = (cells > 0 and sheet.x > 0 and sheet.x % look.prop_cells.x == 0
			and sheet.y % look.prop_cells.y == 0 and look.prop_cell_fill.size() == cells
			and look.prop_cell_sway.size() == cells)
	var used: Dictionary[int, bool] = {}
	var wrong: int = 0
	if whole and sheet_ok:
		for i: int in look.prop_count():
			var cell: int = look.prop_cell(i)
			if cell < 0 or cell >= cells or look.prop_height(i) <= 0.0 or look.prop_quad(i) == Vector2.ZERO:
				wrong += 1
			else:
				used[cell] = true
	var standing: int = props.prop_count() if props != null else -1
	return MapChecksRocks.Result.new("oggetti", whole and sheet_ok and wrong == 0
			and look.prop_count() >= MIN_PROPS and used.size() >= MIN_CELLS_USED
			and standing == look.prop_count(),
			"%d oggetti (almeno %d) di %d disegni diversi (almeno %d), %d numeri, foglio %s in %s caselle, %d senza disegno, %d messi in piedi" % [
			look.prop_count() if whole else 0, MIN_PROPS, used.size(), MIN_CELLS_USED, look.props.size(),
			sheet, look.prop_cells, wrong, standing])


## Dentro il campo la decorazione sta sotto il ginocchio di un mostro: si misura la
## cima vera di ogni disegno, dai pixel del foglio e dal riquadro messo in piedi.
static func _check_low(map: MapData, props: MapProps, drawn: Array[Vector2i]) -> MapChecksRocks.Result:
	var border: PackedVector2Array = _border_of(map.shape)
	var side: int = _cell_side(map.look).y
	var inside: int = 0
	var highest: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	var misfilled: PackedStringArray = PackedStringArray()
	for cell: int in drawn.size():
		# La cima scritta nei dati è quella disegnata.
		var written: float = map.look.prop_cell_fill[cell] * side
		if drawn[cell].x >= 0 and absf(written - (side - drawn[cell].x)) > DRAWING_SLACK:
			misfilled.append("casella %d: scritto %.0f pixel, disegnati %d" % [cell, written,
					side - drawn[cell].x])
	for i: int in map.look.prop_count():
		var spot: Vector2 = map.look.prop_spot(i)
		if not _in_field(map.shape, border, spot):
			continue
		inside += 1
		var top: float = _drawn_top(map.look, props, drawn, i)
		highest = maxf(highest, top)
		if top > map.limits.max_decor_height or map.look.prop_height(i) > map.limits.max_decor_height:
			wrong.append("%s alto %.2f" % [_place(spot), top])
	return MapChecksRocks.Result.new("bassi nel campo", inside > 0 and wrong.is_empty()
			and misfilled.is_empty(),
			"%d oggetti dentro il campo, il più alto %.2f (al massimo %.1f), %d fuori%s%s" % [inside,
			highest, map.limits.max_decor_height, map.look.prop_count() - inside, _list(wrong),
			_list(misfilled)])


## Niente nell'acqua (dentro la forma dell'acqua e fuori dai guadi) né dentro la
## roccia della parete e dei massi.
static func _check_free(map: MapData) -> MapChecksRocks.Result:
	var border: PackedVector2Array = _border_of(map.shape)
	var inside: int = 0
	var wet: PackedStringArray = PackedStringArray()
	var buried: PackedStringArray = PackedStringArray()
	for i: int in map.look.prop_count():
		var spot: Vector2 = map.look.prop_spot(i)
		if not _in_field(map.shape, border, spot):
			continue
		inside += 1
		for obstacle: MapObstacle in map.shape.obstacles:
			if MapChecksRocks.distance(spot, obstacle) > obstacle.radius:
				continue
			if obstacle.kind == MapObstacle.Kind.WATER and not _on_ford(map.shape, spot):
				wet.append(_place(spot))
			elif obstacle.kind == MapObstacle.Kind.ROCK:
				buried.append(_place(spot))
	return MapChecksRocks.Result.new("liberi", inside > 0 and wet.is_empty() and buried.is_empty(),
			"%d oggetti dentro il campo: %d nell'acqua%s, %d dentro parete o massi%s" % [inside,
			wet.size(), _list(wet), buried.size(), _list(buried)])


## Pochi accenti, non un tappeto: si guarda ogni riquadro che comincia alla x di
## un oggetto e alla z di un altro (il più pieno è sempre uno di questi).
static func _check_sparse(map: MapData) -> MapChecksRocks.Result:
	var border: PackedVector2Array = _border_of(map.shape)
	var spots := PackedVector2Array()
	for i: int in map.look.prop_count():
		if _in_field(map.shape, border, map.look.prop_spot(i)):
			spots.append(map.look.prop_spot(i))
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
	for i: int in map.look.prop_count():
		nearest = minf(nearest, map.look.prop_spot(i).distance_to(map.shape.start))
	return MapChecksRocks.Result.new("partenza pulita", map.look.prop_count() > 0 and nearest > START_CLEAR,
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


## I piedi stanno sul terreno. Dove disegnare la base di ogni riquadro lo decide lo
## shader, che legge la quota da un'immagine: qui si prende proprio quell'immagine,
## dal materiale con cui si disegna, la si legge col conto dello shader
## (map_ground_at in shaders/map_prop.gdshaderinc) sotto ogni colonna di ogni riquadro, e
## la si confronta con map.shape.height_at. In più: ogni riquadro sta sopra il posto scritto
## nei dati, e il disegno comincia dal fondo della sua casella.
static func _check_seated(map: MapData, props: MapProps, drawn: Array[Vector2i]) -> MapChecksRocks.Result:
	var material: ShaderMaterial = props.drawn_material()
	var shadow: ShaderMaterial = props.drawn_material(true)
	var ground: Texture2D = material.get_shader_parameter(&"ground_map") if material != null else null
	var image: Image = ground.get_image() if ground != null else null
	if image == null or image.is_empty() or shadow == null:
		return MapChecksRocks.Result.new("appoggiati", false,
				"gli oggetti non hanno l'immagine delle quote del terreno")
	var rect: Vector4 = material.get_shader_parameter(&"map_rect")
	# L'ombra si stende sullo stesso terreno: deve avere la stessa immagine.
	var same: bool = (shadow.get_shader_parameter(&"ground_map") == ground
			and shadow.get_shader_parameter(&"map_rect") == rect)
	var side: int = _cell_side(map.look).y
	var worst: float = 0.0
	var points: int = 0
	var moved: int = 0
	var lifted: int = 0
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.look.prop_count():
		var place: Transform3D = props.prop_transform(i)
		var spot: Vector2 = map.look.prop_spot(i)
		var right := Vector2(place.basis.x.x, place.basis.x.z)
		var gap: float = 0.0
		for column: int in MapProps.QUAD_COLUMNS + 1:
			var under: Vector2 = (Vector2(place.origin.x, place.origin.z)
					+ right * (float(column) / MapProps.QUAD_COLUMNS - 0.5) * props.prop_quad(i).x)
			gap = maxf(gap, absf(_shader_ground(image, rect, under) - map.shape.height_at(under)))
			points += 1
		worst = maxf(worst, gap)
		if not (Vector2(place.origin.x, place.origin.z).is_equal_approx(spot) and _drawn_alike(props, i)):
			moved += 1
		var rows: Vector2i = drawn[map.look.prop_cell(i)]
		if rows.y < 0 or side - 1 - rows.y > DRAWING_SLACK:
			lifted += 1
		if not gap <= FEET_TOLERANCE:
			wrong.append("%s a %.2f" % [_place(spot), gap])
	return MapChecksRocks.Result.new("appoggiati", map.look.prop_count() > 0 and wrong.is_empty()
			and moved == 0 and lifted == 0 and same,
			"%d oggetti, %d punti sotto le loro basi: il terreno che legge lo shader (immagine %s) dista da quello della mappa al massimo %.3f (limite %.2f); %d fuori posto, %d col disegno sollevato dal fondo della casella; l'ombra %s%s" % [
			map.look.prop_count(), points, image.get_size(), worst, FEET_TOLERANCE, moved, lifted,
			"legge la stessa immagine" if same else "legge un'ALTRA immagine", _list(wrong)])


## La quota che lo shader legge in un punto (x, z): lo stesso conto di map_ground_at in
## shaders/map_prop.gdshaderinc, col filtro lineare della scheda video (i punti
## dell'immagine stanno al centro dei pixel; oltre il bordo vale il bordo).
static func _shader_ground(image: Image, rect: Vector4, spot: Vector2) -> float:
	var size := Vector2(image.get_size())
	var uv: Vector2 = ((spot - Vector2(rect.x, rect.y)) / Vector2(rect.z, rect.w) * (size - Vector2.ONE)
			+ Vector2(0.5, 0.5)) / size
	var at: Vector2 = uv * size - Vector2(0.5, 0.5)
	var corner: Vector2 = at.floor()
	var along: Vector2 = at - corner
	var last := Vector2i(size) - Vector2i.ONE
	var from: Vector2i = Vector2i(corner).clamp(Vector2i.ZERO, last)
	var to: Vector2i = (Vector2i(corner) + Vector2i.ONE).clamp(Vector2i.ZERO, last)
	return lerpf(lerpf(image.get_pixel(from.x, from.y).r, image.get_pixel(to.x, from.y).r, along.x),
			lerpf(image.get_pixel(from.x, to.y).r, image.get_pixel(to.x, to.y).r, along.x), along.y)


## Sono sfondo: più scuri e meno colorati delle creature. Di ogni disegno usato, per
## ogni atmosfera, si misurano luminosità e saturazione medie dei pixel pieni (senza
## il contorno), tinti come li tinge lo shader in piena luce: sotto i limiti della mappa.
static func _check_dim(map: MapData) -> MapChecksRocks.Result:
	var look: MapLook = map.look
	var limits: MapLimits = map.limits
	var image: Image = look.prop_sheet.get_image()
	var material: ShaderMaterial = look.prop_material
	if image == null or material == null or look.moods.is_empty():
		return MapChecksRocks.Result.new("sfondo", false, "mancano il foglio, il materiale o le atmosfere")
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var light_gain: float = material.get_shader_parameter(&"light_gain")
	var fill_gain: float = material.get_shader_parameter(&"fill_gain")
	var used: Dictionary[int, bool] = {}
	for i: int in look.prop_count():
		used[look.prop_cell(i)] = true
	var side: Vector2i = _cell_side(look)
	var bytes: PackedByteArray = image.get_data()
	var width: int = image.get_width()
	var top_luma: float = 0.0
	var top_saturation: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	var summary: PackedStringArray = PackedStringArray()
	for mood: MapMood in look.moods:
		# La luce dello shader (shaders/map_prop.gdshader), al sole.
		var light: Color = mood.light_color * light_gain + mood.mid_color * fill_gain
		var mood_luma: float = 0.0
		var mood_saturation: float = 0.0
		for cell: int in used:
			var from := Vector2i(cell % look.prop_cells.x, cell / look.prop_cells.x) * side
			var luma_sum: float = 0.0
			var saturation_sum: float = 0.0
			var pixels: int = 0
			for y: int in side.y:
				var at: int = ((from.y + y) * width + from.x) * 4
				for x: int in side.x:
					var pixel: int = at + x * 4
					if bytes[pixel + 3] < SOLID_ALPHA:
						continue
					var red: float = minf(bytes[pixel] / 255.0 * light.r, 1.0)
					var green: float = minf(bytes[pixel + 1] / 255.0 * light.g, 1.0)
					var blue: float = minf(bytes[pixel + 2] / 255.0 * light.b, 1.0)
					var luma: float = 0.2126 * red + 0.7152 * green + 0.0722 * blue
					if luma < limits.prop_ink_luma:
						continue
					var top: float = maxf(red, maxf(green, blue))
					luma_sum += luma
					saturation_sum += (top - minf(red, minf(green, blue))) / top
					pixels += 1
			var cell_luma: float = luma_sum / maxi(pixels, 1)
			var cell_saturation: float = saturation_sum / maxi(pixels, 1)
			mood_luma = maxf(mood_luma, cell_luma)
			mood_saturation = maxf(mood_saturation, cell_saturation)
			if pixels == 0 or cell_luma > limits.max_prop_luma or cell_saturation > limits.max_prop_saturation:
				wrong.append("%s casella %d (%.3f, %.3f)" % [mood.label, cell, cell_luma, cell_saturation])
		top_luma = maxf(top_luma, mood_luma)
		top_saturation = maxf(top_saturation, mood_saturation)
		summary.append("%s luminosità %.3f saturazione %.3f" % [mood.label, mood_luma, mood_saturation])
	return MapChecksRocks.Result.new("sfondo", not used.is_empty() and wrong.is_empty()
			and limits.max_prop_luma > 0.0 and limits.max_prop_saturation > 0.0,
			"%d disegni per %d atmosfere, il più chiaro e il più colorato di ognuna: %s; al massimo %.2f e %.2f%s" % [
			used.size(), look.moods.size(), ", ".join(summary), limits.max_prop_luma, limits.max_prop_saturation,
			_list(wrong)])


## Gli oggetti si vedono, e stanno dove devono: guardandone alcuni uno per uno, in
## campo aperto, togliere gli oggetti cambia i pixel appena sopra i loro piedi (e
## senza togliere niente quei pixel non cambiano). `look` punta la camera su un punto
## (x, z), `grab` dà l'immagine di adesso. Vuole uno schermo, senza filtro.
static func check_shown(map: MapData, props: MapProps, camera: Camera3D, look: Callable,
		grab: Callable) -> MapChecksRocks.Result:
	var open: PackedInt32Array = PackedInt32Array()
	for i: int in map.look.prop_count():
		var clear: bool = true
		for obstacle: MapObstacle in map.shape.obstacles:
			if (obstacle.kind != MapObstacle.Kind.WATER and MapChecksRocks.distance(map.look.prop_spot(i),
					obstacle) - obstacle.radius < OPEN_GROUND):
				clear = false
		if clear:
			open.append(i)
	var seen: int = 0
	var least: int = FEET_WINDOW * FEET_WINDOW
	var restless: int = 0
	var missing: PackedStringArray = PackedStringArray()
	for sample: int in mini(SHOWN_SAMPLES, open.size()):
		var index: int = open[sample * open.size() / mini(SHOWN_SAMPLES, open.size())]
		look.call(map.look.prop_spot(index))
		var with: Image = await grab.call()
		var again: Image = await grab.call()
		props.visible = false
		var without: Image = await grab.call()
		props.visible = true
		var place: Transform3D = props.prop_transform(index)
		var on_screen: Vector2 = camera.unproject_position(place.origin + place.basis.y * FEET_ABOVE)
		var center := Vector2i(on_screen * Vector2(with.get_size()) / camera.get_viewport().get_visible_rect().size)
		var changed: int = _changed_pixels(with, without, center)
		restless += _changed_pixels(with, again, center)
		least = mini(least, changed)
		if changed >= MIN_CHANGED:
			seen += 1
		else:
			missing.append("%s (%d pixel)" % [_place(map.look.prop_spot(index)), changed])
	var wanted: int = mini(SHOWN_SAMPLES, open.size())
	return MapChecksRocks.Result.new("si vedono", wanted == SHOWN_SAMPLES and seen == wanted
			and restless == 0,
			"%d oggetti in campo aperto guardati uno per uno (su %d): togliendo gli oggetti, nel riquadro di %d×%d pixel sopra i piedi ne cambiano almeno %d (servono %d); senza togliere niente ne cambiano %d%s" % [
			wanted, open.size(), FEET_WINDOW, FEET_WINDOW, least, MIN_CHANGED, restless, _list(missing)])


## Quanti pixel cambiano fra due immagini, nel riquadro largo FEET_WINDOW attorno a un punto.
static func _changed_pixels(image: Image, other: Image, center: Vector2i) -> int:
	var changed: int = 0
	var reach: int = FEET_WINDOW / 2
	for y: int in range(center.y - reach, center.y + reach + 1):
		for x: int in range(center.x - reach, center.x + reach + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var here: Color = image.get_pixel(x, y)
			var there: Color = other.get_pixel(x, y)
			if (absf(here.r - there.r) + absf(here.g - there.g) + absf(here.b - there.b)) * 255.0 > PIXEL_CHANGE:
				changed += 1
	return changed


# ---------------------------------------------------------------------------


## Di ogni casella del foglio, la prima e l'ultima riga di pixel dove c'è il
## disegno, contate dall'alto della casella (-1: la casella è vuota).
static func _drawn_rows(look: MapLook) -> Array[Vector2i]:
	var rows: Array[Vector2i] = []
	var image: Image = look.prop_sheet.get_image()
	var side: Vector2i = _cell_side(look)
	if image == null:
		rows.resize(look.prop_cells.x * look.prop_cells.y)
		rows.fill(Vector2i(-1, -1))
		return rows
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = image.get_data()
	var width: int = image.get_width()
	for cell: int in look.prop_cells.x * look.prop_cells.y:
		var from := Vector2i(cell % look.prop_cells.x, cell / look.prop_cells.x) * side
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
static func _drawn_top(look: MapLook, props: MapProps, drawn: Array[Vector2i], index: int) -> float:
	var rows: Vector2i = drawn[look.prop_cell(index)]
	if rows.x < 0:
		return INF
	var side: int = _cell_side(look).y
	return props.prop_quad(index).y * float(side - rows.x) / side


static func _cell_side(look: MapLook) -> Vector2i:
	return Vector2i(look.prop_sheet.get_size()) / look.prop_cells


## Il contorno del campo: la linea del bordo, se c'è.
static func _border_of(shape: MapShape) -> PackedVector2Array:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER and obstacle.closed:
			return obstacle.points
	return PackedVector2Array()


## Dentro il campo: nel suo riquadro, o dentro la linea del bordo.
static func _in_field(shape: MapShape, border: PackedVector2Array, spot: Vector2) -> bool:
	return shape.field.has_point(spot) or (border.size() >= 3
			and Geometry2D.is_point_in_polygon(spot, border))


static func _on_ford(shape: MapShape, spot: Vector2) -> bool:
	for ford: Vector2 in shape.fords:
		if spot.distance_to(ford) <= shape.ford_width * 0.5:
			return true
	return false


static func _place(spot: Vector2) -> String:
	return "(%.1f, %.1f)" % [spot.x, spot.y]


static func _list(wrong: PackedStringArray) -> String:
	if wrong.is_empty():
		return ""
	return ": " + ", ".join(wrong.slice(0, MAX_LISTED)) + (", ..." if wrong.size() > MAX_LISTED else "")
