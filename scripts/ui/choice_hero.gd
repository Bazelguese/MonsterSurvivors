class_name ChoiceHero
extends Control
## Chi riceve la scelta, grande (smalto, passo S4): il mostro sui raggi del suo elemento, dentro una scheggia di
## carta o a tutto schermo; i due elementi di una reazione come due gemme; il volto del domatore sulla sua
## sciarpa. Sotto, su un pezzo nero, il nome e quello che se ne sa. Solo disegno. Tempo reale.

const ENTER_SECONDS: float = 0.24
const SWAP_SECONDS: float = 0.14
const SWAP_FROM: float = 60.0
const NAME: int = 92
const INFO: int = 32
const REACH: float = 430.0

## La scheggia dei raggi (vuota = i raggi li disegna un altro) e da dove partono.
var shape: PackedVector2Array = PackedVector2Array()
var middle: Vector2 = Vector2(384.0, 520.0)
## Il riquadro in cui sta la figura: i piedi poggiano sul fondo.
var room: Rect2 = Rect2(20.0, 150.0, 720.0, 640.0)
## Il nome: dove comincia, e quanto può essere largo.
var name_at: Vector2 = Vector2(44.0, 818.0)
var name_room: float = 620.0
## Da che parte entra (-1 = da sinistra) e da quanto lontano.
var side: float = -1.0
var enter_from: float = 700.0

var _tones: Array[EnamelTones] = []
var _picture: Texture2D
var _flips: bool = false
var _is_bust: bool = false
var _name: String = ""
var _info: String = ""
var _enter: float = 1.0
var _swap: float = 1.0
var _low: EnamelSheet = EnamelSheet.new()
var _face: Control = Control.new()
var _high: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part: Control in [_low, _face, _high, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_face.draw.connect(_draw_face)
	_ink.draw.connect(_write)


## Chi mostrare. tones: uno, o i due elementi di una reazione (allora picture è null). is_bust: un ritratto
## tagliato in basso (il domatore): esce dalla scheggia solo in alto. restart: la schermata si apre adesso.
func show_one(tones: Array[EnamelTones], picture: Texture2D, name_text: String, info: String, restart: bool, flips: bool = false, is_bust: bool = false) -> void:
	if not restart and picture == _picture and name_text == _name and info == _info and tones == _tones:
		return
	var is_same: bool = picture == _picture and tones == _tones
	_tones = tones
	_picture = picture
	_name = name_text
	_info = info
	_flips = flips
	_is_bust = is_bust
	if restart:
		_enter = 0.0
		_swap = 1.0
	elif not is_same:
		_swap = 0.0
	_move()
	_carve()
	for part: Control in [_face, _ink]:
		part.queue_redraw()


## Per le prove.
func shown_name() -> String:
	return _name


func shown_info() -> String:
	return _info


func shown_picture() -> Texture2D:
	return _picture


## Per le prove: il posto del nome e di quello che se ne sa.
func words_rect() -> Rect2:
	return Rect2(name_at.x, name_at.y - NAME * 0.75, maxf(Enamel.wide(_name, Enamel.fit(_name, NAME, name_room)), Enamel.wide(_info, Enamel.fit(_info, INFO, name_room))), NAME * 0.75 + INFO + 18.0)


func _process(delta: float) -> void:
	if _enter >= 1.0 and _swap >= 1.0:
		return
	_enter = minf(_enter + delta / ENTER_SECONDS, 1.0)
	_swap = minf(_swap + delta / SWAP_SECONDS, 1.0)
	_move()


func _move() -> void:
	position.x = enter_from * side * pow(1.0 - _enter, 3.0)
	var shift: float = SWAP_FROM * side * pow(1.0 - _swap, 2.0)
	for part: Control in [_face, _high, _ink]:
		part.position.x = shift
	_face.modulate.a = clampf(_swap * 2.0, 0.0, 1.0)


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var first: EnamelTones = _tones[0] if not _tones.is_empty() else colors.off
	_low.begin()
	if not shape.is_empty():
		_low.flat(Enamel.shifted(shape, Vector2(12.0, 14.0)), colors.shadow)
		_low.rays(shape, first, middle, 0.1, REACH)
	_low.commit()
	_high.begin()
	if _picture == null and _tones.size() > 1:
		for k: int in 2:
			_high.gem(middle + Vector2(-112.0 + 224.0 * k, -70.0 + 90.0 * k), 176.0, _tones[k], 1.0, 16.0, true)
	elif _picture == null:
		_high.gem(middle, 190.0, colors.charge, 1.0, 16.0, true)
	if _name != "":
		var box: Rect2 = words_rect()
		_high.flat(PackedVector2Array([Vector2(box.position.x - 70.0, box.position.y + 6.0), Vector2(box.position.x + box.size.x * 0.5, box.position.y - 10.0), Vector2(box.end.x + 52.0, box.position.y - 18.0),
				Vector2(box.end.x + 22.0, box.end.y + 6.0), Vector2(box.position.x + box.size.x * 0.3, box.end.y + 16.0), Vector2(box.position.x - 62.0, box.end.y + 10.0)]), colors.ink)
	_high.commit()


static var _used: Dictionary[Texture2D, Rect2] = {}


# Il pezzo di un disegno che non è vuoto.
static func used_of(picture: Texture2D) -> Rect2:
	if not _used.has(picture):
		var image: Image = picture.get_image()
		if image.is_compressed():
			image.decompress()
		_used[picture] = Rect2(image.get_used_rect())
	return _used[picture]


func _draw_face() -> void:
	if _picture == null:
		return
	var used: Rect2 = used_of(_picture)
	var zoom: float = minf(room.size.x / used.size.x, room.size.y / used.size.y)
	var area: Vector2 = used.size * zoom
	var center: Vector2 = Vector2(room.get_center().x, room.end.y - area.y * 0.5)
	var clip: PackedVector2Array = PackedVector2Array()
	if _is_bust:
		center.y += 30.0
		for point: Vector2 in shape:
			clip.append(point if point.y > middle.y else Vector2(point.x, -400.0))
	_face.draw_set_transform(Vector2(center.x * 2.0, 0.0) if _flips else Vector2.ZERO, 0.0, Vector2(-1.0 if _flips else 1.0, 1.0))
	Enamel.face(_face, _picture, used, center, area.x, clip)
	_face.draw_set_transform(Vector2.ZERO)


func _write() -> void:
	if _name == "":
		return
	Enamel.write(_ink, name_at, _name, Enamel.fit(_name, NAME, name_room), Enamel.CONFIG.paper)
	Enamel.write(_ink, name_at + Vector2(4.0, INFO + 8.0), _info, Enamel.fit(_info, INFO, name_room), _tones[0].tones[4] if not _tones.is_empty() else Enamel.CONFIG.paper)
