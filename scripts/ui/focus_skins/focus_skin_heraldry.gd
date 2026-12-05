extends FocusSkin
## Direzione A, "Araldica d'inchiostro" (ispirata a Metaphor: ReFantazio):
## il Focus come un codice miniato. Entrano pennellate d'inchiostro; la lista è
## uno stendardo di pergamena appeso a un'asta dorata, con gli scudi dei mostri
## in cima; la coda sono sigilli di ceralacca appesi a nastri; la mira è un
## cerchio d'oro tracciato a pennello con un cartiglio; la presentazione sono
## tre arazzi che scendono dall'alto.

const TITLE_FONT: String = "res://art/fonts/cinzel/Cinzel-Variable.ttf"
const BODY_FONT: String = "res://art/fonts/cormorantgaramond/CormorantGaramond-Italic-Variable.ttf"
const BODY_UPRIGHT: String = "res://art/fonts/cormorantgaramond/CormorantGaramond-Variable.ttf"

const BANNER_WIDTH: float = 470.0
const ROW_HEIGHT: float = 64.0


func draw_entry(t: float) -> void:
	var view: Vector2 = size
	_frame_bands(view, _phase(t, 0.0, 0.4))
	# Tre pennellate enormi attraversano lo schermo, poi si ritirano ai bordi.
	var sweep: float = _ease_out(_phase(t, 0.0, 0.32))
	var fade: float = 1.0 - _phase(t, 0.55, 0.5) * 0.85
	var strokes: Array = [
		[Vector2(-0.1, 0.20), Vector2(1.1, 0.32), 300.0, 1.0, SkinDraw.INK],
		[Vector2(1.1, 0.50), Vector2(-0.1, 0.44), 120.0, 5.0, SkinDraw.BLOOD],
		[Vector2(1.1, 0.60), Vector2(-0.1, 0.54), 320.0, 2.0, SkinDraw.INK],
		[Vector2(-0.1, 0.88), Vector2(1.1, 0.76), 260.0, 3.0, SkinDraw.INK],
	]
	for k: int in strokes.size():
		var s: Array = strokes[k]
		var show: float = _ease_out(_phase(t, k * 0.06, 0.28))
		SkinDraw.stroke(self, (s[0] as Vector2) * view, (s[1] as Vector2) * view, s[2], Color(s[4], 0.97 * fade), s[3], show, 0.3)
	# Il titolo, inciso in oro, con una riga in corsivo.
	var title_in: float = _ease_back(_phase(t, 0.18, 0.3))
	if title_in > 0.0:
		var f: Font = SkinDraw.font(TITLE_FONT, 800)
		var center: Vector2 = view * Vector2(0.5, 0.47)
		draw_set_transform(center, 0.0, Vector2.ONE * lerpf(1.4, 1.0, title_in))
		_crest(Vector2(0.0, -10.0), 150.0, Color(SkinDraw.GOLD, 0.5 * title_in), Color(0, 0, 0, 0))
		SkinDraw.text(self, f, Vector2(0.0, 40.0), "FOCUS", 150, Color(SkinDraw.GOLD_LIGHT, title_in), 34.0, 0.5, 10, Color(SkinDraw.INK, title_in))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var line: Font = SkinDraw.font(BODY_FONT, 500)
		SkinDraw.text(self, line, center + Vector2(0.0, 110.0), "il tempo trattiene il respiro", 34, Color(SkinDraw.PARCHMENT, title_in * fade), 2.0, 0.5, 4, Color(SkinDraw.INK, title_in))
	# Scaglie d'oro che cadono.
	for k: int in 40:
		var x: float = SkinDraw.noise(k * 3.3) * view.x
		var y: float = fposmod(SkinDraw.noise(k * 7.1) * view.y + t * (60.0 + 80.0 * SkinDraw.noise(k)), view.y)
		var twinkle: float = 0.5 + 0.5 * sin(t * 6.0 + k)
		draw_rect(Rect2(x, y, 3.0, 3.0), Color(SkinDraw.GOLD_LIGHT, 0.7 * twinkle * fade))


