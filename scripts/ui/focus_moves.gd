class_name FocusMoves
extends HudPiece
## La lista del Focus accanto al mostro (smalto, passo S3): una lama per mossa, del colore del suo elemento.
## Quella scelta è grande, col bordo bianco e il suo costo in Focus; le altre sono piccole e in ombra, grigie se
## adesso non si possono usare. Il tasto è la gemma a sinistra. Sotto, cosa fa quella scelta. Sopra al mostro il
## suo nome. Le stesse lame servono per "Cambia", chi entra dalla riserva e chi protegge.
## Solo disegno e misure: le righe gliele dà TechniqueWheel. Tempo reale.

## Dove comincia la lista e quanto sono larghe le lame, quella scelta e le altre.
const LEFT: float = 716.0
const WIDTH: float = 540.0
const WIDE: float = 644.0
const TALL: float = 56.0
const TALL_WIDE: float = 92.0
const STEP: float = 66.0
const STEP_WIDE: float = 134.0
## La lista sta attorno a questa quota, dentro questi margini.
const MIDDLE: float = 470.0
const TOP: float = 176.0
const BOTTOM: float = 112.0
const TIP: float = 34.0
const NAME_SIZE: int = 40
const NAME_WIDE: int = 66
const NOTE_SIZE: int = 26
const NOTE_WIDE: int = 30
const NAME_AT: float = 62.0
const NAME_AT_WIDE: float = 88.0
## Il posto della gemma del costo, dal fondo della lama.
## Nelle righe piccole la gemma è un segno e il numero le sta accanto.
const COST_FROM: float = 92.0
const COST_FROM_WIDE: float = 82.0
const COST: float = 11.0
const PRICE_AT: float = 58.0
const PRICE_SIZE: int = 28
const COST_WIDE: float = 40.0
## Il nome del mostro, sopra di lui.
const TITLE_AT: Vector2 = Vector2(478.0, 326.0)
const TITLE_SIZE: int = 84
const TITLE_ROOM: float = 400.0
## Cosa fa la mossa scelta: quanto sta sotto le lame, larghezza, grandezza e passo delle righe.
const FOOT_GAP: float = 16.0
const FOOT_LEFT: float = 760.0
const FOOT_ROOM: float = 640.0
const FOOT_SIZE: int = 26
const FOOT_STEP: float = 32.0
const FOOT_PAD: Vector2 = Vector2(34.0, 20.0)
const DOT: float = 5.0
const DOT_STEP: float = 17.0
## La lista arriva di lato, da quanto lontano.
const SLIDE: float = 130.0
const READY: Color = Color(1.0, 0.98, 0.94, 0.78)
const UNREADY: Color = Color(1.0, 0.98, 0.94, 0.62)


## Una riga della lista.
class Row:
	var key: String = ""
	var name: String = ""
	var note: String = ""  # il carattere della mossa, o perché non si può
	var tones: EnamelTones = Enamel.CONFIG.off
	var cost: int = -1  # il Focus che costa (-1 = non si scrive)
	var is_ready: bool = true
	var is_alarm: bool = false  # la nota è un prezzo in vita
	var has_gem: bool = false
	var dots: Array[Array] = []  # i potenziamenti presi: [colore, è un'alterazione]


var _title: String = ""
var _rows: Array[Row] = []
var _cursor: int = 0
var _lines: Array[Array] = []  # sotto la lista: [testo, colore]


## Cosa mostrare: il nome del mostro, le righe, quella scelta, e cosa fa (righe [testo, colore], una per frase).
func show_list(title: String, rows: Array[Row], cursor: int, lines: Array[Array]) -> void:
	_title = title
	_rows = rows
	_cursor = cursor
	_lines = lines


## Quanto è arrivata la lista, 0-1.
func set_open(share: float) -> void:
	var eased: float = 1.0 - pow(1.0 - clampf(share, 0.0, 1.0), 3.0)
	position.x = -SLIDE * (1.0 - eased)
	modulate.a = clampf(0.25 + share * 1.5, 0.0, 1.0)


# --- Misure ------------------------------------------------------------------------------------

func _list_height() -> float:
	return STEP * maxi(_rows.size() - 1, 0) + STEP_WIDE


func _top() -> float:
	var lowest: float = size.y - BOTTOM - _list_height() - FOOT_GAP - _foot_height()
	return clampf(MIDDLE - _list_height() * 0.5, TOP, maxf(lowest, TOP))


## Il riquadro della riga k; quella scelta è più grande e le altre le fanno posto.
func row_rect(k: int) -> Rect2:
	var top: float = _top() + STEP * k
	if k == _cursor:
		return Rect2(LEFT - 14.0, top + 22.0, WIDE, TALL_WIDE)
	return Rect2(LEFT, top + 5.0 + (STEP_WIDE - STEP if k > _cursor else 0.0), WIDTH, TALL)


## La riga sotto quel punto (-1 = nessuna).
func row_at(point: Vector2) -> int:
	for k: int in _rows.size():
		var top: float = _top() + STEP * k + (STEP_WIDE - STEP if k > _cursor else 0.0)
		if Rect2(LEFT - 40.0, top, WIDE + 60.0, STEP_WIDE if k == _cursor else STEP).has_point(point):
			return k
	return -1


