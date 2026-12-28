class_name HudNoticeCard
extends HudPiece
## Un avviso: un nastro nero sottile che entra dal bordo destro, con una tacca del suo colore, il titolo e i
## secondi. Quando è nuovo si apre: sotto, cosa succede e cosa fare, e il muso di chi parla (o il simbolo di
## cosa sta succedendo); poi rientra nel bordo e ne resta una linguetta, col simbolo e i secondi. Dove sta e
## quanto è aperto lo decide HudNotices. L'origine è l'angolo in alto a sinistra del nastro.

const WIDE: float = 420.0
const TALL: float = 46.0
const TITLE_SIZE: int = 31
## Sotto questa grandezza il titolo va a capo invece di rimpicciolirsi ancora.
const TITLE_LEAST: int = 27
const TITLE_STEP: float = 31.0
const ROW_SIZE: int = 25
const ROW_STEP: float = 29.0
const ROW_END: float = 8.0
const TURN: float = -0.01
const BASE: float = 34.0
const RIGHT: float = 20.0
const TEXT_LEFT: float = 32.0
const TEXT_SIGN: float = 74.0
const TEXT_FACE: float = 88.0
const SECONDS_SIZE: int = 32
const FACE_WIDTH: float = 74.0
const SYMBOL: float = 32.0
const BAR: float = 7.0
## La linguetta: quanto è larga col simbolo o senza, quanto serve ai secondi, e il muso più piccolo.
const TAB_SIGN: float = 74.0
const TAB_BARE: float = 44.0
const TAB_END: float = 14.0
const TAB_FACE: float = 58.0
const MOST_KNOWN: int = 100


## Come si legge un messaggio: il titolo e le righe già a capo.
class Layout:
	var left: float
	var room: float
	var title_size: int
	var titles: PackedStringArray
	var rows: PackedStringArray
	# Alto solo il titolo, e quanto aggiungono le righe quando è aperto.
	var tall: float
	var more: float


static var _known: Dictionary[String, Layout] = {}

var message: HudMessage
## Quanto è aperto, 0-1.
var opened: float = 1.0
## Quanto manca a toglierlo mentre si tiene premuto il tasto, 0-1; e se è già passato (nel cassetto).
var going: float = 0.0
var is_past: bool = false


## I messaggi si rifanno a ogni fotogramma, i testi quasi mai: la misura si ricorda.
static func layout(one: HudMessage) -> Layout:
	var key: String = "%s|%s|%s|%s|%s" % [one.title, "/".join(one.rows()), one.face != null, one.symbol.is_valid(), one.seconds >= 0.0]
	if not _known.has(key):
		if _known.size() >= MOST_KNOWN:
			_known.clear()
		_known[key] = _measured(one)
	return _known[key]


## Quanto sporge la sua linguetta.
static func tab_wide(one: HudMessage) -> float:
	var sign_wide: float = TAB_SIGN if one.face != null or one.symbol.is_valid() else TAB_BARE
	return sign_wide + (Enamel.wide(_seconds(one), SECONDS_SIZE) + TAB_END if one.seconds >= 0.0 else 0.0)


static func _seconds(one: HudMessage) -> String:
	return "%d s" % ceili(one.seconds)


static func _measured(one: HudMessage) -> Layout:
	var out: Layout = Layout.new()
	out.left = TEXT_FACE if one.face != null else (TEXT_SIGN if one.symbol.is_valid() else TEXT_LEFT)
	out.room = WIDE - RIGHT - out.left
	var title_room: float = out.room - (Enamel.wide("000 s", SECONDS_SIZE) if one.seconds >= 0.0 else 0.0)
	out.title_size = Enamel.fit(one.title, TITLE_SIZE, title_room)
	out.titles = PackedStringArray([one.title])
	if out.title_size < TITLE_LEAST:
		out.title_size = TITLE_LEAST
		out.titles = Enamel.wrapped(one.title, TITLE_LEAST, title_room)
	for text: String in one.rows():
		out.rows.append_array(Enamel.wrapped(text, ROW_SIZE, out.room))
	out.tall = TALL + (out.titles.size() - 1) * TITLE_STEP
	out.more = out.rows.size() * ROW_STEP + (ROW_END if not out.rows.is_empty() else 0.0)
	return out


