extends HudPiece
# Bozza usa e getta: la schermata della mossa da imparare. In basso uno strappo nero largo quanto lo schermo.
const TEAR := [Vector2(-60,792),Vector2(230,776),Vector2(470,786),Vector2(760,764),Vector2(1010,776),Vector2(1290,752),Vector2(1560,764),Vector2(1980,742)]
const BLADE_AT := Vector2(-40.0, 676.0)
const BLADE := Vector2(1190.0, 136.0)
const TURN := -0.024
var page := 1
var who := ""
var left := ""
var facts: ChoiceFacts
var tones: EnamelTones = Enamel.CONFIG.off
var owned: Array = []     # [nome, numeri, toni, firma]
var places := 0
var look := 0
var can := [true, true, true]
var titles := ["Impara", "Sostituisci", "Rifiuta"]
var notes := []
var old: ChoiceFacts      # pagina 2: la mossa guardata
var compare: Array = []   # [etichetta, prima, dopo]
var enter := 0.0
var shown := false
var flash := 0.0
var version := 0

func _init() -> void:
	super()
	visible = false

func _process(delta: float) -> void:
	enter = move_toward(enter, 1.0 if shown else 0.0, delta / (0.5 if shown else 0.22))
	flash = maxf(flash - delta / 0.45, 0.0)
	visible = shown or enter > 0.0 or flash > 0.0
	var e := 1.0 - pow(1.0 - enter, 3.0)
	_sheet.position = Vector2(-700.0 * (1.0 - e), 330.0 * (1.0 - e)); _ink.position = _sheet.position
	queue_redraw()
	super(delta)

func _signature() -> String: return "%d %d %d" % [page, look, version]

func _draw() -> void:
	var e := 1.0 - pow(1.0 - enter, 3.0)
	if e < 0.03: return
	var h := 84.0 * e
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-10),Vector2(1930,-10),Vector2(1930,h-12),Vector2(980,h+4),Vector2(-10,h+12)]), Color(0.02,0.018,0.03))
	var low := 340.0 * (1.0 - e)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,800+low),Vector2(1930,770+low),Vector2(1930,1090+low),Vector2(-10,1090+low)]), Color(0.02,0.018,0.03))
	if flash > 0.0: draw_rect(Rect2(0,0,1920,1080), Color(tones.tones[3], 0.26 * flash))
	Enamel.write(self, Vector2(54, 68 - 90.0 * (1.0 - e)), who, 60, Enamel.CONFIG.paper)
	if left != "": Enamel.write(self, Vector2(1866, 56 - 90.0 * (1.0 - e)), left, 28, ChoiceSlab.DIM, 1.0)

func _carve() -> void:
	if facts == null: return
	var c := Enamel.CONFIG
	for k in TEAR.size() - 1:
		var a: Vector2 = TEAR[k]; var b: Vector2 = TEAR[k + 1]
		_sheet.flat(PackedVector2Array([a, b, Vector2(b.x + 1, 1500), Vector2(a.x, 1500)]), c.paper)
	for k in TEAR.size() - 1:
		var a: Vector2 = TEAR[k] + Vector2(0, 12); var b: Vector2 = TEAR[k + 1] + Vector2(0, 12)
		_sheet.flat(PackedVector2Array([a, b, Vector2(b.x + 1, 1500), Vector2(a.x, 1500)]), c.ink)
	if page == 1:
		_blade()
		for k in owned.size():
			if owned[k][3]: _sheet.gem(Vector2(1256, 868 + 40.0 * k - 8), 9.0, c.charge, 1.0, 4.0)
		for k in 3:
			var at := _choice_at(k)
			var on: bool = k == look
			var t: EnamelTones = tones if can[k] else c.off
			if k == 2: t = c.iron
			_sheet.plate(Enamel.blade(at, Vector2(208, 66), 0.0, 22.0, 10.0), t if on else Enamel.dimmed(t), 9.0 if on else 5.0, at, at + Vector2(208, 0), 60.0, EnamelSheet.FULL, 0.0, null, null, on)
	else:
		for k in owned.size():
			var on := k == look
			var at := _slot_at(k)
			var t: EnamelTones = owned[k][2]
			if on: _sheet.flat(Enamel.blade(at + Vector2(-12, -10), Vector2(454, 114), -0.02, 52.0, 24.0), c.paper)
			_sheet.plate(Enamel.blade(at, Vector2(428, 94), -0.02, 44.0, 20.0), t if on else Enamel.dimmed(t), 9.0, at, at + Vector2(428, 0), 86.0, EnamelSheet.FULL, 0.0, null, null, true)

func _blade() -> void:
	var c := Enamel.CONFIG
	var paper := Enamel.blade(BLADE_AT + Vector2(-20, -17), BLADE + Vector2(64, 34), TURN, 84.0, 0.0)
	_sheet.flat(Enamel.shifted(paper, Vector2(10, 14)), c.shadow)
	_sheet.flat(paper, c.paper)
	_sheet.flat(Enamel.blade(BLADE_AT + Vector2(-20, -7), BLADE + Vector2(37, 14), TURN, 76.0, 0.0), c.ink)
	_sheet.plate(Enamel.blade(BLADE_AT, BLADE, TURN, 72.0, 0.0), tones, 12.0, BLADE_AT, BLADE_AT + Vector2(BLADE.x, 0).rotated(TURN), BLADE.y - 8.0, EnamelSheet.FULL, 0.0, null, null, false)
	var at := _numbers_at()
	_sheet.flat(Enamel.turned(PackedVector2Array([at + Vector2(14, 0), at + Vector2(328, 0), at + Vector2(292, BLADE.y - 26), at + Vector2(-6, BLADE.y - 26)]), at, TURN), c.ink)

