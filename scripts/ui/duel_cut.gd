class_name DuelCut
extends Control
## Quello che nel duello copre tutto lo schermo (docs/PIANO_REGIA_DUELLO.md,
## passo G5): il nero da cui comincia, il nome del boss che ruggisce, i musi dei
## mostri (CHIUDE! e All-Out), i lampi.
## Sta sopra la schermata e disegna soltanto: cosa mostrare e quando glielo dice
## la scena (DuelStage) con i suoi segnali. Misure in data/config/duel_hud.tres.

const INK: Color = Color(0.02, 0.015, 0.05)
## Quanto si ingrandisce mentre si scioglie, e il passo più lungo che fa.
const FRAME_GROWS: float = 0.35
const FRAME_STEP: float = 0.034
const LID_STEPS: int = 24
const CREAM: Color = Color(1.0, 0.98, 0.93)

@export var config: DuelHudConfig

## Quanto corre (Invio tenuto = di più).
var _speed: float = 1.0
## Il nero che si apre: quanto manca, su quanto.
var _curtain: Vector2 = Vector2.ZERO
## Il nero si apre come una palpebra.
var _lids: bool = false
## Il titolo: {title, subtitle, color, age, seconds}.
var _title: Dictionary = {}
## Il taglio coi musi: {faces, title, color, age, seconds}.
var _faces: Dictionary = {}
## L'ultimo fotogramma della partita, che si scioglie: quanto manca, su quanto.
var _frame: Texture2D
var _frame_left: Vector2 = Vector2.ZERO
var _flash: Color = Color.TRANSPARENT
var _flash_left: float = 0.0


func _ready() -> void:
	if config == null:
		config = DuelHudConfig.new()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_clear():
		return
	# Il lampo va col tempo vero: con Invio tenuto non diventa uno sfarfallio.
	_flash_left = maxf(_flash_left - delta, 0.0)
	delta *= _speed
	_curtain.x = maxf(_curtain.x - delta, 0.0)
	# I primi fotogrammi del duello possono essere lenti: si scioglie lo stesso piano.
	_frame_left.x = maxf(_frame_left.x - minf(delta, FRAME_STEP), 0.0)
	if _frame_left.x <= 0.0:
		_frame = null
	if not _title.is_empty():
		_title["age"] += delta
		if _title["age"] >= _title["seconds"]:
			_title = {}
	if not _faces.is_empty():
		_faces["age"] += delta
		if _faces["age"] >= _faces["seconds"]:
			_faces = {}
	queue_redraw()


# --- Da collegare ai segnali ---

## Al segnale duel_started del duello: niente resta di quello di prima.
func on_duel_started(_setup: DuelSetup, _boss: BossData) -> void:
	_speed = 1.0
	_curtain = Vector2.ZERO
	_flash_left = 0.0
	_frame = null
	_frame_left = Vector2.ZERO
	on_cut_cleared()


## Al segnale pace_changed del duello.
func on_pace_changed(speed: float) -> void:
	_speed = speed


## Ai segnali della scena.
func on_curtain_opened(seconds: float) -> void:
	_curtain = Vector2(seconds, maxf(seconds, 0.01))
	_lids = false
	queue_redraw()


## Al segnale screen_blinked della scena: nero di colpo per shut secondi, poi si riapre in opens.
func on_screen_blinked(shut: float, opens: float, lids: bool) -> void:
	_curtain = Vector2(shut + opens, maxf(opens, 0.01))
	_lids = lids
	queue_redraw()


## Il duello riparte da quello che si vedeva nella partita.
func on_frame_opened(frame: Texture2D, seconds: float) -> void:
	_frame = frame
	_frame_left = Vector2(seconds, maxf(seconds, 0.01))
	queue_redraw()


func on_title_shown(title: String, subtitle: String, color: Color, seconds: float) -> void:
	_title = {"title": title, "subtitle": subtitle, "color": color, "age": 0.0, "seconds": seconds}
	queue_redraw()


func on_cut_shown(faces: Array[Dictionary], title: String, color: Color, seconds: float) -> void:
	_faces = {"faces": faces, "title": title, "color": color, "age": 0.0, "seconds": seconds}
	queue_redraw()


func on_screen_flashed(color: Color) -> void:
	_flash = color
	_flash_left = config.flash_seconds
	queue_redraw()


## Via tutto (il nero però finisce di aprirsi).
func on_cut_cleared() -> void:
	_title = {}
	_faces = {}
	queue_redraw()


# --- Che cosa si vede (anche per le prove) ---

func is_clear() -> bool:
	return _curtain.x <= 0.0 and _frame == null and _title.is_empty() and _faces.is_empty() and _flash_left <= 0.0