func draw_list(t: float) -> void:
	var view: Vector2 = size
	_frame_bands(view, 1.0)
	_subject_mark(t)
	var rows: Array = data.get("rows", [])
	var origin: Vector2 = Vector2(clampf(data.subject.x + 150.0, 40.0, view.x - BANNER_WIDTH - 40.0), 150.0)
	var unfurl: float = _ease_out(_phase(t, 0.0, 0.45))
	var height: float = 200.0 + rows.size() * ROW_HEIGHT + 130.0
	_rod(origin, BANNER_WIDTH)
	_banner(Rect2(origin + Vector2(0.0, 18.0), Vector2(BANNER_WIDTH, height * unfurl)), 4.0)
	if unfurl < 0.95:
		return
	_crests(origin + Vector2(0.0, 26.0), t)
	var title: Font = SkinDraw.font(TITLE_FONT, 700)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	var current: Dictionary = _monster(data.current)
	SkinDraw.text(self, title, origin + Vector2(BANNER_WIDTH * 0.5, 200.0), (current.get("name", "") as String).to_upper(), 36, SkinDraw.INK, 8.0, 0.5)
	SkinDraw.text(self, body, origin + Vector2(BANNER_WIDTH * 0.5, 228.0), "stendardo di %s" % current.get("element", ""), 24, Color(SkinDraw.INK, 0.7), 1.0, 0.5)
	_ink_rule(origin + Vector2(60.0, 246.0), BANNER_WIDTH - 120.0, 11.0)
	for k: int in rows.size():
		_row(rows[k], Rect2(origin + Vector2(30.0, 262.0 + k * ROW_HEIGHT), Vector2(BANNER_WIDTH - 60.0, ROW_HEIGHT - 6.0)), k == data.cursor, t, k)
	# In fondo allo stendardo, la tecnica evidenziata.
	if data.cursor < rows.size():
		var row: Dictionary = rows[data.cursor]
		var y: float = 262.0 + rows.size() * ROW_HEIGHT + 14.0
		_ink_rule(origin + Vector2(60.0, y), BANNER_WIDTH - 120.0, 13.0)
		SkinDraw.text(self, body, origin + Vector2(BANNER_WIDTH * 0.5, y + 34.0), "%s · costa %d Focus" % [row.element, int(row.cost)], 26, SkinDraw.INK, 0.5, 0.5)
		_wrapped(body, row.info, origin + Vector2(48.0, y + 62.0), BANNER_WIDTH - 96.0, 21, Color(SkinDraw.INK, 0.75))
	_seals(origin + Vector2(0.0, 18.0 + height), t)
	_focus_gauge(view, t)


func draw_aim(t: float) -> void:
	var view: Vector2 = size
	_frame_bands(view, 1.0)
	var camera: Camera3D = _camera()
	if camera == null or not data.has("aim"):
		draw_list(t)
		return
	var aim: Dictionary = data.aim
	var color: Color = aim.color
	var from: Vector2 = aim.from
	# La gittata: un cerchio d'inchiostro a tratti.
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, from, aim.range, 96)
	for k: int in range(0, reach.size() - 1, 2):
		draw_line(reach[k], reach[k + 1], Color(SkinDraw.INK, 0.55), 3.0, true)
	# Il tratto dal mostro all'area, a pennello.
	var start: Vector2 = camera.unproject_position(Vector3(from.x, 0.02, from.y))
	var target: Vector2 = camera.unproject_position(Vector3(aim.a.x, 0.02, aim.a.y))
	SkinDraw.stroke(self, start, target, 16.0, Color(SkinDraw.INK, 0.8), 4.0, 1.0)
	# L'area: oro a pennello, con le rune che girano dentro.
	var radius: float = maxf(aim.radius, 1.2)
	var edge: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius, 72)
	draw_colored_polygon(edge, Color(color, 0.2))
	for pass_k: int in 3:
		var ring: PackedVector2Array = PackedVector2Array()
		for k: int in edge.size():
			var wobble: Vector2 = Vector2(SkinDraw.noise(k * 1.3 + pass_k * 9.0) - 0.5, SkinDraw.noise(k * 2.1 + pass_k * 5.0) - 0.5) * 6.0
			ring.append(edge[k] + wobble)
		draw_polyline(ring, Color(SkinDraw.GOLD_LIGHT if pass_k == 0 else SkinDraw.GOLD, 0.9 - pass_k * 0.25), 5.0 - pass_k * 1.5, true)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius * 0.72, 48)
	for k: int in 12:
		var i: int = int(fposmod(k * 4 + t * 6.0, inner.size() - 1))
		var center: Vector2 = inner[i]
		SkinDraw.glyph(self, center, 16.0, Color(SkinDraw.GOLD_LIGHT, 0.85), k * 1.7, 2.0)
	# Il cartiglio con la tecnica.
	var card_at: Vector2 = target + Vector2(90.0, -200.0)
	_scroll(Rect2(card_at, Vector2(520.0, 190.0)), aim)
	_focus_gauge(view, t)


