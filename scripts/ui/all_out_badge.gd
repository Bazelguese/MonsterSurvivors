class_name AllOutBadge
extends HudPiece
## L'All-Out, sopra lo spicchio del domatore: una targhetta che si riempie; piena è tutta oro
## e batte, perché si veda con la coda dell'occhio. Dopo un All-Out dice quanto vale di più la
## prossima mossa.

const AREA: Vector2 = Vector2(258.0, 50.0)
## Quanto dista dagli spigoli in basso a destra il suo angolo in alto a sinistra.
const FROM_CORNER: Vector2 = Vector2(280.0, 304.0)
const SKEW: float = 8.0
const CAP: float = 34.0

var _charge: float = -1.0
var _most: float = 1.0
var _next: float = 1.0


## charge < 0: nella scena non c'è l'All-Out.
func set_charge(charge: float, maximum: float, next: float) -> void:
	_charge = charge
	_most = maxf(maximum, 0.001)
	_next = next


func is_ready() -> bool:
	return _charge >= _most


## Quello che si legge a destra: la carica, "!" se è pieno, "x2" dopo l'All-Out.
func said() -> String:
	return "x%d" % int(_next) if _next > 1.0 else "!" if is_ready() else str(int(_charge))


func frame() -> Rect2:
	return Rect2(size - FROM_CORNER, AREA).grow_individual(SKEW, 0.0, SKEW, 0.0) if _charge >= 0.0 else Rect2()


func _draw() -> void:
	if _charge < 0.0:
		return
	var rect: Rect2 = Rect2(size - FROM_CORNER, AREA)
	var is_full: bool = is_ready()
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	if is_full:
		ElectricUi.outline(self, ElectricUi.shape(rect, SKEW), Color(GOLD, 0.18 + 0.3 * beat), 18.0)
	plate(self, rect, GOLD, SKEW)
	var full: float = (AREA.x - 8.0) * clampf(_charge / _most, 0.0, 1.0)
	if full > 1.0:
		draw_colored_polygon(ElectricUi.shape(Rect2(rect.position + Vector2(4.0, 5.0), Vector2(full, AREA.y - 12.0)), SKEW - 1.0), GOLD.lightened(0.25 * beat) if is_full else GOLD.lerp(BACK, 0.42))
	key_cap(self, rect.position + Vector2(30.0, 24.0), "Q", CAP)
	var base: float = rect.position.y + 36.0
	if is_full:
		ElectricUi.letters(self, ElectricUi.title_font(), Vector2(rect.position.x + 62.0, base), "ALL-OUT", 32, BACK, 1.0)
		ElectricUi.letters(self, ElectricUi.title_font(), Vector2(rect.end.x - 16.0, base), said(), 32, BACK, 0.6, 1.0)
	else:
		ink(self, ElectricUi.title_font(), Vector2(rect.position.x + 62.0, base), "ALL-OUT", 32, ElectricUi.style().white)
		ink(self, ElectricUi.title_font(), Vector2(rect.end.x - 16.0, base), said(), 32, GOLD, 1.0)