## Quanto è nero lo schermo (0-1).
func darkness() -> float:
	return smoothstep(0.0, 1.0, _curtain.x / _curtain.y) if _curtain.y > 0.0 else 0.0


## Quanto si vede ancora l'ultimo fotogramma della partita (0-1).
func frame_share() -> float:
	return smoothstep(0.0, 1.0, _frame_left.x / _frame_left.y) if _frame != null else 0.0


func shown_title() -> String:
	return _title.get("title", _faces.get("title", ""))


## Lo spazio che prende il titolo sullo schermo (vuoto = non c'è).
func title_rect() -> Rect2:
	if _title.is_empty():
		return Rect2()
	return Rect2(config.title_at * size, Vector2(config.title_width * size.x, config.title_height))


# --- Il disegno ---

func _draw() -> void:
	if _frame != null:
		var grown: Vector2 = size * (1.0 + FRAME_GROWS * pow(1.0 - _frame_left.x / _frame_left.y, 2.0))
		draw_texture_rect(_frame, Rect2((size - grown) * 0.5, grown), false, Color(1.0, 1.0, 1.0, frame_share()))
	if not _faces.is_empty():
		_draw_faces()
	if not _title.is_empty():
		_draw_title()
	if _flash_left > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_flash, _flash.a * config.flash_alpha * _flash_left / config.flash_seconds))
	if _curtain.x > 0.0:
		if _lids:
			_draw_lids(1.0 - darkness())
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, darkness()))


# Due palpebre che si aprono da in mezzo; open va da 0 a 1.
func _draw_lids(open: float) -> void:
	for way: float in [-1.0, 1.0]:
		var edge: PackedVector2Array = PackedVector2Array()
		for k: int in LID_STEPS + 1:
			var across: float = float(k) / LID_STEPS
			var gap: float = open * size.y * (0.5 + 0.35 * sin(PI * across))
			edge.append(Vector2(across * size.x, size.y * 0.5 + way * gap))
		edge.append(Vector2(size.x, size.y * (0.5 + 1.5 * way)))
		edge.append(Vector2(0.0, size.y * (0.5 + 1.5 * way)))
		draw_colored_polygon(edge, Color.BLACK)


# Una lastra inclinata che entra da sinistra col nome, e in fondo se ne va.
func _draw_title() -> void:
	var age: float = _title["age"]
	var left: float = (_title["seconds"] as float) - age
	var enter: float = 1.0 - pow(1.0 - clampf(age / config.title_in_seconds, 0.0, 1.0), 3.0)
	var leave: float = clampf(left / config.title_in_seconds, 0.0, 1.0)
	var rect: Rect2 = title_rect()
	rect.position.x += -rect.end.x * 1.2 * (1.0 - enter) + age * config.title_drift
	var color: Color = ElectricUi.vivid(_title["color"])
	var skew: float = rect.size.y * 0.28
	draw_colored_polygon(ElectricUi.shape(Rect2(rect.position + Vector2(-26.0, 14.0), rect.size), skew), Color(color, 0.9 * leave))
	draw_colored_polygon(ElectricUi.shape(rect, skew), Color(INK, 0.95 * leave))
	var title: String = _title["title"]
	var subtitle: String = _title["subtitle"]
	var room: float = rect.size.x - 110.0
	var letters: int = ElectricUi.fit(ElectricUi.title_font(), title, config.title_size, room, 2.0)
	var base: Vector2 = rect.position + Vector2(66.0, rect.size.y * (0.5 if not subtitle.is_empty() else 0.62) + letters * 0.1)
	ElectricUi.say(self, base, title, letters, CREAM, color, 0.0, 3.0, leave)
	if not subtitle.is_empty():
		ElectricUi.write(self, base + Vector2(4.0, 46.0), subtitle, 34, Color(CREAM, leave), 0.0)


