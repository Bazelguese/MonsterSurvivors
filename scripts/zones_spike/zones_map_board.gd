class_name ZonesMapBoard
extends Control
## La parte sinistra della mappa: il libro in 3D (ZonesMapBook) e sopra, disegnati qui, i cartellini
## coi nomi e i numeri di chi marcia. Dice cosa c'è sotto un punto dello schermo; non decide cosa si
## guarda. Va col tempo vero.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
const FRAME: Vector2 = Vector2(1920.0, 1080.0)
## Dove sta il foglio dei nomi (la colonna a destra comincia dopo).
const SHEET: Rect2 = Rect2(24.0, 24.0, 1326.0, 982.0)
const INK: Color = Color(0.13, 0.095, 0.08)
const PAPER: Color = Color(0.66, 0.61, 0.52)
const PAPER_QUIET: Color = Color(0.47, 0.45, 0.41)
const PAPER_STORM: Color = Color(0.55, 0.62, 0.78)
## Lo spazio attorno a un nome sul suo cartellino.
const PAD: Vector2 = Vector2(13.0, 2.0)

## Il domatore, già disegnato da qualcun altro (ZonesMap).
var tamer_picture: Texture2D:
	set(picture):
		tamer_picture = picture
		_book.tamer_picture = picture

var _book: ZonesMapBook = ZonesMapBook.new()
var _hand: ZonesMapHand = ZonesMapHand.new()
var _opening: ZonesMapOpening = ZonesMapOpening.new()
## La mano, sopra a tutto: un mondo suo, visto dallo stesso punto.
var _over: SubViewport
var _over_eye: Camera3D
var _pointer: TextureRect = TextureRect.new()
var _s: ZonesMapState
var _things: Array[ZonesMapThing] = []
var _looked: ZonesMapThing
var _tags: Array[ZonesMapNames.Tag] = []


## Prima di entrare in scena: il libro di questa terra.
func setup(data: ZonesMapBookData) -> void:
	_book.data = data


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.show_behind_parent = true
	_book.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_book)
	_book.stage().add_child(_opening)
	_over = SubViewport.new()
	_over.size = Vector2i(FRAME)
	_over.world_3d = World3D.new()
	_over.transparent_bg = true
	_over.msaa_3d = Viewport.MSAA_4X
	_over.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_over)
	_over_eye = Camera3D.new()
	_over.add_child(_over_eye)
	_over.add_child(_hand)
	_hand.setup(_book.stage())
	_pointer.texture = _over.get_texture()
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.set_anchors_preset(Control.PRESET_FULL_RECT)


func open(state: ZonesMapState, things: Array[ZonesMapThing]) -> void:
	_s = state
	_things = things
	_looked = null
	_place_names()
	_book.open(state, things)
	_over.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	queue_redraw()


## Da chiamare a mappa svanita.
func stop() -> void:
	_book.stop()
	_over.render_target_update_mode = SubViewport.UPDATE_DISABLED


func opening() -> ZonesMapOpening:
	return _opening


func hand() -> ZonesMapHand:
	return _hand


## L'immagine della mano: chi apre la mappa la mette sopra a tutto, scritte comprese.
func pointer() -> TextureRect:
	return _pointer


## L'indice su quello che si guarda: davanti, così non lo copre.
func point_thing(thing: ZonesMapThing, now: bool = false) -> void:
	var foot: Vector3 = ZonesMapBook.spot(thing, _s)
	var ahead: float = ZonesMapBook.stand_size(thing, _s).x * 0.85 if _is_mini(thing) else 0.05
	_hand.point(foot + Vector3(0.0, CONFIG.hand_over, ahead), now)
	_hand.tap()


## L'indice sotto al mouse, anche fuori dal libro: è il cursore.
func point_mouse(at: Vector2) -> void:
	_hand.lead(page_under(at))


