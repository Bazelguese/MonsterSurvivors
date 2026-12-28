class_name ZonesObstacleHud
extends CanvasLayer
## Le scritte degli ostacoli (docs/PIANO_OSTACOLI.md): sopra ognuno i due elementi che lo
## rompono, accesi se la squadra li ha; la freccia quando si è nell'arena e non si vede; e nel
## Focus cosa farebbe la mossa. Il tasto E, se chi serve sta in riserva, lo manda alla zona del
## tasto. Solo disegno; la mappa è di ZonesMap, il terreno cambiato di ZonesHud.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var config: ZonesConfig
@export var terrain: TerrainData

## Come le scritte delle attività.
const LAYER: int = 52
## Giocando i segni passano sotto le zone dello schermo (HUD, 50): mai sopra un cartello.
const SIGNS: int = 49
const SIGN_FAR: float = 34.0
## I nomi dei due elementi: grandezza, e quanto stanno lontani (in parti della grandezza).
const KEYS_SIZE: int = 30
const KEYS_GAP: float = 0.9
const SIGN_HEIGHT: float = 4.9
const SIGN_SIZE: float = 40.0
## Mai sotto quello che sta in alto al centro.
const TOP_ROOM: float = 300.0


class Sheet:
	extends Control
	var hud: ZonesObstacleHud

	func _draw() -> void:
		hud._draw_on(self)


var _sheet: Sheet
var _states: PackedByteArray = PackedByteArray()
var _keys: PackedByteArray = PackedByteArray()
var _prompt: String = ""
var _tamer: Vector2 = Vector2.ZERO
var _playing: bool = false
var _choosing: bool = false
var _focus: bool = false
var _aim: String = ""
var _boards: Array[Rect2] = []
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
	_sheet.queue_redraw()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_playing = true


func on_arena_entered(_index: int) -> void:
	_playing = false


func on_states_changed(states: PackedByteArray, keys: PackedByteArray) -> void:
	_states = states
	_keys = keys


func on_prompt_changed(at: Vector2, text: String) -> void:
	_prompt = text
	var message: HudMessage = null
	if at != Vector2.INF:
		message = HudMessage.say(text)
		message.key = "E"
	message_told.emit(HudMessage.Zone.PROMPT, &"obstacle", message)


func on_aim_told(text: String, good: bool) -> void:
	_aim = text
	_aim_good = good


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active
	layer = LAYER if active else SIGNS


## Da collegare al segnale boards_changed dell'Hud: dove le scritte sul mondo non si leggerebbero.
func on_boards_changed(boards: Array[Rect2]) -> void:
	_boards = boards


# --- Per le prove -------------------------------------------------------------------------

## Cosa si legge mirando a un ostacolo ("" = niente).
func aim_line() -> String:
	return _aim if _focus else ""


# --- Disegno ------------------------------------------------------------------------------

func _inside() -> int:
	for k: int in _states.size():
		if config.strongholds[k].depth(_tamer) <= 0.0:
			return k
	return -1


func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not _playing or camera == null:
		return
	if _focus:
		if not _aim.is_empty():
			HudPiece.strip(canvas, Vector2(canvas.size.x * 0.5, canvas.size.y - ZonesErrandHud.AIM_UP), _aim, ZonesErrandHud.AIM_SIZE, ZonesErrandHud.FULL if _aim_good else ZonesErrandHud.REFUSED)
		return
	if _choosing:
		return
	var here: int = _inside()
	for k: int in _states.size():
		if _states[k] <= ZonesObstacles.State.CALLED:
			_draw_sign(canvas, camera, k, k == here)


# Il simbolo e i due elementi: accesi quelli che la squadra ha. Dentro l'arena, se è fuori
# dallo schermo, una freccia attorno al domatore.
func _draw_sign(canvas: Control, camera: Camera3D, k: int, is_here: bool) -> void:
	var obstacle: ZonesObstacleData = config.strongholds[k].obstacle
	var spot_on_map: Vector2 = config.strongholds[k].obstacle_at()
	if not is_here and _tamer.distance_to(spot_on_map) > SIGN_FAR:
		return
	var foot: Vector3 = TerrainData.ground(terrain, spot_on_map, 1.0)
	if camera.is_position_behind(foot) or not canvas.get_rect().has_point(camera.unproject_position(foot)):
		if is_here:
			ZonesHud.arrow(canvas, camera, terrain, _tamer, spot_on_map, obstacle.color)
		return
	var wide: float = keys_wide(obstacle, KEYS_SIZE) + 30.0
	var spot: Vector2 = HudPiece.below(_boards, _over(camera, spot_on_map), wide, SIGN_SIZE * 0.5, SIGN_SIZE + 22.0)
	obstacle.draw_symbol(canvas, spot, SIGN_SIZE)
	draw_keys(canvas, spot + Vector2(0.0, SIGN_SIZE + 10.0), obstacle, _keys[k], KEYS_SIZE)


# Sopra l'ostacolo, senza uscire dallo schermo né finire sotto il cartello.
func _over(camera: Camera3D, at: Vector2) -> Vector2:
	var high: Vector3 = TerrainData.ground(terrain, at, SIGN_HEIGHT)
	if camera.is_position_behind(high):
		high = TerrainData.ground(terrain, at, 1.0)
	var spot: Vector2 = camera.unproject_position(high)
	spot.y = maxf(spot.y, TOP_ROOM)
	return spot


## Quanto sono larghi i due nomi insieme.
static func keys_wide(obstacle: ZonesObstacleData, size: int) -> float:
	return Enamel.wide(obstacle.elements[0].display_name, size) + size * KEYS_GAP + Enamel.wide(obstacle.elements[1].display_name, size)


## I nomi dei due elementi, uno accanto all'altro: del loro colore quelli che la squadra ha.
static func draw_keys(canvas: Control, at: Vector2, obstacle: ZonesObstacleData, keys: int, size: int) -> void:
	var gap: float = size * KEYS_GAP
	var wide: PackedFloat32Array = PackedFloat32Array()
	for element: TypeData in obstacle.elements:
		wide.append(Enamel.wide(element.display_name, size))
	var x: float = at.x - keys_wide(obstacle, size) * 0.5
	for n: int in 2:
		var has: bool = keys & (1 << n) != 0
		var ink: Color = obstacle.elements[n].color.lightened(0.35) if has else Color(0.72, 0.72, 0.76)
		ZonesHud.small(canvas, Vector2(x, at.y), obstacle.elements[n].display_name, size, ink, 0.0)
		if has:
			canvas.draw_rect(Rect2(Vector2(x, at.y + size * 0.2), Vector2(wide[n], 4.0)), ink)
		x += wide[n] + gap
