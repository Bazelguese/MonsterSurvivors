class_name LearnBoard
extends HudPiece
## La mossa da imparare (smalto, passo S4): i raggi dell'elemento a tutto schermo, e a sinistra un grande
## strappo nero. Pagina 1: la mossa nuova, una lama gigante che esce dallo strappo coi suoi numeri, cosa fa,
## le mosse che il mostro ha adesso. Pagina 2: la domanda, e cosa succede a chi lascia il posto; le mosse le
## disegna ChoiceList. Solo disegno: i testi li prepara LearnMoveScreen. Tempo reale.

const RAYS_FROM: Vector2 = Vector2(1480.0, 470.0)
const REACH: float = 520.0
## Sopra le carte e l'evoluzione lo sfondo si ferma qui (dal fondo) e sotto resta accesa la squadra.
const CUT_ABOVE: float = 116.0
## Lo strappo nero, dall'alto in basso: il suo bordo destro.
const TEAR: PackedVector2Array = [Vector2(1010, 0), Vector2(1062, 210), Vector2(1020, 420), Vector2(1112, 640), Vector2(1064, 860), Vector2(1100, 1080)]
const TEAR_RIM: float = 14.0
const LEFT: float = 58.0
const ROOM: float = 930.0
const TITLE_AT: Vector2 = Vector2(64.0, 104.0)
const TITLE: int = 76
## Nella pagina 2 il titolo sta più in alto, e sotto ha una riga.
const TITLE_UP: float = 22.0
const HINT_DOWN: float = 40.0
## La lama della mossa nuova.
const BLADE_AT: Vector2 = Vector2(-40.0, 160.0)
const BLADE: Vector2 = Vector2(1240.0, 152.0)
const BLADE_TURN: float = -0.022
const NAME: int = 132
const NAME_ROOM: float = 705.0
const NUMBERS: float = 330.0
const LINE: int = 28
const LINE_STEP: float = 35.0
const LINES_AT: float = 362.0
## Le mosse che ha.
const OWNED_AT: float = 628.0
const OWNED_STEP: float = 42.0
const OWNED_NAME: int = 40
const OWNED_NUMBER: int = 28
const SIGN: float = 9.0
## Sotto al nome del mostro, a destra: quante mosse restano da decidere, o cosa si perde.
const SIDE_AT: Vector2 = Vector2(1236.0, 850.0)
const SIDE_ROOM: float = 610.0
const SIDE_SIZE: int = 26
const SIDE_STEP: float = 30.0


## Una mossa che il mostro ha adesso.
class Owned:
	var name: String = ""
	var is_signature: bool = false
	var tones: EnamelTones = Enamel.CONFIG.off
	var numbers: PackedStringArray = PackedStringArray()
	var trains: String = ""


var tones: EnamelTones = Enamel.CONFIG.off
## Vero: si ferma sopra la squadra.
var is_cut: bool = false

var _is_offer: bool = true
var _title: String = ""
var _hint: String = ""
var _facts: ChoiceFacts
var _blade_tones: EnamelTones = Enamel.CONFIG.off
var _owned: Array[Owned] = []
var _free: int = 0
var _side: Array[Array] = []  # [testo, colore]
var _version: int = 0
var _enter: float = 1.0


func _init() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP


## Pagina 1. title = "Scintillo può imparare"; side = quante mosse restano da decidere ("" = nessuna).
func show_offer(title: String, facts: ChoiceFacts, blade_tones: EnamelTones, owned: Array[Owned], free: int, side: String, restart: bool) -> void:
	_is_offer = true
	_title = title
	_facts = facts
	_blade_tones = blade_tones
	_owned = owned
	_free = free
	_side.clear()
	if side != "":
		_side.append([side, Enamel.CONFIG.bright])
	_version += 1
	if restart:
		_enter = 0.0


## Pagina 2: la domanda, chi entra, il carattere di chi entra e cosa perde chi lascia.
func show_replace(title: String, hint: String, character: String, warning: String) -> void:
	_is_offer = false
	_title = title
	_hint = hint
	_side.clear()
	if character != "":
		_side.append([character, tones.tones[4]])
	_side.append([warning, Enamel.CONFIG.paper])
	_version += 1


func _process(delta: float) -> void:
	if _enter < 1.0:
		_enter = minf(_enter + delta / 0.22, 1.0)
		# La lama arriva da sinistra, insieme a tutto lo strappo.
		_ink.position.x = -460.0 * pow(1.0 - _enter, 3.0)
		_sheet.position.x = _ink.position.x
	super(delta)