## Il punto del libro sotto un punto dello schermo, tanto sopra la pagina (di norma quanto ci sta la mano).
func page_under(at: Vector2, over: float = CONFIG.hand_over) -> Vector3:
	var from: Transform3D = CONFIG.view()
	var zoom: float = tan(deg_to_rad(CONFIG.fov) * 0.5) / (FRAME.y * 0.5)
	var ray: Vector3 = from.basis * Vector3((at.x - FRAME.x * 0.5) * zoom, (FRAME.y * 0.5 - at.y) * zoom, -1.0)
	var spot: Vector3 = from.origin
	var level: float = 0.2
	for k: int in 4:
		spot = from.origin + ray * (level + over - from.origin.y) / ray.y
		level = maxf(_book.data.height_at(Vector2(spot.x, spot.z)), ZonesMapBook.floor_at(_book.data.land_at(spot), _s))
	return spot


func book() -> ZonesMapBook:
	return _book


## Il punto della terra sotto un punto dello schermo (INF = fuori dalla pagina, o dove non si può andare).
func land_under(at: Vector2) -> Vector2:
	var land: Vector2 = _book.data.land_at(page_under(at, 0.0))
	return land if _book.data.holds(land) else Vector2.INF


## Il mouse è sulla bandierina?
func is_on_flag(at: Vector2) -> bool:
	if _s.mark == null:
		return false
	var foot: Vector3 = ZonesMapFlag.foot(_s)
	return Geometry2D.get_closest_point_to_segment(at, _seen(foot), _seen(foot + Vector3.UP * CONFIG.flag_tall)).distance_to(at) < CONFIG.flag_reach


## Il drappo e l'asta della bandierina, sullo schermo: i nomi non la coprono.
func flag_rect() -> Rect2:
	var foot: Vector3 = ZonesMapFlag.foot(_s)
	return Rect2(_seen(foot), Vector2.ZERO).expand(_seen(foot + Vector3.UP * CONFIG.flag_tall)).expand(_seen(foot + Vector3(CONFIG.flag_tall * 0.66, CONFIG.flag_tall, 0.0)))


func show_mark() -> void:
	_book.show_mark()
	_place_names()
	queue_redraw()


func look(thing: ZonesMapThing) -> void:
	_looked = thing
	_book.look(thing)
	queue_redraw()


func advance(delta: float) -> void:
	_opening.advance(delta)
	_book.advance(delta)
	_hand.advance(delta)
	_over_eye.transform = _book.camera().transform
	_over_eye.fov = _book.camera().fov
	_pointer.modulate.a = _hand.here()
	self_modulate.a = _opening.lettering()


# --- Dove sta ogni cosa ------------------------------------------------------------------------

## Dove si vede una cosa: il mezzo del cartoncino, o del gettone.
func spot_of(thing: ZonesMapThing) -> Vector2:
	var foot: Vector3 = ZonesMapBook.spot(thing, _s)
	return _seen(ZonesMapBook.above(foot, ZonesMapBook.token_size(thing) * 0.5))


## Cosa c'è sotto quel punto dello schermo (null = niente): i segni passano davanti ai luoghi.
func thing_at(point: Vector2) -> ZonesMapThing:
	var best: ZonesMapThing
	var nearest: float = 1.0
	for thing: ZonesMapThing in _things:
		var away: float = INF
		var tag: ZonesMapNames.Tag = _tag_of(thing.title)
		var is_named: bool = tag != null and thing != _looked and tag.rect.has_point(point)
		if _is_mini(thing):
			var plate: Rect2 = _plate_of(thing)
			away = ((point - plate.get_center()) / plate.size * 2.0).length() * 0.98
			# Anche la costruzione in piedi, se dietro non c'è altro.
			if away >= 1.0 and body_of(thing).grow_individual(-plate.size.x * 0.2, 0.0, -plate.size.x * 0.2, 0.0).has_point(point):
				away = 0.97
		elif thing.look not in [ZonesMapThing.Look.QUARTER, ZonesMapThing.Look.STORM]:
			away = point.distance_to(spot_of(thing)) / CONFIG.mouse_reach * 0.6
		elif thing.look == ZonesMapThing.Look.STORM and _cloud_of(thing).grow(-8.0).has_point(point):
			away = 0.96
		if is_named:
			away = minf(away, 0.5)
		if away < nearest:
			nearest = away
			best = thing
	return best


func tags() -> Array[ZonesMapNames.Tag]:
	return _tags


