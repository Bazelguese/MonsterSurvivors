class_name ZonesWarSigns
extends CanvasLayer
## La guerra fra corrotti (ZonesEvents): sono tutti viola, quindi sopra ogni schiera si legge di che
## roccaforte è, e quando si è scelto chi sta col domatore e chi no. Resta anche nel Focus, perché è
## lì che si sceglie chi colpire.

@export var config: ZonesConfig
@export var terrain: TerrainData

## Come ZonesEventHud: sotto i cartelli giocando, sopra le bande nere nel Focus.
const SIGNS: int = 49
const LAYER: int = 52
const HEIGHT: float = 3.2
## Quanto dietro alla linea dello scontro sta la scritta.
const BEHIND: float = 6.5
const SIZE: int = 28
const EDGE: float = 24.0
const FRIEND: Color = Color(0.55, 1.0, 0.6)
const FOE: Color = Color(1.0, 0.5, 0.36)

var _show: ZonesEvents.Show
var _boards: Array[Rect2] = []
var _sheet: Control
var _texts: PackedStringArray = PackedStringArray()


func _ready() -> void:
	layer = SIGNS
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.draw.connect(_draw_signs)
	add_child(_sheet)


func _process(_delta: float) -> void:
	_texts = _read()
	if not _texts.is_empty() or _sheet.visible:
		_sheet.visible = not _texts.is_empty()
		_sheet.queue_redraw()


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_event_shown(show: ZonesEvents.Show) -> void:
	_show = show


## Da collegare al segnale boards_changed dell'Hud: dove le scritte sul mondo non si leggerebbero.
func on_boards_changed(boards: Array[Rect2]) -> void:
	_boards = boards


func on_focus_changed(active: bool) -> void:
	layer = LAYER if active else SIGNS


## Le due scritte (vuoto = non si combattono).
func texts() -> PackedStringArray:
	return _texts


func _read() -> PackedStringArray:
	if _show == null or _show.event.kind != ZonesEventData.Kind.WAR or not _show.fighting:
		return PackedStringArray()
	var found: PackedStringArray = PackedStringArray()
	for side: int in 2:
		var place: String = config.strongholds[_show.rivals[side]].display_name
		found.append(place if _show.picked < 0 else "%s: %s" % [place, "da battere" if side == _show.picked else "con te"])
	return found


func _draw_signs() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _texts.is_empty():
		return
	var way: Vector2 = config.strongholds[_show.rivals.x].center.direction_to(config.strongholds[_show.rivals.y].center)
	var taken: Array[Rect2] = _boards.duplicate()
	for side: int in 2:
		var at: Vector3 = TerrainData.ground(terrain, _show.at + way * BEHIND * (-1.0 if side == 0 else 1.0), HEIGHT)
		if camera.is_position_behind(at):
			continue
		var spot: Vector2 = camera.unproject_position(at)
		var wide: float = Enamel.wide(_texts[side], SIZE)
		# Da vicino la schiera è mezza fuori dallo schermo: la scritta resta sul bordo, dalla sua parte.
		var room: Rect2 = _sheet.get_rect()
		if not room.grow(room.size.y * 0.6).has_point(spot):
			continue
		spot = spot.clamp(Vector2(wide * 0.5 + EDGE, SIZE + EDGE), room.end - Vector2(wide * 0.5 + EDGE, SIZE + EDGE))
		spot = HudPiece.below(taken, spot, wide + 30.0, SIZE, SIZE * 0.5)
		taken.append(Rect2(spot.x - wide * 0.5 - 15.0, spot.y - SIZE, wide + 30.0, SIZE * 1.5))
		var color: Color = Color.WHITE if _show.picked < 0 else (FOE if side == _show.picked else FRIEND)
		HudPiece.strip(_sheet, spot, _texts[side], SIZE, color)
