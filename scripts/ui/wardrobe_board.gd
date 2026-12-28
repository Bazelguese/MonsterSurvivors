class_name WardrobeBoard
extends EnamelBoard
## Il guardaroba in smalto (bozza C, scelta da Davide il 2026-12-28): il domatore enorme sui raggi del colore di
## quello che prova, tutti i set in fila sotto e, a destra, da dove viene ogni pezzo. W e S scelgono la lama
## (tutto, testa, mani, vestito), A e D quale set. Solo disegno e puntamento: cosa succede lo decide
## WardrobeScreen. Tempo reale.

## Cliccata la lama k (0 = tutto).
signal row_picked(row: int)

const TITLE: String = "Cosa ti metti?"
const TITLE_SIZE: int = 82
const TITLE_AT: Vector2 = Vector2(1300.0, 122.0)
const ROLE_AT: Vector2 = Vector2(1304.0, 174.0)
const ROLE_SIZE: int = 36
const ROWS: PackedStringArray = ["Tutto", "Testa", "Mani", "Vestito"]
## Le lame: dove comincia la prima, di quanto si sposta la dopo, quanto sporge quella scelta.
const ROW_AT: Vector2 = Vector2(1200.0, 212.0)
const ROW_STEP: Vector2 = Vector2(-50.0, 113.0)
const ROW_OUT: float = 22.0
const ROW_TALL: float = 96.0
const ROW_SIZE: int = 40
const NAME_FROM: float = 262.0
const NAME_SIZE: int = 60
const NAME_REST: int = 46
const PHRASE_AT: Vector2 = Vector2(990.0, 700.0)
const PHRASE_SIZE: int = 32
const PHRASE_ROOM: float = 910.0
## La fila dei set: il primo, il passo, quanto sale andando a destra, e i rombi.
const FIRST: Vector2 = Vector2(76.0, 938.0)
const STEP: float = 147.0
const RISE: float = 0.0245
const RADIUS: float = 66.0
const LIT_RADIUS: float = 104.0
const LIT_UP: float = 10.0
const EDGE: float = 114.0
const FACE_WIDE: float = 1.72
const FACE_HIGH: float = 0.66
## La figura: dove sta la sua immagine, e di quanto è spostata l'ombra netta.
const FIGURE_AT: Vector2 = Vector2(500.0, 418.0)
const FIGURE_SHADOW: Vector2 = Vector2(18.0, 18.0)
const FIGURE_DARK: Color = Color(0.02, 0.015, 0.05)
const RAYS_FROM: Vector2 = Vector2(500.0, 440.0)
const SECONDS_ROW: float = 0.1
## I tasti che scelgono, in basso a sinistra: gli altri sono comandi da cliccare (ChoiceKey).
const KEYS: Array[Array] = [["W S", "tutto o un pezzo"], ["A D", "quale set"]]
const KEYS_AT: Vector2 = Vector2(64.0, 1060.0)
const KEYS_SIZE: int = 32


## Tutto quello che c'è da far vedere.
class Look:
	## Il ritratto e i colori di ogni set, il primo sono gli abiti della classe.
	var faces: Array[Texture2D] = []
	var tones: Array[EnamelTones] = []
	## Chi si veste, e su quale lama si è.
	var role: String = ""
	var row: int = 0
	## Le quattro lame: cosa c'è scritto e da quale set viene (-1 = da più d'uno).
	var names: PackedStringArray = ["", "", "", ""]
	var from: PackedInt32Array = [0, 0, 0, 0]
	var phrase: String = ""


var _shown: Look = Look.new()
var _picture: Texture2D
var _outs: PackedFloat32Array = [1.0, 0.0, 0.0, 0.0]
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


## cursor = il set che si guarda; restart = si apre adesso.
func fill(shown: Look, index: int, picture: Texture2D, restart: bool) -> void:
	_shown = shown
	_picture = picture
	if restart:
		for k: int in _outs.size():
			_outs[k] = 1.0 if k == shown.row else 0.0
	if restart or _count != shown.faces.size():
		_count = shown.faces.size()
		_shares.resize(_count)
		_shares.fill(0.0)
		_shares[index] = 1.0
		_enter = 0.0 if restart else _enter
	_cursor = index
	_paint()


func shown() -> Look:
	return _shown


func shown_picture() -> Texture2D:
	return _picture


