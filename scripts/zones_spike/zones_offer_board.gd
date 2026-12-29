class_name ZonesOfferBoard
extends EnamelBoard
## Le scritte di "Chi ti segue?" sopra gli habitat (HabitatStage), tutte dalla parte opposta alla creatura, perché la
## si veda vivere: in alto una banda nera col titolo e i posti della squadra; a destra il nome su una lastra del suo
## elemento e sotto tutto quello che se ne sa; in basso i tre ritratti, per andare da una all'altra. Presa una, a
## sinistra in alto resta quello che è già suo, a destra ci sono le mosse (ZonesOfferScreen) e in basso cosa fa
## quella guardata. Solo disegno e puntamento. Tempo reale.

## Le scritte compaiono, o si nascondono: chi ha qualcosa accanto fa lo stesso.
signal came_out(on: bool)

## Fin dove scende la banda di sopra; da dove comincia quella di sotto, scegliendo la creatura e le mosse.
const BAR_TOP: float = 80.0
const LOW_OFFERS: float = 966.0
const LOW_MOVES: float = 780.0
const TITLE_AT: Vector2 = Vector2(60.0, 57.0)
const TITLE: int = 50
const PLACE: int = 34
const PLACE_GAP: float = 24.0
## La lastra col nome, e il pezzo nero sotto con le righe.
const NAME_AT: Vector2 = Vector2(880.0, 132.0)
const NAME_TALL: float = 168.0
const NAME: int = 124
const NAME_ROOM: float = 640.0
const ABOUT: int = 36
const ABOUT_END: float = 1866.0
const PANEL_TOP: float = 330.0
const PANEL_LOW: float = 930.0
const LINES_AT: Vector2 = Vector2(950.0, 384.0)
const LINES_ROOM: float = 920.0
const LINE_SIZES: Array[int] = [34, 32, 30, 29, 28, 27, 26]
const LINE_STEP: float = 1.16
const LINE_GAP: float = 11.0
## I ritratti: il centro di quello di mezzo, il passo, e quanto sono grandi quello guardato e gli altri.
const FACES_AT: Vector2 = Vector2(420.0, 916.0)
const FACES_STEP: float = 218.0
const FACE_LIT: float = 92.0
const FACE_REST: float = 62.0
const FACE_CLICK: float = 100.0
const FACE_NAME: int = 28
const FACE_NAME_Y: float = 1052.0
const KEY_LIT: float = 30.0
const KEY_REST: float = 24.0
## Le mosse: quello che è già suo, in alto a sinistra, e cosa fa quella guardata, in basso.
const OWN_AT: Vector2 = Vector2(60.0, 130.0)
const OWN_ROOM: float = 640.0
const OWN_SIZE: int = 26
const MOVE_AT: Vector2 = Vector2(60.0, 826.0)
const MOVE_ROOM: float = 1790.0
const MOVE_END: float = 976.0
## I posti della squadra, nella banda di sopra: il centro dell'ultimo, il passo e il rombo.
const TEAM_END: Vector2 = Vector2(1716.0, 42.0)
const TEAM_STEP: float = 208.0
const TEAM_RADIUS: float = 34.0
## La lastra e le righe rientrano da destra quando si va da un'altra.
const TURN_SECONDS: float = 0.26
const TURN_FROM: float = 1120.0


class Entry:
	var name: String = ""
	var about: String = ""
	var picture: Texture2D
	var face: Rect2 = Rect2()
	var tones: EnamelTones = Enamel.CONFIG.off
	## Quello che si legge di lei: [testo, colore].
	var rows: Array[Array] = []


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
var _turn: float = 1.0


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
		_turn = 0.0
	came_out.emit(on)


func point(index: int) -> void:
	if index != _cursor:
		_turn = 0.0
	super(index)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			hurry()
	if _turn < 1.0:
		_turn = minf(_turn + delta / TURN_SECONDS, 1.0)
		_paint()
	super(delta)


func show_offers(all: Array[Entry], team: Array[Seat], title: String, place: String, restart: bool) -> void:
	_all = all
	_team = team
	_title = title
	_place = place
	_taken = null
	is_still = false
	begin(all.size(), 0, restart)


## Presa quella: a sinistra quello che è già suo.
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


