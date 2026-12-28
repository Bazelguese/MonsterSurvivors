class_name ZonesOfferBoard
extends EnamelBoard
## Chi ti segue (smalto, passo S6): lo schermo tagliato in tre fette storte, una per creatura, coi raggi del
## suo elemento. Quella guardata si allarga; sotto, sul nero, tutto quello che se ne sa in due colonne, e in
## fondo i posti della squadra. Presa una, la sua fetta resta a sinistra con la passiva, e a destra ci sono le
## mosse (ZonesOfferScreen). Solo disegno. Tempo reale.

const LOW: float = 636.0
const LIT_WIDE: float = 880.0
const NARROW: float = 520.0
const LEAN: float = 70.0
const RIM: float = 7.0
const TITLE_AT: Vector2 = Vector2(64.0, 90.0)
const TITLE: int = 76
const PLACE: int = 40
const NAME: int = 84
const LINE: int = 30
const LINE_STEP: float = 36.0
const LEFT_AT: Vector2 = Vector2(64.0, 706.0)
const RIGHT_AT: Vector2 = Vector2(1000.0, 706.0)
const COLUMN: float = 860.0
## Le mosse: la fetta a sinistra, quello che dice, e la targa in basso.
const SIDE_WIDE: float = 640.0
const SIDE_LOW: float = 764.0
const SIDE_TEXT: Vector2 = Vector2(48.0, 436.0)
const SIDE_ROOM: float = 540.0
const MOVE_TITLE_AT: Vector2 = Vector2(740.0, 82.0)
const MOVE_AT: Vector2 = Vector2(64.0, 812.0)
const MOVE_ROOM: float = 1790.0
const TEAM_AT: Vector2 = Vector2(92.0, 1014.0)
const TEAM_STEP: float = 204.0
const TEAM_RADIUS: float = 42.0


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


func show_offers(all: Array[Entry], team: Array[Seat], title: String, place: String, restart: bool) -> void:
	_all = all
	_team = team
	_title = title
	_place = place
	_taken = null
	is_still = false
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


func rect_of(k: int, at_rest: bool = false) -> Rect2:
	var span: Vector2 = _span(k, at_rest, 960.0, NARROW, LIT_WIDE, 0.0)
	return Rect2(span.x, 0.0, span.y, LOW)


func texts() -> Array[Array]:
	var out: Array[Array] = []
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _team.size():
		var is_empty: bool = _team[k].picture == null
		var said: String = "posto %d" % (k + 1) if is_empty else _team[k].name
		out.append([said, Enamel.fit(said, 28, TEAM_STEP - 62.0 - TEAM_RADIUS), TEAM_AT + Vector2(TEAM_STEP * k + TEAM_RADIUS + 12.0, 9.0), DIM if is_empty else colors.paper])
	if _taken != null:
		out.append([_title, Enamel.fit(_title, 66, 1120.0), MOVE_TITLE_AT, colors.paper])
		out.append([_hint, 28, MOVE_TITLE_AT + Vector2(4.0, 40.0), _taken.tones.tones[4]])
		out.append([_taken.name, Enamel.fit(_taken.name, 66, SIDE_ROOM), SIDE_TEXT, colors.paper])
		out.append([_taken.about, 28, SIDE_TEXT + Vector2(2.0, 38.0), _taken.tones.tones[4]])
		EnamelBoard.lines(out, _taken.left, SIDE_TEXT + Vector2(2.0, 78.0), 26, 30.0, SIDE_ROOM)
		EnamelBoard.lines(out, _notes, MOVE_AT, 28, 33.0, MOVE_ROOM)
		return out
	if _cursor < 0:
		return out
	out.append([_title, TITLE, TITLE_AT, colors.paper])
	out.append([_place, PLACE, Vector2(1880.0 - Enamel.wide(_place, PLACE), 76.0), colors.bright])
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var from: float = _key_at(k, true).x + (76.0 if is_lit else 54.0)
		var room: float = rect_of(k, true).end.x - LEAN - 30.0 - from
		out.append([_all[k].name, Enamel.fit(_all[k].name, NAME if is_lit else 50, room), Vector2(from, 582.0), colors.paper if is_lit else Color(0.86, 0.84, 0.9)])
		out.append([_all[k].about, Enamel.fit(_all[k].about, 30 if is_lit else 26, room), Vector2(from + 2.0, 618.0), _all[k].tones.tones[4]])
	EnamelBoard.lines(out, _all[_cursor].left, LEFT_AT, LINE, LINE_STEP, COLUMN)
	EnamelBoard.lines(out, _all[_cursor].right, RIGHT_AT, LINE, LINE_STEP, COLUMN)
	return out


func _key_at(k: int, at_rest: bool = false) -> Vector2:
	return Vector2(maxf(rect_of(k, at_rest).position.x - LEAN + 72.0, 84.0), 576.0)


# La fetta k: i lati sono storti, quelle ai bordi escono dallo schermo.
func _slice(k: int, by: float) -> PackedVector2Array:
	var rect: Rect2 = rect_of(k)
	var from: float = rect.position.x - (300.0 if k == 0 else 0.0) + by
	var to: float = rect.end.x + (300.0 if k == _count - 1 else 0.0) - by
	return PackedVector2Array([Vector2(from + LEAN, -20.0), Vector2(to + LEAN, -20.0), Vector2(to - LEAN, LOW), Vector2(from - LEAN, LOW)])


