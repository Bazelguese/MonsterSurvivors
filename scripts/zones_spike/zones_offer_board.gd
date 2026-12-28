class_name ZonesOfferBoard
extends EnamelBoard
## Le scritte di "Chi ti segue?" sopra la conca di notte (OfferStage), poche, perché si veda il posto: in alto una
## banda nera col titolo e i posti della squadra, in basso una più alta con tutto quello che si sa di chi si
## guarda, in due colonne. Ogni creatura ha la sua targa ai piedi, che la segue quando la telecamera si muove;
## solo quella guardata è di smalto. Presa una, a sinistra resta lei con la passiva, e a destra ci sono le mosse
## (ZonesOfferScreen). Solo disegno e puntamento. Tempo reale.

## Le scritte compaiono, o si nascondono: chi ha qualcosa accanto fa lo stesso.
signal came_out(on: bool)

## Fin dove scende la banda di sopra, da dove comincia quella di sotto.
const BAR_TOP: float = 80.0
const LOW: float = 772.0
const TITLE_AT: Vector2 = Vector2(60.0, 57.0)
const TITLE: int = 50
const PLACE: int = 34
const PLACE_GAP: float = 24.0
## Le targhe: quanto è alta quella accesa e le altre, dove finiscono, e le scritte dentro.
const TAG_LOW: float = 758.0
const TAG_LIT: float = 116.0
const TAG_REST: float = 82.0
const NAME: int = 62
const NAME_REST: int = 38
const ABOUT: int = 30
const ABOUT_REST: int = 26
const TAG_ROOM: float = 330.0
const TAG_MARGIN: float = 30.0
## Fra una e l'altra: la gemma di quella dopo sporge.
const TAG_GAP: float = 16.0
## Sotto il mouse c'è la prima fino a qui, la seconda fino a lì: fermi, così spostandosi la telecamera non cambia
## chi si guarda.
const BORDERS: Array[float] = [0.0, 1080.0, 1450.0, 1920.0]
const LINE_SIZES: Array[int] = [30, 28, 26]
const LINE_STEP: float = 1.2
const LEFT_AT: Vector2 = Vector2(60.0, 826.0)
const RIGHT_AT: Vector2 = Vector2(1010.0, 826.0)
const COLUMN: float = 880.0
## Fin dove arrivano le righe: a destra sotto ci sono i comandi.
const LEFT_END: float = 1056.0
const RIGHT_END: float = 968.0
## Le mosse: quello che si dice di lei, a sinistra, e della mossa guardata, in basso.
const SIDE_WIDE: float = 690.0
const SIDE_TEXT: Vector2 = Vector2(60.0, 590.0)
const SIDE_ROOM: float = 600.0
const MOVE_AT: Vector2 = Vector2(60.0, 822.0)
const MOVE_ROOM: float = 1790.0
## I posti della squadra, nella banda di sopra: il centro dell'ultimo, il passo e il rombo.
const TEAM_END: Vector2 = Vector2(1716.0, 42.0)
const TEAM_STEP: float = 208.0
const TEAM_RADIUS: float = 34.0
const FOLLOWS_FROM: float = 0.5
## Lontana da dove si fermerà la telecamera non si segue: le targhe stanno già al loro posto.
const FOLLOWS_WITHIN: Vector2 = Vector2(90.0, 240.0)


class Entry:
	var name: String = ""
	var about: String = ""
	var picture: Texture2D
	var tones: EnamelTones = Enamel.CONFIG.off
	## [testo, colore], nelle due colonne sotto.
	var left: Array[Array] = []
	var right: Array[Array] = []


## Un posto della squadra: chi c'è, o vuoto.
class Seat:
	var name: String = ""
	var picture: Texture2D
	var tones: EnamelTones = Enamel.CONFIG.off


