class_name LearnBoard
extends EnamelBoard
## La mossa da imparare, com'è scritta: sotto, uno strappo nero largo quanto lo schermo; sopra resta il campo, dove
## il mostro la prova (MoveTrial). Pagina 1: la lama col nome e i numeri, cosa fa, le mosse che ha, tre scelte.
## Pagina 2: le mosse che ha come quattro lame; di quella guardata cosa fa, i numeri prima e dopo, cosa si perde.
## Solo disegno: i testi li prepara LearnMoveScreen. Senza il campo (is_filmed spento) dietro ci sono i raggi del suo
## elemento. Tempo reale.

const VIEW: Vector2 = Vector2(1920.0, 1080.0)
const TEAR: PackedVector2Array = [Vector2(-60, 792), Vector2(230, 776), Vector2(470, 786), Vector2(760, 764), Vector2(1010, 776), Vector2(1290, 752), Vector2(1560, 764), Vector2(1980, 742)]
const TEAR_RIM: float = 12.0
## La banda in alto: fin dove scende, e le scritte.
const BAND: float = 84.0
const TITLE_AT: Vector2 = Vector2(54.0, 68.0)
const TITLE: int = 60
const TITLE_ROOM: float = 1180.0
const SIDE_AT: Vector2 = Vector2(1866.0, 56.0)
const SIDE: int = 28
## La lama della mossa nuova, e il tassello nero coi numeri.
const BLADE_AT: Vector2 = Vector2(-40.0, 676.0)
const BLADE: Vector2 = Vector2(1190.0, 136.0)
const BLADE_TURN: float = -0.024
const NAME: int = 124
const NAME_ROOM: float = 690.0
const NUMBERS_FROM: float = 392.0
## A sinistra cosa fa; a destra le mosse che ha, o il confronto.
const LINES_AT: Vector2 = Vector2(64.0, 866.0)
const LINES_ROOM: float = 1090.0
const LINES_END: float = 1066.0
const LINE_SIZES: PackedInt32Array = [29, 28, 27, 26, 25, 24]
const RIGHT: float = 1240.0
const RIGHT_END: float = 1876.0
const OWNED_AT: float = 824.0
const OWNED_STEP: float = 39.0
const OWNED_NAME: int = 36
const OWNED_NUMBER: int = 26
const SIGN: float = 9.0
const CHOICE_AT: Vector2 = Vector2(1236.0, 1004.0)
const CHOICE: Vector2 = Vector2(208.0, 64.0)
const CHOICE_STEP: float = 216.0
const CHOICES: PackedStringArray = ["Impara", "Sostituisci", "Rifiuta"]
## Pagina 2: le lame delle mosse che ha.
const SLOT_AT: Vector2 = Vector2(34.0, 712.0)
const SLOT: Vector2 = Vector2(428.0, 94.0)
const SLOT_STEP: Vector2 = Vector2(464.0, -8.0)
const SLOT_TURN: float = -0.02
const SLOT_UP: float = 20.0
const COMPARE_AT: float = 868.0
const COMPARE_STEP: float = 54.0
const LEAVE_SECONDS: float = 0.22
const FLASH_SECONDS: float = 0.45
const FLASH: float = 0.26
const RAYS_FROM: Vector2 = Vector2(960.0, 420.0)


## Una mossa che il mostro ha adesso.
class Owned:
	var name: String = ""
	var is_signature: bool = false
	var tones: EnamelTones = Enamel.CONFIG.off
	var numbers: PackedStringArray = PackedStringArray()
	## Può lasciare il posto.
	var leaves: bool = true
	## Pagina 2: cosa fa, i numeri [etichetta, prima, dopo] e cosa si perde.
	var facts: ChoiceFacts
	var compare: Array[PackedStringArray] = []
	var price: String = ""


## Il campo si vede: niente raggi.
var is_filmed: bool = false:
	set(value):
		is_filmed = value
		_carve_back()