func draw_present(t: float) -> void:
	var view: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.015, 0.01, 0.78 * _phase(t, 0.0, 0.15)))
	var queue: Array = data.get("queue", [])
	var count: int = maxi(queue.size(), 1)
	var gap: float = 40.0
	var width: float = (view.x - gap * (count + 1)) / count
	for k: int in queue.size():
		var entry: Dictionary = queue[k]
		var drop: float = _ease_back(_phase(t, 0.08 + k * 0.1, 0.32))
		var x: float = gap + k * (width + gap)
		var tall: float = view.y * 0.86
		var rect: Rect2 = Rect2(x, -tall + tall * drop + 40.0, width, tall - 40.0)
		_rod(Vector2(x, rect.position.y - 22.0), width)
		_banner(rect, 7.0 + k)
		# Un'ondata d'inchiostro del colore dell'elemento.
		SkinDraw.stroke(self, rect.position + Vector2(-10.0, rect.size.y * 0.55), rect.position + Vector2(rect.size.x + 10.0, rect.size.y * 0.25), rect.size.x * 0.8, Color((entry.color as Color).darkened(0.25), 0.85), 20.0 + k, 1.0, 0.15)
		SkinDraw.portrait(self, entry.sprite, rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.66), rect.size.x * 0.82, k % 2 == 0, entry.faces_right, Color.WHITE, Color(SkinDraw.GOLD_LIGHT, 0.5))
		var title: Font = SkinDraw.font(TITLE_FONT, 800)
		var body: Font = SkinDraw.font(BODY_FONT, 600)
		var name_size: int = SkinDraw.fit(title, (entry.technique as String).to_upper(), 40, rect.size.x - 40.0, 4.0)
		SkinDraw.text(self, title, rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.76), (entry.technique as String).to_upper(), name_size, SkinDraw.INK, 4.0, 0.5)
		SkinDraw.text(self, body, rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.76 + 34.0), "%s · %s" % [entry.name, entry.element], 24, Color(SkinDraw.INK, 0.75), 1.0, 0.5)
		SkinDraw.seal(self, rect.position + Vector2(rect.size.x * 0.5, rect.size.y + 10.0), 40.0, SkinDraw.WAX, 30.0 + k)
		SkinDraw.text(self, title, rect.position + Vector2(rect.size.x * 0.5, rect.size.y + 24.0), _roman(k + 1), 30, SkinDraw.GOLD_LIGHT, 0.0, 0.5)
	# Il grido, scritto a pennello sopra a tutto.
	var cry: float = _ease_back(_phase(t, 0.35, 0.25))
	if cry > 0.0:
		var center: Vector2 = Vector2(view.x * 0.5, view.y * 0.12)
		SkinDraw.stroke(self, center - Vector2(520.0, -10.0), center + Vector2(520.0, 10.0), 130.0, Color(SkinDraw.INK, 0.95), 50.0, cry)
		SkinDraw.text(self, SkinDraw.font(TITLE_FONT, 900), center + Vector2(0.0, 34.0), "ASSALTO", int(96 * lerpf(1.3, 1.0, cry)), SkinDraw.GOLD_LIGHT, 22.0, 0.5, 6, SkinDraw.INK)


# --- Pezzi ---------------------------------------------------------------------

