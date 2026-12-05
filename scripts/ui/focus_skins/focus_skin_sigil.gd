extends FocusSkin
## Direzione B, "Sigillo occulto" (ispirata a Shin Megami Tensei): nero, bianco
## osso e un rosso solo. Entrando, un cerchio di evocazione si apre dal mostro
## e lo schermo si spegne; la lista è una colonna di barre nere taglienti con
## una linea che la lega al mostro; sotto il mostro gira il cerchio a terra;
## la coda è un sigillo triangolare che si accende vertice per vertice; la
## presentazione sono tre sagome nere davanti a cerchi bianchi.

const TITLE_FONT: String = "res://art/fonts/michroma/Michroma-Regular.ttf"
const BODY_FONT: String = "res://art/fonts/rajdhani/Rajdhani-Bold.ttf"
const BODY_LIGHT: String = "res://art/fonts/rajdhani/Rajdhani-SemiBold.ttf"

const BONE: Color = Color(0.93, 0.91, 0.86)
const VOID: Color = Color(0.03, 0.03, 0.04)
const RED: Color = Color(0.86, 0.09, 0.12)
const PANEL_WIDTH: float = 500.0
const ROW_HEIGHT: float = 58.0


func draw_entry(t: float) -> void:
	var view: Vector2 = size
	var dim: float = _phase(t, 0.0, 0.25)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, 0.55 * dim))
	var center: Vector2 = data.subject
	# Il cerchio di evocazione che si apre dal mostro.
	var open: float = _ease_out(_phase(t, 0.0, 0.45))
	var spin: float = t * 0.6
	_summoning(center, 380.0 * open, spin, 1.0 - _phase(t, 0.9, 0.4) * 0.5)
	# Tagli rossi orizzontali che scorrono (un guasto nell'immagine).
	for k: int in 7:
		var y: float = view.y * SkinDraw.noise(k * 5.3 + floor(t * 12.0) * 0.1)
		var h: float = 2.0 + SkinDraw.noise(k * 2.1) * 10.0
		var alive: float = 1.0 - _phase(t, 0.15 + k * 0.03, 0.2)
		if alive > 0.0:
			draw_rect(Rect2(0.0, y, view.x, h), Color(RED, 0.7 * alive))
	# La parola, larghissima, con le copie spostate che svaniscono.
	var word_in: float = _ease_out(_phase(t, 0.12, 0.3))
	if word_in > 0.0:
		var f: Font = SkinDraw.font(TITLE_FONT)
		var at: Vector2 = Vector2(view.x * 0.5, view.y * 0.2)
		var shake: float = (1.0 - word_in) * 18.0
		SkinDraw.text(self, f, at + Vector2(-shake, 0.0), "FOCUS", 96, Color(RED, 0.8 * word_in), 70.0, 0.5)
		SkinDraw.text(self, f, at + Vector2(shake, 2.0), "FOCUS", 96, Color(0.3, 0.9, 1.0, 0.35 * word_in), 70.0, 0.5)
		SkinDraw.text(self, f, at, "FOCUS", 96, Color(BONE, word_in), 70.0, 0.5)
		draw_line(at + Vector2(-330.0, 26.0), at + Vector2(330.0, 26.0), Color(RED, word_in), 3.0)
		SkinDraw.text(self, SkinDraw.font(BODY_LIGHT), at + Vector2(0.0, 62.0), "TEMPUS  ·  SISTITUR", 26, Color(BONE, 0.7 * word_in), 14.0, 0.5)