func _numbers_at() -> Vector2: return BLADE_AT + Vector2(BLADE.x - 392.0, 13).rotated(TURN)
func _choice_at(k: int) -> Vector2: return Vector2(1236 + 216.0 * k, 1000 - 4)
func _slot_at(k: int) -> Vector2: return Vector2(34 + 464.0 * k, 712 - 8.0 * k - (20.0 if k == look else 0.0))

func _rows(f: ChoiceFacts, room: float, t: EnamelTones) -> Array:
	var out := []
	var n := ChoiceSlab.split_notes(f.duel)
	for one: Array in [[ChoiceRibbon.sentence_case(f.tag), ChoiceSlab.DIM], [f.sentence, Enamel.CONFIG.paper], [n[0], t.tones[4]], [n[1], Enamel.CONFIG.bright]]:
		for piece in str(one[0]).split("\n", false):
			for row in Enamel.wrapped(piece, 29, room): out.append([row, one[1]])
	return out

func _write() -> void:
	if facts == null: return
	var c := Enamel.CONFIG
	if page == 1:
		var big := Enamel.fit(facts.title, 124, 690.0)
		Enamel.write(_ink, BLADE_AT + Vector2(100, BLADE.y * 0.5 + big * 0.3).rotated(TURN), facts.title, big, c.paper, 0.0, TURN)
		var n := facts.rows.size()
		for k in n:
			var row: PackedStringArray = facts.rows[k]
			var px := 52 if n > 1 else 76
			var y := (BLADE.y - 26.0) * (k + 0.5) / n + px * 0.32
			Enamel.write(_ink, _numbers_at() + Vector2(284 - 12.0 * k, y).rotated(TURN), row[2], px, c.paper, 1.0, TURN)
			Enamel.write(_ink, _numbers_at() + Vector2(24, y - 2).rotated(TURN), row[0].to_lower(), 27, ChoiceSlab.DIM, 0.0, TURN)
		var y2 := 866.0
		for r: Array in _rows(facts, 1080.0, tones):
			Enamel.write(_ink, Vector2(64, y2), r[0], 29, r[1], 0.0, 0.0, false); y2 += 36.0
		Enamel.write(_ink, Vector2(1240, 824), "Le mosse che ha adesso", 27, ChoiceSlab.DIM, 0.0, 0.0, false)
		for k in owned.size() + places:
			var at := Vector2(1276, 868 + 40.0 * k)
			if k >= owned.size():
				if k < 4: Enamel.write(_ink, at, "posto libero", 30, ChoiceSlab.DIM, 0.0, 0.0, false)
				continue
			Enamel.write(_ink, at, owned[k][0], Enamel.fit(owned[k][0], 36, 290.0), c.paper, 0.0, 0.0, false)
			Enamel.write(_ink, at + Vector2(600, -1), owned[k][1], Enamel.fit(owned[k][1], 26, 290.0), owned[k][2].tones[4], 1.0, 0.0, false)
		for k in 3:
			var at := _choice_at(k) + Vector2(22, 44)
			var ink := c.paper if can[k] else ChoiceSlab.DIM
			Enamel.write(_ink, at, "%d" % (k + 1), 40, c.bright if k == look else ink)
			Enamel.write(_ink, at + Vector2(30, 0), titles[k], Enamel.fit(titles[k], 36, 126.0), ink)
	else:
		for k in owned.size():
			var at := _slot_at(k) + Vector2(40, 64)
			Enamel.write(_ink, at, "%d" % (k + 1), 40, c.bright if k == look else ChoiceSlab.DIM, 0.0, -0.02)
			Enamel.write(_ink, at + Vector2(36, 0), owned[k][0], Enamel.fit(owned[k][0], 54, 310.0), c.paper if k == look else ChoiceSlab.DIM, 0.0, -0.02)
		if old == null: return
		var y3 := 866.0
		for r: Array in _rows(old, 1080.0, owned[look][2]):
			Enamel.write(_ink, Vector2(64, y3), r[0], 29, r[1], 0.0, 0.0, false); y3 += 36.0
		var y4 := 872.0
		for r: Array in compare:
			Enamel.write(_ink, Vector2(1240, y4), r[0].to_lower(), 28, ChoiceSlab.DIM, 0.0, 0.0, false)
			Enamel.write(_ink, Vector2(1560, y4 + 4), r[1], 46, c.paper, 1.0)
			_ink.draw_colored_polygon(PackedVector2Array([Vector2(1590, y4 - 24), Vector2(1618, y4 - 10), Vector2(1590, y4 + 4)]), c.paper)
			Enamel.write(_ink, Vector2(1860, y4 + 8), r[2], 60, c.bright, 1.0); y4 += 62.0
		for row in Enamel.wrapped("Chi lascia perde ricarica e potenziamenti.", 26, 620.0):
			Enamel.write(_ink, Vector2(1240, y4 + 6), row, 26, ChoiceSlab.DIM, 0.0, 0.0, false); y4 += 31.0
