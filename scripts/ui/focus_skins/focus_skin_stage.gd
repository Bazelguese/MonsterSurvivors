extends FocusSkin
## Direzione C, "Taglio di scena" (il ritmo di Persona nei nostri colori: blu
## notte, bianco, oro). Entrando, lo schermo si spacca in schegge diagonali e
## arriva una scritta enorme e storta; la lista è una scala di lastre inclinate,
## quella scelta bianca e più grande; la coda sono carte sbattute sul tavolo;
## la mira è un bersaglio a strisce; la presentazione sono tre schegge col
## mostro dentro e i nomi giganti.

const TITLE_FONT: String = "res://art/fonts/anton/Anton-Regular.ttf"
const BODY_FONT: String = "res://art/fonts/oswald/Oswald-Variable.ttf"

const NAVY: Color = Color(0.05, 0.09, 0.22)
const DEEP: Color = Color(0.02, 0.03, 0.08)
const WHITE: Color = Color(0.98, 0.97, 0.94)
const GOLD: Color = Color(1.0, 0.78, 0.22)
const PLATE_WIDTH: float = 470.0
const ROW_HEIGHT: float = 70.0
const SKEW: float = 16.0


func draw_entry(t: float) -> void:
	var view: Vector2 = size
	# Schegge diagonali che attraversano lo schermo, alternando i colori.
	var colors: Array[Color] = [NAVY, WHITE, GOLD, NAVY, DEEP]
	for k: int in 5:
		var go: float = _ease_out(_phase(t, k * 0.04, 0.22))
		var leave: float = _ease_out(_phase(t, 0.5 + k * 0.03, 0.25))
		var y0: float = view.y * (k / 5.0) - 80.0
		var h: float = view.y / 5.0 + 60.0
		var x: float = lerpf(-view.x * 1.3, 0.0, go) + leave * view.x * 1.4 * (1.0 if k % 2 == 0 else -1.0)
		var shard: PackedVector2Array = PackedVector2Array([Vector2(x - 200.0, y0 + h), Vector2(x + 160.0, y0), Vector2(x + view.x + 400.0, y0), Vector2(x + view.x + 40.0, y0 + h)])
		draw_colored_polygon(shard, Color(colors[k], 0.95 if k != 1 else 0.85))
	# Retino in un angolo.
	SkinDraw.halftone(self, Rect2(view.x * 0.62, view.y * 0.55, view.x * 0.4, view.y * 0.5), 16.0, Color(GOLD, 0.5 * (1.0 - _phase(t, 0.6, 0.3))), 1.0)
	# La scritta, enorme e storta, che sbatte.
	var hit: float = _ease_back(_phase(t, 0.14, 0.2))
	if hit > 0.0:
		var f: Font = SkinDraw.font(TITLE_FONT)
		var center: Vector2 = view * Vector2(0.5, 0.56)
		draw_set_transform(center, deg_to_rad(-8.0), Vector2.ONE * lerpf(2.2, 1.0, hit))
		SkinDraw.text(self, f, Vector2(14.0, 14.0), "FOCUS!", 260, Color(GOLD, hit), 6.0, 0.5)
		SkinDraw.text(self, f, Vector2.ZERO, "FOCUS!", 260, Color(WHITE, hit), 6.0, 0.5, 18, Color(DEEP, hit))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Strisce di velocità.
	for k: int in 22:
		var y: float = view.y * SkinDraw.noise(k * 3.7)
		var len: float = 200.0 + 400.0 * SkinDraw.noise(k * 1.9)
		var x: float = fposmod(SkinDraw.noise(k) * view.x + t * 2600.0, view.x + len) - len
		draw_line(Vector2(x, y), Vector2(x + len, y - len * 0.14), Color(WHITE, 0.5 * (1.0 - _phase(t, 0.55, 0.3))), 3.0)


