class_name WardrobeBoard
extends EnamelBoard
## Le scritte del guardaroba sopra la sartoria (WardrobeStage), poche, perché si veda il posto: due bande nere da
## cinema con dentro il titolo e la fila di quello che si può mettere, a destra le lame (tutto, poi i cinque posti)
## e, grande, il nome di quello che si guarda. Solo quella scelta è una lama di smalto. W e S scelgono la lama, A e
## D cosa metterci: i set interi, o i pezzi di quel posto. Solo disegno e puntamento: cosa succede lo decide WardrobeScreen. Tempo reale.

## Cliccata la lama k (0 = tutto).
signal row_picked(row: int)
## Le scritte compaiono (o si nascondono): chi ha qualcosa accanto fa lo stesso.
signal came_out(on: bool)

const TITLE: String = "Cosa ti metti?"
const TITLE_SIZE: int = 50
const TITLE_AT: Vector2 = Vector2(60.0, 56.0)
const ROLE_SIZE: int = 34
const ROLE_GAP: float = 24.0
## Le due bande: fin dove scende quella di sopra, da dove comincia quella di sotto.
const BAR_TOP: float = 80.0
const BAR_LOW: float = 962.0
const ROWS: PackedStringArray = ["Tutto", "Testa", "Spalle", "Busto", "Braccia", "Gambe"]
## Le lame: dove comincia la prima, di quanto si sposta la dopo, quanto sporge quella scelta.
const ROW_AT: Vector2 = Vector2(1330.0, 152.0)
const ROW_STEP: Vector2 = Vector2(-13.0, 74.0)
const ROW_OUT: float = 34.0
const ROW_TALL: float = 62.0
const ROW_SIZE: int = 44
const ROW_REST: int = 36
## Quale pezzo, accanto: solo se sono mescolati.
const FROM_AT: float = 190.0
const FROM_SIZE: int = 34
const NAME_AT: Vector2 = Vector2(1226.0, 740.0)
const NAME_SIZE: int = 136
const NAME_ROOM: float = 660.0
const PHRASE_AT: Vector2 = Vector2(1230.0, 802.0)
const PHRASE_SIZE: int = 32
const PHRASE_ROOM: float = 640.0
const PHRASE_STEP: float = 38.0
## La fila, nella banda di sotto: il primo, il passo, e i rombi.
const FIRST: Vector2 = Vector2(104.0, 1018.0)
const STEP: float = 148.0
const RADIUS: float = 50.0
const LIT_RADIUS: float = 86.0
const LIT_UP: float = 34.0
const FACE_WIDE: float = 1.72
const FACE_HIGH: float = 0.66
## Il ritratto di un pezzo da solo: sta tutto nel rombo, e ne sporge appena.
const PIECE_WIDE: float = 1.5
const SECONDS_ROW: float = 0.1
## I tasti che scelgono, nella banda di sopra: gli altri sono comandi da cliccare (ChoiceKey).
const KEYS: Array[Array] = [["W S", "tutto o un pezzo"], ["A D", "quale"]]
const KEYS_AT: Vector2 = Vector2(1880.0, 54.0)
const KEYS_SIZE: int = 30


## Tutto quello che c'è da far vedere.
class Look:
	## Il ritratto e i colori di ogni scelta, quali ha addosso, e se sono pezzi (se no sono set, coi loro volti).
	var faces: Array[Texture2D] = []
	var tones: Array[EnamelTones] = []
	var given: Array[bool] = []
	var is_piece: bool = false
	## Chi si veste, e su quale lama si è.
	var role: String = ""
	var row: int = 0
	## Le lame: il nome di quello che c'è addosso e il suo colore; se i pezzi sono di set diversi.
	var names: PackedStringArray = []
	var row_tones: Array[EnamelTones] = []
	var is_mixed: bool = false
	var phrase: String = ""


var _shown: Look = Look.new()
var _outs: PackedFloat32Array = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _wait: float = 0.0
var _portraits: Control = Control.new()
var _top: EnamelSheet = EnamelSheet.new()


func _init() -> void:
	super()
	for part: Control in [_portraits, _top]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
		move_child(part, _ink.get_index())
	_portraits.draw.connect(_draw_portraits)


## Prima si guarda il posto: le scritte entrano dopo tanti secondi. I clic valgono subito.
func wait_for(seconds: float) -> void:
	_wait = seconds
	_show(seconds <= 0.0)


func hurry() -> void:
	_wait = 0.0
	_show(true)


## Le scritte sono entrate, o stanno entrando.
func is_out() -> bool:
	return _ink.visible


# Il nodo resta: i clic valgono anche prima.
func _show(on: bool) -> void:
	for part: Control in [_low, _faces, _high, _portraits, _top, _ink]:
		part.visible = on
	came_out.emit(on)


