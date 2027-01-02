class_name ZonesFirstHud
extends CanvasLayer
## Le scritte delle creature vicine alla partenza, giocando da soli: un avviso che dice cosa fare, la
## freccia ai piedi del domatore e, finché non se ne sceglie una, un cartellino su ogni fila di
## impronte. Di una linea che non si ha se ne sa solo l'elemento. Le regole sono di ZonesFirst.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var solo: ZonesSoloConfig
@export var terrain: TerrainData

const LAYER: int = 49
## Da qui in poi l'avviso torna: la si comincia a vedere.
const NEAR: float = 30.0
const SOURCE: StringName = &"first"
const TITLE: String = "Tre tracce qui vicino"
const HINT: String = "Seguine una: le altre due scappano"
const CHOSEN: String = "Le altre sono scappate. Mandala a terra e fai il patto"
const FIGHT: String = "Mandala a terra e fai il patto"
const UNKNOWN: String = "???"
## Il cartellino: altezza, disegno, scritte; quanto sta alto sopra le impronte e sopra la creatura.
const TAG_HIGH: float = 76.0
const TAG_PICTURE: float = 76.0
const TAG_PAD: float = 12.0
const NAME_SIZE: int = 34
const ELEMENT_SIZE: int = 26
const TAG_LIFT: float = 0.9
const CREATURE_LIFT: float = 2.4
## Quanto avanti al domatore sta sulla strada, e fin dove può tornare indietro per restare a schermo.
const AHEAD: float = 10.0
const BACK: float = 8.0
const BACK_STEP: float = 0.5
## I bordi dello schermo che restano liberi: da sinistra, dall'alto, da destra, dal basso (lì ci sono
## caselle e spicchi).
const EDGES: Vector4 = Vector4(24.0, 24.0, 24.0, 290.0)

class Sheet:
	extends Control
	var hud: ZonesFirstHud

	func _draw() -> void:
		hud._draw_on(self)


class Tag:
	extends RefCounted
	var track: ZonesFirst.Track
	var rect: Rect2


var _sheet: Sheet
var _tracks: Array[ZonesFirst.Track] = []
var _chosen: int = -1
var _state: ZonesFirst.State = ZonesFirst.State.NONE
var _start: Vector2 = Vector2.ZERO
var _spots: PackedVector2Array = PackedVector2Array()
var _tags: Array[Tag] = []
var _boards: Array[Rect2] = []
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
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sheet)


func _process(delta: float) -> void:
	if visible and not _choosing and not _focus:
		_open_left = maxf(_open_left - delta, 0.0)
	message_told.emit(HudMessage.Zone.NOTICE, SOURCE, _message())
	_place_tags()
	_sheet.queue_redraw()


func on_run_drawn(drawn: ZonesConfig) -> void:
	_start = drawn.start
	_spots = drawn.first_spots


func on_tracks_changed(tracks: Array[ZonesFirst.Track], chosen: int) -> void:
	var is_new: bool = tracks != _tracks
	var before: ZonesFirst.State = _state
	var chose: bool = chosen >= 0 and _chosen < 0
	_tracks = tracks
	_chosen = chosen
	if tracks.is_empty():
		_state = ZonesFirst.State.NONE
		return
	_state = _now()
	if is_new or chose:
		_open_left = HudPiece.CONFIG.event_open_seconds
	elif _state == before:
		return
	elif _state == ZonesFirst.State.DOWN:
		_open_left = HudPiece.CONFIG.event_open_seconds
	elif _state == ZonesFirst.State.GONE:
		message_told.emit(HudMessage.Zone.NOTICE, &"", HudMessage.say("La creatura se n'è andata" if chosen >= 0 else "Le creature se ne sono andate", "", _color(chosen) if chosen >= 0 else Color.WHITE))


## Dalla collezione: una linea nuova, chiunque sia e da dovunque arrivi.
func on_line_kept(monster: MonsterData) -> void:
	message_told.emit(HudMessage.Zone.NOTICE, &"", HudMessage.say("%s è con te per sempre" % monster.name_at(0), "Da adesso puoi cominciarci una partita", monster.primary_type.color))


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active


## Da collegare al segnale boards_changed dell'Hud: dove le scritte sul mondo non si leggerebbero.
func on_boards_changed(boards: Array[Rect2]) -> void:
	_boards = boards


## Per le prove: se una freccia, o il suo cartellino, indica la creatura k.
func points(k: int) -> bool:
	return k < _tracks.size() and _tracks[k].is_there() and _tamer.distance_to(_tracks[k].at) > ZonesHud.SIGN_FAR * 0.3


## Per le prove: quello che si legge sui cartellini, e dove stanno.
func words() -> Array[String]:
	var told: Array[String] = []
	for tag: Tag in _tags:
		told.append(_called(tag.track))
		told.append(tag.track.kind.types[0].display_name)
	return told


func frames() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for tag: Tag in _tags:
		rects.append(tag.rect)
	return rects


# Come sta quella scelta; prima della scelta, se ce n'è ancora qualcuna da seguire.
func _now() -> ZonesFirst.State:
	if _chosen >= 0:
		return _tracks[_chosen].state
	return ZonesFirst.State.WAITING if _tracks.any(func(one: ZonesFirst.Track) -> bool: return one.is_there()) else ZonesFirst.State.GONE