func draw_list(t: float) -> void:
	var view: Vector2 = size
	_frame(view)
	var rows: Array = data.get("rows", [])
	var origin: Vector2 = Vector2(clampf(data.subject.x + 200.0, 40.0, view.x - PLATE_WIDTH - 120.0), 190.0)
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	# Il nome del mostro, enorme, storto, con l'ombra d'oro.
	var current: Dictionary = _monster(data.current)
	var name_in: float = _ease_back(_phase(t, 0.0, 0.25))
	draw_set_transform(origin + Vector2(10.0, -10.0), deg_to_rad(-6.0), Vector2.ONE * lerpf(1.4, 1.0, name_in))
	var big: String = (current.get("name", "") as String).to_upper()
	SkinDraw.text(self, title, Vector2(6.0, 6.0), big, 92, GOLD, 2.0)
	SkinDraw.text(self, title, Vector2.ZERO, big, 92, WHITE, 2.0, 0.0, 10, DEEP)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Le schede degli altri mostri: carte inclinate in alto a destra.
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var entry: Dictionary = monsters[m]
		var open: bool = m == data.current
		var at: Vector2 = origin + Vector2(PLATE_WIDTH - 40.0 + m * 66.0, -86.0)
		var card: Rect2 = Rect2(at, Vector2(58.0, 76.0))
		draw_set_transform(card.get_center(), deg_to_rad(8.0 - m * 5.0), Vector2.ONE * (1.15 if open else 0.9))
		var local: Rect2 = Rect2(-card.size * 0.5, card.size)
		draw_rect(Rect2(local.position + Vector2(5, 5), local.size), DEEP)
		draw_rect(local, WHITE if open else NAVY)
		draw_rect(local, GOLD if open else Color(WHITE, 0.6), false, 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		SkinDraw.portrait(self, entry.sprite, card.get_center() + Vector2(0.0, 30.0), 64.0, true, entry.faces_right)
		SkinDraw.text(self, title, card.position + Vector2(4.0, 22.0), str(m + 1), 22, GOLD if open else WHITE, 0.0, 0.0, 4, DEEP)
		if entry.queued > 0:
			SkinDraw.text(self, title, card.end + Vector2(-2.0, 2.0), "×%d" % entry.queued, 22, GOLD, 0.0, 1.0, 5, DEEP)
	# Le righe: lastre inclinate in scala; la scelta bianca, grande, sporgente.
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var appear: float = _ease_back(_phase(t, 0.05 + k * 0.05, 0.22))
		var selected: bool = k == data.cursor
		var rect: Rect2 = Rect2(origin + Vector2(k * 22.0 + (1.0 - appear) * 300.0 - (24.0 if selected else 0.0), 40.0 + k * ROW_HEIGHT), Vector2(PLATE_WIDTH + (40.0 if selected else 0.0), ROW_HEIGHT - 12.0))
		_plate(row, rect, selected, title, body, t)
	if data.cursor < rows.size():
		var chosen: Dictionary = rows[data.cursor]
		var y: float = origin.y + 40.0 + rows.size() * ROW_HEIGHT + 10.0
		var info_rect: Rect2 = Rect2(Vector2(origin.x + rows.size() * 22.0, y), Vector2(PLATE_WIDTH, 84.0))
		draw_colored_polygon(SkinDraw.slant_rect(info_rect, SKEW), Color(DEEP, 0.92))
		draw_line(info_rect.position + Vector2(SKEW, 0.0), Vector2(info_rect.end.x + SKEW, info_rect.position.y), GOLD, 3.0)
		SkinDraw.text(self, title, info_rect.position + Vector2(24.0, 34.0), "%s  ·  %d FOCUS" % [(chosen.element as String).to_upper(), int(chosen.cost)], 26, GOLD, 2.0)
		SkinDraw.text(self, body, info_rect.position + Vector2(24.0, 66.0), chosen.info, SkinDraw.fit(body, chosen.info, 21, PLATE_WIDTH - 40.0, 0.0, 14), WHITE)
	_cards(Vector2(view.x - 640.0, view.y - 270.0), t)
	_focus_bar(view)


func draw_aim(t: float) -> void:
	var view: Vector2 = size
	_frame(view)
	var camera: Camera3D = _camera()
	if camera == null or not data.has("aim"):
		draw_list(t)
		return
	var aim: Dictionary = data.aim
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 72)
	for k: int in range(0, reach.size() - 1, 2):
		draw_line(reach[k], reach[k + 1], Color(WHITE, 0.6), 4.0, true)
	var radius: float = maxf(aim.radius, 1.2)
	# Bersaglio a strisce oro e bianche che girano, con il centro pieno.
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius, 48)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius * 0.8, 48)
	var spin: int = int(t * 10.0)
	for k: int in 48:
		var a: int = (k + spin) % 48
		var b: int = (a + 1) % 48
		var stripe: PackedVector2Array = PackedVector2Array([outer[a], outer[b], inner[b], inner[a]])
		draw_colored_polygon(stripe, GOLD if k % 2 == 0 else WHITE)
	draw_colored_polygon(SkinDraw.ground_circle(camera, aim.a, radius * 0.8, 48), Color(aim.color, 0.3))
	var start: Vector2 = camera.unproject_position(Vector3(aim.from.x, 0.02, aim.from.y))
	var target: Vector2 = camera.unproject_position(Vector3(aim.a.x, 0.02, aim.a.y))
	draw_line(start, target, WHITE, 6.0, true)
	draw_line(start, target, DEEP, 2.0, true)
	# La scheda: lastra storta col nome enorme.
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	var rect: Rect2 = Rect2(target + Vector2(100.0, -230.0), Vector2(560.0, 170.0))
	draw_colored_polygon(SkinDraw.slant_rect(Rect2(rect.position + Vector2(10, 10), rect.size), SKEW), DEEP)
	draw_colored_polygon(SkinDraw.slant_rect(rect, SKEW), WHITE)
	draw_set_transform(rect.position + Vector2(30.0, 74.0), deg_to_rad(-4.0), Vector2.ONE)
	SkinDraw.text(self, title, Vector2.ZERO, (aim.technique as String).to_upper(), SkinDraw.fit(title, (aim.technique as String).to_upper(), 64, rect.size.x - 70.0, 2.0), DEEP, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	SkinDraw.text(self, body, rect.position + Vector2(30.0, 116.0), aim.info, SkinDraw.fit(body, aim.info, 22, rect.size.x - 60.0, 0.0, 14), DEEP)
	draw_colored_polygon(SkinDraw.slant_rect(Rect2(rect.position + Vector2(0.0, rect.size.y - 34.0), Vector2(rect.size.x, 34.0)), SKEW * 0.3), NAVY)
	SkinDraw.text(self, body, rect.position + Vector2(30.0, rect.size.y - 9.0), "%s  ·  %d FOCUS  ·  CLIC!" % [(aim.element as String).to_upper(), int(aim.cost)], 22, GOLD, 2.0)
	_focus_bar(view)


func draw_present(t: float) -> void:
	var view: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, view), Color(DEEP, 0.9 * _phase(t, 0.0, 0.1)))
	var queue: Array = data.get("queue", [])
	var count: int = maxi(queue.size(), 1)
	var width: float = (view.x + 300.0) / count
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	for k: int in queue.size():
		var entry: Dictionary = queue[k]
		var hit: float = _ease_back(_phase(t, 0.04 + k * 0.08, 0.2))
		var from_top: float = -1.0 if k % 2 == 0 else 1.0
		var shift: float = (1.0 - hit) * view.y * from_top
		var x0: float = -150.0 + k * width
		var shard: PackedVector2Array = PackedVector2Array([Vector2(x0 + 150.0, shift), Vector2(x0 + width + 150.0, shift), Vector2(x0 + width - 150.0, view.y + shift), Vector2(x0 - 150.0, view.y + shift)])
		draw_colored_polygon(shard, NAVY if k % 2 == 0 else (entry.color as Color).darkened(0.55))
		SkinDraw.halftone(self, Rect2(x0 + 60.0, shift + view.y * 0.55, width * 0.6, view.y * 0.45), 14.0, Color(GOLD, 0.35), 1.0 if k % 2 == 0 else 0.0)
		var mid: float = x0 + width * 0.5
		SkinDraw.portrait(self, entry.sprite, Vector2(mid, view.y * 0.7 + shift), 520.0, k % 2 == 0, entry.faces_right, Color.WHITE, Color(WHITE, 0.6), 0.04)
		draw_line(shard[0], shard[3], GOLD, 6.0)
		draw_set_transform(Vector2(mid, view.y * 0.84 + shift), deg_to_rad(-7.0), Vector2.ONE)
		var name_text: String = (entry.technique as String).to_upper()
		var name_size: int = SkinDraw.fit(title, name_text, 76, width - 120.0, 2.0)
		SkinDraw.text(self, title, Vector2(5.0, 5.0), name_text, name_size, GOLD, 2.0, 0.5)
		SkinDraw.text(self, title, Vector2.ZERO, name_text, name_size, WHITE, 2.0, 0.5, 10, DEEP)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		SkinDraw.text(self, body, Vector2(mid, view.y * 0.84 + 44.0 + shift), (entry.name as String).to_upper(), 28, WHITE, 6.0, 0.5, 6, DEEP)
	var word: float = _ease_back(_phase(t, 0.3, 0.2))
	if word > 0.0:
		draw_set_transform(Vector2(view.x * 0.5, view.y * 0.17), deg_to_rad(-6.0), Vector2.ONE * lerpf(2.0, 1.0, word))
		SkinDraw.text(self, title, Vector2(10.0, 10.0), "ASSALTO!", 150, GOLD, 4.0, 0.5)
		SkinDraw.text(self, title, Vector2.ZERO, "ASSALTO!", 150, WHITE, 4.0, 0.5, 14, DEEP)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Pezzi ---------------------------------------------------------------------

