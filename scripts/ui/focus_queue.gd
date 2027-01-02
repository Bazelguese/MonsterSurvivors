class_name FocusQueue
extends HudPiece
## La coda del Focus, in alto a destra (smalto, passo S3): un posto per mossa, nell'ordine in cui partiranno.
## Il muso dice chi la lancia, la lama la mossa e quanti nemici prende; sotto, i caratteri dei colpi legati (gemma
## accesa = vale) e il danno in più della classe; con Tab anche quanto è costata. La mossa che si sta mirando ha il bordo
## bianco. Un posto libero è una gemma spenta. Resta anche mentre si mira.
## Solo disegno e misure: i posti glieli dà TechniqueWheel. Tempo reale.

const TOP: float = 30.0
const STEP: float = 92.0
const LEFT: float = 1460.0
## Ogni posto comincia un po' più a destra di quello prima.
const SHIFT: float = 8.0
const RIGHT: float = 1896.0
const TALL: float = 50.0
const FACE: float = 40.0
const FACE_WIDTH: float = 54.0
const NAME_SIZE: int = 40
const REACH_SIZE: int = 28
const SMALL_SIZE: int = 24
const NAME_AT: float = 44.0
const LOW_LINE: float = 79.0
const MARK: float = 7.0


## Un posto della coda.
class Place:
	var name: String = ""  # vuoto = posto libero
	var tones: EnamelTones = Enamel.CONFIG.off
	var picture: Texture2D
	var face: Rect2 = Rect2()
	var is_aimed: bool = false  # si sta mirando: non è ancora in coda
	var cost: int = 0
	var reach: String = ""  # "prende 5", "arriva a 12", "si spezza"
	var is_broken: bool = false
	var characters: Array = []  # [nome, se vale]
	var boost: String = ""  # il danno in più della classe


var _places: Array[Place] = []


func show_places(places: Array[Place]) -> void:
	_places = places


func place_count() -> int:
	return _places.size()


## Il riquadro del posto numero place: la lama e la riga sotto.
func rect(place: int) -> Rect2:
	var left: float = LEFT + SHIFT * place
	return Rect2(left, TOP + STEP * place, 1920.0 - left, STEP - 4.0)


## Le scritte del posto, come si disegnano: [scritta, grandezza, sinistra, linea di base, cos'è]. Anche per le prove.
func texts(place: int) -> Array[Array]:
	var shown: Place = _places[place]
	if shown.name == "":
		return []
	var box: Rect2 = rect(place)
	var out: Array[Array] = []
	var reach: String = shown.reach if shown.reach != "" else "mira!" if shown.is_aimed else ""
	var reach_wide: float = Enamel.wide(reach, REACH_SIZE)
	var left: float = box.position.x + NAME_AT
	var line: float = box.position.y + TALL * 0.5
	var room: float = RIGHT - left - (reach_wide + 16.0 if reach != "" else 0.0)
	var called: String = Enamel.shortened(shown.name, room)
	var name_size: int = Enamel.fit(called, NAME_SIZE, room)
	out.append([called, name_size, left, line + name_size * 0.3, &"name"])
	if reach != "":
		out.append([reach, REACH_SIZE, RIGHT - reach_wide, line + REACH_SIZE * 0.3, &"broken" if shown.is_broken else &"reach"])
	# Sotto: da destra la classe (e con Tab il costo), poi i caratteri nello spazio che resta.
	line = box.position.y + LOW_LINE
	var right: float = RIGHT
	if HudPiece.details_held():
		right -= Enamel.wide(str(shown.cost), SMALL_SIZE)
		out.append([str(shown.cost), SMALL_SIZE, right, line, &"cost"])
		right -= 34.0
	if shown.boost != "":
		right -= Enamel.wide(shown.boost, SMALL_SIZE)
		out.append([shown.boost, SMALL_SIZE, right, line, &"boost"])
	var x: float = left - 4.0
	for mark: Array in shown.characters:
		var wide: float = Enamel.wide(mark[0], SMALL_SIZE)
		if x + 22.0 + wide > right - 8.0:
			break
		out.append([mark[0], SMALL_SIZE, x + 22.0, line, &"on" if mark[1] else &"off"])
		x += 22.0 + wide + 12.0
	return out


func _signature() -> String:
	var look: String = ""
	for place: Place in _places:
		look += "%s %d %d %s %d %s %s %d|" % [place.name, place.tones.get_instance_id(), place.cost, place.reach, int(place.is_aimed), place.characters, place.boost, place.picture.get_instance_id() if place.picture != null else 0]
	return look + str(HudPiece.details_held())


func _middle(place: int) -> Vector2:
	return rect(place).position + Vector2(0.0, TALL * 0.5 + 8.0)


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _places.size():
		var place: Place = _places[k]
		var box: Rect2 = rect(k)
		var middle: Vector2 = _middle(k)
		if place.name == "":
			_sheet.gem(middle, 20.0, colors.off, 1.0, 6.0)
			continue
		if place.is_aimed:
			_sheet.flat(Enamel.blade(box.position + Vector2(-20.0, -7.0), Vector2(500.0, TALL + 14.0), -0.012, 0.0), colors.paper)
		var from: Vector2 = box.position + Vector2(-4.0, 1.0)
		_sheet.plate(Enamel.blade(from, Vector2(490.0, TALL), -0.012, 0.0), place.tones, 6.0, from, from + Vector2(490.0, 0.0), TALL, EnamelSheet.FULL, 0.0, null, null, not place.is_aimed)
		HudStrip.rhombus(_sheet, middle, FACE, place.tones, 1.0, k, 7.0)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _places.size():
		var place: Place = _places[k]
		var middle: Vector2 = _middle(k)
		if place.name == "":
			Enamel.write(_ink, middle + Vector2(-1.0, 9.0), str(k + 1), 28, FocusMoves.UNREADY, 0.5)
			continue
		if place.picture != null:
			HudStrip.portrait(_ink, place.picture, place.face, middle, FACE, HudStrip.face_wide(place.picture, place.face, FACE_WIDTH), 28.0, 12.0, 7.0, Color.WHITE)
		# Il numero sta sul fianco del muso, giallo come tutto quello che conta.
		Enamel.pip(_ink, middle + Vector2(-34.0, 24.0), 17.0, colors.charge)
		Enamel.write(_ink, middle + Vector2(-35.0, 33.0), str(k + 1), 28, colors.dark_ink, 0.5, 0.0, false)
		for text: Array in texts(k):
			var at: Vector2 = Vector2(text[2], text[3])
			var tint: Color = colors.paper
			match text[4]:
				&"broken":
					tint = colors.danger
				&"cost":
					tint = colors.focus.tones[4]
					Enamel.pip(_ink, at + Vector2(-14.0, -8.0), MARK, colors.focus)
				&"boost":
					tint = colors.bright
				&"on":
					Enamel.pip(_ink, at + Vector2(-13.0, -8.0), MARK, colors.charge)
				&"off":
					tint = FocusMoves.UNREADY
					Enamel.pip(_ink, at + Vector2(-13.0, -8.0), MARK, colors.off)
			Enamel.write(_ink, at, text[0], text[1], tint)