func draw_list(t: float) -> void:
	var view: Vector2 = size
	_bars(view)
	var camera: Camera3D = _camera()
	if camera != null:
		_ground_circle(camera, data.subject_world, t)
	var rows: Array = data.get("rows", [])
	var origin: Vector2 = Vector2(clampf(data.subject.x + 230.0, 40.0, view.x - PANEL_WIDTH - 60.0), 170.0)
	var slide: float = _ease_out(_phase(t, 0.0, 0.3))
	origin.x += (1.0 - slide) * 80.0
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT)
	var light: Font = SkinDraw.font(BODY_LIGHT)
	# I tre mostri come sigilli esagonali, sopra.
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var entry: Dictionary = monsters[m]
		var open: bool = m == data.current
		var c: Vector2 = origin + Vector2(36.0 + m * 84.0, 0.0)
		_hexagon(c, 34.0 if open else 26.0, BONE if open else Color(BONE, 0.45), VOID, 3.0 if open else 2.0)
		SkinDraw.glyph(self, c, 26.0 if open else 20.0, RED if open else Color(BONE, 0.5), m * 3.7 + 1.0, 2.0)
		SkinDraw.text(self, light, c + Vector2(0.0, 58.0), str(m + 1), 18, Color(BONE, 0.8 if open else 0.45), 0.0, 0.5)
		for q: int in entry.queued:
			draw_rect(Rect2(c + Vector2(22.0 + q * 9.0, -36.0), Vector2(6.0, 6.0)), RED)
	# Nome e elemento.
	var current: Dictionary = _monster(data.current)
	SkinDraw.text(self, title, origin + Vector2(0.0, 110.0), (current.get("name", "") as String).to_upper(), 30, BONE, 12.0)
	var tag: String = (current.get("element", "") as String).to_upper()
	var tag_w: float = SkinDraw.text_width(body, tag, 20, 4.0) + 20.0
	draw_rect(Rect2(origin + Vector2(0.0, 124.0), Vector2(tag_w, 28.0)), RED)
	SkinDraw.text(self, body, origin + Vector2(10.0, 145.0), tag, 20, BONE, 4.0)
	SkinDraw.text(self, light, origin + Vector2(tag_w + 14.0, 145.0), "%s" % current.get("status", ""), 20, Color(BONE, 0.7), 2.0)
	# Le righe: barre nere taglienti; quella scelta è bianca.
	var top: float = origin.y + 172.0
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var appear: float = _ease_out(_phase(t, 0.08 + k * 0.05, 0.25))
		var rect: Rect2 = Rect2(Vector2(origin.x + (1.0 - appear) * 60.0, top + k * ROW_HEIGHT), Vector2(PANEL_WIDTH, ROW_HEIGHT - 10.0))
		_row(row, rect, k == data.cursor, body, light, appear)
	# Il filo che lega la riga scelta al mostro.
	if data.cursor < rows.size():
		var row_mid: Vector2 = Vector2(origin.x - 12.0, top + data.cursor * ROW_HEIGHT + (ROW_HEIGHT - 10.0) * 0.5)
		var feet: Vector2 = data.subject + Vector2(0.0, -60.0)
		var knee: Vector2 = Vector2(row_mid.x - 50.0, row_mid.y)
		draw_polyline(PackedVector2Array([row_mid, knee, feet]), Color(BONE, 0.7), 2.0, true)
		draw_circle(feet, 5.0, RED)
		var info_top: float = top + rows.size() * ROW_HEIGHT + 18.0
		draw_line(Vector2(origin.x, info_top), Vector2(origin.x + PANEL_WIDTH, info_top), Color(BONE, 0.4), 1.0)
		var chosen: Dictionary = rows[data.cursor]
		SkinDraw.text(self, light, Vector2(origin.x, info_top + 30.0), "%s  ·  COSTO %d" % [(chosen.element as String).to_upper(), int(chosen.cost)], 22, Color(RED.lightened(0.3), 1.0), 4.0)
		SkinDraw.text(self, light, Vector2(origin.x, info_top + 58.0), chosen.info, SkinDraw.fit(light, chosen.info, 21, PANEL_WIDTH, 0.0, 14), Color(BONE, 0.75))
	_sequence(Vector2(origin.x + 70.0, view.y - 250.0), t)
	_focus_ticks(view)