## Il rettangolo di un luogo in piedi, o di un segno, senza essere guardato.
func body_of(thing: ZonesMapThing) -> Rect2:
	var foot: Vector3 = ZonesMapBook.spot(thing, _s)
	if not _is_mini(thing):
		var size: float = maxf(ZonesMapBook.token_size(thing), 0.13)
		var top: Vector2 = _seen(ZonesMapBook.above(foot, size))
		var bottom: Vector2 = _seen(foot)
		return Rect2(bottom.x - (bottom.y - top.y) * 0.5, top.y, bottom.y - top.y, bottom.y - top.y)
	var plate: Rect2 = _plate_of(thing)
	var top: Vector3 = foot + Vector3.UP * ZonesMapBook.stand_size(thing, _s).y
	if thing.look != ZonesMapThing.Look.LAIR and ZonesMapBook.landmark(thing, _s) == ZonesMapBook.OAK:
		top = ZonesMapBook.above(foot, CONFIG.oak_tall * (CONFIG.quiet_size if thing.look == ZonesMapThing.Look.QUIET else 1.0))
	var high: float = minf(_seen(top).y, plate.position.y)
	return Rect2(plate.position.x, high, plate.size.x, plate.end.y - high)


## Il cartoncino di un luogo, sullo schermo.
func _plate_of(thing: ZonesMapThing) -> Rect2:
	var foot: Vector3 = ZonesMapBook.spot(thing, _s)
	var wide: float = ZonesMapBook.stand_size(thing, _s).x
	var rect: Rect2 = Rect2(_seen(foot + Vector3(-wide, 0.0, 0.0)), Vector2.ZERO)
	for side: Vector3 in [Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		rect = rect.expand(_seen(foot + side * wide))
	return rect


# La nuvola del temporale, sullo schermo.
func _cloud_of(thing: ZonesMapThing) -> Rect2:
	var middle: Vector3 = ZonesMapBook.cloud_spot(thing.at, _s)
	var wide: float = ZonesMapBook.cloud_size(_s)
	var left: Vector2 = _seen(middle - Vector3.RIGHT * wide)
	return Rect2(left, Vector2(_seen(middle + Vector3.RIGHT * wide).x - left.x, 0.0)).grow_individual(0.0, _seen(middle).y - _seen(middle + Vector3.UP * wide * 0.55).y, 0.0, _seen(middle - Vector3.UP * wide * 0.3).y - _seen(middle).y)


func _seen(at: Vector3) -> Vector2:
	return CONFIG.spot_of(at, FRAME)


func _is_mini(thing: ZonesMapThing) -> bool:
	return thing.look in [ZonesMapThing.Look.PLACE, ZonesMapThing.Look.QUIET, ZonesMapThing.Look.LAIR]


# --- I nomi ------------------------------------------------------------------------------------

func _place_names() -> void:
	_tags.clear()
	var solid: Array[Rect2] = []
	var me: Vector2 = _seen(_book.data.ground(_book.data.kept(_s.tamer)))
	var tall: float = me.y - _seen(ZonesMapBook.above(_book.data.ground(_s.tamer), CONFIG.tamer_tall)).y
	solid.append(Rect2(me - Vector2(tall * 0.28, tall * 0.95), Vector2(tall * 0.56, tall)))
	if _s.mark != null:
		solid.append(flag_rect())
	for thing: ZonesMapThing in _things:
		var size: int = CONFIG.name_size
		match thing.look:
			ZonesMapThing.Look.PLACE, ZonesMapThing.Look.LAIR, ZonesMapThing.Look.EVENT:
				pass
			ZonesMapThing.Look.QUIET, ZonesMapThing.Look.STORM, ZonesMapThing.Look.QUARTER:
				size = CONFIG.small_name_size
			_:
				solid.append(body_of(thing))
				continue
		var tag: ZonesMapNames.Tag = ZonesMapNames.Tag.new()
		tag.text = thing.title
		tag.letters = size
		tag.size = Vector2(ElectricUi.text_width(ZonesMapPage.NAME_FONT, thing.title, size), size * 1.1) + PAD * 2.0
		tag.body = body_of(thing)
		if thing.look == ZonesMapThing.Look.EVENT:
			solid.append(tag.body)
		elif thing.look == ZonesMapThing.Look.STORM:
			tag.body = _cloud_of(thing)
		elif thing.look == ZonesMapThing.Look.QUARTER:
			tag.body = Rect2(_corner_of(_s.config.quarter), Vector2.ZERO)
		_tags.append(tag)
	ZonesMapNames.place(_tags, solid, SHEET, CONFIG.name_gap)


## Dove sta il nome del quarto, dal centro (0) al bordo della mappa (1), e dove se lì c'è la tana.
const NAME_OUT: Vector2 = Vector2(0.77, 0.925)
const NAME_IN: float = 0.25


# Lungo il bordo di fuori del quarto, dalla parte dove non c'è la tana: lì sta il suo nome.
func _corner_of(quarter: ZonesQuarterData) -> Vector2:
	var middle: Vector2 = quarter.edge.get_center()
	var way: Vector2 = (quarter.area.get_center() - middle).sign() * quarter.edge.size * 0.5
	var out: Vector2 = middle + way * NAME_OUT
	var inner: Vector2 = middle + way * Vector2(NAME_IN, NAME_OUT.y)
	return _seen(_book.data.ground(out if out.distance_to(_s.config.lair) >= inner.distance_to(_s.config.lair) else inner))


func _tag_of(title: String) -> ZonesMapNames.Tag:
	for tag: ZonesMapNames.Tag in _tags:
		if tag.text == title:
			return tag
	return null


# --- Disegno -----------------------------------------------------------------------------------

func _draw() -> void:
	if _s == null:
		return
	# Chi marcia: quanti sono, accanto alle loro figure.
	for k: int in _s.marcher_centers.size():
		if _s.marcher_kinds[k] != ZonesWar.Kind.PATROL:
			_write(_seen(_book.data.ground(_s.marcher_centers[k])) + Vector2(24.0, 12.0), str(_s.marcher_sizes[k]), 25, ZonesMapFacts.marcher_color(_s.marcher_kinds[k]))
	for tag: ZonesMapNames.Tag in _tags:
		# Di quello che si guarda il nome è già grande, a destra.
		if _looked == null or tag.text != _looked.title:
			_draw_tag(tag)


# Un cartellino di carta tagliato a mano, col nome a china.
func _draw_tag(tag: ZonesMapNames.Tag) -> void:
	var paper: Color = PAPER
	for thing: ZonesMapThing in _things:
		if thing.title == tag.text:
			match thing.look:
				ZonesMapThing.Look.QUIET:
					paper = PAPER_QUIET
				ZonesMapThing.Look.STORM:
					paper = PAPER_STORM
				ZonesMapThing.Look.QUARTER:
					paper = PAPER.lerp(_s.config.quarter.color, 0.4)
				ZonesMapThing.Look.EVENT:
					paper = PAPER.lerp(_s.event.event.color, 0.55)
	# Gli angoli tagliati con le forbici, uno diverso dall'altro; non esce mai dal suo rettangolo.
	# I due tagli di un lato insieme restano sotto la sua altezza: oltre, il foglio si incrocerebbe.
	var cuts: int = tag.text.hash()
	var shape: PackedVector2Array = PackedVector2Array()
	var corners: PackedVector2Array = PackedVector2Array([tag.rect.position, Vector2(tag.rect.end.x, tag.rect.position.y), tag.rect.end, Vector2(tag.rect.position.x, tag.rect.end.y)])
	for n: int in 4:
		var inward: Vector2 = (tag.rect.get_center() - corners[n]).sign()
		var cut: Vector2 = Vector2(3.0 + (cuts >> n * 4 & 7), tag.rect.size.y * (0.18 + 0.04 * (cuts >> (n * 4 + 3) & 7)))
		var pair: PackedVector2Array = PackedVector2Array([corners[n] + inward * Vector2(0.0, cut.y), corners[n] + inward * Vector2(cut.x, (cuts >> n) & 1)])
		if n % 2 == 1:
			pair.reverse()
		shape.append_array(pair)
	var shadow: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in shape:
		shadow.append(corner + Vector2(3.0, 4.0))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.55))
	draw_colored_polygon(shape, paper)
	shape.append(shape[0])
	draw_polyline(shape, paper.darkened(0.35), 1.5, true)
	draw_string(ZonesMapPage.NAME_FONT, tag.rect.position + PAD + Vector2(0.0, tag.letters * 0.84), tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tag.letters, INK)


func _write(at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string_outline(ElectricUi.small_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 8, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(ElectricUi.small_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