var tones: EnamelTones = Enamel.CONFIG.off

var _is_offer: bool = true
var _title: String = ""
var _side_text: String = ""
var _warning: String = ""
var _facts: ChoiceFacts
var _blade_tones: EnamelTones = Enamel.CONFIG.off
var _owned: Array[Owned] = []
var _free: int = 0
var _can: Array[bool] = [true, true, true]
var _leaving: bool = false
var _flash: float = 0.0
var _flash_color: Color = Color.WHITE
var _back: EnamelSheet = EnamelSheet.new()
var _top: Control = Control.new()


func _init() -> void:
	super()
	also_vertical = true
	for part: Control in [_back, _top]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	move_child(_back, 0)
	# Sotto ai pezzi: è anche il nero dello strappo che sale prima di loro.
	move_child(_top, 1)
	_top.draw.connect(_draw_top)


## Pagina 1. title = "Scintillo può imparare"; side = quante mosse restano da decidere ("" = nessuna); can = quali
## scelte si possono fare; start = quale si guarda per prima.
func show_offer(title_text: String, side: String, facts: ChoiceFacts, blade_tones: EnamelTones, owned: Array[Owned], free: int, can: Array[bool], start: int, restart: bool) -> void:
	_is_offer = true
	_title = title_text
	_side_text = side
	_facts = facts
	_blade_tones = blade_tones
	_owned = owned
	_free = free
	_can = can
	_open(3, start, restart)


## Pagina 2: la domanda; di ogni mossa cosa fa e cosa si perde; warning = quello che perde chiunque lasci il posto.
func show_replace(title_text: String, owned: Array[Owned], warning: String, start: int) -> void:
	_is_offer = false
	_title = title_text
	_side_text = ""
	_warning = warning
	_owned = owned
	_open(owned.size(), start, false)


func _open(count: int, start: int, restart: bool) -> void:
	_leaving = false
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	begin(count, start, restart)
	_top.queue_redraw()


## Scelto: un lampo del colore della mossa (chi non prende niente non lo fa), e se ne va.
func leave(color: Color, flashes: bool) -> void:
	_leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash(color, flashes)


func flash(color: Color, flashes: bool = true) -> void:
	_flash_color = color
	_flash = 1.0 if flashes else 0.0


func is_leaving() -> bool:
	return _leaving


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta / FLASH_SECONDS, 0.0)
		_top.queue_redraw()
	if _leaving:
		if _enter > 0.0:
			_enter = maxf(_enter - delta / LEAVE_SECONDS, 0.0)
			_paint()
		elif _flash <= 0.0:
			_leaving = false
			visible = false
		return
	super(delta)


func spot_at(at: Vector2) -> int:
	return super(at) if not _leaving else -1


func _entering() -> Vector2:
	return Vector2(-700.0, 330.0)


func _paint() -> void:
	super()
	_top.queue_redraw()


# Quanto è entrata: 1 = al suo posto.
func _here() -> float:
	return 1.0 - pow(1.0 - _enter, 3.0)


func rect_of(k: int, at_rest: bool = false) -> Rect2:
	if _is_offer:
		return Rect2(CHOICE_AT + Vector2(CHOICE_STEP * k, 0.0), CHOICE)
	return Rect2(SLOT_AT + SLOT_STEP * k - Vector2(0.0, SLOT_UP * share_of(k, at_rest)), SLOT)


# --- Le scritte ----------------------------------------------------------------------------------

## Per le prove: il titolo in alto.
func title() -> String:
	return _title


func title_size() -> int:
	return Enamel.fit(_title, TITLE, TITLE_ROOM)


func name_size() -> int:
	return Enamel.fit(_facts.title, NAME, NAME_ROOM) if _facts != null else 0