## index = la scelta che si guarda; restart = si apre adesso.
func fill(shown: Look, index: int, restart: bool) -> void:
	if restart:
		for k: int in _outs.size():
			_outs[k] = 1.0 if k == shown.row else 0.0
	if restart or _count != shown.faces.size() or _shown.row != shown.row:
		_count = shown.faces.size()
		_shares.resize(_count)
		_shares.fill(0.0)
		_shares[index] = 1.0
		_enter = 0.0 if restart else _enter
	_shown = shown
	_cursor = index
	_paint()


func shown() -> Look:
	return _shown


## Per le prove: tutto quello che si legge.
func told() -> String:
	return "\n".join(texts().map(func(text: Array) -> String: return text[0]))


# Qui il puntamento non sceglie da sé: lo dice a chi tiene la schermata.
func point(index: int) -> void:
	pointed.emit(index)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		hurry()
		for k: int in ROWS.size():
			if row_rect(k).has_point(click.position):
				accept_event()
				row_picked.emit(k)
				return
	super(event)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_show(_wait <= 0.0)
		return
	var moves: bool = false
	for k: int in _outs.size():
		var goal: float = 1.0 if k == _shown.row else 0.0
		if _outs[k] != goal:
			_outs[k] = move_toward(_outs[k], goal, delta / SECONDS_ROW)
			moves = true
	if moves and _enter >= 1.0:
		_paint()
	super(delta)


# --- Dove stanno le cose -----------------------------------------------------------------------

func _spot(k: int, at_rest: bool = false) -> Vector2:
	var share: float = share_of(k, at_rest)
	return Vector2(FIRST.x + STEP * k, FIRST.y - LIT_UP * share)


func _radius(k: int) -> float:
	return lerpf(RADIUS, LIT_RADIUS, _shares[k])


## Il posto da cliccare non cambia quando il rombo si ingrandisce: così il mouse resta sul suo.
func rect_of(k: int, _at_rest: bool = false) -> Rect2:
	return Rect2(FIRST.x + STEP * (k - 0.5), BAR_LOW, STEP, 1080.0 - BAR_LOW)


func _row_at(k: int) -> Vector2:
	return ROW_AT + ROW_STEP * k - Vector2(ROW_OUT * _outs[k], 0.0)


func row_rect(k: int) -> Rect2:
	var at: Vector2 = ROW_AT + ROW_STEP * k
	return Rect2(at.x, at.y - 6.0, 1920.0 - at.x, ROW_STEP.y - 4.0)


## Mescolato: ogni lama dice di chi è il suo pezzo.
func is_mixed() -> bool:
	return _shown.is_mixed


func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	out.append([TITLE, TITLE_SIZE, TITLE_AT, colors.paper])
	out.append([_shown.role, ROLE_SIZE, TITLE_AT + Vector2(Enamel.wide(TITLE, TITLE_SIZE) + ROLE_GAP, 0.0), colors.bright])
	for k: int in ROWS.size():
		var is_on: bool = k == _shown.row
		var at: Vector2 = _row_at(k)
		out.append([ROWS[k], ROW_SIZE if is_on else ROW_REST, at + Vector2(46.0, 48.0 if is_on else 45.0), colors.paper])
		if is_mixed():
			var room: float = 1896.0 - at.x - FROM_AT - 20.0
			out.append([_shown.names[k], Enamel.fit(_shown.names[k], FROM_SIZE, room), at + Vector2(FROM_AT + 20.0, 45.0), colors.paper if is_on else _tones_of(k).tones[4]])
	var named: String = _shown.names[_shown.row]
	out.append([named, Enamel.fit(named, NAME_SIZE, NAME_ROOM), NAME_AT, colors.paper])
	EnamelBoard.lines(out, [[_shown.phrase, colors.paper]], PHRASE_AT, PHRASE_SIZE, PHRASE_STEP, PHRASE_ROOM)
	var x: float = KEYS_AT.x
	for n: int in range(KEYS.size() - 1, -1, -1):
		x -= Enamel.wide(KEYS[n][1], KEYS_SIZE)
		out.append([KEYS[n][1], KEYS_SIZE, Vector2(x, KEYS_AT.y), colors.paper])
		x -= Enamel.wide(KEYS[n][0], KEYS_SIZE) + 12.0
		out.append([KEYS[n][0], KEYS_SIZE, Vector2(x, KEYS_AT.y), colors.bright])
		x -= 40.0
	return out


# --- Disegno -----------------------------------------------------------------------------------

func _entering() -> Vector2:
	return Vector2(0.0, 0.0)


func _paint() -> void:
	_top.begin()
	super()
	_top.commit()
	# Le bande si chiudono, il resto entra da destra.
	var away: Vector2 = Vector2(900.0 * pow(1.0 - _enter, 3.0), 0.0)
	for part: Control in [_high, _ink]:
		part.position = away
	_portraits.position = Vector2(0.0, _bar_away())
	_top.position = _portraits.position
	_portraits.queue_redraw()