func _frame(view: Vector2) -> void:
	# Bande storte, come tagli di forbice.
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(view.x, 0), Vector2(view.x, 60.0), Vector2(0, 104.0)]), DEEP)
	draw_colored_polygon(PackedVector2Array([Vector2(0, view.y - 60.0), Vector2(view.x, view.y - 104.0), Vector2(view.x, view.y), Vector2(0, view.y)]), DEEP)
	draw_line(Vector2(0, 104.0), Vector2(view.x, 60.0), GOLD, 3.0)
	draw_line(Vector2(0, view.y - 60.0), Vector2(view.x, view.y - 104.0), GOLD, 3.0)


func _plate(row: Dictionary, rect: Rect2, selected: bool, title: Font, body: Font, t: float) -> void:
	var fill: Color = WHITE if selected else (NAVY if row.available else Color(NAVY, 0.55))
	var ink: Color = DEEP if selected else (WHITE if row.available else Color(WHITE, 0.4))
	draw_colored_polygon(SkinDraw.slant_rect(Rect2(rect.position + Vector2(8.0, 8.0), rect.size), SKEW), Color(DEEP, 0.8))
	draw_colored_polygon(SkinDraw.slant_rect(rect, SKEW), fill)
	if selected:
		# Bordo d'oro che pulsa e freccia a lato.
		var outline: PackedVector2Array = SkinDraw.slant_rect(rect.grow(4.0), SKEW)
		outline.append(outline[0])
		draw_polyline(outline, Color(GOLD, 0.75 + 0.25 * sin(t * 8.0)), 4.0)
		var tip: Vector2 = rect.position + Vector2(-34.0, rect.size.y * 0.5)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-22, -16), tip + Vector2(14, 0), tip + Vector2(-22, 16)]), GOLD)
	var key_center: Vector2 = rect.position + Vector2(36.0, rect.size.y * 0.5)
	draw_circle(key_center, 19.0, DEEP if selected else WHITE)
	SkinDraw.text(self, title, key_center + Vector2(0.0, 10.0), row.key, 26, WHITE if selected else DEEP, 0.0, 0.5)
	draw_colored_polygon(PackedVector2Array([key_center + Vector2(30, -8), key_center + Vector2(38, 0), key_center + Vector2(30, 8), key_center + Vector2(22, 0)]), row.color)
	var name_text: String = (row.name as String).to_upper()
	SkinDraw.text(self, title, rect.position + Vector2(76.0, rect.size.y * 0.5 + 15.0), name_text, SkinDraw.fit(title, name_text, 40 if selected else 34, rect.size.x - 230.0, 1.0), ink, 1.0)
	var status: String = "IN CODA" if row.queued else (row.status as String).to_upper()
	SkinDraw.text(self, body, rect.end + Vector2(-SKEW - 16.0, -rect.size.y * 0.5 + 9.0), status, 22, GOLD if row.queued or selected else ink, 1.0, 1.0)