## Tutte le scritte della pagina, meno la banda in alto: [testo, grandezza, dove comincia, colore, giro, ombra].
func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _is_offer and _facts != null:
		_tell_blade(out)
		_tell_lines(out, _facts, _blade_tones)
		_tell_owned(out)
		for k: int in CHOICES.size():
			var at: Vector2 = rect_of(k, true).position + Vector2(22.0, 45.0)
			var ink: Color = Enamel.CONFIG.paper if _can[k] else ChoiceSlab.DIM
			out.append([str(k + 1), 40, at, Enamel.CONFIG.bright if k == _cursor and _can[k] else ink, 0.0, true])
			out.append([CHOICES[k], Enamel.fit(CHOICES[k], 36, 134.0), at + Vector2(28.0, 0.0), ink, 0.0, true])
	elif not _is_offer:
		for k: int in _owned.size():
			var one: Owned = _owned[k]
			var is_lit: bool = k == _cursor
			var at: Vector2 = rect_of(k, false).position + Vector2(40.0, 64.0)
			out.append([str(k + 1), 40, at, Enamel.CONFIG.bright if is_lit and one.leaves else ChoiceSlab.DIM, SLOT_TURN, true])
			out.append([one.name, Enamel.fit(one.name, 54, 310.0), at + Vector2(36.0, 0.0), Enamel.CONFIG.paper if is_lit else ChoiceSlab.DIM, SLOT_TURN, true])
		if _cursor >= 0 and _cursor < _owned.size():
			_tell_lines(out, _owned[_cursor].facts, _owned[_cursor].tones)
			_tell_compare(out, _owned[_cursor])
	return out


func _tell_blade(out: Array[Array]) -> void:
	var paper: Color = Enamel.CONFIG.paper
	var big: int = name_size()
	out.append([_facts.title, big, BLADE_AT + Vector2(100.0, BLADE.y * 0.5 + big * 0.3).rotated(BLADE_TURN), paper, BLADE_TURN, true])
	var count: int = _facts.rows.size()
	for k: int in count:
		var row: PackedStringArray = _facts.rows[k]
		var number: int = 52 if count > 1 else 76
		var y: float = (BLADE.y - 26.0) * (k + 0.5) / count + number * 0.32
		var wide: float = Enamel.wide(row[2], number)
		out.append([row[2], number, _numbers_at() + Vector2(284.0 - 12.0 * k - wide, y).rotated(BLADE_TURN), paper, BLADE_TURN, true])
		out.append([row[0].to_lower(), Enamel.fit(row[0].to_lower(), 27, 240.0 - 12.0 * k - wide), _numbers_at() + Vector2(24.0, y - 2.0).rotated(BLADE_TURN), ChoiceSlab.DIM, BLADE_TURN, true])


func _numbers_at() -> Vector2:
	return BLADE_AT + Vector2(BLADE.x - NUMBERS_FROM, 13.0).rotated(BLADE_TURN)


# Cosa fa: il genere, la frase, il carattere, il duello. Alla grandezza più grande che ci sta.
func _tell_lines(out: Array[Array], facts: ChoiceFacts, own: EnamelTones) -> void:
	var notes: PackedStringArray = ChoiceSlab.split_notes(facts.duel)
	var parts: Array[Array] = [[ChoiceRibbon.sentence_case(facts.tag), ChoiceSlab.DIM], [facts.sentence, Enamel.CONFIG.paper], [notes[0], own.tones[4]], [notes[1], Enamel.CONFIG.bright]]
	for line: int in LINE_SIZES:
		var step: float = line + 7.0
		var rows: Array[Array] = []
		for part: Array in parts:
			for piece: String in str(part[0]).split("\n", false):
				for row: String in Enamel.wrapped(piece, line, LINES_ROOM):
					rows.append([row, part[1]])
		if LINES_AT.y + step * (rows.size() - 1) > LINES_END and line != LINE_SIZES[-1]:
			continue
		for k: int in rows.size():
			out.append([rows[k][0], line, LINES_AT + Vector2(0.0, step * k), rows[k][1], 0.0, false])
		return


