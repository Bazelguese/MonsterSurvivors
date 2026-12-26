class_name ZonesErrandHud
extends CanvasLayer
## Le scritte delle attività (prova sulla brughiera, pezzo C4): il simbolo e il nome sopra
## ognuna, la fascia in alto quando ci si è vicini con cosa fare e cosa dà, la freccia verso
## quella che chiama, quante creature del branco sono rimaste, e nel Focus cosa farebbe la
## mossa a una vena o a una pietra. Solo disegno; mappa e radar sono di ZonesHud.

@export var config: ZonesConfig
@export var terrain: TerrainData

## Sopra le bande nere del Focus (45) e l'HUD (50), sotto la mira (55).
const LAYER: int = 52
const NEAR: float = 24.0
const SIGN_HEIGHT: float = 4.4
const SIGN_SIZE: float = 34.0
const BANNER_TOP: float = 150.0
const BANNER_SIZE: Vector2 = Vector2(660.0, 102.0)
const NOTCH: Vector2 = Vector2(22.0, 12.0)
const FULL: Color = Color(1.0, 0.82, 0.29)
const EMPTY: Color = Color(0.13, 0.1, 0.17, 0.92)
const REFUSED: Color = Color(0.85, 0.87, 0.9)
const AIM_UP: float = 52.0
const PACK_AT: Vector2 = Vector2(46.0, 330.0)


class Sheet:
	extends Control
	var hud: ZonesErrandHud

	func _draw() -> void:
		hud._draw_on(self)


var _sheet: Sheet
var _done: PackedByteArray = PackedByteArray()
var _spots: PackedVector2Array = PackedVector2Array()
var _guards: PackedInt32Array = PackedInt32Array()
var _hits: Dictionary[int, int] = {}
var _call: int = -1
var _pack: int = 0
var _tamer: Vector2 = Vector2.ZERO
var _playing: bool = false
var _choosing: bool = false
var _focus: bool = false
var _map_open: bool = false
var _charging: bool = false
var _aim: String = ""
var _aim_good: bool = false


func _ready() -> void:
	layer = LAYER
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)


func _process(_delta: float) -> void:
	_sheet.queue_redraw()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_guards.clear()
	for errand: ZonesErrandData in config.errands:
		_guards.append(errand.guards)


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_playing = true


## Chiusi col gigante: qui non serve più niente.
func on_arena_entered(_index: int) -> void:
	_playing = false


func on_states_changed(done: PackedByteArray) -> void:
	_done = done


func on_spots_changed(spots: PackedVector2Array) -> void:
	_spots = spots


func on_guards_changed(errand: int, left: int) -> void:
	_guards[errand] = left


func on_vein_struck(errand: int, hits: int, _most: int) -> void:
	_hits[errand] = hits


func on_call_changed(errand: int) -> void:
	_call = errand


func on_pack_changed(count: int) -> void:
	_pack = count


func on_aim_told(_at: Vector2, text: String, good: bool) -> void:
	_aim = text
	_aim_good = good


## Da ZonesEvents: nella grande carica in alto c'è il numero.
func on_charge_changed(active: bool) -> void:
	_charging = active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_map_toggled(is_open: bool) -> void:
	_map_open = is_open


# --- Per le prove -------------------------------------------------------------------------

## L'attività a cui si è vicini (-1 = nessuna).
func near() -> int:
	var best: int = -1
	for k: int in _spots.size():
		if _done[k] == 0 and _tamer.distance_to(_spots[k]) < NEAR and (best < 0 or _tamer.distance_to(_spots[k]) < _tamer.distance_to(_spots[best])):
			best = k
	return best


## Cosa resta da fare.
func task_line(k: int) -> String:
	var errand: ZonesErrandData = config.errands[k]
	if errand.kind == ZonesErrandData.Kind.PACK:
		return "%s: ancora %d" % [errand.hint, maxi(_guards[k] - roundi(errand.guards * config.pack_left), 0)]
	return errand.hint


## Cosa si legge mirando a una vena o a una pietra ("" = niente).
func aim_line() -> String:
	return _aim if _focus else ""


# --- Disegno ------------------------------------------------------------------------------