# La coda: carte sbattute sul tavolo, storte, col numero in oro; i posti vuoti
# sono sagome tratteggiate.
func _cards(at: Vector2, t: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	for k: int in places:
		var center: Vector2 = at + Vector2(k * 200.0, 0.0)
		var angle: float = deg_to_rad([-7.0, 4.0, -3.0, 6.0][k % 4])
		var card: Vector2 = Vector2(176.0, 210.0)
		if k < queue.size():
			var entry: Dictionary = queue[k]
			var slam: float = _ease_back(_phase(t, 0.1 + k * 0.06, 0.18))
			draw_set_transform(center, angle, Vector2.ONE * lerpf(1.5, 1.0, slam))
			draw_rect(Rect2(-card * 0.5 + Vector2(8, 8), card), Color(DEEP, 0.85))
			draw_rect(Rect2(-card * 0.5, card), WHITE)
			draw_rect(Rect2(-card * 0.5 + Vector2(8, 8), card - Vector2(16, 16)), (entry.color as Color).darkened(0.5))
			SkinDraw.halftone(self, Rect2(-card * 0.5 + Vector2(8, 8), card - Vector2(16, 16)), 10.0, Color(GOLD, 0.3), 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			SkinDraw.portrait(self, entry.sprite, center + Vector2(0.0, 40.0), 140.0, true, entry.faces_right)
			draw_set_transform(center, angle, Vector2.ONE)
			SkinDraw.text(self, title, Vector2(-card.x * 0.5 + 10.0, -card.y * 0.5 + 48.0), str(k + 1), 54, GOLD, 0.0, 0.0, 8, DEEP)
			var name_text: String = (entry.technique as String).to_upper()
			draw_rect(Rect2(Vector2(-card.x * 0.5, card.y * 0.5 - 52.0), Vector2(card.x, 52.0)), DEEP)
			SkinDraw.text(self, title, Vector2(0.0, card.y * 0.5 - 22.0), name_text, SkinDraw.fit(title, name_text, 30, card.x - 16.0, 1.0), WHITE, 1.0, 0.5)
			SkinDraw.text(self, body, Vector2(0.0, card.y * 0.5 - 4.0), "%s · %d" % [(entry.name as String).to_upper(), int(entry.cost)], 15, GOLD, 1.0, 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_set_transform(center, angle, Vector2.ONE)
			var r: Rect2 = Rect2(-card * 0.5, card)
			for s: int in 12:
				var u0: float = s / 12.0
				draw_line(r.position + Vector2(r.size.x * u0, 0), r.position + Vector2(r.size.x * (u0 + 0.05), 0), Color(WHITE, 0.6), 3.0)
				draw_line(r.position + Vector2(r.size.x * u0, r.size.y), r.position + Vector2(r.size.x * (u0 + 0.05), r.size.y), Color(WHITE, 0.6), 3.0)
			SkinDraw.text(self, title, Vector2(0.0, 20.0), str(k + 1), 64, Color(WHITE, 0.35), 0.0, 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _focus_bar(view: Vector2) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var rect: Rect2 = Rect2(Vector2(view.x * 0.3, view.y - 58.0), Vector2(view.x * 0.4, 26.0))
	draw_colored_polygon(SkinDraw.slant_rect(rect, 10.0), Color(WHITE, 0.2))
	draw_colored_polygon(SkinDraw.slant_rect(Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y)), 10.0), GOLD)
	var title: Font = SkinDraw.font(TITLE_FONT)
	SkinDraw.text(self, title, rect.position + Vector2(-20.0, 24.0), "FOCUS", 34, WHITE, 2.0, 1.0, 6, DEEP)
	SkinDraw.text(self, title, rect.end + Vector2(20.0, -2.0), "%d" % int(data.focus), 34, GOLD, 2.0, 0.0, 6, DEEP)