# Bande nere in alto e in basso, col bordo sfrangiato a pennello.
func _frame_bands(view: Vector2, amount: float) -> void:
	if amount <= 0.0:
		return
	var top: float = 96.0 * _ease_out(amount)
	draw_rect(Rect2(0.0, 0.0, view.x, top - 18.0), SkinDraw.INK)
	SkinDraw.stroke(self, Vector2(-40.0, top - 18.0), Vector2(view.x + 40.0, top - 22.0), 44.0, SkinDraw.INK, 61.0, 1.0, 0.45)
	var bottom: float = 86.0 * _ease_out(amount)
	draw_rect(Rect2(0.0, view.y - bottom + 16.0, view.x, bottom), SkinDraw.INK)
	SkinDraw.stroke(self, Vector2(view.x + 40.0, view.y - bottom + 18.0), Vector2(-40.0, view.y - bottom + 22.0), 40.0, SkinDraw.INK, 67.0, 1.0, 0.45)
	# Fili d'oro sottili e un rombo al centro.
	draw_line(Vector2(view.x * 0.2, top + 6.0), Vector2(view.x * 0.8, top + 6.0), Color(SkinDraw.GOLD, 0.5 * amount), 1.0)
	var diamond: Vector2 = Vector2(view.x * 0.5, top + 6.0)
	draw_colored_polygon(PackedVector2Array([diamond + Vector2(0, -6), diamond + Vector2(6, 0), diamond + Vector2(0, 6), diamond + Vector2(-6, 0)]), Color(SkinDraw.GOLD, amount))


# Il mostro in risalto: un cerchio d'inchiostro tracciato attorno ai piedi.
func _subject_mark(t: float) -> void:
	var camera: Camera3D = _camera()
	if camera == null:
		return
	var feet: Vector2 = data.subject_world
	var ring: PackedVector2Array = SkinDraw.ground_circle(camera, feet, 1.25, 64)
	var show: int = int(ring.size() * _ease_out(_phase(t, 0.0, 0.5)))
	if show > 2:
		draw_polyline(ring.slice(0, show), Color(SkinDraw.INK, 0.85), 7.0, true)
		draw_polyline(ring.slice(0, show), Color(SkinDraw.GOLD, 0.9), 2.0, true)


# L'asta dorata con i pomoli da cui pende uno stendardo.
func _rod(at: Vector2, width: float) -> void:
	draw_rect(Rect2(at + Vector2(-24.0, 6.0), Vector2(width + 48.0, 10.0)), SkinDraw.GOLD.darkened(0.3))
	draw_rect(Rect2(at + Vector2(-24.0, 6.0), Vector2(width + 48.0, 4.0)), SkinDraw.GOLD_LIGHT)
	for end: float in [-30.0, width + 30.0]:
		draw_circle(at + Vector2(end, 11.0), 12.0, SkinDraw.GOLD.darkened(0.2))
		draw_circle(at + Vector2(end - 3.0, 8.0), 5.0, SkinDraw.GOLD_LIGHT)


# Uno stendardo di pergamena con la coda a rondine, i bordi un po' irregolari,
# macchie d'età e un bordo d'inchiostro.
func _banner(rect: Rect2, seed: float) -> void:
	if rect.size.y < 4.0:
		return
	var notch: float = minf(rect.size.x * 0.22, rect.size.y * 0.3)
	var outline: PackedVector2Array = PackedVector2Array()
	var steps: int = 18
	var body: float = rect.size.y - notch
	# In alto da sinistra a destra, giù a destra, la coda a rondine, su a sinistra.
	for k: int in steps + 1:
		outline.append(Vector2(rect.position.x + rect.size.x * k / steps, rect.position.y + (SkinDraw.noise(seed + k) - 0.5) * 3.0))
	for k: int in range(1, steps):
		outline.append(Vector2(rect.end.x + (SkinDraw.noise(seed * 2.0 + k) - 0.5) * 4.0, rect.position.y + body * k / steps))
	outline.append(Vector2(rect.end.x, rect.end.y))
	outline.append(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + body))
	outline.append(Vector2(rect.position.x, rect.end.y))
	for k: int in range(steps - 1, 0, -1):
		outline.append(Vector2(rect.position.x + (SkinDraw.noise(seed * 3.0 + k) - 0.5) * 4.0, rect.position.y + body * k / steps))
	# Ombra, pergamena, bordo.
	var shadow: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outline:
		shadow.append(p + Vector2(8.0, 10.0))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.4))
	draw_colored_polygon(outline, SkinDraw.PARCHMENT)
	# Vecchiaia: aloni scuri ai bordi e qualche macchia.
	for k: int in 6:
		var at: Vector2 = rect.position + Vector2(SkinDraw.noise(seed + k * 4.4), SkinDraw.noise(seed + k * 6.6) * 0.8) * rect.size
		SkinDraw.blot(self, at, 26.0 + SkinDraw.noise(seed + k) * 30.0, Color(0.55, 0.42, 0.25, 0.08), seed + k, 0)
	var closed: PackedVector2Array = outline.duplicate()
	closed.append(outline[0])
	draw_polyline(closed, Color(SkinDraw.INK, 0.85), 3.0, true)
	draw_line(rect.position + Vector2(10.0, 8.0), Vector2(rect.end.x - 10.0, rect.position.y + 8.0), Color(SkinDraw.GOLD, 0.8), 2.0)