func _tell_owned(out: Array[Array]) -> void:
	var places: String = "posti pieni" if _free <= 0 else ("1 posto libero" if _free == 1 else "%d posti liberi" % _free)
	out.append(["Le mosse che ha adesso, %s" % places, 27, Vector2(RIGHT, OWNED_AT), ChoiceSlab.DIM, 0.0, false])
	for k: int in _owned.size():
		var one: Owned = _owned[k]
		var at: Vector2 = Vector2(RIGHT + 36.0, OWNED_AT + 4.0 + OWNED_STEP * (k + 1))
		var said: String = "  ·  ".join(one.numbers)
		var number: int = Enamel.fit(said, OWNED_NUMBER, 330.0)
		var wide: float = Enamel.wide(said, number)
		out.append([one.name, Enamel.fit(one.name, OWNED_NAME, RIGHT_END - at.x - wide - 24.0), at, Enamel.CONFIG.paper, 0.0, false])
		out.append([said, number, Vector2(RIGHT_END - wide, at.y - 1.0), one.tones.tones[4], 0.0, false])


# I numeri prima e dopo, e cosa si perde.
func _tell_compare(out: Array[Array], one: Owned) -> void:
	var y: float = COMPARE_AT
	for row: PackedStringArray in one.compare:
		out.append([row[0].to_lower(), 28, Vector2(RIGHT, y), ChoiceSlab.DIM, 0.0, false])
		out.append([row[1], 42, Vector2(1590.0 - Enamel.wide(row[1], 42), y + 3.0), Enamel.CONFIG.paper, 0.0, true])
		out.append([row[2], 54, Vector2(RIGHT_END - Enamel.wide(row[2], 54), y + 6.0), Enamel.CONFIG.bright, 0.0, true])
		y += COMPARE_STEP
	y -= 10.0
	for said: Array in [[one.price, Enamel.CONFIG.danger], [_warning if one.leaves else "", ChoiceSlab.DIM]]:
		if said[0] == "":
			continue
		for row: String in Enamel.wrapped(said[0], 25, RIGHT_END - RIGHT):
			out.append([row, 25, Vector2(RIGHT, y), said[1], 0.0, false])
			y += 29.0


func _write() -> void:
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3], 0.0, text[4], text[5])


# --- I pezzi ---------------------------------------------------------------------------------------

func _carve_board() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for by: float in [0.0, TEAR_RIM]:
		for k: int in TEAR.size() - 1:
			var a: Vector2 = TEAR[k] + Vector2(0.0, by)
			var b: Vector2 = TEAR[k + 1] + Vector2(1.0, by)
			_low.flat(PackedVector2Array([a, b, Vector2(b.x, 1500.0), Vector2(a.x, 1500.0)]), colors.ink if by > 0.0 else colors.paper)
	if _is_offer and _facts != null:
		_carve_blade()
		for k: int in _owned.size():
			if _owned[k].is_signature:
				_high.gem(Vector2(RIGHT + 16.0, OWNED_AT - 7.0 + OWNED_STEP * (k + 1)), SIGN, colors.charge, 1.0, 4.0)
		for k: int in CHOICES.size():
			var own: EnamelTones = colors.iron if k == 2 else (_blade_tones if _can[k] else colors.off)
			_carve_one(rect_of(k), own, 0.0, Vector2(22.0, 10.0), share_of(k, false), 6.0)
	elif not _is_offer:
		for k: int in _owned.size():
			_carve_one(rect_of(k), _owned[k].tones if _owned[k].leaves else colors.off, SLOT_TURN, Vector2(44.0, 20.0), share_of(k, false), 9.0)
		if _cursor >= 0 and _cursor < _owned.size():
			for k: int in _owned[_cursor].compare.size():
				var at: Vector2 = Vector2(1624.0, COMPARE_AT + COMPARE_STEP * k - 12.0)
				_high.flat(PackedVector2Array([at + Vector2(0.0, -14.0), at + Vector2(28.0, 0.0), at + Vector2(0.0, 14.0)]), colors.paper)