func draw_aim(t: float) -> void:
	var view: Vector2 = size
	_bars(view)
	var camera: Camera3D = _camera()
	if camera == null or not data.has("aim"):
		draw_list(t)
		return
	var aim: Dictionary = data.aim
	# La gittata: un anello sottile a puntini.
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 120)
	for k: int in range(0, reach.size(), 3):
		draw_circle(reach[k], 2.0, Color(BONE, 0.6))
	_ground_circle(camera, aim.from, t)
	# L'area: due anelli con le tacche che girano in versi opposti, glifi.
	var radius: float = maxf(aim.radius, 1.2)
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius, 72)
	draw_colored_polygon(outer, Color(RED, 0.16))
	draw_polyline(outer, BONE, 3.0, true)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius * 0.82, 72)
	draw_polyline(inner, Color(RED, 0.9), 2.0, true)
	for k: int in 24:
		var i: int = int(fposmod(k * 3 + t * 10.0, 72.0))
		var j: int = int(fposmod(k * 3 - t * 6.0, 72.0))
		draw_line(outer[i], outer[i].lerp(inner[i], 0.6), BONE, 2.0, true)
		if k % 3 == 0:
			SkinDraw.glyph(self, inner[j].lerp(SkinDraw.ground_circle(camera, aim.a, 0.0, 1)[0], 0.35), 14.0, BONE, k * 2.2, 1.5)
	var start: Vector2 = camera.unproject_position(Vector3(aim.from.x, 0.02, aim.from.y))
	var target: Vector2 = camera.unproject_position(Vector3(aim.a.x, 0.02, aim.a.y))
	draw_line(start, target, Color(RED, 0.9), 3.0, true)
	# La scheda: nera, bordo osso, striscia rossa.
	var rect: Rect2 = Rect2(target + Vector2(110.0, -220.0), Vector2(520.0, 170.0))
	draw_rect(rect, Color(VOID, 0.92))
	draw_rect(rect, BONE, false, 2.0)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 8.0)), RED)
	var title: Font = SkinDraw.font(TITLE_FONT)
	var light: Font = SkinDraw.font(BODY_LIGHT)
	SkinDraw.text(self, title, rect.position + Vector2(24.0, 58.0), (aim.technique as String).to_upper(), SkinDraw.fit(title, (aim.technique as String).to_upper(), 28, rect.size.x - 48.0, 8.0), BONE, 8.0)
	SkinDraw.text(self, light, rect.position + Vector2(24.0, 96.0), aim.info, SkinDraw.fit(light, aim.info, 22, rect.size.x - 48.0, 0.0, 14), Color(BONE, 0.8))
	SkinDraw.text(self, light, rect.position + Vector2(24.0, 140.0), "%s  ·  COSTO %d  ·  CLIC: SIGILLA" % [(aim.element as String).to_upper(), int(aim.cost)], 21, Color(RED.lightened(0.3), 1.0), 4.0)
	draw_line(target, rect.position + Vector2(0.0, rect.size.y), Color(BONE, 0.6), 1.5, true)
	_focus_ticks(view)


func draw_present(t: float) -> void:
	var view: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, view), Color(VOID, 0.96 * _phase(t, 0.0, 0.12)))
	var queue: Array = data.get("queue", [])
	var count: int = maxi(queue.size(), 1)
	var width: float = view.x / count
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT)
	for k: int in queue.size():
		var entry: Dictionary = queue[k]
		var appear: float = _ease_out(_phase(t, 0.06 + k * 0.08, 0.3))
		var center: Vector2 = Vector2(width * (k + 0.5), view.y * 0.48)
		# Il cerchio bianco che si apre, poi la sagoma nera davanti.
		_summoning(center, 250.0 * appear, t * 0.8 * (1.0 if k % 2 == 0 else -1.0), appear)
		draw_circle(center, 190.0 * appear, Color(BONE, 0.95 * appear))
		SkinDraw.portrait(self, entry.sprite, center + Vector2(0.0, 175.0 * appear), 360.0 * appear, k % 2 == 0, entry.faces_right, Color(0.0, 0.0, 0.0, appear))
		var name_text: String = (entry.technique as String).to_upper()
		SkinDraw.text(self, title, center + Vector2(0.0, 290.0), name_text, SkinDraw.fit(title, name_text, 32, width - 60.0, 8.0), Color(BONE, appear), 8.0, 0.5)
		SkinDraw.text(self, body, center + Vector2(0.0, 330.0), "%s  ·  %s" % [(entry.name as String).to_upper(), (entry.element as String).to_upper()], 22, Color(RED.lightened(0.2), appear), 6.0, 0.5)
		SkinDraw.text(self, title, center + Vector2(-width * 0.5 + 30.0, -view.y * 0.36), "0%d" % (k + 1), 26, Color(RED, appear), 6.0)
		if k > 0:
			draw_line(Vector2(width * k + 40.0, 0.0), Vector2(width * k - 40.0, view.y), Color(RED, 0.9), 4.0)
	var word: float = _ease_out(_phase(t, 0.3, 0.25))
	var at: Vector2 = Vector2(view.x * 0.5, 110.0)
	SkinDraw.text(self, title, at + Vector2(-6.0 * (1.0 - word), 0.0), "CONVOCAZIONE", 64, Color(RED, 0.8 * word), 30.0, 0.5)
	SkinDraw.text(self, title, at, "CONVOCAZIONE", 64, Color(BONE, word), 30.0, 0.5)


