class_name BurstName
extends HudPiece
## Nella raffica, in basso a sinistra: chi colpisce e con cosa (smalto, passo S3). Il muso sui raggi, la lama col
## nome della mossa, e sotto una gemma per colpo della raffica, gialla quella di adesso.
## Solo disegno: FocusConstellation dice cosa e lo fa entrare e uscire. Tempo reale.

const RAYS: PackedVector2Array = [Vector2(-20, -360), Vector2(150, -420), Vector2(330, -430), Vector2(352, -280), Vector2(336, -80), Vector2(120, -46), Vector2(-20, -50)]
const CLIP: PackedVector2Array = [Vector2(-20, -480), Vector2(420, -480), Vector2(360, -70), Vector2(120, -52), Vector2(-20, -56)]
const FACE_AT: Vector2 = Vector2(170.0, -232.0)
const FACE_WIDTH: float = 320.0
const BLADE_AT: Vector2 = Vector2(300.0, -254.0)
const BLADE: Vector2 = Vector2(720.0, 108.0)
const TURN: float = -0.04
const NAME_SIZE: int = 108
const NAME_ROOM: float = 500.0
## Un nome lunghissimo allunga la lama invece di rimpicciolirsi sotto NAME_LEAST, fino a tanto.
const NAME_LEAST: int = 66
const NAME_ROOM_MOST: float = 900.0
const WHO_SIZE: int = 48

var _name: String = ""
var _who: String = ""
var _tones: EnamelTones = Enamel.CONFIG.off
var _picture: Texture2D
var _shot: int = 0
var _total: int = 0


func show_shot(called: String, who: String, tones: EnamelTones, picture: Texture2D, shot: int, total: int) -> void:
	_name = called
	_who = who
	_tones = tones
	_picture = picture
	_shot = shot
	_total = maxi(total, shot)


## Quanto spazio ha un nome sulla sua lama.
static func room_of(called: String) -> float:
	return clampf(Enamel.wide(called, NAME_LEAST) + 1.0, NAME_ROOM, NAME_ROOM_MOST)


## slide 0-1: quanto è entrato; leave 0-1: quanto se n'è andato.
func set_slide(slide: float, leave: float) -> void:
	visible = leave < 1.0
	position.x = -1100.0 * (1.0 - slide) - 240.0 * leave * leave
	modulate.a = 1.0 - leave


func shown() -> Dictionary:
	return {"name": _name, "who": _who, "shot": _shot, "total": _total, "visible": visible and modulate.a > 0.0}


func _signature() -> String:
	return "%s %s %d %d %s" % [_name, _who, _shot, _total, size]


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var base: Vector2 = Vector2(0.0, size.y)
	_sheet.flat(Enamel.shifted(RAYS, base + Vector2(12.0, 10.0)), colors.shadow)
	_sheet.rays(Enamel.shifted(RAYS, base), _tones, base + Vector2(160.0, -230.0), _shot * 0.5, 210.0)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var base: Vector2 = Vector2(0.0, size.y)
	if _picture != null:
		var tall: float = FACE_WIDTH * _picture.get_height() / _picture.get_width()
		Enamel.face(_ink, _picture, Rect2(), base + FACE_AT, FACE_WIDTH * minf(1.0, 350.0 / tall), Enamel.shifted(CLIP, base))


# La lama e il resto stanno sopra al muso: un foglio e un inchiostro loro.
var _over: EnamelSheet = EnamelSheet.new()
var _top: Control = Control.new()


func _ready() -> void:
	add_child(_over)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top.draw.connect(_write_over)
	add_child(_top)


func _process(delta: float) -> void:
	var before: String = _look
	super(delta)
	if _look != before:
		_carve_over()
		_top.queue_redraw()


func _carve_over() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = Vector2(BLADE_AT.x, size.y + BLADE_AT.y)
	_over.begin()
	var blade: Vector2 = Vector2(BLADE.x + room_of(_name) - NAME_ROOM, BLADE.y)
	_over.plate(Enamel.blade(at, blade, TURN, 84.0, -6.0), _tones, 13.0, at, at + Vector2(blade.x, 0.0).rotated(TURN), blade.y)
	_over.gem(at + Vector2(30.0, 56.0), 56.0, colors.charge, 1.0, 8.0, true)
	for k: int in _total:
		_over.gem(at + Vector2(86.0 + 62.0 * k, 168.0 - 3.0 * k), 18.0, colors.charge if k == _shot - 1 else colors.off, 1.0, 6.0, true)
	_over.commit()


func _write_over() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = Vector2(BLADE_AT.x, size.y + BLADE_AT.y)
	Enamel.write(_top, at + Vector2(29.0, 84.0), str(_shot), 88, colors.dark_ink, 0.5, 0.0, false)
	Enamel.write(_top, at + Vector2(4.0, -24.0), _who, WHO_SIZE, colors.bright, 0.0, TURN)
	var name_size: int = Enamel.fit(_name, NAME_SIZE, room_of(_name))
	Enamel.write(_top, at + Vector2(112.0, 44.0 + name_size * 0.31), _name, name_size, colors.paper, 0.0, TURN)