func _signature() -> String:
	return "%d %s %s" % [_version, is_cut, size]


## Le scritte sotto la lama, a capo: [testo, colore]. Anche per le prove.
func lines() -> Array[Array]:
	var out: Array[Array] = []
	if not _is_offer or _facts == null:
		return out
	var notes: PackedStringArray = ChoiceSlab.split_notes(_facts.duel)
	for one: Array in [[ChoiceRibbon.sentence_case(_facts.tag), ChoiceSlab.DIM], [_facts.sentence, Enamel.CONFIG.paper], [notes[0], _blade_tones.tones[4]], [notes[1], Enamel.CONFIG.bright]]:
		for piece: String in str(one[0]).split("\n", false):
			for row: String in Enamel.wrapped(piece, LINE, ROOM):
				out.append([row, one[1]])
	return out


## Tutte le scritte della pagina: [testo, grandezza, dove comincia, colore]. Le usa il disegno e le leggono
## le prove. Il titolo e la mossa nuova sono a parte (_write).
func texts() -> Array[Array]:
	var out: Array[Array] = []
	var colors: EnamelConfig = Enamel.CONFIG
	if _is_offer:
		var rows: Array[Array] = lines()
		for k: int in rows.size():
			out.append([rows[k][0], LINE, Vector2(LEFT + 6.0, LINES_AT + LINE_STEP * k), rows[k][1]])
		out.append(["Le mosse che ha adesso", LINE, Vector2(LEFT + 6.0, OWNED_AT), ChoiceSlab.DIM])
		for k: int in _owned.size() + _free:
			var at: Vector2 = Vector2(LEFT + 40.0, OWNED_AT + OWNED_STEP * (k + 1) + 4.0)
			if k >= _owned.size():
				out.append(["posto libero", OWNED_NAME - 6, at, ChoiceSlab.DIM])
				continue
			var one: Owned = _owned[k]
			var words: PackedStringArray = one.numbers.duplicate()
			if one.trains != "":
				words.append(one.trains)
			var said: String = "  ·  ".join(words)
			var name_size: int = Enamel.fit(one.name, OWNED_NAME, 340.0)
			out.append([one.name, name_size, at, colors.paper])
			out.append([said, Enamel.fit(said, OWNED_NUMBER, ROOM - 390.0), at + Vector2(360.0, -2.0), one.tones.tones[4]])
	else:
		out.append([_hint, Enamel.fit(_hint, LINE, ROOM), Vector2(LEFT + 6.0, title_at().y + HINT_DOWN), tones.tones[4]])
	var y: float = SIDE_AT.y
	for one: Array in _side:
		for row: String in Enamel.wrapped(one[0], SIDE_SIZE, SIDE_ROOM):
			out.append([row, SIDE_SIZE, Vector2(SIDE_AT.x, y), one[1]])
			y += SIDE_STEP
	return out


## Il titolo e la mossa nuova, com'è scritta: per le prove.
func title() -> String:
	return _title


func title_at() -> Vector2:
	return TITLE_AT if _is_offer else TITLE_AT - Vector2(0.0, TITLE_UP)


func title_size() -> int:
	return Enamel.fit(_title, TITLE, ROOM - 8.0)