func _bar_away() -> float:
	return (1080.0 - BAR_LOW + LIT_RADIUS) * pow(1.0 - _enter, 3.0)


func _tones_of(k: int) -> EnamelTones:
	return _shown.row_tones[k]


func _carve_board() -> void:
	if _cursor < 0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var up: float = -BAR_TOP * pow(1.0 - _enter, 3.0)
	_low.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(1940.0, -20.0), Vector2(1940.0, BAR_TOP + up), Vector2(-20.0, BAR_TOP + up)]), colors.ink)
	_low.flat(PackedVector2Array([Vector2(-20.0, BAR_LOW + _bar_away()), Vector2(1940.0, BAR_LOW + _bar_away()), Vector2(1940.0, 1240.0), Vector2(-20.0, 1240.0)]), colors.ink)
	for k: int in _in_order():
		var tones: EnamelTones = _shown.tones[k] if k == _cursor else Enamel.dimmed(_shown.tones[k])
		_low.rays(Enamel.shifted(Enamel.diamond(_spot(k), _radius(k) + 6.0), Vector2(0.0, _bar_away())), tones, _spot(k) + Vector2(0.0, _bar_away()), 0.1, _radius(k), 6.0)
	for k: int in ROWS.size():
		_carve_row(k)
	# Una gemma gialla su quello che ha addosso.
	for k: int in _count:
		if gives(k):
			_top.gem(_spot(k) - Vector2(0.0, _radius(k) + 4.0), lerpf(11.0, 16.0, _shares[k]), colors.charge, 1.0, 4.0)


func _carve_row(k: int) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = _row_at(k)
	var long: float = 1960.0 - at.x
	if k != _shown.row:
		var short: float = FROM_AT + 60.0 + minf(Enamel.wide(_shown.names[k], FROM_SIZE), 1896.0 - at.x - FROM_AT - 20.0) if is_mixed() else Enamel.wide(ROWS[k], ROW_REST) + 96.0
		_high.flat(PackedVector2Array([at + Vector2(16.0, 6.0), at + Vector2(short, 2.0), at + Vector2(short - 16.0, ROW_TALL - 8.0), at + Vector2(0.0, ROW_TALL - 4.0)]), colors.ink)
		return
	_high.flat(PackedVector2Array([at + Vector2(10.0, -10.0), at + Vector2(long, -20.0), at + Vector2(long, ROW_TALL + 10.0), at + Vector2(-14.0, ROW_TALL + 11.0)]), colors.paper)
	_high.plate(PackedVector2Array([at + Vector2(20.0, 0.0), at + Vector2(long, -10.0), at + Vector2(long, ROW_TALL), at + Vector2(0.0, ROW_TALL)]), _tones_of(k), 0.0, at, at + Vector2(long, 0.0), ROW_TALL)


## Quanto sporge in alto il set guardato, gemma compresa: niente deve starci sotto (per le prove).
func lit_rect() -> Rect2:
	var at: Vector2 = _spot(_cursor, true)
	return Rect2(at.x - LIT_RADIUS, at.y - LIT_RADIUS - 24.0, LIT_RADIUS * 2.0, LIT_RADIUS * 2.0)


## Di questa scelta ha addosso il pezzo; fra i set, almeno uno.
func gives(k: int) -> bool:
	return _shown.given[k]


# Quello guardato per ultimo, sopra i vicini.
func _in_order() -> Array:
	return range(_count).filter(func(k: int) -> bool: return k != _cursor) + [_cursor]


func _draw_portraits() -> void:
	if _cursor < 0:
		return
	for k: int in _in_order():
		var at: Vector2 = _spot(k)
		var light: Color = Color.WHITE if k == _cursor else Color(0.62, 0.62, 0.7)
		if _shown.is_piece:
			var wide: float = _radius(k) * PIECE_WIDE
			_portraits.draw_texture_rect(_shown.faces[k], Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false, light)
			continue
		var side: float = _radius(k) * FACE_WIDE
		var area: Rect2 = Rect2(at.x - side * 0.5, at.y - side * FACE_HIGH, side, side)
		# In basso il busto finisce dentro il rombo, in alto cappelli e corna ne escono.
		var reach: float = _radius(k) - 3.0
		var shape: PackedVector2Array = PackedVector2Array([Vector2(at.x - reach, area.position.y), Vector2(at.x + reach, area.position.y), Vector2(at.x + reach, at.y), Vector2(at.x, at.y + reach), Vector2(at.x - reach, at.y)])
		var spots: PackedVector2Array = PackedVector2Array()
		for tip: Vector2 in shape:
			spots.append((tip - area.position) / area.size)
		_portraits.draw_colored_polygon(shape, light, spots, _shown.faces[k])