# --- Pezzi ---------------------------------------------------------------------

# Bande nere nette, con un filo rosso.
func _bars(view: Vector2) -> void:
	draw_rect(Rect2(0.0, 0.0, view.x, 84.0), VOID)
	draw_rect(Rect2(0.0, view.y - 76.0, view.x, 76.0), VOID)
	draw_line(Vector2(0.0, 84.0), Vector2(view.x, 84.0), RED, 2.0)
	draw_line(Vector2(0.0, view.y - 76.0), Vector2(view.x, view.y - 76.0), Color(BONE, 0.35), 1.0)


# Un cerchio di evocazione sullo schermo: anelli, tacche, esagramma, glifi.
func _summoning(center: Vector2, radius: float, spin: float, alpha: float) -> void:
	if radius < 4.0:
		return
	var bone: Color = Color(BONE, 0.9 * alpha)
	SkinDraw.ring(self, center, radius, bone, 2.0, 72, 8.0, spin)
	SkinDraw.ring(self, center, radius * 0.86, Color(RED, 0.9 * alpha), 3.0)
	SkinDraw.ring(self, center, radius * 0.5, bone, 1.5, 24, 6.0, -spin * 1.5)
	for tri: int in 2:
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 4:
			points.append(center + Vector2.from_angle(-PI * 0.5 + TAU * k / 3.0 + tri * PI + spin * 0.5) * radius * 0.84)
		draw_polyline(points, bone, 1.5, true)
	for k: int in 12:
		var at: Vector2 = center + Vector2.from_angle(TAU * k / 12.0 - spin) * radius * 0.93
		SkinDraw.glyph(self, at, radius * 0.06, bone, k * 1.31, 1.5)


# Il cerchio di evocazione steso a terra sotto il mostro, che gira piano.
func _ground_circle(camera: Camera3D, at: Vector2, t: float) -> void:
	for layer: int in 3:
		var radius: float = [1.6, 1.25, 0.7][layer]
		var points: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius, 72)
		draw_polyline(points, Color(RED if layer == 1 else BONE, 0.75), 2.0 if layer == 1 else 1.5, true)
		if layer == 0:
			for k: int in 36:
				var i: int = int(fposmod(k * 2 + t * 4.0, 72.0))
				var inward: Vector2 = SkinDraw.ground_circle(camera, at, radius * 0.9, 72)[i]
				draw_line(points[i], inward, Color(BONE, 0.7), 1.5, true)
	var tri: PackedVector2Array = PackedVector2Array()
	for k: int in 4:
		var angle: float = TAU * k / 3.0 + t * 0.4
		tri.append(camera.unproject_position(Vector3(at.x + cos(angle) * 1.25, 0.02, at.y + sin(angle) * 1.25)))
	draw_polyline(tri, Color(BONE, 0.6), 1.5, true)


func _hexagon(center: Vector2, radius: float, edge: Color, fill: Color, width: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 6:
		points.append(center + Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * radius)
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, edge, width, true)