# Gli scudi dei tre mostri in cima allo stendardo: quello aperto davanti e più
# grande, gli altri dietro; i sigilli sotto dicono quante tecniche ha in coda.
func _crests(at: Vector2, t: float) -> void:
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var entry: Dictionary = monsters[m]
		var open: bool = m == data.current
		var center: Vector2 = at + Vector2(BANNER_WIDTH * (0.5 + (m - 1) * 0.3), 52.0 if open else 44.0)
		var scale: float = 1.0 if open else 0.72
		var fill: Color = (entry.color as Color).darkened(0.45)
		if not entry.can and not open:
			fill = fill.darkened(0.4)
		_crest(center, 92.0 * scale, SkinDraw.GOLD if open else SkinDraw.GOLD.darkened(0.3), fill)
		SkinDraw.portrait(self, entry.sprite, center + Vector2(0.0, 34.0 * scale), 80.0 * scale, true, entry.faces_right)
		var title: Font = SkinDraw.font(TITLE_FONT, 700)
		SkinDraw.text(self, title, center + Vector2(-46.0 * scale, -38.0 * scale), str(m + 1), int(18 * scale), SkinDraw.GOLD_LIGHT, 0.0, 0.5, 4, SkinDraw.INK)
		for q: int in entry.queued:
			SkinDraw.seal(self, center + Vector2(34.0 * scale + q * 18.0, 40.0 * scale), 12.0, SkinDraw.WAX, 90.0 + m * 3 + q)


# Uno scudo araldico (punta in basso) largo w, col bordo d'oro.
func _crest(center: Vector2, w: float, edge: Color, fill: Color) -> void:
	var h: float = w * 1.15
	var points: PackedVector2Array = PackedVector2Array()
	points.append(center + Vector2(-w * 0.5, -h * 0.5))
	points.append(center + Vector2(w * 0.5, -h * 0.5))
	for k: int in 9:
		var u: float = float(k) / 8.0
		points.append(center + Vector2(w * 0.5 * (1.0 - u * u), -h * 0.5 + h * 0.55 + h * 0.45 * sin(u * PI * 0.5)))
	for k: int in range(7, -1, -1):
		var u: float = float(k) / 8.0
		points.append(center + Vector2(-w * 0.5 * (1.0 - u * u), -h * 0.5 + h * 0.55 + h * 0.45 * sin(u * PI * 0.5)))
	if fill.a > 0.0:
		draw_colored_polygon(points, fill)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, edge, 4.0, true)


