class_name ZonesObstacleHud
extends CanvasLayer
## Le scritte degli ostacoli (prova sulla brughiera, C8): sopra ognuno i due elementi che lo
## rompono, accesi se la squadra li ha; il tasto E se chi serve sta in riserva; la freccia
## quando si è nell'arena e non si vede; e nel Focus cosa farebbe la mossa. Solo disegno; la
## mappa grande e la targhetta dell'arena cambiata sono di ZonesHud.

@export var config: ZonesConfig
@export var terrain: TerrainData

## Come le scritte delle attività.
const LAYER: int = 52
const SIGN_FAR: float = 34.0
const SIGN_HEIGHT: float = 4.9
const SIGN_SIZE: float = 40.0
## Mai sotto il cartello in alto, né (il tasto) sotto un annuncio.
const TOP_ROOM: float = 300.0
const NEWS_ROOM: float = 424.0


class Sheet:
	extends Control
	var hud: ZonesObstacleHud

	func _draw() -> void:
		hud._draw_on(self)


var _sheet: Sheet
var _states: PackedByteArray = PackedByteArray()
var _keys: PackedByteArray = PackedByteArray()
# In alto c'è un annuncio di ZonesHud: qui sopra non si scrive.
var _news: bool = false
var _prompt_at: Vector2 = Vector2.INF
var _prompt: String = ""
var _tamer: Vector2 = Vector2.ZERO
var _playing: bool = false
var _choosing: bool = false
var _focus: bool = false
var _map_open: bool = false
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


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_playing = true


func on_arena_entered(_index: int) -> void:
	_playing = false


func on_states_changed(states: PackedByteArray, keys: PackedByteArray) -> void:
	_states = states
	_keys = keys


## Da ZonesHud: in alto c'è un annuncio grande.
func on_news_changed(active: bool) -> void:
	_news = active


func on_prompt_changed(at: Vector2, text: String) -> void:
	_prompt_at = at
	_prompt = text


func on_aim_told(text: String, good: bool) -> void:
	_aim = text
	_aim_good = good


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_map_toggled(is_open: bool) -> void:
	_map_open = is_open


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
			ElectricUi.say(canvas, Vector2(canvas.size.x * 0.5, canvas.size.y - ZonesErrandHud.AIM_UP), _aim, 36, ZonesErrandHud.FULL if _aim_good else ZonesErrandHud.REFUSED, ElectricUi.dim(ZonesLair.COLOR), 0.5, 2.0, 1.0)
		return
	if _choosing or _map_open:
		return
	var here: int = _inside()
	for k: int in _states.size():
		if _states[k] <= ZonesObstacles.State.CALLED:
			_draw_sign(canvas, camera, k, k == here)
	if _prompt_at != Vector2.INF:
		_draw_prompt(canvas, camera)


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
	if _news:
		return
	var spot: Vector2 = _over(camera, spot_on_map)
	obstacle.draw_symbol(canvas, spot, SIGN_SIZE)
	if spot_on_map != _prompt_at:
		draw_keys(canvas, spot + Vector2(0.0, SIGN_SIZE + 4.0), obstacle, _keys[k], 24)


# Sopra l'ostacolo, senza uscire dallo schermo né finire sotto il cartello.
func _over(camera: Camera3D, at: Vector2) -> Vector2:
	var high: Vector3 = TerrainData.ground(terrain, at, SIGN_HEIGHT)
	if camera.is_position_behind(high):
		high = TerrainData.ground(terrain, at, 1.0)
	var spot: Vector2 = camera.unproject_position(high)
	spot.y = maxf(spot.y, TOP_ROOM)
	return spot


## I nomi dei due elementi, uno accanto all'altro: del loro colore quelli che la squadra ha.
static func draw_keys(canvas: Control, at: Vector2, obstacle: ZonesObstacleData, keys: int, size: int) -> void:
	var gap: float = size * 0.8
	var wide: PackedFloat32Array = PackedFloat32Array()
	for element: TypeData in obstacle.elements:
		wide.append(ElectricUi.text_width(ElectricUi.small_font(), element.display_name, size, 0.6))
	var x: float = at.x - (wide[0] + gap + wide[1]) * 0.5
	for n: int in 2:
		var has: bool = keys & (1 << n) != 0
		var ink: Color = obstacle.elements[n].color.lightened(0.35) if has else Color(0.62, 0.64, 0.68, 0.75)
		ZonesHud.small(canvas, Vector2(x, at.y), obstacle.elements[n].display_name, size, ink, 0.0)
		if has:
			canvas.draw_rect(Rect2(Vector2(x, at.y + size * 0.28), Vector2(wide[n], 3.0)), ink)
		x += wide[n] + gap


# Il tasto, al posto dei due elementi: chi va e cosa fa.
func _draw_prompt(canvas: Control, camera: Camera3D) -> void:
	if camera.is_position_behind(TerrainData.ground(terrain, _prompt_at, 1.0)):
		return
	var spot: Vector2 = _over(camera, _prompt_at) + Vector2(0.0, SIGN_SIZE + 8.0)
	if _news:
		spot.y = maxf(spot.y, NEWS_ROOM)
	var half: float = ElectricUi.text_width(ElectricUi.small_font(), _prompt, 28, 0.6) * 0.5
	ElectricUi.key(canvas, spot + Vector2(-half - 30.0, -10.0), "E", ZonesErrandHud.FULL, 36.0)
	ZonesHud.small(canvas, spot, _prompt, 28, ElectricUi.style().white)