## Il suo ritratto: lì sotto il mouse la guarda, il clic la prende.
func rect_of(k: int, _at_rest: bool = false) -> Rect2:
	return Rect2(_face_at(k) - Vector2.ONE * FACE_CLICK, Vector2.ONE * FACE_CLICK * 2.0)


func texts() -> Array[Array]:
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
		out.append_array(_own_lines())
		_fill(out, _notes, MOVE_AT, MOVE_ROOM, MOVE_END, 0.0, [34, 32, 30, 28, 27, 26])
		return out
	for k: int in _count:
		out.append(EnamelBoard.centered(_all[k].name, Enamel.fit(_all[k].name, FACE_NAME, FACES_STEP - 20.0), _face_at(k).x, FACE_NAME_Y, colors.bright if k == _cursor else DIM))
	var one: Entry = _all[_cursor]
	var big: int = Enamel.fit(one.name, NAME, NAME_ROOM)
	out.append([one.name, big, NAME_AT + Vector2(64.0, NAME_TALL * 0.5 + big * 0.3), colors.paper])
	var beside: float = NAME_AT.x + 64.0 + Enamel.wide(one.name, big) + 34.0
	out.append([one.about, Enamel.fit(one.about, ABOUT, ABOUT_END - beside), Vector2(beside, NAME_AT.y + NAME_TALL * 0.5 + big * 0.3), colors.paper])
	_fill(out, one.rows, LINES_AT, LINES_ROOM, PANEL_LOW - 24.0, LINE_GAP, LINE_SIZES)
	return out


# Quello che è già suo, sulla striscia in alto.
func _own_lines() -> Array[Array]:
	var out: Array[Array] = []
	EnamelBoard.lines(out, _taken.rows, OWN_AT, OWN_SIZE, OWN_SIZE * 1.2, OWN_ROOM)
	return out


# Le righe con la grandezza più grande che ci sta.
static func _fill(out: Array[Array], rows: Array, at: Vector2, room: float, low: float, gap: float, sizes: Array) -> void:
	for size_px: int in sizes:
		var all: Array[Array] = []
		var y: float = at.y
		for row: Array in rows:
			if row[0] != "":
				y = EnamelBoard.lines(all, [row], Vector2(at.x, y), size_px, roundf(size_px * LINE_STEP), room) + gap
		if y - gap - roundf(size_px * LINE_STEP) <= low or size_px == sizes.back():
			out.append_array(all)
			return


func _seat_at(k: int) -> Vector2:
	return TEAM_END - Vector2(TEAM_STEP * (_team.size() - 1 - k), 0.0)


func _face_at(k: int) -> Vector2:
	return FACES_AT + Vector2(FACES_STEP * (k - (_count - 1) * 0.5), 0.0)


func _face_size(k: int) -> float:
	return lerpf(FACE_REST, FACE_LIT, share_of(k, false))


func _entering() -> Vector2:
	return Vector2(0.0, 0.0)


# Di quanto è ancora spostato a destra quello che rientra.
func _slid() -> float:
	return TURN_FROM * pow(1.0 - _turn, 3.0)


func _carve_board() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	# Le due bande entrano dall'alto e dal basso.
	var away: float = pow(1.0 - _enter, 3.0)
	var top: float = BAR_TOP - 130.0 * away
	var low: float = (LOW_OFFERS if _taken == null else LOW_MOVES) + 330.0 * away
	_low.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(1940.0, -20.0), Vector2(1940.0, top - 6.0), Vector2(-20.0, top + 4.0)]), colors.ink)
	_low.flat(PackedVector2Array([Vector2(-20.0, low + 8.0), Vector2(1940.0, low - 8.0), Vector2(1940.0, 1420.0), Vector2(-20.0, 1420.0)]), colors.ink)
	if _taken != null:
		var own: Array[Array] = _own_lines()
		if not own.is_empty():
			var end: float = (own.back()[2] as Vector2).y + 20.0
			_low.flat(PackedVector2Array([Vector2(-20.0, BAR_TOP), Vector2(OWN_AT.x + OWN_ROOM + 40.0, BAR_TOP - 6.0), Vector2(OWN_AT.x + OWN_ROOM + 16.0, end - 6.0), Vector2(-20.0, end + 6.0)]), colors.ink)
	elif _cursor >= 0:
		_carve_name(_all[_cursor], _slid())
		for k: int in _count:
			_carve_face(k)
	for k: int in _team.size():
		var at: Vector2 = _seat_at(k)
		if _team[k].picture == null:
			_high.gem(at, TEAM_RADIUS - 12.0, colors.off, 0.0, 7.0)
		else:
			_low.rays(Enamel.diamond(at, TEAM_RADIUS + 6.0), _team[k].tones, at, 0.1, 34.0, 5.0)