## Tutto quello che la lista occupa: lì un clic non è della partita.
func whole_rect() -> Rect2:
	return Rect2(LEFT - 50.0, _top(), WIDE + 90.0, _list_height()).merge(foot_rect())


func foot_rows() -> Array[Array]:
	var out: Array[Array] = []
	for line: Array in _lines:
		for row: String in Enamel.wrapped(line[0], FOOT_SIZE, FOOT_ROOM):
			out.append([row, line[1]])
	return out


func _foot_height() -> float:
	return FOOT_PAD.y * 2.0 + FOOT_STEP * foot_rows().size() if not _lines.is_empty() else 0.0


func foot_rect() -> Rect2:
	var wide: float = FOOT_ROOM * 0.5
	for row: Array in foot_rows():
		wide = maxf(wide, Enamel.wide(row[0], FOOT_SIZE))
	return Rect2(FOOT_LEFT, _top() + _list_height() + FOOT_GAP, wide + FOOT_PAD.x * 2.0, _foot_height())


## Le scritte della riga k, come si disegnano: [scritta, grandezza, sinistra, linea di base]. Anche per le prove.
func texts(k: int) -> Array[Array]:
	var row: Row = _rows[k]
	var is_wide: bool = k == _cursor
	var rect: Rect2 = row_rect(k)
	var right: float = rect.end.x - ((COST_FROM_WIDE + COST_WIDE + 8.0) if is_wide else (COST_FROM + COST + 10.0))
	if row.cost < 0:
		right = rect.end.x - (TIP + 26.0)
	# Della mossa scelta il carattere si legge intero sotto: qui solo se non si può usare.
	var note: String = row.note if not is_wide or not row.is_ready or row.is_alarm or row.cost < 0 else ""
	var note_size: int = Enamel.fit(note, NOTE_WIDE if is_wide else NOTE_SIZE, rect.size.x * 0.44)
	var note_wide: float = Enamel.wide(note, note_size)
	var left: float = rect.position.x + (NAME_AT_WIDE if is_wide else NAME_AT)
	var room: float = right - left - (note_wide + 18.0 if note != "" else 0.0)
	var called: String = row.name if is_wide else Enamel.shortened(row.name, room)
	var name_size: int = Enamel.fit(called, NAME_WIDE if is_wide else NAME_SIZE, room)
	var out: Array[Array] = [[called, name_size, left, rect.position.y + rect.size.y * 0.5 + name_size * 0.3]]
	if note != "":
		out.append([note, note_size, right - note_wide, rect.position.y + rect.size.y * 0.5 + note_size * 0.3])
	return out


# --- Disegno -----------------------------------------------------------------------------------

func _signature() -> String:
	var look: String = "%s %d %s|" % [_title, _cursor, size]
	for row: Row in _rows:
		look += "%s %s %s %d %d %d %d %s|" % [row.key, row.name, row.note, row.tones.get_instance_id(), row.cost, int(row.is_ready), int(row.has_gem), row.dots]
	for line: Array in _lines:
		look += line[0]
	return look


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _rows.size():
		if k != _cursor:
			_carve_blade(k)
	if _cursor < _rows.size():
		_carve_blade(_cursor)
	if not _lines.is_empty():
		var foot: Rect2 = foot_rect()
		var cut: float = foot.size.y * 0.12
		_sheet.flat(PackedVector2Array([foot.position + Vector2(-10.0, 6.0), foot.position + Vector2(foot.size.x * 0.3, -4.0), Vector2(foot.end.x - 20.0, foot.position.y - 8.0),
				Vector2(foot.end.x + 8.0, foot.get_center().y - cut), Vector2(foot.end.x - 24.0, foot.end.y), Vector2(foot.position.x - 2.0, foot.end.y - 4.0)]), colors.ink)