func _row(row: Dictionary, rect: Rect2, selected: bool, body: Font, light: Font, alpha: float) -> void:
	var cut: float = 14.0
	var shape: PackedVector2Array = PackedVector2Array([rect.position + Vector2(cut, 0.0), Vector2(rect.end.x, rect.position.y),
			Vector2(rect.end.x - cut, rect.end.y), Vector2(rect.position.x, rect.end.y)])
	var fill: Color = BONE if selected else Color(VOID, 0.9)
	var text_color: Color = VOID if selected else (BONE if row.available else Color(BONE, 0.35))
	draw_colored_polygon(shape, Color(fill, fill.a * alpha))
	var outline: PackedVector2Array = shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, Color(BONE, 0.5 * alpha), 1.0, true)
	if selected:
		draw_colored_polygon(PackedVector2Array([rect.position + Vector2(-26.0, rect.size.y * 0.5 - 10.0), rect.position + Vector2(-8.0, rect.size.y * 0.5), rect.position + Vector2(-26.0, rect.size.y * 0.5 + 10.0)]), RED)
	var key_box: Rect2 = Rect2(rect.position + Vector2(cut + 6.0, 9.0), Vector2(30.0, rect.size.y - 18.0))
	draw_rect(key_box, RED if row.available else Color(RED, 0.35))
	SkinDraw.text(self, body, key_box.position + Vector2(15.0, 23.0), row.key, 22, BONE, 0.0, 0.5)
	draw_rect(Rect2(rect.position + Vector2(cut + 46.0, rect.size.y * 0.5 - 4.0), Vector2(8.0, 8.0)), Color(row.color, 0.9 if row.available else 0.35))
	var name_text: String = (row.name as String).to_upper()
	SkinDraw.text(self, body, rect.position + Vector2(cut + 64.0, rect.size.y * 0.5 + 10.0), name_text, SkinDraw.fit(body, name_text, 28, rect.size.x - 230.0, 3.0), Color(text_color, text_color.a * alpha), 3.0)
	var status: String = "IN CODA" if row.queued else (row.status as String).to_upper()
	SkinDraw.text(self, light, Vector2(rect.end.x - cut - 10.0, rect.position.y + rect.size.y * 0.5 + 8.0), status, 20, Color(RED if row.queued else text_color, alpha), 2.0, 1.0)


# La coda come sigillo: un triangolo (uno per posto); i posti presi si
# accendono col glifo della tecnica, i lati tra due presi diventano rossi.
func _sequence(center: Vector2, t: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var radius: float = 70.0
	var corners: Array[Vector2] = []
	for k: int in places:
		corners.append(center + Vector2.from_angle(-PI * 0.5 + TAU * k / places) * radius)
	for k: int in places:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % places]
		var lit: bool = k + 1 < queue.size() or (k + 1 == places and queue.size() == places)
		draw_line(a, b, RED if lit else Color(BONE, 0.3), 3.0 if lit else 1.5, true)
	SkinDraw.ring(self, center, radius * 1.18, Color(BONE, 0.35), 1.0, 36, 4.0, t * 0.3)
	var body: Font = SkinDraw.font(BODY_FONT)
	var light: Font = SkinDraw.font(BODY_LIGHT)
	for k: int in places:
		var c: Vector2 = corners[k]
		if k < queue.size():
			var entry: Dictionary = queue[k]
			draw_circle(c, 20.0, VOID)
			draw_arc(c, 20.0, 0.0, TAU, 24, entry.color, 3.0, true)
			SkinDraw.glyph(self, c, 18.0, BONE, k * 4.1 + 2.0, 2.0)
		else:
			draw_arc(c, 16.0, 0.0, TAU, 24, Color(BONE, 0.35), 1.5, true)
	# L'elenco accanto al sigillo.
	for k: int in places:
		var y: float = center.y - 60.0 + k * 40.0
		var x: float = center.x + radius + 60.0
		if k < queue.size():
			var entry: Dictionary = queue[k]
			SkinDraw.text(self, body, Vector2(x, y), "0%d  %s" % [k + 1, (entry.technique as String).to_upper()], 24, BONE, 2.0)
			SkinDraw.text(self, light, Vector2(x + 290.0, y), "%s · %d" % [(entry.name as String).to_upper(), int(entry.cost)], 18, Color(RED.lightened(0.3), 1.0), 2.0)
		else:
			SkinDraw.text(self, light, Vector2(x, y), "0%d  ——" % (k + 1), 22, Color(BONE, 0.35), 2.0)


# Il Focus come tacche: venti trattini, accesi quanto ne resta.
func _focus_ticks(view: Vector2) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var count: int = 25
	var left: float = view.x * 0.5 - count * 9.0
	var y: float = view.y - 46.0
	for k: int in count:
		var on: bool = float(k) / count < share
		draw_rect(Rect2(left + k * 18.0, y, 10.0, 22.0), (RED if share < 0.3 else BONE) if on else Color(BONE, 0.15))
	SkinDraw.text(self, SkinDraw.font(TITLE_FONT), Vector2(left - 24.0, y + 19.0), "FOCUS", 18, BONE, 6.0, 1.0)
	SkinDraw.text(self, SkinDraw.font(BODY_FONT), Vector2(left + count * 18.0 + 14.0, y + 20.0), "%d" % int(data.focus), 26, BONE, 2.0)
