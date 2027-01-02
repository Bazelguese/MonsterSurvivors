class_name FirstPage
extends Control
## Le due pagine della prima schermata in smalto (scelta da Davide il 2027-01-01, "A": lo schedario). "Con chi
## parti?": lo schedario coi mostri (FirstCabinet), le statistiche di quello guardato (FirstFigure), chi è o cosa
## fa una mossa (FirstCard), la tabella delle mosse (FirstMoves). "Come combatti?": le classi (FirstClasses).
## Riceve un FirstState e lo fa disegnare ai suoi pezzi; tiene insieme le scritte (items) e i posti da cliccare
## (spot_at). Dietro c'è la scena di ShopStage. Gira a tempo reale.

## Le scritte stanno entrando: dietro può scurirsi.
signal came_in

const CHART: TypeChart = preload("res://data/types/chart.tres")
## I tasti 1 e 2 scelgono la passiva.
const PASSIVE_KEYS: int = 2
const KIND_WORDS: PackedStringArray = ["Colpo", "Disturbo", "Potenzia", "Cura", "Difesa", "Scatto", "Campo"]
const UNKNOWN: String = "???"


class Item:
	var at: Vector2
	var text: String
	var size: int
	var color: Color
	## Dove sta, sullo schermo.
	var box: Rect2


## Un posto da cliccare: cosa fa e su chi. Quelli a rombo non prendono gli angoli.
class Spot:
	var box: Rect2
	var what: StringName
	var which: int
	var is_diamond: bool = false

	func has(point: Vector2) -> bool:
		if not is_diamond:
			return box.has_point(point)
		var away: Vector2 = (point - box.get_center()).abs()
		return away.x + away.y <= box.size.x * 0.5


@export var config: FirstScreenConfig

var _state: FirstState
var _shelf: BonesShelf
var _pointed: Array = [&"", -1]
var _cabinet: FirstCabinet = FirstCabinet.new()
var _figure: FirstFigure = FirstFigure.new()
var _moves: FirstMoves = FirstMoves.new()
var _card: FirstCard = FirstCard.new()
var _classes: FirstClasses = FirstClasses.new()
var _extra: FirstExtra = FirstExtra.new()
## Quanto manca alle scritte, e quanto sono entrate (0-1).
var _wait: float = 0.0
var _enter: float = 1.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for part: FirstPart in _parts():
		part.page = self
		part.visible = false
		add_child(part)


func setup(shelf: BonesShelf) -> void:
	_shelf = shelf


## Le scritte entrano fra tanti secondi: prima si guarda il posto.
func wait_for(seconds: float) -> void:
	_wait = seconds
	_enter = 0.0
	_slide()


## Entrano adesso. Vero se stavano ancora aspettando.
func hurry() -> bool:
	var was_waiting: bool = _wait > 0.0
	_wait = 0.0
	return was_waiting


func is_waiting() -> bool:
	return _wait > 0.0


func show_state(state: FirstState) -> void:
	_state = state
	for part: FirstPart in _parts():
		part.visible = shown_in(part, state)
		if part.visible:
			part.state = state
			part.advance(0.0)
			part.repaint(state)
		else:
			part.items.clear()
			part.spots.clear()


func shown_in(part: FirstPart, state: FirstState) -> bool:
	if part == _extra:
		return state.trials_open or state.sure != ""
	if part == _card:
		return true
	return (part == _classes) == (state.step == FirstState.Step.CLASS)


func pointed() -> Array:
	return _pointed


func shelf() -> BonesShelf:
	return _shelf


## Il mouse è qui: il posto sotto si accende. Torna vero se è cambiato.
func point_at(place: Vector2) -> bool:
	var spot: Spot = spot_at(place)
	var now: Array = [spot.what, spot.which] if spot != null else [&"", -1]
	if now == _pointed:
		return false
	_pointed = now
	return true


func spot_at(place: Vector2) -> Spot:
	var parts: Array[FirstPart] = _parts()
	parts.reverse()
	for part: FirstPart in parts:
		if not part.visible:
			continue
		for spot: Spot in part.spots:
			if spot.has(place):
				return spot
	return null


func name_of(index: int) -> String:
	return UNKNOWN if _state.is_missing(index) else _state.monsters[index].name_at(0)


## Se è una delle mosse che imparano tutti.
func is_common(move: TechniqueData) -> bool:
	var common: CommonMovesData = _state.monster().common_moves
	return common != null and common.entries.any(func(entry: MoveEntry) -> bool: return entry.move == move)


# --- Le frasi ---------------------------------------------------------------------------------

static func does(move: TechniqueData, element: TypeData) -> String:
	var said: String = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element)).replace(" · ", ", ").trim_suffix(".")
	return said if said != "" else "Solo danno"  # Whiplash


static func capital(said: String) -> String:
	return said.left(1).to_upper() + said.substr(1)


## "Nel duello: ..." con le prime parole accese; i puntini diventano virgole.
static func split(line: String) -> Array[Array]:
	var plain: String = line.replace(" · ", ", ").trim_suffix(".") + "."
	var at: int = plain.find(": ")
	if at == -1:
		return [[plain, FirstPart.BONE]]
	return [[plain.left(at + 1), FirstPart.GOLD], [capital(plain.substr(at + 2)), FirstPart.BONE]]


## Per chi ha due elementi: quale usa per le mosse che prendono il suo (tasto J).
static func own_words(data: MonsterData, stage: int = 0) -> String:
	return "Assalto e Stuzzica di %s" % data.own_element(stage).display_name


# --- Per le prove -----------------------------------------------------------------------------

func items() -> Array[Item]:
	var all: Array[Item] = []
	for part: FirstPart in _parts():
		all.append_array(part.items)
	return all


func all_spots() -> Array[Spot]:
	var all: Array[Spot] = []
	for part: FirstPart in _parts():
		all.append_array(part.spots)
	return all


func spot_of(what: StringName, which: int = -1) -> Rect2:
	for spot: Spot in all_spots():
		if spot.what == what and (which == -1 or spot.which == which):
			return spot.box
	return Rect2()


func spots(what: StringName) -> int:
	return all_spots().filter(func(spot: Spot) -> bool: return spot.what == what).size()


## Tutto quello che c'è scritto, di fila.
func told() -> String:
	return " ".join(items().map(func(item: Item) -> String: return item.text))


func cabinet() -> FirstCabinet:
	return _cabinet


func figure() -> FirstFigure:
	return _figure


# --- Movimento --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _state == null or not is_visible_in_tree():
		return
	if _wait > 0.0:
		_wait -= delta
	elif _enter < 1.0:
		if _enter == 0.0:
			came_in.emit()
		_enter = minf(_enter + delta / config.enter_seconds, 1.0)
		_slide()
	for part: FirstPart in _parts():
		if not part.visible:
			continue
		var was_moving: bool = part.is_moving()
		part.advance(delta)
		if was_moving:
			part.repaint(_state)


func _slide() -> void:
	for part: FirstPart in _parts():
		part.position = part.enters_from * pow(1.0 - _enter, 3.0)


func _parts() -> Array[FirstPart]:
	return [_cabinet, _figure, _moves, _card, _classes, _extra]
