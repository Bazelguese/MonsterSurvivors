class_name PactBackdrop
extends Control
## Quello che c'è dietro alle scritte del patto quando la scena non si può girare (scene di prova, creatura che non
## c'è): i raggi del suo elemento e il suo disegno. Al prezzo è strappato a metà: a sinistra è ancora corrotta,
## sagoma viola e occhi rossi, a destra ha già i suoi colori. Solo disegno.

const CORRUPTED: Shader = preload("res://shaders/enamel_corrupted.gdshader")
const EYES: EyeMap = preload("res://data/config/eyes.tres")
const PURPLE: PackedColorArray = [Color(0.07, 0.024, 0.122), Color(0.137, 0.051, 0.239), Color(0.231, 0.094, 0.4), Color(0.353, 0.165, 0.58), Color(0.541, 0.31, 0.816)]
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
## Lo strappo, in pixel dal punto in cui passa.
const RIP: PackedVector2Array = [Vector2(70, -10), Vector2(-14, 190), Vector2(56, 330), Vector2(-60, 540), Vector2(20, 760), Vector2(-20, 1090)]
const RIP_WIDE: float = 9.0
const ROOM: Rect2 = Rect2(560.0, 130.0, 800.0, 560.0)
const RAYS_FROM: Vector2 = Vector2(960.0, 420.0)
## Quanto oltre l'occhio passa lo strappo.
const EYE_ROOM: float = 30.0

var _picture: Texture2D
var _tones: EnamelTones = Enamel.CONFIG.off
var _is_torn: bool = false
var _rays: EnamelSheet = EnamelSheet.new()
var _still: Control = Control.new()
var _saved: Control = Control.new()
var _ink: Control = Control.new()


func _init() -> void:
	for part: Control in [self, _rays, _still, _saved, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if part != self:
			add_child(part)
	for part: Control in [_still, _saved]:
		part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var dark: ShaderMaterial = ShaderMaterial.new()
	dark.shader = CORRUPTED
	dark.set_shader_parameter(&"low", PURPLE[1])
	dark.set_shader_parameter(&"mid", PURPLE[2])
	dark.set_shader_parameter(&"high", PURPLE[3])
	dark.set_shader_parameter(&"edge", Color(0.72, 0.52, 0.96))
	_still.material = dark
	_still.draw.connect(func() -> void: _draw_creature(_still, true))
	_saved.draw.connect(func() -> void: _draw_creature(_saved, false))
	_ink.draw.connect(_draw_rip)


func show_one(picture: Texture2D, tones: EnamelTones, torn: bool) -> void:
	_picture = picture
	_tones = tones
	_is_torn = torn
	_rays.begin()
	if torn:
		_rays.rays(_side(true), EnamelTones.of(PURPLE), RAYS_FROM, 0.1, 520.0, 0.0)
	_rays.rays(_side(false), tones, RAYS_FROM, 0.1, 520.0, 0.0)
	_rays.commit()
	for part: Control in [_still, _saved, _ink]:
		part.queue_redraw()


## Per le prove.
func shown_picture() -> Texture2D:
	return _picture


func is_torn() -> bool:
	return _is_torn


# --- Lo strappo -----------------------------------------------------------------------------------

# Metà dello schermo: quella ancora corrotta, o quella libera (senza strappo: tutto).
func _side(dark: bool) -> PackedVector2Array:
	if not _is_torn:
		return PackedVector2Array([Vector2(-60.0, -60.0), Vector2(VIEW.x + 60.0, -60.0), VIEW + Vector2(60.0, 60.0), Vector2(-60.0, VIEW.y + 60.0)])
	var torn: PackedVector2Array = _rip()
	if dark:
		return PackedVector2Array([Vector2(-60.0, -10.0)]) + torn + PackedVector2Array([Vector2(-60.0, VIEW.y + 10.0)])
	torn.reverse()
	return torn + PackedVector2Array([Vector2(VIEW.x + 60.0, -10.0), Vector2(VIEW.x + 60.0, VIEW.y + 10.0)])


func _rip() -> PackedVector2Array:
	var cut: float = _cut()
	var out: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in RIP:
		out.append(point + Vector2(cut, 0.0))
	return out


# Dove passa: appena oltre l'occhio più grande, che così resta rosso.
func _cut() -> float:
	var biggest: Vector3 = Vector3.ZERO
	for eye: Vector3 in EYES.eyes_for(_picture):
		if eye.z > biggest.z:
			biggest = eye
	if biggest.z <= 0.0:
		return RAYS_FROM.x
	var at: Vector2 = _spot(Vector2(biggest.x, biggest.y))
	return at.x + biggest.z * _picture.get_width() * _zoom() + EYE_ROOM - bend(at.y)


## Di quanto lo strappo è di lato a quell'altezza dello schermo.
static func bend(y: float) -> float:
	for k: int in RIP.size() - 1:
		if y <= RIP[k + 1].y:
			return remap(clampf(y, RIP[k].y, RIP[k + 1].y), RIP[k].y, RIP[k + 1].y, RIP[k].x, RIP[k + 1].x)
	return RIP[-1].x


func _zoom() -> float:
	var used: Rect2 = ChoiceHero.used_of(_picture)
	return minf(ROOM.size.x / used.size.x, ROOM.size.y / used.size.y)


func _spot(share: Vector2) -> Vector2:
	var used: Rect2 = ChoiceHero.used_of(_picture)
	var from: Vector2 = Vector2(ROOM.get_center().x - used.size.x * _zoom() * 0.5, ROOM.end.y - used.size.y * _zoom())
	return from + (share * _picture.get_size() - used.position) * _zoom()


func _draw_creature(canvas: Control, dark: bool) -> void:
	if _picture == null or (dark and not _is_torn):
		return
	var used: Rect2 = ChoiceHero.used_of(_picture)
	var area: Vector2 = used.size * _zoom()
	Enamel.face(canvas, _picture, used, Vector2(ROOM.get_center().x, ROOM.end.y - area.y * 0.5), area.x, _side(dark), 0.0, Color.WHITE, not dark)


# Gli occhi rossi della parte ancora corrotta, e lo strappo.
func _draw_rip() -> void:
	if _picture == null or not _is_torn:
		return
	var dark: PackedVector2Array = _side(true)
	for eye: Vector3 in EYES.eyes_for(_picture):
		var at: Vector2 = _spot(Vector2(eye.x, eye.y))
		if Geometry2D.is_point_in_polygon(at, dark):
			var radius: float = maxf(eye.z * _picture.get_size().x * _zoom() * 0.85, 11.0)
			_ink.draw_circle(at, radius, Color(0.36, 0.0, 0.03))
			_ink.draw_circle(at, radius * 0.78, Color(0.96, 0.08, 0.06))
			_ink.draw_circle(at, radius * 0.34, Color(1.0, 0.78, 0.66))
	_ink.draw_polyline(_rip(), Enamel.CONFIG.ink, RIP_WIDE * 2.0 + 10.0)
	_ink.draw_polyline(_rip(), Enamel.CONFIG.paper, RIP_WIDE * 2.0)