var _all: Array[Entry] = []
var _team: Array[Seat] = []
var _title: String = ""
var _place: String = ""
var _taken: Entry = null
var _hint: String = ""
var _notes: Array[Array] = []
var _wait: float = 0.0
# Dove stanno le targhe adesso, da sinistra (vuoto = al loro posto).
var _live: PackedFloat32Array = PackedFloat32Array()


## Prima si guarda il posto: le scritte entrano dopo tanti secondi.
func wait_for(seconds: float) -> void:
	_wait = seconds
	_show(seconds <= 0.0)


func hurry() -> void:
	_wait = 0.0
	_show(true)


## Le scritte sono entrate, o stanno entrando.
func is_out() -> bool:
	return _ink.visible


func _show(on: bool) -> void:
	for part: Control in [_low, _faces, _high, _ink]:
		part.visible = on
	if on:
		_enter = 0.0
	came_out.emit(on)


## La telecamera si muove, e le targhe con lei.
func follow(across: PackedFloat32Array) -> void:
	if across.size() != _count or _count == 0:
		return
	var off: float = 0.0
	for k: int in across.size():
		off = maxf(off, absf(across[k] - OfferStage.rest_across(k, _cursor)))
	var strays: float = smoothstep(FOLLOWS_WITHIN.x, FOLLOWS_WITHIN.y, off)
	var next: PackedFloat32Array = PackedFloat32Array()
	var moved: bool = _live.size() != across.size()
	for k: int in across.size():
		next.append(lerpf(across[k], OfferStage.rest_across(k, _cursor), strays))
		moved = moved or absf(next[k] - _live[k]) > FOLLOWS_FROM
	if moved:
		_live = next
		_paint()


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			hurry()
	super(delta)


func show_offers(all: Array[Entry], team: Array[Seat], title: String, place: String, restart: bool) -> void:
	_all = all
	_team = team
	_title = title
	_place = place
	_taken = null
	is_still = false
	_live = PackedFloat32Array()
	begin(all.size(), 0, restart)


## Presa quella: a sinistra lei e quello che è già suo (notes).
func show_taken(one: Entry, team: Array[Seat], title: String, hint: String) -> void:
	_taken = one
	_team = team
	_title = title
	_hint = hint
	_notes = []
	is_still = true
	begin(0, 0, false)


## La mossa guardata, in basso: [testo, colore].
func set_notes(notes: Array[Array]) -> void:
	_notes = notes
	_paint()


func shown_title() -> String:
	return _title


func seats() -> Array[Seat]:
	return _team


## Per le prove: quello che si legge di chi si guarda.
func shown_info() -> String:
	return "\n".join(texts().map(func(text: Array) -> String: return text[0]))


func rect_of(k: int, _at_rest: bool = false) -> Rect2:
	return Rect2(BORDERS[k], BAR_TOP, BORDERS[k + 1] - BORDERS[k], LOW - BAR_TOP)


func texts() -> Array[Array]:
	return _texts(true)