## Per le prove: tutto quello che si legge.
func told() -> String:
	return "\n".join(texts().map(func(text: Array) -> String: return text[0]))


# Qui il puntamento non sceglie da sé: lo dice a chi tiene la schermata.
func point(index: int) -> void:
	pointed.emit(index)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		for k: int in ROWS.size():
			if row_rect(k).has_point(click.position):
				accept_event()
				row_picked.emit(k)
				return
	super(event)


func _process(delta: float) -> void:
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
	var x: float = FIRST.x + STEP * k
	# In fondo alla fila il rombo grande resta sullo schermo.
	return Vector2(lerpf(x, clampf(x, EDGE, 1920.0 - EDGE), share), FIRST.y - x * RISE - LIT_UP * share)


func _radius(k: int) -> float:
	return lerpf(RADIUS, LIT_RADIUS, _shares[k])


## Il posto da cliccare non cambia quando il rombo si ingrandisce: così il mouse resta sul suo.
func rect_of(k: int, _at_rest: bool = false) -> Rect2:
	var x: float = FIRST.x + STEP * k
	return Rect2(x - STEP * 0.5, FIRST.y - x * RISE - 86.0, STEP, 156.0)


func _row_at(k: int, at_rest: bool = false) -> Vector2:
	return ROW_AT + ROW_STEP * k - Vector2(ROW_OUT * ((1.0 if k == _shown.row else 0.0) if at_rest else _outs[k]), 0.0)


func row_rect(k: int) -> Rect2:
	var at: Vector2 = ROW_AT + ROW_STEP * k
	return Rect2(at.x, at.y - 10.0, 1920.0 - at.x, ROW_STEP.y - 8.0)


func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	out.append([TITLE, TITLE_SIZE, TITLE_AT, colors.paper])
	out.append([_shown.role, ROLE_SIZE, ROLE_AT, _shown.tones[_cursor].tones[4]])
	for k: int in ROWS.size():
		var is_on: bool = k == _shown.row
		var at: Vector2 = _row_at(k)
		out.append([ROWS[k], ROW_SIZE, at + Vector2(48.0, 60.0), colors.bright if is_on else colors.paper])
		var big: int = Enamel.fit(_shown.names[k], NAME_SIZE if is_on else NAME_REST, 1890.0 - at.x - NAME_FROM)
		out.append([_shown.names[k], big, at + Vector2(NAME_FROM, 46.0 + big * 0.36), colors.paper])
	EnamelBoard.lines(out, [[_shown.phrase, colors.paper]], PHRASE_AT, PHRASE_SIZE, 35.0, PHRASE_ROOM)
	var x: float = KEYS_AT.x
	for key: Array in KEYS:
		out.append([key[0], KEYS_SIZE, Vector2(x, KEYS_AT.y), colors.bright])
		x += Enamel.wide(key[0], KEYS_SIZE) + 12.0
		out.append([key[1], KEYS_SIZE, Vector2(x, KEYS_AT.y), colors.paper])
		x += Enamel.wide(key[1], KEYS_SIZE) + 44.0
	return out


# --- Disegno -----------------------------------------------------------------------------------

func _entering() -> Vector2:
	return Vector2(-1960.0, 0.0)


func _paint() -> void:
	_top.begin()
	super()
	_top.commit()
	for part: Control in [_portraits, _top]:
		part.position = _ink.position
	_portraits.queue_redraw()


