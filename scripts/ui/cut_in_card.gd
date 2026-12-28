class_name CutInCard
extends Control
## Una mossa della presentazione (smalto, passo S3): il mostro sui raggi del suo elemento, il nome sulla lama, il
## suo posto nella raffica; sotto, quanto è costata, il danno, quanti ne prende. Si scolpisce una volta, poi
## FocusCutIn la fa solo correre. Solo disegno.

## La grandezza a cui è disegnata, con l'origine che non sta nell'angolo.
const AREA: Vector2 = Vector2(576.0, 580.0)
const ORIGIN: Vector2 = Vector2(30.0, 108.0)
const FACE_CENTER: Vector2 = Vector2(236.0, 88.0)
const FACE_WIDTH: float = 370.0
const RAYS: PackedVector2Array = [Vector2(-10, -50), Vector2(190, -96), Vector2(440, -104), Vector2(470, 40), Vector2(500, 250), Vector2(240, 300), Vector2(-26, 286)]
const FOOT: PackedVector2Array = [Vector2(-6, 318), Vector2(300, 304), Vector2(504, 300), Vector2(490, 460), Vector2(6, 468)]
const LINE_SIZE: int = 32

## Quello che c'è scritto. "numbers" e "marks" sono quelli di FocusCutIn.
var number: int = 1
var move_name: String = ""
var tones: EnamelTones = Enamel.CONFIG.off
var picture: Texture2D
var flips: bool = false
var numbers: Dictionary = {}
var marks: Dictionary = {}

var _low: EnamelSheet = EnamelSheet.new()
var _face: Control = Control.new()
var _high: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_low, _face, _high, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.position = ORIGIN
		add_child(part)
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_face.draw.connect(_draw_face)
	_ink.draw.connect(_write)


func carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_low.begin()
	_low.flat(Enamel.shifted(RAYS, Vector2(10.0, 12.0)), colors.shadow)
	_low.rays(RAYS, tones, Vector2(225.0, 90.0), number * 0.4, 280.0)
	_low.commit()
	_high.begin()
	_high.flat(FOOT, colors.ink)
	_high.plate(Enamel.blade(Vector2(-24.0, 226.0), Vector2(560.0, 92.0), -0.03, 60.0, 4.0), tones, 12.0, Vector2(-24.0, 226.0), Vector2(536.0, 210.0), 90.0)
	_high.gem(Vector2(22.0, 262.0), 50.0, colors.charge, 1.0, 8.0, true)
	if float(numbers.get("focus", -1.0)) >= 0.0:
		_high.gem(Vector2(48.0, 370.0), 44.0, colors.focus, 1.0, 6.0)
	_high.commit()
	_face.queue_redraw()
	_ink.queue_redraw()


## Il lampo dell'arrivo: solo sul disegno, il fondo nero resta nero.
func flash(light: float) -> void:
	_low.modulate = Color(light, light, light)
	_face.modulate = _low.modulate


func _draw_face() -> void:
	if picture == null:
		return
	# Verso la mossa dopo: tutti guardano dalla stessa parte.
	_face.draw_set_transform(Vector2(FACE_CENTER.x * 2.0, 0.0) if flips else Vector2.ZERO, 0.0, Vector2(-1.0 if flips else 1.0, 1.0))
	var tall: float = FACE_WIDTH * picture.get_height() / picture.get_width()
	var wide: float = FACE_WIDTH * minf(1.0, 380.0 / tall)
	Enamel.face(_face, picture, Rect2(), FACE_CENTER + Vector2(0.0, (370.0 - minf(tall, 380.0)) * 0.5), wide)
	_face.draw_set_transform(Vector2.ZERO)


## Le righe a destra, sotto la lama: [testo, colore]. Anche per le prove.
func hit_lines() -> Array[Array]:
	var colors: EnamelConfig = Enamel.CONFIG
	var out: Array[Array] = []
	var hits: int = numbers.get("hits", -1)
	var weak: int = numbers.get("weak", -1)
	if marks.get("text", "") != "":
		out.append([marks.text, colors.danger if marks.broken else colors.paper])
	elif hits >= 0:
		out.append(["%d %s" % [hits, "preso" if hits == 1 else "presi"], colors.paper])
	if weak > 0:
		out.append(["%d %s" % [weak, "debole" if weak == 1 else "deboli"], colors.bright])
	return out


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	Enamel.write(_ink, Vector2(21.0, 262.0 + 25.0), str(number), 78, colors.dark_ink, 0.5, 0.0, false)
	Enamel.write(_ink, Vector2(92.0, 284.0), move_name, Enamel.fit(move_name, 74, 380.0), colors.paper, 0.0, -0.03)
	var x: float = 108.0
	if float(numbers.get("focus", -1.0)) >= 0.0:
		Enamel.write(_ink, Vector2(47.0, 370.0 + 15.0), str(roundi(numbers["focus"])), Enamel.fit(str(roundi(numbers["focus"])), 48, 62.0), colors.dark_ink, 0.5, 0.0, false)
	if float(numbers.get("damage", 0.0)) > 0.0:
		var damage: String = ChoiceFacts.number(numbers["damage"])
		Enamel.write(_ink, Vector2(x, 388.0), damage, 60, colors.paper)
		Enamel.write(_ink, Vector2(x + Enamel.wide(damage, 60) + 8.0, 386.0), "al secondo" if numbers["per_second"] else "danno", LINE_SIZE, FocusMoves.UNREADY)
	var y: float = 356.0
	for line: Array in hit_lines():
		Enamel.write(_ink, Vector2(484.0, y), line[0], 36, line[1], 1.0)
		y += 38.0
	# I caratteri dei colpi legati: la gemma accesa dice che valgono.
	x = 48.0
	for mark: Array in marks.get("characters", []):
		Enamel.pip(_ink, Vector2(x, 432.0), 11.0, colors.charge if mark[1] else colors.off)
		Enamel.write(_ink, Vector2(x + 20.0, 442.0), mark[0], LINE_SIZE, colors.paper if mark[1] else FocusMoves.UNREADY)
		x += Enamel.wide(mark[0], LINE_SIZE) + 52.0