# at_rest = la telecamera è arrivata.
func _texts(at_rest: bool) -> Array[Array]:
	var out: Array[Array] = []
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _team.size():
		var is_empty: bool = _team[k].picture == null
		var said: String = "posto %d" % (k + 1) if is_empty else _team[k].name
		out.append([said, Enamel.fit(said, 28, TEAM_STEP - TEAM_RADIUS * 2.0 - 18.0), _seat_at(k) + Vector2(TEAM_RADIUS + 10.0, 10.0), DIM if is_empty else colors.paper])
	if _taken == null and _cursor < 0:
		return out
	out.append([_title, TITLE, TITLE_AT, colors.paper])
	out.append([_place if _taken == null else _hint, PLACE, TITLE_AT + Vector2(Enamel.wide(_title, TITLE) + PLACE_GAP, 0.0), colors.bright])
	if _taken != null:
		var low: Array[Array] = []
		var size_px: int = _fitting(_taken.left, SIDE_ROOM, LOW - 22.0 - SIDE_TEXT.y - 44.0)
		EnamelBoard.lines(low, _taken.left, Vector2(SIDE_TEXT.x + 2.0, 0.0), size_px, roundf(size_px * LINE_STEP), SIDE_ROOM)
		# Le righe finiscono sempre lì: il nome sale quanto serve.
		var from: float = LOW - 24.0 - ((low.back()[2] as Vector2).y if not low.is_empty() else 0.0)
		for text: Array in low:
			text[2] = (text[2] as Vector2) + Vector2(0.0, from)
		out.append([_taken.name, Enamel.fit(_taken.name, 66, SIDE_ROOM), Vector2(SIDE_TEXT.x, from - 78.0), colors.paper])
		out.append([_taken.about, 28, Vector2(SIDE_TEXT.x + 2.0, from - 40.0), _taken.tones.tones[4]])
		out.append_array(low)
		EnamelBoard.lines(out, _notes, MOVE_AT, 28, 33.0, MOVE_ROOM)
		return out
	var places: Array[Rect2] = tags(at_rest)
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var from: float = places[k].position.x + (82.0 if is_lit else 62.0)
		out.append([_all[k].name, Enamel.fit(_all[k].name, NAME if is_lit else NAME_REST, TAG_ROOM), Vector2(from, TAG_LOW - (58.0 if is_lit else 44.0)), colors.paper])
		out.append([_all[k].about, ABOUT if is_lit else ABOUT_REST, Vector2(from + 2.0, TAG_LOW - (20.0 if is_lit else 14.0)), colors.paper if is_lit else _all[k].tones.tones[4]])
	for side: Array in [[_all[_cursor].left, LEFT_AT, LEFT_END], [_all[_cursor].right, RIGHT_AT, RIGHT_END]]:
		var size_px: int = _fitting(side[0], COLUMN, side[2] - (side[1] as Vector2).y)
		EnamelBoard.lines(out, side[0], side[1], size_px, roundf(size_px * LINE_STEP), COLUMN)
	return out


# La grandezza più grande con cui queste righe stanno in tall.
static func _fitting(rows: Array, room: float, tall: float) -> int:
	for size_px: int in LINE_SIZES:
		var all: Array[Array] = []
		if EnamelBoard.lines(all, rows, Vector2.ZERO, size_px, roundf(size_px * LINE_STEP), room) - roundf(size_px * LINE_STEP) <= tall:
			return size_px
	return LINE_SIZES.back()


func _seat_at(k: int) -> Vector2:
	return TEAM_END - Vector2(TEAM_STEP * (_team.size() - 1 - k), 0.0)


## Le targhe: larghe quanto le loro scritte, ognuna sotto la sua creatura, dentro lo schermo e mai una addosso
## all'altra. at_rest = la telecamera è arrivata.
func tags(at_rest: bool = true) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var words: float = maxf(Enamel.wide(_all[k].name, Enamel.fit(_all[k].name, NAME if is_lit else NAME_REST, TAG_ROOM)), Enamel.wide(_all[k].about, ABOUT if is_lit else ABOUT_REST))
		var size_now: Vector2 = Vector2(words + (120.0 if is_lit else 92.0), TAG_LIT if is_lit else TAG_REST)
		var middle: float = OfferStage.rest_across(k, _cursor) if at_rest or k >= _live.size() else _live[k]
		out.append(Rect2(Vector2(middle - size_now.x * 0.5, TAG_LOW - size_now.y), size_now))
	# Si fanno posto da quella guardata verso i lati, e poi dal bordo indietro.
	for k: int in range(_cursor + 1, _count):
		out[k].position.x = maxf(out[k].position.x, out[k - 1].end.x + TAG_GAP)
	for k: int in range(_cursor - 1, -1, -1):
		out[k].position.x = minf(out[k].position.x, out[k + 1].position.x - TAG_GAP - out[k].size.x)
	for k: int in range(_count - 1, -1, -1):
		out[k].position.x = minf(out[k].position.x, (1920.0 - TAG_MARGIN if k == _count - 1 else out[k + 1].position.x - TAG_GAP) - out[k].size.x)
	return out


