class_name DuelHudPart
extends Control
## Un pezzo della schermata del duello: disegna una parte di DuelHudState, si
## apre e si chiude da solo secondo wanted(), e annota ogni scritta che
## disegna (shown_texts), così una prova può dire che cosa si legge davvero.

const INK: Color = Color(0.035, 0.03, 0.08)
const CREAM: Color = Color(1.0, 0.98, 0.93)
const GREY: Color = Color(0.6, 0.6, 0.68)
const GOLD: Color = Color(1.0, 0.82, 0.25)
const WARM: Color = Color(1.0, 0.36, 0.3)
const LIFE: Color = Color(0.4, 0.92, 0.48)
const BOSS_LIFE: Color = Color(1.0, 0.2, 0.3)
const FOCUS: Color = Color(0.4, 0.74, 1.0)
const SHIELD: Color = Color(0.5, 0.82, 1.0)
const OUTLINE: float = 0.22
## L'occhio del boss su chi è nel mirino.
const EYE: Color = Color(1.0, 0.16, 0.24)
const LID_POINTS: int = 14
const CUT: Shader = preload("res://shaders/duel_hud_cut.gdshader")

var state: DuelHudState
var config: DuelHudConfig

## Quanto lo spinge il battito dell'allarme (pixel): si muove tutto insieme, le
## scritte restano ferme rispetto al resto.
var sway: float = 0.0
## Dove lo spinge il battito adesso.
var nudge: Vector2 = Vector2.ZERO:
	set(value):
		nudge = value
		position = nudge + leave_offset()
## Il suo posto nella fila di chi se ne va durante un attacco (-1 = non se ne va: sparisce
## da solo), e da che parte.
var leave_slot: int = -1
var leave_way: Vector2 = Vector2.ZERO

## Quanto era uscito al fotogramma prima.
var _gone: float = 0.0

## Quanto è aperto (0-1).
var _open: float = 0.0
var _texts: Array[Dictionary] = []
var _at: Transform2D = Transform2D.IDENTITY
## La voce che si sta disegnando (-1 = nessuna).
var _row: int = -1
## L'orologio dei bordi, a scatti, e quanto sono agitati (1 = è appena successo
## qualcosa).
var _clock: float = 0.0
var _tick: float = 0.0
var _stir: float = 0.0


func setup(new_state: DuelHudState, new_config: DuelHudConfig) -> void:
	state = new_state
	config = new_config
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate.a = 0.0


## Qualcosa è cambiato: si ridisegna.
func refresh() -> void:
	queue_redraw()


## Vero se adesso va visto (ogni pezzo decide).
func wanted() -> bool:
	return true


func _process(delta: float) -> void:
	if state == null or state.boss == null:
		return
	_leave()
	var goal: float = 1.0 if wanted() and not state.entering else 0.0
	# Mentre se ne va non svanisce: lo si vede uscire com'era.
	if state.away and leave_slot >= 0:
		goal = _open
	if not is_equal_approx(_open, goal):
		_open = move_toward(_open, goal, delta / maxf(_open_time(), 0.01))
		modulate.a = _open
		_opening()
		queue_redraw()
	_live(delta)


## Quanto è uscito dallo schermo (0 = è al suo posto, 1 = via del tutto).
func gone() -> float:
	return state.gone[leave_slot] if state != null and leave_slot >= 0 and leave_slot < state.gone.size() else 0.0


## Quanto è spostato perché esce o rientra.
func leave_offset() -> Vector2:
	return leave_way * _leave_share(gone())


# Da quanto è uscito a quanta strada ha fatto: le lame scattano e rientrando rimbalzano.
func _leave_share(share: float) -> float:
	if share <= 0.0 or config.away == DuelHudConfig.Away.SLASH:
		return 0.0
	if config.away == DuelHudConfig.Away.SOFT:
		return smoothstep(0.0, 1.0, share)
	return share * share * share if state.away else 1.0 - _spring(1.0 - share, config.back_snap)


# Segue la schermata che se ne va o torna.
func _leave() -> void:
	var now: float = gone()
	if now == _gone:
		return
	var home: bool = now == 0.0
	_gone = now
	nudge = nudge
	if config.away == DuelHudConfig.Away.SLASH:
		if material == null:
			var cut: ShaderMaterial = ShaderMaterial.new()
			cut.shader = CUT
			cut.set_shader_parameter(&"slope", config.slash_slope)
			cut.set_shader_parameter(&"edge", config.slash_edge)
			material = cut
		(material as ShaderMaterial).set_shader_parameter(&"cut", now)
	# Tornato al suo posto: adesso si vede cosa è cambiato.
	if home:
		refresh()
	queue_redraw()