# Il taglio: la scena si scurisce, una fascia inclinata del colore
# dell'elemento si apre da parte a parte col muso del mostro, coi segni di
# velocità dietro. Con più mostri la fascia si divide: uno spicchio a testa.
func _draw_faces() -> void:
	var age: float = _faces["age"]
	var left: float = (_faces["seconds"] as float) - age
	var open: float = 1.0 - pow(1.0 - clampf(age / config.cut_in_seconds, 0.0, 1.0), 3.0)
	var shut: float = clampf(left / config.cut_out_seconds, 0.0, 1.0)
	open *= shut
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, config.cut_dark * open))
	var faces: Array = _faces["faces"]
	if faces.is_empty():
		return
	var tall: float = config.cut_height * size.y * open
	var slope: float = config.cut_slope * size.y
	var middle: float = size.y * config.cut_at
	var accent: Color = ElectricUi.vivid(_faces["color"])
	draw_colored_polygon(_band(0.0, 1.0, middle, tall + 26.0 * open, slope, 0.0), CREAM)
	draw_colored_polygon(_band(0.0, 1.0, middle, tall + 14.0 * open, slope, 0.0), Color(INK, 1.0))
	for k: int in faces.size():
		var from: float = float(k) / faces.size()
		var to: float = float(k + 1) / faces.size()
		# Gli spicchi arrivano uno dopo l'altro, da sopra e da sotto.
		var share: float = clampf((age - config.cut_stagger * k) / config.cut_in_seconds, 0.0, 1.0)
		var enter: float = 1.0 - pow(1.0 - share, 3.0)
		_draw_face(faces[k], from, to, middle, tall * enter, slope, age, 0.0 if faces.size() == 1 else 0.16)
	var letters: int = ElectricUi.fit(ElectricUi.title_font(), _faces["title"], config.cut_title_size, size.x * 0.62, 3.0)
	var slide: float = (1.0 - open) * -size.x * 0.4 + age * config.title_drift * 2.0
	ElectricUi.say(self, Vector2(size.x * 0.05 + slide, middle + config.cut_height * size.y * 0.5 + letters * 0.35 + slope * 0.4), _faces["title"], letters, CREAM, accent, 0.0, 3.0, shut)


# Uno spicchio di fascia da from a to (parti della larghezza): il colore, le
# righe di velocità e il muso, ritagliato dentro.
func _draw_face(entry: Dictionary, from: float, to: float, middle: float, tall: float, slope: float, age: float, lean: float) -> void:
	if tall < 2.0:
		return
	var color: Color = ElectricUi.vivid(entry["color"])
	var gap: float = 0.0 if lean == 0.0 else 0.004
	var slice: PackedVector2Array = _band(from + gap, to - gap, middle, tall, slope, lean)
	draw_polygon(slice, PackedColorArray([color.darkened(0.55), color.darkened(0.1), color.darkened(0.35), color.darkened(0.7)]))
	for k: int in config.cut_lines:
		var at: float = fposmod(k * 0.618 + age * (0.9 + 0.7 * fposmod(k * 0.37, 1.0)), 1.3) - 0.15
		var row: float = fposmod(k * 0.382, 1.0)
		var long: float = 0.12 + 0.2 * fposmod(k * 0.71, 1.0)
		var a: float = lerpf(from, to, clampf(1.0 - at, 0.0, 1.0))
		var b: float = lerpf(from, to, clampf(1.0 - at + long, 0.0, 1.0))
		if b - a < 0.002:
			continue
		var streak: PackedVector2Array = _band(a, b, middle + (row - 0.5) * tall * 0.94, 3.0 + 5.0 * fposmod(k * 0.53, 1.0), slope, 0.0)
		draw_colored_polygon(streak, Color(color.lightened(0.45), 0.5))
	var texture: Texture2D = entry["face"]
	if texture == null:
		return
	# Il muso: gli occhi al centro dello spicchio, e scivola piano in avanti.
	var side: float = config.cut_height * size.y * (config.cut_face if lean == 0.0 else config.cut_face * 0.8)
	var eyes: Vector2 = entry["eyes"]
	var center: Vector2 = Vector2((from + (to - from) * (config.cut_face_at if lean == 0.0 else 0.5)) * size.x + (age - 0.3) * config.cut_drift, 0.0)
	center.y = _height_at(center.x, middle, slope)
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in slice:
		var uv: Vector2 = (point - center) / side + eyes
		uvs.append(Vector2(1.0 - uv.x, uv.y) if entry["mirrored"] else uv)
	draw_colored_polygon(slice, Color.WHITE, uvs, texture)


# L'altezza del centro della fascia in x: sale verso destra.
func _height_at(x: float, middle: float, slope: float) -> float:
	return middle + slope * (0.5 - x / maxf(size.x, 1.0))


# Un pezzo di fascia obliqua. lean = quanto sono inclinati i tagli di lato.
func _band(from: float, to: float, middle: float, tall: float, slope: float, lean: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [Vector2(from, -0.5), Vector2(to, -0.5), Vector2(to, 0.5), Vector2(from, 0.5)]:
		var x: float = corner.x * size.x
		# I bordi dello schermo restano dritti.
		if corner.x > 0.001 and corner.x < 0.999:
			x -= corner.y * tall * lean * 2.0
		points.append(Vector2(x, _height_at(x, middle, slope) + corner.y * tall))
	return points
