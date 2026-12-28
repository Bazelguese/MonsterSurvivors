class_name ZonesFirstHud
extends CanvasLayer
## Le scritte della prima creatura, partendo da soli: un avviso che dice cosa fare e la
## freccia ai piedi del domatore. Le regole sono di ZonesFirst.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var terrain: TerrainData

const LAYER: int = 49
## Da qui in poi l'avviso torna: la si comincia a vedere.
const NEAR: float = 30.0
const SOURCE: StringName = &"first"

class Sheet:
	extends Control
	var hud: ZonesFirstHud

	func _draw() -> void:
		hud._draw_on(self)


var _sheet: Sheet
var _state: ZonesFirst.State = ZonesFirst.State.NONE
var _kind: EnemyData
var _at: Vector2 = Vector2.ZERO
var _tamer: Vector2 = Vector2.ZERO
var _choosing: bool = false
var _focus: bool = false
# Per quanto si legge ancora l'avviso, da lontano; avvicinandosi torna.
var _open_left: float = 0.0


func _ready() -> void:
	layer = LAYER
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)


func _process(delta: float) -> void:
	if visible and not _choosing and not _focus:
		_open_left = maxf(_open_left - delta, 0.0)
	message_told.emit(HudMessage.Zone.NOTICE, SOURCE, _message())
	_sheet.queue_redraw()


func on_tracks_changed(tracks: Array[ZonesFirst.Track], chosen: int) -> void:
	if tracks.is_empty():
		_state = ZonesFirst.State.NONE
		return
	var one: ZonesFirst.Track = tracks[maxi(chosen, 0)]
	var state: ZonesFirst.State = one.state
	var at: Vector2 = one.at
	var kind: EnemyData = one.kind
	var before: ZonesFirst.State = _state
	_state = state
	_at = at
	_kind = kind
	if state == before:
		return
	if state == ZonesFirst.State.DOWN or (state == ZonesFirst.State.WAITING and before != ZonesFirst.State.OUT):
		_open_left = HudPiece.CONFIG.event_open_seconds
	elif state == ZonesFirst.State.GONE:
		message_told.emit(HudMessage.Zone.NOTICE, &"", HudMessage.say("La creatura se n'è andata", "", _color()))


## Dalla collezione: una linea nuova, chiunque sia e da dovunque arrivi.
func on_line_kept(monster: MonsterData) -> void:
	message_told.emit(HudMessage.Zone.NOTICE, &"", HudMessage.say("%s è con te per sempre" % monster.name_at(0), "Da adesso puoi cominciarci una partita", monster.primary_type.color))


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active


## Per le prove: se la freccia la indica.
func points() -> bool:
	return _state in [ZonesFirst.State.WAITING, ZonesFirst.State.OUT, ZonesFirst.State.DOWN] and _tamer.distance_to(_at) > ZonesHud.SIGN_FAR * 0.3


func _message() -> HudMessage:
	var near: bool = _tamer.distance_to(_at) < NEAR
	match _state:
		ZonesFirst.State.WAITING, ZonesFirst.State.OUT:
			if near or _open_left > 0.0:
				return _say("Una creatura qui vicino", "Mandala a terra e fai il patto")
		ZonesFirst.State.DOWN when near or _open_left > 0.0:
			return _say("%s è a terra" % _kind.monster.name_at(0), "Avvicinati e fai il patto" if near else "Ti aspetta: torna a fare il patto")
	return null


func _say(what: String, under: String) -> HudMessage:
	return HudMessage.say(what, under, _color())


func _color() -> Color:
	return _kind.types[0].color


func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and not _choosing and not _focus and points():
		ZonesHud.arrow(canvas, camera, terrain, _tamer, _at, _color())
