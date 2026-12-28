class_name FocusSquad
extends HudPiece
## La squadra nel Focus, in basso a sinistra (smalto, passo S3): i musi stanno dove stanno sempre, ma adesso si
## scelgono. Quello aperto è grande e acceso, gli altri in ombra se non hanno niente da lanciare; la gemma col
## numero è il loro tasto, quella gialla in alto il posto in coda. Sotto, a che punto è ognuno; sopra, in giallo,
## quello che serve sapere adesso ("rientra +40%"). In basso a destra, sulla banda nera, i comandi.
## Solo disegno e misure: i dati glieli dà TechniqueWheel. Tempo reale.

const LEFT: float = 104.0
const STEP: float = 178.0
const UP: float = 116.0
const REACH: float = 62.0
const REACH_OPEN: float = 78.0
const FACE_WIDTH: float = 84.0
const FACE_OPEN: float = 108.0
const LINE_UP: float = 24.0
const LINE_SIZE: int = 26
const LINE_ROOM: float = 168.0
const TAG_STEP: float = 26.0
const KEYS_UP: float = 26.0
const KEYS_RIGHT: float = 1892.0
const KEYS_SIZE: int = 26
const LAST_SIZE: int = 42


class Face:
	var name: String = ""
	var tones: EnamelTones = Enamel.CONFIG.off
	var picture: Texture2D
	var face: Rect2 = Rect2()
	var line: String = ""  # "ardore 3/5", "2 di 3 pronte", "a terra"
	var tag: String = ""
	var place: int = 0  # il posto in coda (0 = non c'è)
	var is_open: bool = false
	var is_ready: bool = true  # ha qualcosa da lanciare
	var is_lit: bool = false  # il mouse ci sta sopra
	var is_down: bool = false


var _faces: Array[Face] = []
var _keys: Array[Array] = []  # i comandi: [tasto, cosa fa]; l'ultimo è il più grande


func show_squad(faces: Array[Face]) -> void:
	_faces = faces


## Da sinistra a destra: l'ultimo è quello che chiude il Focus.
func show_keys(keys: Array[Array]) -> void:
	_keys = keys


func keys_text() -> String:
	return "  ".join(_keys.map(func(pair: Array) -> String: return "%s %s" % pair))


func face_count() -> int:
	return _faces.size()


func _middle(k: int) -> Vector2:
	return Vector2(LEFT + STEP * k, size.y - UP - (12.0 if _faces[k].is_open else 0.0))


## Dove si clicca per aprire il mostro in quel posto.
func face_rect(k: int) -> Rect2:
	return Rect2(LEFT + STEP * k - REACH_OPEN, size.y - UP - REACH_OPEN - 12.0, REACH_OPEN * 2.0, REACH_OPEN * 2.0 + UP - REACH_OPEN)


func face_at(point: Vector2) -> int:
	for k: int in _faces.size():
		if face_rect(k).has_point(point):
			return k
	return -1