func _open_time() -> float:
	return config.open_seconds


# Mentre si apre o si chiude (ogni pezzo aggiunge il suo movimento).
func _opening() -> void:
	pass


# A ogni fotogramma, da aperto.
func _live(_delta: float) -> void:
	pass


func _draw() -> void:
	_texts.clear()
	_at = Transform2D.IDENTITY
	if state == null or state.boss == null or _open <= 0.0:
		return
	_paint()


# Il disegno del pezzo.
func _paint() -> void:
	pass


## Le scritte che si leggono adesso: {text, rect, size, row}, in pixel dello
## schermo (row = la voce del ventaglio, -1 altrove).
func shown_texts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _open <= 0.5 or not wanted() or gone() > 0.5:
		return out
	for line: Dictionary in _texts:
		var seen: Dictionary = line.duplicate()
		seen["rect"] = get_global_transform() * (line["rect"] as Rect2)
		out.append(seen)
	return out


## Lo spazio occupato (vuoto se non si vede).
func area() -> Rect2:
	var out: Rect2 = Rect2()
	for line: Dictionary in shown_texts():
		out = line["rect"] if out.size == Vector2.ZERO else out.merge(line["rect"])
	return out


# --- I bordi degli elementi ---

# Fa andare i bordi: a scatti, e più piano man mano che si calmano.
func _run_edges(delta: float) -> void:
	_stir = maxf(_stir - delta / maxf(config.stir_seconds, 0.01), 0.0)
	_tick += delta
	var step: float = 1.0 / maxf(config.edge_fps, 1.0)
	if _tick >= step and _edge_force() > 0.0:
		_clock += _tick
		_tick = 0.0
		queue_redraw()


func _edge_force() -> float:
	return config.edge_motion * lerpf(config.edge_rest, 1.0, _stir)


# Il bordo attorno a un riquadro: ink = il filo.
func _edge_around(edge: DuelEdge, rect: Rect2, skew: float, color: Color, ink: Color, width: float) -> void:
	if edge != null:
		DuelEdgeBrush.around(self, edge, rect, skew, color, ink, width, _clock, _edge_force())


# La punta di una striscia, sul suo lato sinistro.
func _edge_tip(edge: DuelEdge, rect: Rect2, skew: float, color: Color, ink: Color, width: float, late: float = 0.0) -> void:
	if edge == null:
		return
	var corners: PackedVector2Array = ElectricUi.shape(rect, skew * 0.5)
	for paint: Color in ([ink, color] as Array[Color]):
		DuelEdgeBrush.fringe(self, edge, edge.tip, corners[3], corners[0], edge.tip_depth, paint, width if paint == ink else 0.0, _clock + late, _edge_force())


# Da 0 a 1 passando un po' oltre il segno (snap = 0: senza).
static func _spring(share: float, snap: float) -> float:
	var t: float = clampf(share, 0.0, 1.0) - 1.0
	return 1.0 + (snap + 1.0) * t * t * t + snap * t * t


# --- Strumenti di disegno ---

# Da qui in poi si disegna attorno a at, girato di tanti gradi.
func _lay(at: Vector2, degrees: float = 0.0, grow: float = 1.0) -> void:
	_at = Transform2D(deg_to_rad(degrees), Vector2(grow, grow), 0.0, at)
	draw_set_transform_matrix(_at)


# Una scritta; edge = colore del contorno (trasparente = senza). Torna la larghezza.
func _put(font: Font, at: Vector2, value: String, text_size: int, color: Color, align: float = 0.0, edge: Color = Color.TRANSPARENT) -> float:
	if value.is_empty():
		return 0.0
	if edge.a > 0.0:
		ElectricUi.letters(self, font, at, value, text_size, edge, 0.5, align, maxi(roundi(text_size * OUTLINE), 5))
	var width: float = ElectricUi.letters(self, font, at, value, text_size, color, 0.5, align)
	var box: Rect2 = Rect2(at.x - width * align, at.y - text_size * 0.74, width, text_size * 0.8)
	_texts.append({"text": value, "rect": _at * box, "size": text_size * _at.get_scale().y, "row": _row})
	return width


func _title(at: Vector2, value: String, text_size: int, color: Color, align: float = 0.0, edge: Color = Color.TRANSPARENT) -> float:
	return _put(ElectricUi.title_font(), at, value, text_size, color, align, edge)


func _small(at: Vector2, value: String, text_size: int, color: Color, align: float = 0.0, edge: Color = Color.TRANSPARENT) -> float:
	return _put(ElectricUi.small_font(), at, value, text_size, color, align, edge)