func _side(by: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-20.0, -20.0), Vector2(SIDE_WIDE + 60.0 + by, -20.0), Vector2(SIDE_WIDE - 50.0 + by, SIDE_LOW * 0.55), Vector2(SIDE_WIDE + by, SIDE_LOW + by * 0.4), Vector2(-20.0, SIDE_LOW - 10.0 + by * 0.4)])


func _entering() -> Vector2:
	return Vector2(-1960.0, 0.0)


func _carve_board() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_low.flat(PackedVector2Array([Vector2(-2000.0, -900.0), Vector2(3900.0, -900.0), Vector2(3900.0, 1980.0), Vector2(-2000.0, 1980.0)]), colors.ink)
	if _taken != null:
		_low.flat(_side(12.0), colors.paper)
		_low.rays(_side(0.0), _taken.tones, Vector2(300.0, 230.0), 0.1, 420.0, 0.0)
		var top: float = SIDE_TEXT.y - 66.0
		_high.flat(PackedVector2Array([Vector2(-20.0, top + 12.0), Vector2(SIDE_WIDE - 60.0, top - 4.0), Vector2(SIDE_WIDE - 32.0, SIDE_LOW - 26.0), Vector2(-20.0, SIDE_LOW - 32.0)]), colors.ink)
		EnamelLetters.carve_initial(_high, MOVE_TITLE_AT, _title, Enamel.fit(_title, 66, 1120.0))
	elif _cursor >= 0:
		_low.flat(PackedVector2Array([Vector2(-320.0, -20.0), Vector2(2240.0, -20.0), Vector2(2240.0, LOW + 10.0), Vector2(-320.0, LOW + 10.0)]), colors.paper)
		for k: int in _count:
			var is_lit: bool = k == _cursor
			_low.rays(_slice(k, RIM), _all[k].tones if is_lit else Enamel.dimmed(_all[k].tones), Vector2(rect_of(k).get_center().x, 360.0), 0.1 + k * 0.2, 460.0 if is_lit else 300.0, 0.0)
		for k: int in _count:
			var is_lit: bool = k == _cursor
			var wide: float = 0.0
			for text: Array in texts():
				if text[0] == _all[k].name or text[0] == _all[k].about:
					wide = maxf(wide, (text[2] as Vector2).x + Enamel.wide(text[0], text[1]))
			var from: float = _key_at(k, true).x
			var shift: Vector2 = Vector2(_key_at(k).x - from, 0.0)
			var up: float = 506.0 if is_lit else 532.0
			_high.flat(Enamel.shifted(PackedVector2Array([Vector2(from, up + 6.0), Vector2(wide + 40.0, up), Vector2(wide + 16.0, 630.0), Vector2(from, 630.0)]), shift), colors.ink)
			_high.gem(_key_at(k), 56.0 if is_lit else 38.0, colors.charge if is_lit else Enamel.dimmed(_all[k].tones), 1.0, 8.0, true)
		_carve_title(_title, TITLE, TITLE_AT, Enamel.wide(_title, TITLE) + 16.0, 130.0)
		var long: float = Enamel.wide(_place, PLACE)
		_high.flat(PackedVector2Array([Vector2(1830.0 - long, 26.0), Vector2(1960.0, 18.0), Vector2(1960.0, 98.0), Vector2(1846.0 - long, 104.0)]), colors.ink)
	for k: int in _team.size():
		var at: Vector2 = TEAM_AT + Vector2(TEAM_STEP * k, 0.0)
		if _team[k].picture == null:
			_high.gem(at, TEAM_RADIUS - 12.0, colors.off, 0.0, 8.0)
		else:
			_low.rays(Enamel.diamond(at, TEAM_RADIUS + 6.0), _team[k].tones, at, 0.1, 40.0, 6.0)


func _draw_figures() -> void:
	if _taken != null:
		_stand(_taken.picture, Rect2(60.0, 24.0, 500.0, SIDE_TEXT.y - 84.0))
	else:
		# Prima le altre, poi quella guardata.
		for turn: int in 2:
			for k: int in _count:
				if (k == _cursor) != (turn == 1):
					continue
				var rect: Rect2 = rect_of(k)
				var room: Rect2 = Rect2(rect.position.x + 20.0, 112.0 if k == _cursor else 170.0, rect.size.x - 40.0, 0.0)
				room.size.y = (520.0 if k == _cursor else 536.0) - room.position.y
				_stand(_all[k].picture, room, _slice(k, RIM), Color.WHITE if k == _cursor else DARK, 1.2)
	for k: int in _team.size():
		if _team[k].picture == null:
			continue
		var at: Vector2 = TEAM_AT + Vector2(TEAM_STEP * k, 0.0)
		var used: Rect2 = ChoiceHero.used_of(_team[k].picture)
		Enamel.face(_faces, _team[k].picture, used, at + Vector2(0.0, 4.0), TEAM_RADIUS * 1.6 * minf(1.0, used.size.x / used.size.y), PackedVector2Array(), 0.0, Color.WHITE, false)


func _write() -> void:
	for text: Array in texts():
		if text[2] == TITLE_AT or text[2] == MOVE_TITLE_AT:
			EnamelLetters.write_initial(_ink, text[2], text[0], text[1])
		else:
			Enamel.write(_ink, text[2], text[0], text[1], text[3])
	if _taken != null:
		return
	for k: int in _count:
		var key: int = 70 if k == _cursor else 48
		Enamel.write(_ink, _key_at(k) + Vector2(-1.0, key * 0.32), str(k + 1), key, Enamel.CONFIG.dark_ink if k == _cursor else Enamel.CONFIG.paper, 0.5, 0.0, k != _cursor)
