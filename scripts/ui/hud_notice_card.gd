class_name HudNoticeCard
extends HudPiece
## Un avviso: una scheggia nera orlata di bianco che entra dal bordo destro. Se parla un mostro della
## squadra lo dice il suo muso, che esce dalla scheggia; se no, il simbolo di cosa sta succedendo.
## Dove sta e quanto si vede lo decide HudNotices. L'origine è l'angolo in alto a sinistra della scheggia.

const WIDE: float = 508.0
const TALL: float = 146.0
const TITLE_SIZE: int = 42
## Sotto questa grandezza il titolo va a capo invece di rimpicciolirsi ancora.
const TITLE_LEAST: int = 34
const TITLE_STEP: float = 38.0
const ROW_SIZE: int = 28
const ROW_STEP: float = 32.0
const TURN: float = -0.02
const BASE: float = 72.0
const RIGHT: float = 22.0
const TEXT_LEFT: float = 74.0
const TEXT_FACE: float = 164.0
const TEXT_SYMBOL: float = 126.0
const SECONDS_SIZE: int = 40
const FACE_WIDTH: float = 172.0
const SYMBOL: float = 46.0
const MOST_KNOWN: int = 100


## Come si legge un messaggio: il titolo e le righe già a capo.
class Layout:
	var left: float
	var room: float
	var title_size: int
	var titles: PackedStringArray
	var rows: PackedStringArray
	var tall: float


static var _known: Dictionary[String, Layout] = {}

var message: HudMessage


## I messaggi si rifanno a ogni fotogramma, i testi quasi mai: la misura si ricorda.
static func layout(one: HudMessage) -> Layout:
	var key: String = "%s|%s|%s|%s|%s" % [one.title, "/".join(one.rows()), one.face != null, one.symbol.is_valid(), one.seconds >= 0.0]
	if not _known.has(key):
		if _known.size() >= MOST_KNOWN:
			_known.clear()
		_known[key] = _measured(one)
	return _known[key]


static func _measured(one: HudMessage) -> Layout:
	var out: Layout = Layout.new()
	out.left = TEXT_FACE if one.face != null else (TEXT_SYMBOL if one.symbol.is_valid() else TEXT_LEFT)
	out.room = WIDE - RIGHT - out.left
	var title_room: float = out.room - (Enamel.wide("000 s", SECONDS_SIZE) if one.seconds >= 0.0 else 0.0)
	out.title_size = Enamel.fit(one.title, TITLE_SIZE, title_room)
	out.titles = PackedStringArray([one.title])
	if out.title_size < TITLE_LEAST:
		out.title_size = TITLE_LEAST
		out.titles = Enamel.wrapped(one.title, TITLE_LEAST, title_room)
	for text: String in one.rows():
		out.rows.append_array(Enamel.wrapped(text, ROW_SIZE, out.room))
	out.tall = TALL + (out.titles.size() - 1) * TITLE_STEP + maxi(out.rows.size() - 1, 0) * ROW_STEP
	return out


func _signature() -> String:
	if message == null:
		return ""
	return "|".join([message.title, "/".join(message.rows()), message.color.to_html(), ceili(message.seconds), snappedf(message.share, 0.005),
			message.face.get_instance_id() if message.face != null else 0, message.symbol.get_method() if message.symbol.is_valid() else "", message.symbol.get_object_id()])


func _carve() -> void:
	if message == null:
		return
	var tall: float = layout(message).tall
	var end: float = WIDE + OUTSIDE
	_sheet.flat(PackedVector2Array([Vector2(18, 26), Vector2(92, 6), Vector2(end, 0), Vector2(end, tall - 6.0), Vector2(136, tall), Vector2(88, tall - 16.0), Vector2(-20, tall - 8.0)]), Enamel.CONFIG.paper)
	_sheet.flat(PackedVector2Array([Vector2(38, 38), Vector2(100, 18), Vector2(end, 12), Vector2(end, tall - 18.0), Vector2(142, tall - 13.0), Vector2(94, tall - 29.0), Vector2(6, tall - 21.0)]), Enamel.CONFIG.ink)
	if message.share >= 0.0:
		var from: Vector2 = Vector2(110.0, tall - 24.0)
		_sheet.flat(PackedVector2Array([from, Vector2(lerpf(from.x, WIDE + 4.0, clampf(message.share, 0.0, 1.0)), tall - 28.0), Vector2(lerpf(from.x, WIDE + 4.0, clampf(message.share, 0.0, 1.0)) - 8.0, tall - 16.0), from + Vector2(-4.0, 10.0)]), Enamel.tinted(message.color).tones[2])


func _write() -> void:
	if message == null:
		return
	var plan: Layout = layout(message)
	var tones: EnamelTones = Enamel.tinted(message.color)
	if message.seconds >= 0.0:
		Enamel.write(_ink, Vector2(WIDE - RIGHT, BASE - 6.0), "%d s" % ceili(message.seconds), SECONDS_SIZE, Enamel.CONFIG.bright, 1.0, TURN)
	for k: int in plan.titles.size():
		Enamel.write(_ink, Vector2(plan.left, BASE + k * TITLE_STEP), plan.titles[k], plan.title_size, Enamel.CONFIG.paper, 0.0, TURN)
	var top: float = BASE + (plan.titles.size() - 1) * TITLE_STEP + 40.0
	for k: int in plan.rows.size():
		Enamel.write(_ink, Vector2(plan.left + 2.0, top + k * ROW_STEP), plan.rows[k], ROW_SIZE, tones.tones[3].lerp(Color.WHITE, 0.35), 0.0, TURN)
	if message.face != null:
		Enamel.face(_ink, message.face, message.face_rect, Vector2(66.0, plan.tall * 0.5 - 4.0), FACE_WIDTH, PackedVector2Array(), -0.08)
	elif message.symbol.is_valid():
		message.symbol.call(_ink, Vector2(78.0, plan.tall * 0.5), SYMBOL)