# Il nome su una lastra del suo elemento col bordo bianco, e sotto il nero con le righe.
func _carve_name(one: Entry, slid: float) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = NAME_AT + Vector2(slid, 0.0)
	# Il nero finisce poco sotto l'ultima riga: il resto è del posto.
	var end: float = 0.0
	for text: Array in texts():
		if text[2].x >= LINES_AT.x and text[2].y > PANEL_TOP and text[2].y < PANEL_LOW:
			end = maxf(end, text[2].y + 34.0)
	_low.flat(PackedVector2Array([Vector2(at.x + 44.0, PANEL_TOP - 60.0), Vector2(1940.0, PANEL_TOP - 60.0), Vector2(1940.0, end - 14.0), Vector2(at.x + 18.0, end + 4.0)]), colors.ink)
	_high.flat(PackedVector2Array([at + Vector2(6.0, -10.0), Vector2(1960.0, at.y - 24.0), Vector2(1960.0, at.y + NAME_TALL + 4.0), at + Vector2(-24.0, NAME_TALL + 14.0)]), colors.paper)
	_high.flat(PackedVector2Array([at + Vector2(16.0, 0.0), Vector2(1960.0, at.y - 13.0), Vector2(1960.0, at.y + NAME_TALL - 6.0), at + Vector2(-10.0, NAME_TALL + 4.0)]), colors.ink)
	_high.plate(PackedVector2Array([at + Vector2(22.0, 5.0), Vector2(1960.0, at.y - 8.0), Vector2(1960.0, at.y + NAME_TALL - 14.0), at + Vector2(-2.0, NAME_TALL - 5.0)]), one.tones, 0.0, at, Vector2(1960.0, at.y), NAME_TALL)


# Il ritratto sui raggi del suo elemento, e il tasto sotto.
func _carve_face(k: int) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var is_lit: bool = k == _cursor
	var at: Vector2 = _face_at(k)
	_low.rays(Enamel.diamond(at, _face_size(k) + 8.0), _all[k].tones if is_lit else Enamel.dimmed(_all[k].tones), at, 0.1, _face_size(k), 7.0)
	_high.gem(_key_of(k), KEY_LIT if is_lit else KEY_REST, colors.charge if is_lit else colors.iron, 1.0, 6.0)


func _key_of(k: int) -> Vector2:
	return _face_at(k) + Vector2(0.0, _face_size(k) + 4.0)


func _draw_figures() -> void:
	for k: int in _team.size():
		if _team[k].picture == null:
			continue
		var used: Rect2 = ChoiceHero.used_of(_team[k].picture)
		Enamel.face(_faces, _team[k].picture, used, _seat_at(k) + Vector2(0.0, 3.0), TEAM_RADIUS * 1.6 * minf(1.0, used.size.x / used.size.y), PackedVector2Array(), 0.0, Color.WHITE, false)
	if _taken != null or _cursor < 0:
		return
	for k: int in _count:
		Enamel.face(_faces, _all[k].picture, _all[k].face, _face_at(k) - Vector2(0.0, _face_size(k) * 0.07), _face_size(k) * 1.3, PackedVector2Array(), 0.0, Color.WHITE if k == _cursor else DARK)


func _write() -> void:
	var slid: Vector2 = Vector2(_slid() if _taken == null else 0.0, 0.0)
	for text: Array in texts():
		var at: Vector2 = text[2]
		# Quello che sta a destra sotto la banda rientra con la lastra.
		Enamel.write(_ink, at + (slid if at.x > NAME_AT.x and at.y > BAR_TOP and at.y < LOW_OFFERS else Vector2.ZERO), text[0], text[1], text[3])
	if _taken != null or _cursor < 0:
		return
	for k: int in _count:
		var key: int = 38 if k == _cursor else 30
		Enamel.write(_ink, _key_of(k) + Vector2(-1.0, key * 0.33), str(k + 1), key, Enamel.CONFIG.dark_ink if k == _cursor else Enamel.CONFIG.paper, 0.5, 0.0, k != _cursor)