func _carve_board() -> void:
	if _cursor < 0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	_low.flat(PackedVector2Array([Vector2(-2000.0, -900.0), Vector2(3900.0, -900.0), Vector2(3900.0, 1980.0), Vector2(-2000.0, 1980.0)]), colors.ink)
	_low.flat(PackedVector2Array([Vector2(-60.0, -20.0), Vector2(1240.0, -20.0), Vector2(1010.0, 420.0), Vector2(1070.0, 452.0), Vector2(870.0, 860.0), Vector2(-60.0, 900.0)]), colors.paper)
	_low.rays(PackedVector2Array([Vector2(-60.0, -60.0), Vector2(1216.0, -60.0), Vector2(984.0, 424.0), Vector2(1044.0, 456.0), Vector2(852.0, 842.0), Vector2(-60.0, 880.0)]), _shown.tones[_cursor], RAYS_FROM, 0.08, 900.0, 0.0)
	# In basso la fila dei set, su una striscia nera che copre le gambe.
	_high.flat(PackedVector2Array([Vector2(-20.0, 838.0), Vector2(1940.0, 790.0), Vector2(1940.0, 1100.0), Vector2(-20.0, 1100.0)]), colors.paper)
	_high.flat(PackedVector2Array([Vector2(-20.0, 852.0), Vector2(1940.0, 804.0), Vector2(1940.0, 1100.0), Vector2(-20.0, 1100.0)]), colors.ink)
	for k: int in _in_order():
		var tones: EnamelTones = _shown.tones[k] if k == _cursor else Enamel.dimmed(_shown.tones[k])
		_high.flat(Enamel.shifted(Enamel.diamond(_spot(k), _radius(k) + 7.0), Vector2(6.0, 8.0)), colors.shadow)
		_high.rays(Enamel.diamond(_spot(k), _radius(k) + 7.0), tones, _spot(k), 0.1, _radius(k), 7.0)
	for k: int in ROWS.size():
		_carve_row(k)
	# Una gemma gialla su ogni set che dà un pezzo.
	for k: int in _count:
		if gives(k):
			_top.gem(_spot(k) - Vector2(0.0, _radius(k) + 6.0), lerpf(15.0, 19.0, _shares[k]), colors.charge, 1.0, 5.0)


func _carve_row(k: int) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = _row_at(k)
	var long: float = 1960.0 - at.x
	var body: PackedVector2Array = PackedVector2Array([at + Vector2(24.0, 0.0), at + Vector2(long, -14.0), at + Vector2(long, 86.0), at + Vector2(0.0, ROW_TALL)])
	var is_on: bool = k == _shown.row
	if is_on:
		_high.flat(PackedVector2Array([at + Vector2(8.0, -14.0), at + Vector2(long, -30.0), at + Vector2(long, 102.0), at + Vector2(-18.0, ROW_TALL + 14.0)]), colors.paper)
	var tones: EnamelTones = _shown.tones[_shown.from[k]] if _shown.from[k] >= 0 else Enamel.dimmed(_shown.tones[0])
	_high.plate(body, tones, 0.0 if is_on else 6.0, at, at + Vector2(long, 0.0), ROW_TALL)
	_high.flat(PackedVector2Array([at + Vector2(42.0, 8.0), at + Vector2(232.0, 2.0), at + Vector2(212.0, 88.0), at + Vector2(20.0, 89.0)]), colors.ink)


## Quanto sporge in alto il set guardato, gemma compresa: la frase deve starci sopra (per le prove).
func lit_rect() -> Rect2:
	var at: Vector2 = _spot(_cursor, true)
	return Rect2(at.x - LIT_RADIUS, at.y - LIT_RADIUS - 28.0, LIT_RADIUS * 2.0, LIT_RADIUS * 2.0)


## Il set k ha addosso almeno un pezzo.
func gives(k: int) -> bool:
	return _shown.from.slice(1).has(k)


# Quello guardato per ultimo, sopra i vicini.
func _in_order() -> Array:
	return range(_count).filter(func(k: int) -> bool: return k != _cursor) + [_cursor]


func _draw_figures() -> void:
	if _picture == null:
		return
	var at: Vector2 = FIGURE_AT - _picture.get_size() * 0.5
	_faces.draw_texture(_picture, at + FIGURE_SHADOW, FIGURE_DARK)
	_faces.draw_texture(_picture, at)


func _draw_portraits() -> void:
	if _cursor < 0:
		return
	for k: int in _in_order():
		var at: Vector2 = _spot(k)
		var side: float = _radius(k) * FACE_WIDE
		var area: Rect2 = Rect2(at.x - side * 0.5, at.y - side * FACE_HIGH, side, side)
		# In basso il busto finisce dentro il rombo, in alto cappelli e corna ne escono.
		var reach: float = _radius(k) - 3.0
		var shape: PackedVector2Array = PackedVector2Array([Vector2(at.x - reach, area.position.y), Vector2(at.x + reach, area.position.y), Vector2(at.x + reach, at.y), Vector2(at.x, at.y + reach), Vector2(at.x - reach, at.y)])
		var spots: PackedVector2Array = PackedVector2Array()
		for tip: Vector2 in shape:
			spots.append((tip - area.position) / area.size)
		_portraits.draw_colored_polygon(shape, Color.WHITE if k == _cursor else Color(0.62, 0.62, 0.7), spots, _shown.faces[k])