func name_size() -> int:
	return Enamel.fit(_facts.title, NAME, NAME_ROOM) if _facts != null else 0


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var low: float = size.y - CUT_ABOVE if is_cut else size.y + 40.0
	var far: float = 500.0  # quanto continua a sinistra, per quando entra
	var rim: PackedVector2Array = PackedVector2Array([Vector2(-far, -20.0)])
	var hole: PackedVector2Array = PackedVector2Array([Vector2(-far, -20.0)])
	for point: Vector2 in TEAR:
		var spot: Vector2 = Vector2(point.x, minf(point.y, low) if point.y > 0.0 else -20.0)
		if point.y > low and rim[-1].y >= low:
			continue
		rim.append(spot + Vector2(TEAR_RIM, 0.0))
		hole.append(spot)
	rim.append(Vector2(-far, low))
	hole.append(Vector2(-far, low - (TEAR_RIM if is_cut else 0.0)))
	if is_cut:
		hole[-2].y -= TEAR_RIM
	_sheet.rays(PackedVector2Array([Vector2(-60.0, -60.0), Vector2(size.x + 560.0, -60.0), Vector2(size.x + 560.0, low - 14.0 if is_cut else low + 40.0), Vector2(-60.0, low + (6.0 if is_cut else 40.0))]), tones, RAYS_FROM, 0.1, REACH, 12.0)
	_sheet.flat(rim, colors.paper)
	_sheet.flat(hole, colors.ink)
	EnamelLetters.carve_initial(_sheet, title_at(), _title, title_size())
	if _is_offer:
		_carve_blade()
		for k: int in _owned.size():
			if _owned[k].is_signature:
				_sheet.gem(Vector2(LEFT + 20.0, OWNED_AT + OWNED_STEP * (k + 1) - 8.0), SIGN, colors.charge, 1.0, 4.0)
	if not _side.is_empty():
		var rows: int = 0
		var wide: float = 0.0
		for one: Array in _side:
			for row: String in Enamel.wrapped(one[0], SIDE_SIZE, SIDE_ROOM):
				rows += 1
				wide = maxf(wide, Enamel.wide(row, SIDE_SIZE))
		var a: Vector2 = SIDE_AT + Vector2(-34.0, -34.0)
		var b: Vector2 = SIDE_AT + Vector2(wide + 34.0, SIDE_STEP * (rows - 1) + 20.0)
		_sheet.flat(PackedVector2Array([a, Vector2(b.x + 12.0, a.y - 8.0), b, Vector2(a.x + 14.0, b.y + 8.0)]), colors.ink)


func _carve_blade() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var paper: PackedVector2Array = Enamel.blade(BLADE_AT + Vector2(-20.0, -18.0), BLADE + Vector2(66.0, 36.0), BLADE_TURN, 88.0, 0.0)
	_sheet.flat(Enamel.shifted(paper, Vector2(10.0, 14.0)), colors.shadow)
	_sheet.flat(paper, colors.paper)
	_sheet.flat(Enamel.blade(BLADE_AT + Vector2(-20.0, -7.0), BLADE + Vector2(38.0, 14.0), BLADE_TURN, 80.0, 0.0), colors.ink)
	_sheet.plate(Enamel.blade(BLADE_AT, BLADE, BLADE_TURN, 76.0, 0.0), _blade_tones, 12.0, BLADE_AT, BLADE_AT + Vector2(BLADE.x, 0.0).rotated(BLADE_TURN), BLADE.y - 8.0, EnamelSheet.FULL, 0.0, null, null, false)
	if not _facts.rows.is_empty():
		var at: Vector2 = _numbers_at()
		_sheet.flat(Enamel.turned(PackedVector2Array([at + Vector2(14.0, 0.0), at + Vector2(NUMBERS + 8.0, 0.0), at + Vector2(NUMBERS - 30.0, BLADE.y - 26.0), at + Vector2(-6.0, BLADE.y - 26.0)]), at, BLADE_TURN), colors.ink)


func _numbers_at() -> Vector2:
	return BLADE_AT + Vector2(BLADE.x - NUMBERS - 62.0, 13.0).rotated(BLADE_TURN)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	EnamelLetters.write_initial(_ink, title_at(), _title, title_size())
	if _is_offer and _facts != null:
		var big: int = name_size()
		Enamel.write(_ink, BLADE_AT + Vector2(LEFT + 50.0, BLADE.y * 0.5 + big * 0.3).rotated(BLADE_TURN), _facts.title, big, colors.paper, 0.0, BLADE_TURN)
		var rows: int = _facts.rows.size()
		for k: int in rows:
			var row: PackedStringArray = _facts.rows[k]
			var number: int = 56 if rows > 1 else 80
			var y: float = (BLADE.y - 26.0) * (k + 0.5) / rows + number * 0.32
			var right: Vector2 = _numbers_at() + Vector2(NUMBERS - 44.0 - 12.0 * k, y).rotated(BLADE_TURN)
			Enamel.write(_ink, right, row[2], number, colors.paper, 1.0, BLADE_TURN)
			var label: String = row[0].to_lower()
			Enamel.write(_ink, _numbers_at() + Vector2(24.0, y - number * 0.04).rotated(BLADE_TURN), label, Enamel.fit(label, LINE, NUMBERS - 86.0 - Enamel.wide(row[2], number)), ChoiceSlab.DIM, 0.0, BLADE_TURN)
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3], 0.0, 0.0, false)