# Una scelta: quella guardata è accesa, col bordo di carta.
func _carve_one(room: Rect2, own: EnamelTones, turn: float, ends: Vector2, share: float, frame: float) -> void:
	if share > 0.0:
		var by: Vector2 = Vector2(12.0, 10.0) * share
		_low.flat(Enamel.blade(room.position - by, room.size + by * 2.0, turn, ends.x + 8.0, ends.y + 4.0), Enamel.CONFIG.paper)
	_low.plate(Enamel.blade(room.position, room.size, turn, ends.x, ends.y), own if share > 0.5 else Enamel.dimmed(own), frame, room.position, room.position + Vector2(room.size.x, 0.0), room.size.y - 6.0, EnamelSheet.FULL, 0.0, null, null, share > 0.5)


func _carve_blade() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var paper: PackedVector2Array = Enamel.blade(BLADE_AT + Vector2(-20.0, -17.0), BLADE + Vector2(64.0, 34.0), BLADE_TURN, 84.0, 0.0)
	_low.flat(Enamel.shifted(paper, Vector2(10.0, 14.0)), colors.shadow)
	_low.flat(paper, colors.paper)
	_low.flat(Enamel.blade(BLADE_AT + Vector2(-20.0, -7.0), BLADE + Vector2(37.0, 14.0), BLADE_TURN, 76.0, 0.0), colors.ink)
	_low.plate(Enamel.blade(BLADE_AT, BLADE, BLADE_TURN, 72.0, 0.0), _blade_tones, 12.0, BLADE_AT, BLADE_AT + Vector2(BLADE.x, 0.0).rotated(BLADE_TURN), BLADE.y - 8.0, EnamelSheet.FULL, 0.0, null, null, false)
	if not _facts.rows.is_empty():
		var at: Vector2 = _numbers_at()
		_low.flat(Enamel.turned(PackedVector2Array([at + Vector2(14.0, 0.0), at + Vector2(328.0, 0.0), at + Vector2(292.0, BLADE.y - 26.0), at + Vector2(-6.0, BLADE.y - 26.0)]), at, BLADE_TURN), colors.ink)


func _carve_back() -> void:
	_back.begin()
	if not is_filmed:
		_back.rays(PackedVector2Array([Vector2(-60.0, -60.0), Vector2(VIEW.x + 60.0, -60.0), VIEW + Vector2(60.0, 60.0), Vector2(-60.0, VIEW.y + 60.0)]), tones, RAYS_FROM, 0.1, 520.0, 12.0)
	_back.commit()


# La banda in alto scende, il nero in basso sale, e il lampo di chi ha scelto.
func _draw_top() -> void:
	var here: float = _here()
	if here > 0.02:
		var ink: Color = Enamel.CONFIG.ink
		var low: float = BAND * here
		_top.draw_colored_polygon(PackedVector2Array([Vector2(-10.0, -10.0), Vector2(VIEW.x + 10.0, -10.0), Vector2(VIEW.x + 10.0, low - 12.0), Vector2(980.0, low + 4.0), Vector2(-10.0, low + 12.0)]), ink)
		var down: float = 340.0 * (1.0 - here)
		_top.draw_colored_polygon(PackedVector2Array([Vector2(-10.0, 800.0 + down), Vector2(VIEW.x + 10.0, 770.0 + down), Vector2(VIEW.x + 10.0, VIEW.y + down + 10.0), Vector2(-10.0, VIEW.y + down + 10.0)]), ink)
		var up: Vector2 = Vector2(0.0, -90.0 * (1.0 - here))
		Enamel.write(_top, TITLE_AT + up, _title, title_size(), Enamel.CONFIG.paper)
		Enamel.write(_top, SIDE_AT + up, _side_text, SIDE, ChoiceSlab.DIM, 1.0)
	if _flash > 0.0:
		_top.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(_flash_color, FLASH * _flash))