func _signature() -> String:
	if message == null:
		return ""
	return "|".join([message.title, "/".join(message.rows()), message.color.to_html(), ceili(message.seconds), snappedf(message.share, 0.005), "%.2f %.2f %s" % [opened, going, is_past],
			message.face.get_instance_id() if message.face != null else 0, message.symbol.get_method() if message.symbol.is_valid() else "", message.symbol.get_object_id()])


func _carve() -> void:
	if message == null:
		return
	var plan: Layout = layout(message)
	var deep: float = lerpf(TALL, plan.tall + plan.more, opened)
	var end: float = WIDE + OUTSIDE
	var tones: EnamelTones = Enamel.tinted(message.color)
	_sheet.flat(PackedVector2Array([Vector2(8, 4), Vector2(end, -4), Vector2(end, deep - 5.0), Vector2(-2, deep)]), Enamel.CONFIG.ink)
	_sheet.flat(PackedVector2Array([Vector2(6, 0), Vector2(16, 0), Vector2(6, deep + 3.0), Vector2(-4, deep + 3.0)]), tones.tones[2])
	if going > 0.0:
		var wide: float = lerpf(tab_wide(message), WIDE, opened)
		_sheet.flat(PackedVector2Array([Vector2(12, 1), Vector2(12.0 + wide * going, 0), Vector2(4.0 + wide * going, deep - 3.0), Vector2(2, deep - 2.0)]), Enamel.CONFIG.life.tones[1])
	if message.share >= 0.0:
		_sheet.thread(Vector2(plan.left, deep - BAR - 1.0), Vector2(plan.room + 8.0, BAR), tones, message.share, 0.0, TURN)


func _write() -> void:
	if message == null:
		return
	var plan: Layout = layout(message)
	var tones: EnamelTones = Enamel.tinted(message.color)
	var is_tab: bool = opened < 0.5
	var has_sign: bool = message.face != null or message.symbol.is_valid()
	if message.seconds >= 0.0:
		var spot: Vector2 = Vector2(TAB_SIGN if has_sign else TAB_BARE - 12.0, BASE) if is_tab else Vector2(WIDE - RIGHT, BASE - 3.0)
		Enamel.write(_ink, spot, _seconds(message), SECONDS_SIZE, Enamel.CONFIG.bright, 0.0 if is_tab else 1.0, TURN)
	elif is_tab and not has_sign:
		Enamel.write(_ink, Vector2(27.0, BASE), "!", SECONDS_SIZE, tones.tones[3], 0.5)
	for k: int in (0 if is_tab else plan.titles.size()):
		Enamel.write(_ink, Vector2(plan.left, BASE + k * TITLE_STEP), plan.titles[k], plan.title_size, Enamel.CONFIG.paper.darkened(0.25) if is_past else Enamel.CONFIG.paper, 0.0, TURN)
	# Aprendosi, ogni riga compare appena il nastro le arriva sotto: mai un nastro aperto e vuoto.
	var deep: float = lerpf(TALL, plan.tall + plan.more, opened)
	for k: int in plan.rows.size():
		var line: float = BASE + (plan.titles.size() - 1) * TITLE_STEP + (k + 1) * ROW_STEP
		if not is_tab and line + ROW_END <= deep + 1.0:
			Enamel.write(_ink, Vector2(plan.left, line), plan.rows[k], ROW_SIZE, tones.tones[3].lerp(Color.WHITE, 0.35), 0.0, TURN)
	# Il muso esce dal nastro.
	var middle: float = (TALL if is_tab else plan.tall) * 0.5
	if message.face != null:
		Enamel.face(_ink, message.face, message.face_rect, Vector2(38.0 if is_tab else 34.0, middle - 2.0), TAB_FACE if is_tab else FACE_WIDTH, PackedVector2Array(), -0.08)
	elif message.symbol.is_valid():
		message.symbol.call(_ink, Vector2(42.0, middle), SYMBOL)