func _signature() -> String:
	var look: String = "%s %s|" % [size, keys_text()]
	for face: Face in _faces:
		look += "%s %s %s %d %d%d%d%d %d|" % [face.name, face.line, face.tag, face.place, int(face.is_open), int(face.is_ready), int(face.is_lit), int(face.is_down), face.picture.get_instance_id() if face.picture != null else 0]
	return look + str(HudPiece.details_held())


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _faces.size():
		var face: Face = _faces[k]
		var middle: Vector2 = _middle(k)
		var reach: float = REACH_OPEN if face.is_open else REACH
		var tones: EnamelTones = colors.off if face.is_down else face.tones
		HudStrip.rhombus(_sheet, middle, reach, tones, 1.0 if face.is_open or face.is_lit else 0.0, k, 12.0 if face.is_open else 8.0)
		_sheet.gem(middle + Vector2(-reach * 0.62, reach * 0.5), 19.0, colors.charge if face.is_open else colors.off, 1.0, 5.0, true)
		if face.place > 0:
			_sheet.gem(middle + Vector2(reach * 0.62, -reach * 0.5), 15.0, colors.charge, 1.0, 5.0, true)
		if face.tag != "":
			var lines: PackedStringArray = _tag_lines(face)
			var up: float = TAG_STEP * (lines.size() - 1)
			var half: float = Array(lines).map(func(line: String) -> float: return Enamel.wide(line, LINE_SIZE)).max() * 0.5
			var tag: Vector2 = _tag_at(k)
			_sheet.flat(Enamel.shifted(PackedVector2Array([Vector2(-half - 9.0, -23.0 - up), Vector2(half + 7.0, -26.0 - up), Vector2(half + 3.0, 7.0), Vector2(-half - 13.0, 9.0)]), tag + Vector2(4.0, 5.0)), colors.shadow)
			_sheet.flat(Enamel.shifted(PackedVector2Array([Vector2(-half - 9.0, -23.0 - up), Vector2(half + 7.0, -26.0 - up), Vector2(half + 3.0, 7.0), Vector2(-half - 13.0, 9.0)]), tag), colors.bright)


func _tag_at(k: int) -> Vector2:
	return _middle(k) - Vector2(0.0, (REACH_OPEN if _faces[k].is_open else REACH) + 4.0)


static func _tag_lines(face: Face) -> PackedStringArray:
	return Enamel.wrapped(face.tag, LINE_SIZE, LINE_ROOM - 12.0)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _faces.size():
		var face: Face = _faces[k]
		var middle: Vector2 = _middle(k)
		var reach: float = REACH_OPEN if face.is_open else REACH
		var is_bright: bool = face.is_open or face.is_lit
		if face.picture != null:
			var tint: Color = HudStrip.DOWN_TINT if face.is_down else Color.WHITE if is_bright or face.is_ready else Color(0.5, 0.5, 0.56)
			HudStrip.portrait(_ink, face.picture, face.face, middle, reach, HudStrip.face_wide(face.picture, face.face, FACE_OPEN if face.is_open else FACE_WIDTH), reach * 0.72, 18.0, 12.0 if face.is_open else 8.0, tint)
		Enamel.write(_ink, middle + Vector2(-reach * 0.62 - 1.0, reach * 0.5 + 10.0), str(k + 1), 32, colors.dark_ink if face.is_open else colors.paper, 0.5, 0.0, not face.is_open)
		if face.place > 0:
			Enamel.write(_ink, middle + Vector2(reach * 0.62 - 1.0, -reach * 0.5 + 8.0), str(face.place), 26, colors.dark_ink, 0.5, 0.0, false)
		# Con Tab, o col mouse sopra, il nome.
		var line: String = face.name if HudPiece.details_held() or face.is_lit and not face.is_open else face.line
		Enamel.write(_ink, Vector2(middle.x, size.y - LINE_UP), line, Enamel.fit(line, LINE_SIZE, LINE_ROOM), colors.danger if face.is_down else colors.paper if is_bright or face.is_ready else FocusMoves.UNREADY, 0.5)
		var lines: PackedStringArray = _tag_lines(face)
		for n: int in (lines.size() if face.tag != "" else 0):
			Enamel.write(_ink, _tag_at(k) - Vector2(0.0, TAG_STEP * (lines.size() - 1 - n)), lines[n], LINE_SIZE, colors.dark_ink, 0.5, 0.0, false)
	var right: float = KEYS_RIGHT
	for k: int in range(_keys.size() - 1, -1, -1):
		var tall: int = LAST_SIZE if k == _keys.size() - 1 else KEYS_SIZE
		var at: float = size.y - KEYS_UP
		right -= Enamel.wide(_keys[k][1], tall)
		Enamel.write(_ink, Vector2(right, at), _keys[k][1], tall, colors.paper)
		right -= Enamel.wide(_keys[k][0], tall) + tall * 0.28
		Enamel.write(_ink, Vector2(right, at), _keys[k][0], tall, colors.bright)
		right -= 44.0