func _carve_blade(k: int) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var row: Row = _rows[k]
	var rect: Rect2 = row_rect(k)
	var is_wide: bool = k == _cursor
	var tones: EnamelTones = row.tones if row.is_ready else colors.off
	if is_wide:
		var a: Vector2 = rect.position
		var b: Vector2 = rect.end
		_sheet.flat(Enamel.shifted(PackedVector2Array([a + Vector2(-26.0, -8.0), a + Vector2(rect.size.x * 0.4, -26.0), Vector2(b.x + 34.0, a.y - 20.0), Vector2(b.x + 4.0, b.y + 18.0), Vector2(a.x + rect.size.x * 0.34, b.y + 27.0), Vector2(a.x - 16.0, b.y + 19.0)]), Vector2(8.0, 10.0)), colors.shadow)
		_sheet.flat(PackedVector2Array([a + Vector2(-26.0, -8.0), a + Vector2(rect.size.x * 0.4, -26.0), Vector2(b.x + 34.0, a.y - 20.0), Vector2(b.x + 4.0, b.y + 18.0), Vector2(a.x + rect.size.x * 0.34, b.y + 27.0), Vector2(a.x - 16.0, b.y + 19.0)]), colors.paper)
		_sheet.flat(PackedVector2Array([a + Vector2(-16.0, 1.0), a + Vector2(rect.size.x * 0.4, -16.0), Vector2(b.x + 21.0, a.y - 10.0), Vector2(b.x - 4.0, b.y + 8.0), Vector2(a.x + rect.size.x * 0.34, b.y + 17.0), Vector2(a.x - 7.0, b.y + 9.0)]), colors.ink)
	else:
		tones = Enamel.dimmed(tones)
	var blade: Vector2 = Vector2(rect.size.x - 8.0, rect.size.y - 6.0)
	var turn: float = 0.0 if is_wide else (k - _cursor) * 0.006
	_sheet.plate(Enamel.blade(rect.position + Vector2(2.0, 3.0), blade, turn, TIP * (1.4 if is_wide else 1.0), 8.0), tones, 10.0 if is_wide else 7.0,
			rect.position, rect.position + Vector2(rect.size.x, 0.0), blade.y, EnamelSheet.FULL, 0.0, null, null, not is_wide)
	if row.key != "":
		_sheet.gem(Vector2(rect.position.x + (38.0 if is_wide else 28.0), rect.get_center().y), 38.0 if is_wide else 21.0,
				colors.charge if is_wide else colors.off, 1.0, 7.0 if is_wide else 5.0, true)
	if row.cost >= 0:
		_sheet.gem(_cost_at(k), COST_WIDE if is_wide else COST, colors.focus if row.is_ready else Enamel.dimmed(colors.focus), 1.0, 6.0 if is_wide else 4.0, is_wide)


func _cost_at(k: int) -> Vector2:
	var rect: Rect2 = row_rect(k)
	return Vector2(rect.end.x - (COST_FROM_WIDE if k == _cursor else COST_FROM), rect.get_center().y)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	if _title != "":
		Enamel.write(_ink, TITLE_AT, _title, Enamel.fit(_title, TITLE_SIZE, TITLE_ROOM), colors.paper, 0.5, -0.04)
	for k: int in _rows.size():
		var row: Row = _rows[k]
		var is_wide: bool = k == _cursor
		var pieces: Array[Array] = texts(k)
		Enamel.write(_ink, Vector2(pieces[0][2], pieces[0][3]), pieces[0][0], pieces[0][1], colors.paper if row.is_ready else UNREADY)
		if pieces.size() > 1:
			var tint: Color = colors.danger if row.is_alarm else colors.paper if is_wide else READY if row.is_ready else UNREADY
			Enamel.write(_ink, Vector2(pieces[1][2], pieces[1][3]), pieces[1][0], pieces[1][1], tint)
		var rect: Rect2 = row_rect(k)
		var tall: int = 58 if is_wide else 32
		if row.key != "":
			Enamel.write(_ink, Vector2(rect.position.x + (37.0 if is_wide else 27.0), rect.get_center().y + tall * 0.32), row.key, tall, colors.dark_ink if is_wide else colors.paper, 0.5, 0.0, not is_wide)
		if row.cost >= 0 and is_wide:
			var price: int = Enamel.fit(str(row.cost), 46, COST_WIDE * 1.4)
			Enamel.write(_ink, _cost_at(k) + Vector2(-1.0, price * 0.32), str(row.cost), price, colors.dark_ink, 0.5, 0.0, false)
		elif row.cost >= 0:
			Enamel.write(_ink, Vector2(rect.end.x - PRICE_AT, rect.get_center().y + PRICE_SIZE * 0.32), str(row.cost), PRICE_SIZE, colors.focus.tones[3 if row.is_ready else 1], 0.5)
		_write_dots(row, Vector2(rect.position.x + (NAME_AT_WIDE if is_wide else NAME_AT) + 4.0, rect.end.y - (9.0 if is_wide else 7.0)))
	var rows: Array[Array] = foot_rows()
	var foot: Rect2 = foot_rect()
	for n: int in rows.size():
		Enamel.write(_ink, foot.position + Vector2(FOOT_PAD.x, FOOT_PAD.y + FOOT_STEP * n + FOOT_SIZE * 0.86), rows[n][0], FOOT_SIZE, rows[n][1])


# Sul filo basso della lama: la gemma dei colpi legati, poi i potenziamenti presi (quadretti) e le
# alterazioni (rombi), ognuno del colore del suo tipo.
func _write_dots(row: Row, at: Vector2) -> void:
	if row.has_gem:
		Enamel.pip(_ink, at, DOT + 4.0, Enamel.CONFIG.charge)
		at.x += DOT_STEP + 6.0
	for dot: Array in row.dots:
		if dot[1]:
			Enamel.pip(_ink, at, DOT + 2.0, Enamel.tinted(dot[0]))
		else:
			_ink.draw_rect(Rect2(at - Vector2.ONE * (DOT + 2.0), Vector2.ONE * (DOT + 2.0) * 2.0), Enamel.CONFIG.shadow)
			_ink.draw_rect(Rect2(at - Vector2.ONE * (DOT - 1.0), Vector2.ONE * (DOT - 1.0) * 2.0), dot[0])
		at.x += DOT_STEP