func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not _playing or camera == null or _spots.is_empty():
		return
	if _focus:
		_draw_aim(canvas)
		return
	if _choosing or _map_open or _charging:
		return
	var close: int = near()
	for k: int in _spots.size():
		if _done[k] == 0:
			_draw_sign(canvas, camera, k, k == close)
	# A portata di un passaggio scrive ZonesPassageHud, in basso: qui coprirebbe il posto.
	if close >= 0 and not _under_banner() and (config.errands[close].passage == null or _tamer.distance_to(_spots[close]) > config.passage_reach):
		_draw_banner(canvas, close)
	if _call >= 0:
		ZonesHud.arrow(canvas, camera, terrain, _tamer, _spots[_call], config.errands[_call].shade())
	if _pack > 0:
		var pack: ZonesErrandData = config.errand_kinds[ZonesErrandData.Kind.PACK]
		pack.draw_symbol(canvas, PACK_AT, 30.0)
		ZonesHud.small(canvas, PACK_AT + Vector2(26.0, 9.0), "Branco: %d con te" % _pack, 25, ElectricUi.style().white, 0.0)


# In alto c'è già la fascia di una roccaforte.
func _under_banner() -> bool:
	for place: StrongholdData in config.strongholds:
		if place.depth(_tamer) < config.wake_distance * 0.5:
			return true
	return false


# Il simbolo sopra un'attività che si vede; da lontano anche il nome.
func _draw_sign(canvas: Control, camera: Camera3D, k: int, is_near: bool) -> void:
	var at: Vector3 = TerrainData.ground(terrain, _spots[k], SIGN_HEIGHT)
	if _tamer.distance_to(_spots[k]) > ZonesHud.SIGN_FAR or camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	if not canvas.get_rect().grow(SIGN_SIZE * 2.0).has_point(spot):
		return
	config.errands[k].draw_symbol(canvas, spot, SIGN_SIZE)
	if not is_near:
		ZonesHud.small(canvas, spot + Vector2(0.0, SIGN_SIZE + 8.0), config.errands[k].title(), 24, config.errands[k].shade().lightened(0.4))


# Vicino: come si chiama, cosa fare, cosa dà, e a che punto è.
func _draw_banner(canvas: Control, k: int) -> void:
	var errand: ZonesErrandData = config.errands[k]
	var rect: Rect2 = Rect2(Vector2((canvas.size.x - BANNER_SIZE.x) * 0.5, BANNER_TOP), BANNER_SIZE)
	ElectricUi.panel(canvas, rect, ElectricUi.dim(errand.shade().darkened(0.45)), true, 0.95)
	errand.draw_symbol(canvas, rect.position + Vector2(56.0, 50.0), 46.0)
	ElectricUi.letters(canvas, ElectricUi.body_font(), rect.position + Vector2(100.0, 40.0), errand.title(), 30, ElectricUi.style().white)
	var line: String = task_line(k)
	ZonesHud.small(canvas, rect.position + Vector2(96.0, 68.0), line, ElectricUi.fit(ElectricUi.small_font(), line, 23, rect.size.x - 130.0), ElectricUi.style().white, 0.0)
	var gift: String = "Premio: %s" % errand.gift()
	ZonesHud.small(canvas, rect.position + Vector2(92.0, 93.0), gift, ElectricUi.fit(ElectricUi.small_font(), gift, 21, rect.size.x - 130.0), errand.shade().lightened(0.6), 0.0)
	if errand.kind == ZonesErrandData.Kind.VEIN:
		for n: int in config.vein_hits:
			var box: Rect2 = Rect2(Vector2(rect.end.x - 36.0 - (config.vein_hits - n) * (NOTCH.x + 4.0), rect.position.y + 20.0), NOTCH)
			canvas.draw_colored_polygon(ElectricUi.shape(box, 4.0), FULL if n < _hits.get(k, 0) else EMPTY)


# Nella banda nera in basso: a destra c'è la costellazione, in mezzo si mira.
func _draw_aim(canvas: Control) -> void:
	if _aim.is_empty():
		return
	ElectricUi.say(canvas, Vector2(canvas.size.x * 0.5, canvas.size.y - AIM_UP), _aim, 36, FULL if _aim_good else REFUSED, ElectricUi.dim(ZonesLair.COLOR), 0.5, 2.0, 1.0)
