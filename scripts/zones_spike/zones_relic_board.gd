class_name ZonesRelicBoard
extends EnamelBoard
## I cimeli fra cui scegliere (smalto, passo S6, bozzetto H3): medaglioni di pietra in riga. Quello guardato è
## grande, gira davvero (RelicView) e ha dietro una scheggia di raggi del suo colore; gli altri sono in ombra
## col loro nome. Sotto, su una targa, cosa fa nella partita e nel duello. Solo disegno e puntamento: la
## schermata è ZonesRelicScreen.

const TITLE_AT: Vector2 = Vector2(64.0, 92.0)
const TITLE: int = 78
const PLACE: int = 40
const LINE: int = 30
const WHOLE: float = 1840.0
const LIT_WIDE: float = 820.0
const NARROW: float = 480.0
const TOP: float = 126.0
const LOW: float = 716.0
const LIT_AT: float = 404.0
const REST_AT: float = 392.0
const LIT_RADIUS: float = 254.0
const REST_RADIUS: float = 168.0
const PLATE: Rect2 = Rect2(110.0, 738.0, 1700.0, 212.0)
const NAME: int = 74
const SENTENCE: int = 33
const DUEL: int = 30
const STICKER: Shader = preload("res://shaders/sticker_outline.gdshader")

var _relics: Array[RelicData] = []
var _title: String = ""
var _place: String = ""
var _who: String = ""
var _view: RelicView


func _init() -> void:
	super()
	# Certi cimeli sono scuri come il medaglione: il bordo chiaro li stacca.
	var coat: ShaderMaterial = ShaderMaterial.new()
	coat.shader = STICKER
	coat.set_shader_parameter(&"width", 4.0)
	_faces.material = coat


func fill(relics: Array[RelicData], title: String, place: String, who: String, view: RelicView) -> void:
	_relics = relics
	_title = title
	_place = place
	_who = who
	_view = view
	begin(relics.size(), 0, true)


func shown_title() -> String:
	return _title


## Per le prove: chi si guarda, e la sua figura.
func shown_name() -> String:
	return _relics[_cursor].display_name


func shown_picture() -> Texture2D:
	return _view.get_texture() if _view != null and _view.is_running() else _relics[_cursor].picture


func _narrow() -> float:
	return minf((WHOLE - LIT_WIDE) / maxf(_count - 1, 1.0), NARROW)


func rect_of(k: int, at_rest: bool = false) -> Rect2:
	var span: Vector2 = _span(k, at_rest, 960.0, _narrow(), LIT_WIDE, 0.0)
	return Rect2(span.x, TOP, span.y, LOW - TOP)


func _center(k: int, at_rest: bool = false) -> Vector2:
	return Vector2(rect_of(k, at_rest).get_center().x, lerpf(REST_AT, LIT_AT, share_of(k, at_rest)))


func _radius(k: int, at_rest: bool = false) -> float:
	return lerpf(minf(REST_RADIUS, _narrow() * 0.4), LIT_RADIUS, share_of(k, at_rest))


func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	out.append([_title, TITLE, TITLE_AT, colors.paper])
	out.append([_place, PLACE, Vector2(1880.0 - Enamel.wide(_place, PLACE), 84.0), colors.bright])
	for k: int in _count:
		if k == _cursor:
			continue
		var big: int = 40 if _narrow() > 300.0 else 26
		EnamelBoard.lines(out, [[_relics[k].display_name, Color(0.86, 0.84, 0.9)]], Vector2(rect_of(k, true).get_center().x, REST_AT + _radius(k, true) + 86.0), big, big * 1.05, _narrow() - 8.0, true)
	var relic: RelicData = _relics[_cursor]
	out.append(EnamelBoard.centered(relic.display_name, NAME, 960.0, PLATE.position.y + 74.0, colors.paper))
	out.append([RelicData.FAMILY_NAMES[relic.family], LINE, Vector2(PLATE.position.x + 60.0, PLATE.position.y + 66.0), Enamel.tinted(relic.color).tones[4]])
	if _who != "":
		out.append([_who, LINE, Vector2(PLATE.end.x - 70.0 - Enamel.wide(_who, LINE), PLATE.position.y + 66.0), DIM])
	var room: float = PLATE.size.x - 90.0
	# Sulla riga se ci sta, se no un po' più piccola: mai sotto il minimo.
	var sentence: int = Enamel.fit(relic.sentence, SENTENCE, room)
	var duel: String = "Nel duello: %s%s" % [relic.duel_sentence.left(1).to_lower(), relic.duel_sentence.substr(1)]
	out.append(EnamelBoard.centered(relic.sentence, sentence, 960.0, PLATE.position.y + 124.0, colors.paper))
	out.append(EnamelBoard.centered(duel, Enamel.fit(duel, DUEL, room), 960.0, PLATE.position.y + 170.0, colors.bright))
	return out