func _entering() -> Vector2:
	return Vector2(0.0, 0.0)


func _carve_board() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	# Le due bande entrano dall'alto e dal basso.
	var away: float = pow(1.0 - _enter, 3.0)
	var top: float = BAR_TOP - 130.0 * away
	var low: float = LOW + 330.0 * away
	_low.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(1940.0, -20.0), Vector2(1940.0, top + 2.0), Vector2(-20.0, top)]), colors.ink)
	_low.flat(PackedVector2Array([Vector2(-20.0, low + 6.0), Vector2(1940.0, low - 6.0), Vector2(1940.0, 1420.0), Vector2(-20.0, 1420.0)]), colors.ink)
	if _taken != null:
		var from: float = (texts().filter(func(text: Array) -> bool: return text[0] == _taken.name).back()[2] as Vector2).y - 66.0
		_low.flat(PackedVector2Array([Vector2(-20.0, from + 10.0), Vector2(SIDE_WIDE - 40.0, from - 6.0), Vector2(SIDE_WIDE - 10.0, LOW + 10.0), Vector2(-20.0, LOW + 10.0)]), colors.ink)
	elif _cursor >= 0:
		var places: Array[Rect2] = tags(false)
		for k: int in _count:
			_carve_tag(k, places[k])
	for k: int in _team.size():
		var at: Vector2 = _seat_at(k)
		if _team[k].picture == null:
			_high.gem(at, TEAM_RADIUS - 12.0, colors.off, 0.0, 7.0)
		else:
			_low.rays(Enamel.diamond(at, TEAM_RADIUS + 6.0), _team[k].tones, at, 0.1, 34.0, 5.0)


# Quella guardata è una lastra del suo elemento, le altre una scheggia nera.
func _carve_tag(k: int, rect: Rect2) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var is_lit: bool = k == _cursor
	var from: Vector2 = rect.position + Vector2(24.0, 0.0)
	var points: PackedVector2Array = PackedVector2Array([from + Vector2(0.0, 6.0), Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x - 18.0, rect.end.y - 4.0), Vector2(from.x - 6.0, rect.end.y)])
	if is_lit:
		_high.plate(points, _all[k].tones, 9.0, from, Vector2(rect.end.x, from.y), rect.size.y)
	else:
		_high.flat(points, colors.ink)
	_high.gem(_key_at(rect), 50.0 if is_lit else 34.0, colors.charge if is_lit else Enamel.dimmed(_all[k].tones), 1.0, 8.0, true)


static func _key_at(rect: Rect2) -> Vector2:
	return Vector2(rect.position.x + 24.0, rect.get_center().y)


func _draw_figures() -> void:
	for k: int in _team.size():
		if _team[k].picture == null:
			continue
		var used: Rect2 = ChoiceHero.used_of(_team[k].picture)
		Enamel.face(_faces, _team[k].picture, used, _seat_at(k) + Vector2(0.0, 3.0), TEAM_RADIUS * 1.6 * minf(1.0, used.size.x / used.size.y), PackedVector2Array(), 0.0, Color.WHITE, false)


func _write() -> void:
	for text: Array in _texts(false):
		Enamel.write(_ink, text[2], text[0], text[1], text[3])
	if _taken != null:
		return
	var places: Array[Rect2] = tags(false)
	for k: int in _count:
		var key: int = 62 if k == _cursor else 42
		Enamel.write(_ink, _key_at(places[k]) + Vector2(-1.0, key * 0.32), str(k + 1), key, Enamel.CONFIG.dark_ink if k == _cursor else Enamel.CONFIG.paper, 0.5, 0.0, k != _cursor)
