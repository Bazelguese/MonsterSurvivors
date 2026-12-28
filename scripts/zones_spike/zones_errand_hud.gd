class_name ZonesErrandHud
extends CanvasLayer
## Le scritte delle attività (prova sulla brughiera, pezzo C4): il simbolo e il nome sopra
## ognuna, la freccia verso quella che chiama, e nel Focus cosa farebbe la mossa a una vena o a
## una pietra. Al centro dello schermo manda quella vicina (cosa fare e cosa dà), sotto il radar
## quante creature del branco sono rimaste. Solo disegno; il radar è di ZonesHud, la mappa di ZonesMap.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var config: ZonesConfig
@export var terrain: TerrainData

## Sopra le bande nere del Focus (45) e l'HUD (50), sotto la mira (55).
const LAYER: int = 52
## Giocando i segni passano sotto le zone dello schermo (HUD, 50): mai sopra un cartello.
const SIGNS: int = 49
const NEAR: float = 24.0
const SIGN_HEIGHT: float = 4.4
const SIGN_SIZE: float = 34.0
const FULL: Color = Color(1.0, 0.82, 0.29)
const REFUSED: Color = Color(0.85, 0.87, 0.9)
const NAME_SIZE: int = 30
## La scritta di cosa farebbe la mossa che si sta mirando.
const AIM_SIZE: int = 42
const AIM_UP: float = 128.0


class Sheet:
	extends Control
	var hud: ZonesErrandHud

	func _draw() -> void:
		hud._draw_on(self)


var _boards: Array[Rect2] = []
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
var _charging: bool = false
var _aim: String = ""
var _aim_good: bool = false


func _ready() -> void:
	layer = SIGNS
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)


func _process(_delta: float) -> void:
	_speak()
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
	layer = LAYER if active else SIGNS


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


# --- Le zone dello schermo ---------------------------------------------------------------

func _speak() -> void:
	var close: int = near() if _playing and not _charging else -1
	message_told.emit(HudMessage.Zone.CENTER, &"errand", _errand_message(close) if close >= 0 else null)
	var pack: HudMessage = null
	if _playing and _pack > 0:
		var kind: ZonesErrandData = config.errand_kinds[ZonesErrandData.Kind.PACK]
		pack = HudMessage.say("Branco: %d con te" % _pack, "", kind.shade())
		pack.symbol = kind.draw_symbol
	message_told.emit(HudMessage.Zone.CONDITION, &"pack", pack)


# Vicino: come si chiama, cosa fare, cosa dà, e a che punto è.
func _errand_message(k: int) -> HudMessage:
	var errand: ZonesErrandData = config.errands[k]
	var message: HudMessage = HudMessage.say(errand.title(), task_line(k), errand.shade())
	message.rank = HudMessage.Rank.ERRAND
	message.symbol = errand.draw_symbol
	message.more.append("Premio: %s" % ZonesMapFacts.low(errand.gift()))
	if errand.kind == ZonesErrandData.Kind.VEIN:
		message.notches = config.vein_hits
		message.lit = _hits.get(k, 0)
	return message


## Da collegare al segnale boards_changed dell'Hud: dove le scritte sul mondo non si leggerebbero.
func on_boards_changed(boards: Array[Rect2]) -> void:
	_boards = boards


# --- Disegno ------------------------------------------------------------------------------

func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not _playing or camera == null or _spots.is_empty():
		return
	if _focus:
		_draw_aim(canvas)
		return
	if _choosing or _charging:
		return
	var close: int = near()
	for k: int in _spots.size():
		if _done[k] == 0:
			_draw_sign(canvas, camera, k, k == close)
	if _call >= 0:
		ZonesHud.arrow(canvas, camera, terrain, _tamer, _spots[_call], config.errands[_call].shade())


# Il simbolo sopra un'attività che si vede; da lontano anche il nome.
func _draw_sign(canvas: Control, camera: Camera3D, k: int, is_near: bool) -> void:
	var at: Vector3 = TerrainData.ground(terrain, _spots[k], SIGN_HEIGHT)
	if _tamer.distance_to(_spots[k]) > ZonesHud.SIGN_FAR or camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	if not canvas.get_rect().grow(SIGN_SIZE * 2.0).has_point(spot):
		return
	var wide: float = SIGN_SIZE if is_near else Enamel.wide(config.errands[k].title(), NAME_SIZE)
	spot = HudPiece.below(_boards, spot, wide, SIGN_SIZE * 0.5, SIGN_SIZE * 0.5 if is_near else SIGN_SIZE + 16.0)
	config.errands[k].draw_symbol(canvas, spot, SIGN_SIZE)
	if not is_near:
		ZonesHud.small(canvas, spot + Vector2(0.0, SIGN_SIZE + 8.0), config.errands[k].title(), NAME_SIZE, config.errands[k].shade().lightened(0.4))


# Nella banda nera in basso: a destra c'è la costellazione, in mezzo si mira.
func _draw_aim(canvas: Control) -> void:
	if _aim.is_empty():
		return
	HudPiece.strip(canvas, Vector2(canvas.size.x * 0.5, canvas.size.y - AIM_UP), _aim, AIM_SIZE, FULL if _aim_good else REFUSED)
