class_name AllOutBadge
extends HudPiece
## L'All-Out, in basso a destra (smalto; dal passo S2b lo schermo "respira"): mentre si carica è una gemma col
## suo tasto che si riempie dal basso; pieno, diventa una lastra d'oro che batte, perché si veda con la coda
## dell'occhio. Dopo un All-Out dice quanto vale di più la prossima mossa. Con Tab dice anche a quanto è.

const TURN: float = -0.04
## La gemma: dove sta, dallo spigolo in basso a destra.
const GEM_FROM: Vector2 = Vector2(72.0, 76.0)
const GEM: float = 36.0
const SETTING: float = 7.0
const KEY_SIZE: int = 50
## La lastra: il suo angolo in alto a sinistra, dallo spigolo.
const FROM_CORNER: Vector2 = Vector2(352.0, 118.0)
const AREA: Vector2 = Vector2(330.0, 78.0)
const FRAME: float = 12.0
const TITLE: String = "All-Out"
const TITLE_SIZE: int = 74
const TITLE_END: Vector2 = Vector2(296.0, 59.0)
const PLATE_GEM: float = 26.0
const PLATE_KEY_SIZE: int = 40
const NOTE_SIZE: int = 38
const BEAT: float = 0.03

var _charge: float = -1.0
var _most: float = 1.0
var _next: float = 1.0
var _swell: float = 0.0


## charge < 0: nella scena non c'è l'All-Out.
func set_charge(charge: float, maximum: float, next: float) -> void:
	_charge = charge
	_most = maxf(maximum, 0.001)
	_next = next


func is_ready() -> bool:
	return _charge >= _most


## Quello che si legge sopra: quanto vale di più la prossima mossa dopo l'All-Out, o, con Tab, la carica.
func said() -> String:
	if _next > 1.0:
		return "prossima mossa x%d" % int(_next)
	return "%d/%d" % [int(_charge), int(_most)] if details_held() else ""


func share() -> float:
	return clampf(_charge / _most, 0.0, 1.0)


func frame() -> Rect2:
	if _charge < 0.0:
		return Rect2()
	var from: Vector2 = size - (FROM_CORNER + Vector2(40.0, 34.0) if is_ready() else GEM_FROM + Vector2.ONE * (GEM + SETTING + 5.0))
	if not said().is_empty():
		from = from.min(Vector2(size.x - 24.0 - Enamel.wide(said(), NOTE_SIZE), from.y - 34.0))
	return Rect2(from, size - from)


func _process(delta: float) -> void:
	visible = _charge >= 0.0
	if not is_visible_in_tree():
		return
	_swell = move_toward(_swell, 1.0 if is_ready() else 0.0, delta / CONFIG.swell_seconds)
	# Piena batte: cresce appena attorno al suo tasto.
	pivot_offset = size - (FROM_CORNER if is_ready() else GEM_FROM)
	scale = Vector2.ONE * (1.0 + BEAT * pow(maxf(sin(Time.get_ticks_msec() * 0.006), 0.0), 3.0) if is_ready() else 1.0)
	super(delta)


func _signature() -> String:
	return "%d %.2f %d %s %s" % [int(share() * GEM * 2.0 / Enamel.CONFIG.grid), _swell, int(is_ready()), said(), size]


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	if not is_ready():
		_sheet.gem(size - GEM_FROM, GEM, colors.charge, share(), SETTING, true)
		return
	# La lastra esce dal bordo destro.
	var at: Vector2 = _plate_at()
	var plate: PackedVector2Array = Transform2D(TURN, at) * PackedVector2Array([Vector2.ZERO, Vector2(AREA.x, 0.0), Vector2(AREA.x - 10.0, AREA.y), Vector2(-14.0, AREA.y)])
	_sheet.plate(plate, colors.charge, FRAME, plate[0], plate[1], AREA.y - 12.0, EnamelSheet.FULL, 0.0, colors.gold)
	_sheet.gem(at + Vector2(0.0, 6.0), PLATE_GEM, colors.life, 1.0, 6.0, true)


func _plate_at() -> Vector2:
	return size - FROM_CORNER + Vector2(AREA.x * pow(1.0 - _swell, 2.0), 0.0)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	if is_ready():
		var place: Transform2D = Transform2D(TURN, _plate_at())
		Enamel.write(_ink, place * TITLE_END, TITLE, TITLE_SIZE, colors.dark_ink, 1.0, TURN, false)
		Enamel.write(_ink, _plate_at() + Vector2(-1.0, 20.0), "Q", PLATE_KEY_SIZE, colors.paper, 0.5)
	else:
		Enamel.write(_ink, size - GEM_FROM + Vector2(-1.0, 17.0), "Q", KEY_SIZE, colors.paper, 0.5)
	Enamel.write(_ink, Vector2(size.x - 24.0, size.y - (FROM_CORNER.y + 26.0 if is_ready() else GEM_FROM.y + GEM + 22.0)), said(), NOTE_SIZE, colors.bright, 1.0)