func _carve_board() -> void:
	if _cursor < 0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	# Prima gli altri, poi quello guardato, che ci passa sopra.
	for turn: int in 2:
		for k: int in _count:
			if (k == _cursor) != (turn == 1):
				continue
			var at: Vector2 = _center(k)
			var share: float = _shares[k]
			var tones: EnamelTones = Enamel.tinted(_relics[k].color)
			if share > 0.1:
				var shape: PackedVector2Array = PackedVector2Array()
				for tip: Vector2 in [Vector2(-60.0, -286.0), Vector2(170.0, -262.0), Vector2(410.0, -166.0), Vector2(392.0, 90.0), Vector2(200.0, 262.0), Vector2(-190.0, 272.0), Vector2(-394.0, 110.0), Vector2(-410.0, -146.0)]:
					shape.append(at + tip * share)
				_low.flat(Enamel.shifted(shape, Vector2(12.0, 14.0)), colors.shadow)
				_low.rays(shape, tones, at, 0.1, 380.0, 12.0)
			_low.gem(at, _radius(k), colors.off if k == _cursor else Enamel.dimmed(tones), 1.0, lerpf(16.0, 24.0, share), true)
			var key: float = lerpf(minf(38.0, _narrow() * 0.18), 54.0, share)
			_high.gem(at + Vector2(0.0, _radius(k) + 14.0), key, colors.charge if k == _cursor else colors.off, 1.0, 7.0, true)
	_carve_title(_title, TITLE, TITLE_AT, Enamel.wide(_title, TITLE) + 20.0, 132.0)
	var wide: float = Enamel.wide(_place, PLACE)
	_high.flat(PackedVector2Array([Vector2(1830.0 - wide, 34.0), Vector2(1960.0, 24.0), Vector2(1960.0, 106.0), Vector2(1846.0 - wide, 112.0)]), colors.ink)
	var plate: PackedVector2Array = PackedVector2Array([Vector2(0.0, 26.0), Vector2(290.0, 4.0), Vector2(1370.0, 0.0), Vector2(1700.0, 22.0), Vector2(1672.0, 198.0), Vector2(900.0, 212.0), Vector2(28.0, 200.0)])
	_high.flat(Enamel.shifted(plate, PLATE.position + Vector2(9.0, 11.0)), colors.shadow)
	_high.flat(Enamel.shifted(plate, PLATE.position), colors.paper)
	var inner: PackedVector2Array = PackedVector2Array()
	for tip: Vector2 in plate:
		inner.append(PLATE.position + Vector2(clampf(tip.x, 15.0, 1685.0), clampf(tip.y, 12.0, 200.0)) + Vector2(4.0 if tip.x < 200.0 else -4.0 if tip.x > 1500.0 else 0.0, 4.0 if tip.y < 60.0 else -5.0))
	_high.flat(inner, colors.ink)


func _draw_figures() -> void:
	for turn: int in 2:
		for k: int in _count:
			if (k == _cursor) != (turn == 1):
				continue
			var picture: Texture2D = shown_picture() if k == _cursor else _relics[k].picture
			var wide: float = _radius(k) * (2.1 if picture != _relics[k].picture else 1.5)
			Enamel.face(_faces, picture, Rect2(), _center(k), wide, PackedVector2Array(), 0.0, Color.WHITE if k == _cursor else Color(0.72, 0.72, 0.76))


func _write() -> void:
	for text: Array in texts():
		if text[2] == TITLE_AT:
			Enamel.write(_ink, TITLE_AT, _title, TITLE, Enamel.CONFIG.paper)
		else:
			Enamel.write(_ink, text[2], text[0], text[1], text[3])
	for k: int in _count:
		var key: int = 66 if k == _cursor else mini(46, int(_narrow() * 0.24))
		Enamel.write(_ink, _center(k) + Vector2(-1.0, _radius(k) + 14.0 + key * 0.32), str(k + 1), key, Enamel.CONFIG.dark_ink if k == _cursor else Enamel.CONFIG.paper, 0.5, 0.0, k != _cursor)
