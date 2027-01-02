class_name FirstPart
extends Control
## Un pezzo della prima schermata (FirstPage): quattro strati (pezzi, disegni, pezzi sopra, scritte), le sue
## scritte e i suoi posti da cliccare. Chi lo estende riempie _carve, che rifà tutto da capo con lo stato di
## adesso; il pezzo entra dal suo lato (enters_from), ma scritte e posti valgono già da dove arriverà.

const BONE: Color = Color(0.98, 0.95, 0.88)
const DIM: Color = Color(0.70, 0.68, 0.66)
const GOLD: Color = Color(1.0, 0.82, 0.0)
const FAINT: Color = Color(1.0, 1.0, 1.0, 0.2)

static var _seconds: RegEx = RegEx.create_from_string("(\\d) s\\b")

var page: FirstPage
var state: FirstState
var enters_from: Vector2 = Vector2.ZERO
var items: Array[FirstPage.Item] = []
var spots: Array[FirstPage.Spot] = []

var _low: EnamelSheet = EnamelSheet.new()
var _mid: Control = Control.new()
var _high: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()
var _mid_calls: Array[Callable] = []
var _ink_calls: Array[Callable] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for layer: Control in [_low, _mid, _high, _ink]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(layer)
	_mid.draw.connect(func() -> void:
		for call: Callable in _mid_calls:
			call.call())
	_ink.draw.connect(func() -> void:
		for call: Callable in _ink_calls:
			call.call())


func repaint(new_state: FirstState) -> void:
	state = new_state
	items.clear()
	spots.clear()
	_mid_calls.clear()
	_ink_calls.clear()
	_low.begin()
	_high.begin()
	_carve()
	_low.commit()
	_high.commit()
	_mid.queue_redraw()
	_ink.queue_redraw()


## Se si sta ancora muovendo, e va rifatto a ogni fotogramma.
func is_moving() -> bool:
	return false


func advance(_delta: float) -> void:
	pass


# --- Da riempire ------------------------------------------------------------------------------

func _carve() -> void:
	pass


# --- Attrezzi ---------------------------------------------------------------------------------

func _put(at: Vector2, words: String, size_px: int, color: Color, align: float = 0.0) -> float:
	if words == "":
		return 0.0
	var wide: float = Enamel.wide(words, size_px)
	var from: Vector2 = at - Vector2(wide * align, 0.0)
	var item: FirstPage.Item = FirstPage.Item.new()
	item.at = from
	item.text = words
	item.size = size_px
	item.color = color
	item.box = Rect2(from.x, from.y - size_px * 0.72, wide, size_px * 0.9)
	items.append(item)
	_ink_calls.append(func() -> void: Enamel.write(_ink, from, words, size_px, color))
	return wide


## Pezzi di colori diversi, [testo, colore], mandati a capo insieme. Torna la riga dopo.
func _say(at: Vector2, pieces: Array[Array], size_px: int, room: float, step: float = 1.18) -> float:
	var x: float = 0.0
	var gap: float = Enamel.wide(" ", size_px)
	var line: String = ""
	var color: Color = BONE
	var from: float = 0.0
	var y: float = at.y
	for piece: Array in pieces:
		# I secondi ("7 s") non vanno a capo da soli.
		for glued: String in _seconds.sub(piece[0], "$1\u00a0s", true).split(" ", false):
			var word: String = glued.replace("\u00a0", " ")
			var wide: float = Enamel.wide(word, size_px)
			var is_new_line: bool = x > 0.0 and x + gap * 0.5 + wide > room
			if is_new_line or line != "" and piece[1] != color:
				_put(Vector2(at.x + from, y), line, size_px, color)
				line = ""
			if is_new_line:
				x = 0.0
				y += size_px * step
			if line == "":
				# Fra due colori un filo di spazio in più, se no sembrano una parola sola.
				from = x + (gap * 0.5 if x > 0.0 else 0.0)
				color = piece[1]
			line = word if line == "" else line + " " + word
			x = from + Enamel.wide(line, size_px) + gap
	_put(Vector2(at.x + from, y), line, size_px, color)
	return y + size_px * step


## Tasto e cosa fa, uno dopo l'altro: [tasto, parole, cosa, quale]. Torna dove finisce.
func _keys(at: Vector2, rows: Array[Array], size_px: int) -> float:
	for row: Array in rows:
		var from: float = at.x
		at.x += _put(at, row[0], size_px, GOLD) + 10.0
		at.x += _put(at, row[1], size_px, _lit(DIM, row[2], row[3]))
		_spot(Rect2(from - 8.0, at.y - 29.0, at.x - from + 16.0, 42.0), row[2], row[3])
		at.x += 34.0
	return at.x - 34.0


## Sotto il mouse si accende.
func _lit(color: Color, what: StringName, which: int) -> Color:
	return Color.WHITE if page.pointed() == [what, which] else color


func _spot(box: Rect2, what: StringName, which: int, is_diamond: bool = false) -> void:
	var spot: FirstPage.Spot = FirstPage.Spot.new()
	spot.box = box
	spot.what = what
	spot.which = which
	spot.is_diamond = is_diamond
	spots.append(spot)


## Il colore del primo elemento di un mostro.
static func tones_of(data: MonsterData) -> EnamelTones:
	return Enamel.element(data.elements(0)[0])


## Il muso di un mostro su un rombo del suo elemento; lo spigolo in basso è del secondo. is_off = spento.
func _rhomb(sheet: EnamelSheet, canvas: Control, calls: Array[Callable], data: MonsterData, middle: Vector2, radius: float, is_lit: bool, is_off: bool, is_hidden: bool = false) -> void:
	var tones: EnamelTones = tones_of(data)
	if is_off:
		tones = Enamel.dimmed(tones)
	sheet.flat(Enamel.diamond(middle + Vector2(4.0, 6.0), radius + 3.0), Enamel.CONFIG.ink)
	if is_lit:
		sheet.flat(Enamel.diamond(middle, radius + 7.0), BONE)
	sheet.rays(Enamel.diamond(middle, radius), tones, middle, 0.3, radius * 1.1, 0.0)
	var both: Array[TypeData] = data.elements(0)
	if both.size() > 1:
		var second: EnamelTones = Enamel.element(both[1])
		if is_off:
			second = Enamel.dimmed(second)
		sheet.flat(PackedVector2Array([middle + Vector2(0.0, radius), middle + Vector2(radius, 0.0), middle + Vector2(radius * 0.62, 0.0), middle + Vector2(0.0, radius * 0.62)]), second.tones[2])
	var picture: Texture2D = data.sprite_at(0)
	var region: Rect2 = data.face_of(picture)
	var wide: float = HudStrip.face_wide(picture, region, radius * 1.34)
	var tint: Color = Color(0.02, 0.01, 0.02) if is_hidden else Color(0.42, 0.42, 0.46) if is_off else Color.WHITE
	calls.append(func() -> void: HudStrip.portrait(canvas, picture, region, middle, radius, wide, radius * 0.62, 2.0, 3.0, tint))