# Una riga: tasto in un anello d'oro, macchia dell'elemento, nome, stato.
# Quella evidenziata ha dietro una pennellata d'inchiostro.
func _row(row: Dictionary, rect: Rect2, selected: bool, t: float, k: int) -> void:
	var title: Font = SkinDraw.font(TITLE_FONT, 600 if selected else 500)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	var ink: Color = SkinDraw.INK if row.available or selected else Color(SkinDraw.INK, 0.35)
	var mid: float = rect.position.y + rect.size.y * 0.5
	if selected:
		var show: float = _ease_out(_phase(fmod(t, 100.0), 0.05, 0.25))
		SkinDraw.stroke(self, Vector2(rect.position.x - 8.0, mid + 2.0), Vector2(rect.end.x + 24.0, mid - 2.0), rect.size.y * 1.0, SkinDraw.INK, 40.0 + k, show, 0.12)
		ink = SkinDraw.PARCHMENT
		# La punta di penna dorata che indica la riga.
		var tip: Vector2 = Vector2(rect.position.x - 26.0, mid)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-14, -9), tip + Vector2(6, 0), tip + Vector2(-14, 9)]), SkinDraw.GOLD_LIGHT)
	draw_arc(Vector2(rect.position.x + 20.0, mid), 15.0, 0.0, TAU, 24, Color(SkinDraw.GOLD, 0.9 if row.available else 0.4), 2.0, true)
	SkinDraw.text(self, title, Vector2(rect.position.x + 20.0, mid + 7.0), row.key, 18, ink, 0.0, 0.5)
	SkinDraw.blot(self, Vector2(rect.position.x + 52.0, mid), 8.0, Color(row.color, 0.95 if row.available else 0.4), 70.0 + k, 2)
	var name_size: int = SkinDraw.fit(title, row.name, 28, rect.size.x - 200.0, 2.0)
	SkinDraw.text(self, title, Vector2(rect.position.x + 70.0, mid + 9.0), row.name, name_size, ink, 2.0)
	var status: String = row.status
	if row.queued:
		SkinDraw.seal(self, Vector2(rect.end.x - 26.0, mid), 15.0, SkinDraw.WAX, 80.0 + k)
		status = "in coda"
	SkinDraw.text(self, body, Vector2(rect.end.x - (50.0 if row.queued else 14.0), mid + 8.0), status, 24, ink if row.available or selected else Color(SkinDraw.INK, 0.5), 0.5, 1.0)
	if row.queued and not selected:
		draw_line(Vector2(rect.position.x + 66.0, mid + 1.0), Vector2(rect.position.x + 70.0 + SkinDraw.text_width(title, row.name, name_size, 2.0) + 4.0, mid - 1.0), Color(SkinDraw.INK, 0.6), 2.0, true)


# Un filetto d'inchiostro con un rombo al centro.
func _ink_rule(at: Vector2, width: float, seed: float) -> void:
	SkinDraw.stroke(self, at, at + Vector2(width, 0.0), 5.0, Color(SkinDraw.INK, 0.7), seed, 1.0, 0.1)
	var c: Vector2 = at + Vector2(width * 0.5, 0.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), SkinDraw.GOLD)