func _message() -> HudMessage:
	if _tracks.is_empty() or _state in [ZonesFirst.State.TAKEN, ZonesFirst.State.GONE]:
		return null
	if _chosen < 0:
		var near_any: bool = _tracks.any(func(one: ZonesFirst.Track) -> bool: return one.is_there() and _tamer.distance_to(one.at) < NEAR)
		return HudMessage.say(TITLE, HINT) if near_any or _open_left > 0.0 else null
	var one: ZonesFirst.Track = _tracks[_chosen]
	var near: bool = _tamer.distance_to(one.at) < NEAR
	if not near and _open_left <= 0.0:
		return null
	var called: String = one.kind.monster.name_at(0)
	if _state == ZonesFirst.State.DOWN:
		return HudMessage.say("%s è a terra" % called, "Avvicinati e fai il patto" if near else "Ti aspetta: torna a fare il patto", _color(_chosen))
	return HudMessage.say(called, CHOSEN if _open_left > 0.0 else FIGHT, _color(_chosen))


func _color(k: int) -> Color:
	return _tracks[k].kind.types[0].color


func _called(one: ZonesFirst.Track) -> String:
	return one.kind.monster.name_at(0) if one.is_known else UNKNOWN


# --- I cartellini ------------------------------------------------------------------------------

func _place_tags() -> void:
	_tags = []
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _chosen >= 0 or _choosing or _focus or _spots.size() != _tracks.size():
		return
	for k: int in _tracks.size():
		if _tracks[k].is_there():
			_place(camera, k)


# Sopra la creatura se è in campo e si vede; se no sulla sua strada, poco avanti al domatore e più
# indietro quanto serve per stare a schermo. Se non c'è posto, c'è la freccia.
func _place(camera: Camera3D, k: int) -> void:
	var tag: Tag = Tag.new()
	tag.track = _tracks[k]
	tag.rect.size = tag_size(tag.track.kind, _called(tag.track))
	var free: Rect2 = Rect2(Vector2(EDGES.x, EDGES.y), _sheet.size - Vector2(EDGES.x + EDGES.z, EDGES.y + EDGES.w))
	var places: Array[Vector3] = []
	if tag.track.state == ZonesFirst.State.OUT:
		places.append(TerrainData.ground(terrain, tag.track.at, CREATURE_LIFT))
	var far: float = _start.distance_to(_spots[k]) - solo.print_to
	var ahead: float = clampf((_tamer - _start).dot(_start.direction_to(_spots[k])) + AHEAD, AHEAD, far)
	for step: int in int(BACK / BACK_STEP):
		places.append(TerrainData.ground(terrain, ZonesTracksView.road(ahead - step * BACK_STEP, _start, _spots[k], k, solo), TAG_LIFT))
	for at: Vector3 in places:
		if camera.is_position_behind(at):
			continue
		tag.rect.position = camera.unproject_position(at) - Vector2(tag.rect.size.x * 0.5, tag.rect.size.y)
		if free.encloses(tag.rect) and not _boards.any(func(board: Rect2) -> bool: return board.intersects(tag.rect)) and not _tags.any(func(other: Tag) -> bool: return other.rect.grow(4.0).intersects(tag.rect)):
			_tags.append(tag)
			return


func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _choosing or _focus:
		return
	for k: int in _tracks.size():
		# Dove c'è il cartellino la freccia direbbe la stessa cosa.
		if points(k) and not _tags.any(func(tag: Tag) -> bool: return tag.track == _tracks[k]):
			ZonesHud.arrow(canvas, camera, terrain, _tamer, _tracks[k].at, _color(k))
	for tag: Tag in _tags:
		_draw_tag(canvas, tag)


# In smalto: una striscia nera storta, il rombo del suo elemento con chi è, nome ed elemento.
func _draw_tag(canvas: Control, tag: Tag) -> void:
	draw_tag(canvas, tag.rect, tag.track.kind, _called(tag.track), tag.track.is_known)


## Quanto è grande il cartellino di questa creatura.
static func tag_size(kind: EnemyData, called: String) -> Vector2:
	return Vector2(TAG_PICTURE + maxf(Enamel.wide(called, NAME_SIZE), Enamel.wide(kind.types[0].display_name, ELEMENT_SIZE)) + TAG_PAD * 2.5, TAG_HIGH)


static func draw_tag(canvas: Control, rect: Rect2, kind: EnemyData, called: String, is_known: bool) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var tones: EnamelTones = Enamel.element(kind.types[0])
	var at: Vector2 = rect.position
	var half: float = TAG_HIGH * 0.5
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(half, 10.0), Vector2(rect.end.x, at.y + 4.0), Vector2(rect.end.x - 12.0, rect.end.y - 6.0), at + Vector2(half, TAG_HIGH - 8.0)]), Color(colors.ink, 0.92))
	var middle: Vector2 = at + Vector2(half, half)
	for rim: Array in [[half, colors.paper], [half - 5.0, tones.tones[2]]]:
		canvas.draw_colored_polygon(PackedVector2Array([middle + Vector2(0.0, -rim[0]), middle + Vector2(rim[0], 0.0), middle + Vector2(0.0, rim[0]), middle + Vector2(-rim[0], 0.0)]), rim[1])
	# Chi non si conosce è una sagoma nera.
	Enamel.face(canvas, kind.monster.sprite_at(0), Rect2(), middle, TAG_PICTURE * 0.68, PackedVector2Array(), 0.0, Color.WHITE if is_known else colors.ink)
	var left: Vector2 = at + Vector2(TAG_PICTURE + TAG_PAD * 0.5, 0.0)
	Enamel.write(canvas, left + Vector2(0.0, 36.0), called, NAME_SIZE, colors.paper)
	Enamel.write(canvas, left + Vector2(0.0, 63.0), kind.types[0].display_name, ELEMENT_SIZE, tones.tones[3])
