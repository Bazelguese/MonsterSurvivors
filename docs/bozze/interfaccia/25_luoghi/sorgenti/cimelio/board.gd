extends HudPiece
# Bozza usa e getta: il patto dove si gioca. Sotto uno strappo nero; sopra resta il campo.
const TEAR := [Vector2(-60,792),Vector2(230,776),Vector2(470,786),Vector2(760,764),Vector2(1010,776),Vector2(1290,752),Vector2(1560,764),Vector2(1980,742)]
var page := 1            # 1 prezzo, 2 chi lasci, 3 mosse
var title := ""
var side := ""
var items: Array = []    # {name, tones, sub, picked, key}
var look := 0
var lines: Array = []    # [testo, colore]
var numbers: Array = []  # [etichetta, prima, dopo]
var foot := ""
var word := ""
var word_tones: EnamelTones = Enamel.CONFIG.off
var enter := 0.0
var shown := false
var flash := 0.0
var flash_color := Color.WHITE
var version := 0
var _word := EnamelWord.new()
var _word_in := 0.0

func _init() -> void:
	super()
	add_child(_word)
	_word.visible = false
	visible = false

func say(text: String, tones: EnamelTones) -> void:
	word = text; word_tones = tones; _word_in = 0.0
	if text != "": _word.say(text, Vector2(1090, 420), 190, tones, -0.05)

func _process(delta: float) -> void:
	enter = move_toward(enter, 1.0 if shown else 0.0, delta / (0.5 if shown else 0.22))
	flash = maxf(flash - delta / 0.45, 0.0)
	_word_in = minf(_word_in + delta / 0.22, 1.0)
	_word.visible = word != ""
	_word.position = Vector2(260.0 * pow(1.0 - _word_in, 3.0), 0); _word.modulate.a = _word_in
	visible = shown or enter > 0.0 or flash > 0.0 or word != ""
	var e := 1.0 - pow(1.0 - enter, 3.0)
	_sheet.position = Vector2(-300.0 * (1.0 - e), 380.0 * (1.0 - e)); _ink.position = _sheet.position
	_sheet.visible = enter > 0.0; _ink.visible = enter > 0.0
	queue_redraw()
	super(delta)

func _signature() -> String: return "%d %d %d" % [page, look, version]

func _draw() -> void:
	var e := 1.0 - pow(1.0 - enter, 3.0)
	if flash > 0.0: draw_rect(Rect2(0,0,1920,1080), Color(flash_color, 0.3 * flash))
	if e < 0.03: return
	var h := 84.0 * e
	var black := Color(0.02,0.018,0.03)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-10),Vector2(1930,-10),Vector2(1930,h-12),Vector2(980,h+4),Vector2(-10,h+12)]), black)
	var low := 340.0 * (1.0 - e)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,800+low),Vector2(1930,770+low),Vector2(1930,1090+low),Vector2(-10,1090+low)]), black)
	Enamel.write(self, Vector2(54, 68 - 90.0 * (1.0 - e)), title, 60, Enamel.CONFIG.paper)
	if side != "": Enamel.write(self, Vector2(1866, 56 - 90.0 * (1.0 - e)), side, 28, ChoiceSlab.DIM, 1.0)

func _wide(k: int) -> float:
	var n := items.size()
	var more := 0.85 if n > 4 else 0.0
	return ((1920.0 - 68.0 + 20.0) / (n + more)) * (1.0 + (more if k == look else 0.0)) - 20.0
func _at(k: int) -> Vector2:
	var x := 34.0
	for q in k: x += _wide(q) + 20.0
	return Vector2(x, 716 - 8.0 * k * 4.0 / maxf(items.size(), 1) - (22.0 if k == look else 0.0))

func _carve() -> void:
	var c := Enamel.CONFIG
	for by in [0.0, 12.0]:
		for k in TEAR.size() - 1:
			var a: Vector2 = TEAR[k] + Vector2(0, by); var b: Vector2 = TEAR[k + 1] + Vector2(0, by)
			_sheet.flat(PackedVector2Array([a, b, Vector2(b.x + 1, 1500), Vector2(a.x, 1500)]), c.paper if by == 0.0 else c.ink)
	for k in items.size():
		var on := k == look
		var at := _at(k); var area := Vector2(_wide(k) - 34.0, 96)
		var t: EnamelTones = items[k].tones
		if on: _sheet.flat(Enamel.blade(at + Vector2(-12, -10), area + Vector2(26, 20), -0.016, 52.0, 24.0), c.paper)
		_sheet.plate(Enamel.blade(at, area, -0.016, 44.0, 20.0), t if on else Enamel.dimmed(t), 9.0, at, at + Vector2(area.x, 0), 88.0, EnamelSheet.FULL, 0.0, null, null, true)
		if items[k].get("picked", false): _sheet.gem(at + Vector2(area.x - 30, 2), 17.0, c.charge, 1.0, 5.0)
	if page == 3:
		var at := Vector2(1330, 984)
		_sheet.plate(Enamel.blade(at, Vector2(546, 78), 0.0, 26.0, 12.0), c.charge, 9.0, at, at + Vector2(546, 0), 72.0, EnamelSheet.FULL, 0.0, null, null, true)

func _write() -> void:
	var c := Enamel.CONFIG
	for k in items.size():
		var on := k == look
		var at := _at(k) + Vector2(38, 66)
		var ink := c.paper if on else Color(0.78, 0.76, 0.74)
		Enamel.write(_ink, at, items[k].key, 40, c.bright if on else ChoiceSlab.DIM, 0.0, -0.016)
		Enamel.write(_ink, at + Vector2(38, 0), items[k].name, Enamel.fit(items[k].name, 54, _wide(k) - 142.0), ink, 0.0, -0.016)
	var y := 884.0
	for r: Array in lines:
		for piece in str(r[0]).split("\n", false):
			for row in Enamel.wrapped(piece, 38 if r[1] == Enamel.CONFIG.paper else 32, 1780.0): Enamel.write(_ink, Vector2(64, y), row, 38 if r[1] == Enamel.CONFIG.paper else 32, r[1], 0.0, 0.0, false); y += 50.0
	y = 886.0
	for r: Array in numbers:
		Enamel.write(_ink, Vector2(1270, y), r[0], 28, ChoiceSlab.DIM, 0.0, 0.0, false)
		if r[1] != "":
			Enamel.write(_ink, Vector2(1690, y + 4), r[1], 46, c.paper, 1.0)
			_ink.draw_colored_polygon(PackedVector2Array([Vector2(1712, y - 24), Vector2(1740, y - 10), Vector2(1712, y + 4)]), c.paper)
		Enamel.write(_ink, Vector2(1866, y + 10), r[2], 68 if page < 3 else 50, c.bright if page < 3 else c.paper, 1.0); y += 50.0 if page == 3 else 66.0
	if foot != "":
		if page == 3: Enamel.write(_ink, Vector2(1603, 1037), foot, 46, c.paper, 0.5)
		else: Enamel.write(_ink, Vector2(1866, 1046), foot, 28, ChoiceSlab.DIM, 1.0, 0.0, false)
