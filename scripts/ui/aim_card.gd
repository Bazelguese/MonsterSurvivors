class_name AimCard
extends HudPiece
## Mentre si mira, sotto la coda: la mossa che si sta mirando, in grande e col bordo bianco, quanti ne prende (il
## numero che conta, giallo), e sotto cosa succederebbe (smalto, passo S3). Righe e colori li decide AimPreview.
## Solo disegno e misure. Tempo reale.

const LEFT: float = 1436.0
const RIGHT: float = 1890.0
const TOP: float = 420.0
const BOTTOM: float = 96.0
const TALL: float = 84.0
const NAME_SIZE: int = 60
const COST: float = 34.0
const PAD: Vector2 = Vector2(26.0, 18.0)
## Una riga grande così comincia con un numero, che si disegna a parte.
const HEAD: int = 44
const NUMBER: int = 92
const HEAD_TALL: float = 86.0
const LINE_GAP: float = 6.0
const SLIDE: float = 160.0

var _name: String = ""
var _tones: EnamelTones = Enamel.CONFIG.off
var _cost: int = -1
var _lines: Array = []  # [testo, grandezza, colore]


## lines vuoto = non si mira.
func show_aim(called: String, tones: EnamelTones, lines: Array) -> void:
	_name = called
	_tones = tones
	_lines = lines
	visible = not lines.is_empty()


func set_open(share: float) -> void:
	position.x = SLIDE * pow(1.0 - clampf(share, 0.0, 1.0), 3.0)
	modulate.a = clampf(share * 2.0, 0.0, 1.0)


## Le righe com'escono, mandate a capo: [testo, grandezza, colore].
func rows() -> Array:
	var out: Array = []
	for line: Array in _lines:
		if line[1] >= HEAD:
			out.append(line)
			continue
		for row: String in Enamel.wrapped(line[0], line[1], RIGHT - LEFT - PAD.x):
			out.append([row, line[1], line[2]])
	return out


func _rows_height() -> float:
	var tall: float = PAD.y * 2.0
	for row: Array in rows():
		tall += HEAD_TALL if row[1] >= HEAD else row[1] + LINE_GAP
	return tall


func _top() -> float:
	return minf(TOP, size.y - BOTTOM - TALL - 22.0 - _rows_height())


func frame() -> Rect2:
	return Rect2(LEFT - 26.0, _top() - 24.0, 1920.0 - LEFT + 26.0, TALL + 46.0 + _rows_height()) if visible else Rect2()


func _signature() -> String:
	return "%s %d %s %s" % [_name, _tones.get_instance_id(), size, _lines]


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var top: float = _top()
	var under: float = top + TALL + 14.0
	var low: float = under + _rows_height()
	_sheet.flat(PackedVector2Array([Vector2(LEFT - 6.0, under), Vector2(1930.0, under - 8.0), Vector2(1930.0, low), Vector2(LEFT + 60.0, low + 8.0), Vector2(LEFT + 4.0, low - 20.0)]), colors.ink)
	_sheet.flat(PackedVector2Array([Vector2(LEFT - 26.0, top - 6.0), Vector2(LEFT + 210.0, top - 22.0), Vector2(1930.0, top - 16.0), Vector2(1930.0, top + TALL + 14.0), Vector2(LEFT + 160.0, top + TALL + 22.0), Vector2(LEFT - 14.0, top + TALL + 13.0)]), colors.paper)
	_sheet.flat(PackedVector2Array([Vector2(LEFT - 16.0, top + 2.0), Vector2(LEFT + 210.0, top - 12.0), Vector2(1930.0, top - 6.0), Vector2(1930.0, top + TALL + 4.0), Vector2(LEFT + 160.0, top + TALL + 12.0), Vector2(LEFT - 5.0, top + TALL + 4.0)]), colors.ink)
	_sheet.plate(Enamel.blade(Vector2(LEFT, top + 3.0), Vector2(1960.0 - LEFT, TALL - 6.0), 0.0, 0.0, 6.0), _tones, 9.0, Vector2(LEFT, top), Vector2(1930.0, top), TALL, EnamelSheet.FULL, 0.0, null, null, false)


func _write() -> void:
	var top: float = _top()
	var name_size: int = Enamel.fit(_name, NAME_SIZE, RIGHT - LEFT - 34.0)
	Enamel.write(_ink, Vector2(LEFT + 26.0, top + TALL * 0.5 + name_size * 0.3), _name, name_size, Enamel.CONFIG.paper)
	var y: float = top + TALL + 14.0 + PAD.y
	for row: Array in rows():
		if row[1] < HEAD:
			y += row[1] + LINE_GAP
			Enamel.write(_ink, Vector2(LEFT + PAD.x, y - LINE_GAP - row[1] * 0.12), row[0], row[1], row[2])
			continue
		y += HEAD_TALL
		var words: PackedStringArray = (row[0] as String).split(" ", true, 1)
		Enamel.write(_ink, Vector2(LEFT + PAD.x, y - 14.0), words[0], NUMBER, Enamel.CONFIG.bright, 0.0, -0.03)
		if words.size() > 1:
			Enamel.write(_ink, Vector2(LEFT + PAD.x + Enamel.wide(words[0], NUMBER) + 14.0, y - 16.0), words[1], row[1], row[2], 0.0, -0.03)