# Una lastra inclinata (skew = di quanto lo spigolo alto va a destra).
func _slab(rect: Rect2, color: Color, skew: float = 10.0) -> void:
	if rect.size.x > 0.5 and rect.size.y > 0.5:
		draw_colored_polygon(ElectricUi.shape(rect, skew * 0.5), color)


# Una barra inclinata: fondo, quello che è appena andato via, quello che resta.
func _bar(rect: Rect2, share: float, color: Color, trail: float = 0.0, skew: float = 6.0) -> void:
	_slab(rect.grow(3.0), Color(INK, 0.92), skew)
	_slab(rect, Color(0.2, 0.17, 0.28), skew)
	if trail > share:
		_slab(Rect2(rect.position, Vector2(rect.size.x * minf(trail, 1.0), rect.size.y)), CREAM, skew)
	var full: Rect2 = Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y))
	_slab(full, color, skew)
	_slab(Rect2(full.position + Vector2(skew * 0.2, 0.0), Vector2(full.size.x, full.size.y * 0.28)), Color(color.lightened(0.45), 0.8), skew * 0.3)


# Un cartellino colorato con una scritta scura; align come le scritte. Torna la larghezza.
func _tag(at: Vector2, value: String, color: Color, text_size: int = 18, align: float = 0.0) -> float:
	var width: float = ElectricUi.text_width(ElectricUi.title_font(), value, text_size, 0.5) + 22.0
	var rect: Rect2 = Rect2(at.x - width * align, at.y, width, text_size + 9.0)
	_slab(rect.grow(3.0), INK, 8.0)
	_slab(rect, color, 8.0)
	_title(rect.position + Vector2(width * 0.5, text_size * 0.86 + 3.0), value, text_size, INK if color.get_luminance() > 0.35 else CREAM, 0.5)
	return width


# Le tacche: rombi pieni e vuoti da at (il centro del primo). Torna la larghezza.
func _notches(at: Vector2, full: int, total: int, radius: float, color: Color, empty: Color = Color(INK, 0.85), edge: Color = CREAM, part: float = 0.0) -> float:
	var step: float = radius * 2.7
	for k: int in total:
		var points: PackedVector2Array = _diamond(at + Vector2(step * k, 0.0), radius, color if k < full else empty)
		# La tacca riempita a metà: la parte bassa del rombo.
		if k == full and part > 0.0:
			_diamond_part(at + Vector2(step * k, 0.0), radius, part, color)
		ElectricUi.outline(self, points, edge if k < full else GREY, maxf(radius * 0.2, 1.5))
	return step * total


# Un rombo riempito dal basso fin dove dice part (0-1).
func _diamond_part(center: Vector2, radius: float, part: float, color: Color) -> void:
	var y: float = radius - 2.0 * radius * clampf(part, 0.0, 1.0)
	var points: PackedVector2Array = PackedVector2Array([center + Vector2(0.0, radius)])
	if y < 0.0:
		points.append(center + Vector2(radius, 0.0))
	points.append(center + Vector2(radius - absf(y), y))
	points.append(center + Vector2(absf(y) - radius, y))
	if y < 0.0:
		points.append(center + Vector2(-radius, 0.0))
	draw_colored_polygon(points, color)


# Un rombo pieno. Torna la sua sagoma.
func _diamond(center: Vector2, radius: float, color: Color) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([center + Vector2(0.0, -radius), center + Vector2(radius, 0.0), center + Vector2(0.0, radius), center + Vector2(-radius, 0.0)])
	draw_colored_polygon(points, color)
	return points


# L'occhio "nel mirino" attorno a dove si sta disegnando, largo due volte half;
# pulse = quanto è acceso il battito (0-1).
func _eye(half: float, pulse: float) -> void:
	draw_colored_polygon(_lids(half * 1.5), Color(EYE, 0.16 + 0.22 * pulse))
	draw_colored_polygon(_lids(half * 1.14), INK)
	draw_colored_polygon(_lids(half), EYE.darkened(0.35))
	draw_circle(Vector2.ZERO, half * 0.42, EYE.lightened(0.15 + 0.3 * pulse))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -half * 0.4), Vector2(half * 0.11, 0.0), Vector2(0.0, half * 0.4), Vector2(-half * 0.11, 0.0)]), INK)


# La sagoma dell'occhio, a mandorla, larga due volte half.
func _lids(half: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for k: int in LID_POINTS:
		var x: float = lerpf(-1.0, 1.0, float(k) / LID_POINTS)
		out.append(Vector2(x * half, -(1.0 - x * x) * half * 0.56))
	for k: int in LID_POINTS:
		var x: float = lerpf(1.0, -1.0, float(k) / LID_POINTS)
		out.append(Vector2(x * half, (1.0 - x * x) * half * 0.46))
	return out