# La coda: tre nastri che pendono dallo stendardo, con un sigillo di ceralacca
# per ogni tecnica in coda (numero romano) e il suo nome; vuoti, un cerchio a
# tratti. Un mostro che compare due volte ha due sigilli col suo ritratto.
func _seals(top: Vector2, t: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var title: Font = SkinDraw.font(TITLE_FONT, 800)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	for k: int in places:
		var x: float = top.x + BANNER_WIDTH * (0.5 + (k - 1) * 0.3)
		var center: Vector2 = Vector2(x, top.y + 90.0)
		if k < queue.size():
			var entry: Dictionary = queue[k]
			var swing: float = sin(t * 1.6 + k) * 3.0
			center.x += swing
			SkinDraw.stroke(self, Vector2(x, top.y - 30.0), center + Vector2(0, -20), 16.0, (entry.color as Color).darkened(0.35), 100.0 + k, 1.0, 0.05)
			SkinDraw.seal(self, center, 38.0, SkinDraw.WAX, 110.0 + k)
			SkinDraw.portrait(self, entry.sprite, center + Vector2(0.0, 18.0), 46.0, true, entry.faces_right, Color(1.0, 0.85, 0.8, 0.9))
			SkinDraw.text(self, title, center + Vector2(-24.0, -14.0), _roman(k + 1), 16, SkinDraw.GOLD_LIGHT, 0.0, 0.5, 3, SkinDraw.INK)
			var label: String = entry.technique
			var label_size: int = SkinDraw.fit(body, label, 22, 150.0)
			SkinDraw.text(self, body, center + Vector2(0.0, 66.0), label, label_size, SkinDraw.PARCHMENT, 0.5, 0.5, 5, SkinDraw.INK)
			SkinDraw.text(self, body, center + Vector2(0.0, 88.0), "%s · %d" % [entry.name, int(entry.cost)], 17, Color(SkinDraw.GOLD_LIGHT, 0.9), 0.5, 0.5, 4, SkinDraw.INK)
		else:
			for s: int in 16:
				var a0: float = TAU * s / 16.0
				draw_arc(center, 34.0, a0, a0 + TAU / 32.0, 4, Color(SkinDraw.PARCHMENT, 0.5), 2.0, true)
			SkinDraw.text(self, title, center + Vector2(0.0, 8.0), _roman(k + 1), 18, Color(SkinDraw.PARCHMENT, 0.5), 0.0, 0.5)


# Il Focus come un calamaio che si svuota: una pennellata d'oro sotto lo schermo.
func _focus_gauge(view: Vector2, _t: float) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var left: Vector2 = Vector2(view.x * 0.32, view.y - 46.0)
	var width: float = view.x * 0.36
	SkinDraw.stroke(self, left, left + Vector2(width, 0.0), 22.0, Color(SkinDraw.PARCHMENT, 0.18), 120.0, 1.0, 0.1)
	SkinDraw.stroke(self, left, left + Vector2(width * share, 0.0), 22.0, SkinDraw.GOLD, 121.0, 1.0, 0.1)
	var title: Font = SkinDraw.font(TITLE_FONT, 700)
	SkinDraw.text(self, title, left + Vector2(-20.0, 8.0), "FOCUS", 20, SkinDraw.GOLD_LIGHT, 6.0, 1.0)
	SkinDraw.text(self, title, left + Vector2(width + 20.0, 8.0), "%d" % int(data.focus), 22, SkinDraw.PARCHMENT, 2.0, 0.0)


# Il cartiglio della mira: pergamena con i rotoli ai lati.
func _scroll(rect: Rect2, aim: Dictionary) -> void:
	draw_rect(Rect2(rect.position + Vector2(8, 10), rect.size), Color(0, 0, 0, 0.4))
	draw_rect(rect, SkinDraw.PARCHMENT)
	for side: float in [rect.position.x, rect.end.x]:
		var roll: Rect2 = Rect2(side - 12.0, rect.position.y - 10.0, 24.0, rect.size.y + 20.0)
		draw_rect(roll, SkinDraw.PARCHMENT.darkened(0.25))
		draw_rect(Rect2(roll.position, Vector2(8.0, roll.size.y)), SkinDraw.PARCHMENT.darkened(0.4))
		draw_rect(roll, SkinDraw.INK, false, 2.0)
	draw_rect(rect, SkinDraw.INK, false, 2.0)
	var title: Font = SkinDraw.font(TITLE_FONT, 700)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	var name_size: int = SkinDraw.fit(title, (aim.technique as String).to_upper(), 30, rect.size.x - 60.0, 3.0)
	SkinDraw.text(self, title, rect.position + Vector2(rect.size.x * 0.5, 44.0), (aim.technique as String).to_upper(), name_size, SkinDraw.INK, 3.0, 0.5)
	_ink_rule(rect.position + Vector2(60.0, 60.0), rect.size.x - 120.0, 140.0)
	_wrapped(body, aim.info, rect.position + Vector2(30.0, 92.0), rect.size.x - 60.0, 22, Color(SkinDraw.INK, 0.8))
	SkinDraw.text(self, body, rect.position + Vector2(rect.size.x * 0.5, rect.size.y - 18.0), "%s · costa %d Focus · clic per sigillare" % [aim.element, int(aim.cost)], 21, Color(SkinDraw.INK, 0.7), 0.0, 0.5)
	SkinDraw.seal(self, rect.end + Vector2(-10.0, -6.0), 26.0, SkinDraw.WAX, 150.0)


# Un testo che va a capo dentro width (al massimo 3 righe).
func _wrapped(f: Font, value: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	var words: PackedStringArray = value.split(" ")
	var line: String = ""
	var y: float = at.y
	var lines: int = 0
	for word: String in words:
		var next: String = word if line.is_empty() else line + " " + word
		if SkinDraw.text_width(f, next, font_size) > width and not line.is_empty():
			SkinDraw.text(self, f, Vector2(at.x + width * 0.5, y), line, font_size, color, 0.0, 0.5)
			y += font_size * 1.15
			lines += 1
			line = word
			if lines >= 3:
				return
		else:
			line = next
	if not line.is_empty():
		SkinDraw.text(self, f, Vector2(at.x + width * 0.5, y), line, font_size, color, 0.0, 0.5)


func _roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V", "VI"][clampi(n, 0, 6)]
