class_name FieldBoard
extends EnamelBoard
## La cornice di una scelta che si guarda mentre sotto si vede il campo: la banda nera in alto col titolo, lo strappo
## nero in basso, il lampo di chi sceglie, e come entra e se ne va. La usano la mossa da imparare (LearnBoard) e il
## patto (PactBoard). Solo disegno, tempo reale.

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
const LEAVE_SECONDS: float = 0.22
const FLASH_SECONDS: float = 0.45
const FLASH: float = 0.26

var _title: String = ""
var _side_text: String = ""
var _leaving: bool = false
# Se n'è andata: finché non si riapre non torna da sola.
var _closed: bool = true
## Quanto può essere lungo il titolo: fin dove cominciano i comandi.
var title_room: float = TITLE_ROOM
var _flash: float = 0.0
var _flash_color: Color = Color.WHITE
var _top: Control = Control.new()


func _init() -> void:
	super()
	also_vertical = true
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_top)
	# Sotto ai pezzi: è anche il nero dello strappo che sale prima di loro.
	move_child(_top, 0)
	_top.draw.connect(_draw_top)
	visible = false


func _open(count: int, start: int, restart: bool) -> void:
	_leaving = false
	_closed = false
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	begin(count, start, restart)
	_top.queue_redraw()


## Scelto: un lampo del colore della scelta (chi non prende niente non lo fa), e se ne va.
func leave(color: Color, flashes: bool) -> void:
	if _closed:
		return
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
			_closed = true
			visible = false
		return
	if _closed:
		return
	super(delta)


func spot_at(at: Vector2) -> int:
	return super(at) if not _leaving and not _closed else -1


func _entering() -> Vector2:
	return Vector2(-700.0, 330.0)


func _paint() -> void:
	super()
	for part: Control in [_low, _faces, _high, _ink]:
		part.visible = _enter > 0.0
	_top.queue_redraw()


# Quanto è entrata: 1 = al suo posto.
func _here() -> float:
	return 1.0 - pow(1.0 - _enter, 3.0)


## Per le prove: il titolo in alto.
func title() -> String:
	return _title


func title_size() -> int:
	return Enamel.fit(_title, TITLE, title_room)


func _write() -> void:
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3], 0.0, text[4], text[5])


func _carve_tear() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for by: float in [0.0, TEAR_RIM]:
		for k: int in TEAR.size() - 1:
			var a: Vector2 = TEAR[k] + Vector2(0.0, by)
			var b: Vector2 = TEAR[k + 1] + Vector2(1.0, by)
			_low.flat(PackedVector2Array([a, b, Vector2(b.x, 1500.0), Vector2(a.x, 1500.0)]), colors.ink if by > 0.0 else colors.paper)


# Una scelta: quella guardata è accesa, col bordo di carta.
func _carve_one(room: Rect2, own: EnamelTones, turn: float, ends: Vector2, share: float, frame: float) -> void:
	if share > 0.0:
		var by: Vector2 = Vector2(12.0, 10.0) * share
		_low.flat(Enamel.blade(room.position - by, room.size + by * 2.0, turn, ends.x + 8.0, ends.y + 4.0), Enamel.CONFIG.paper)
	_low.plate(Enamel.blade(room.position, room.size, turn, ends.x, ends.y), own if share > 0.5 else Enamel.dimmed(own), frame, room.position, room.position + Vector2(room.size.x, 0.0), room.size.y - 6.0, EnamelSheet.FULL, 0.0, null, null, share > 0.5)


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
