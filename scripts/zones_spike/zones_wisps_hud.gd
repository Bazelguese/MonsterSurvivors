class_name ZonesWispsHud
extends CanvasLayer
## Sopra le tre creature in fondo ai fuochi fatui: chi sono e di che elemento, e il tasto per quella che si ha
## davanti. Le regole sono di ZonesWisps.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var terrain: TerrainData

const LAYER: int = 49
const SEEN_FROM: float = 24.0
const LIFT: float = 1.9
const SOURCE: StringName = &"wisps"

class Sheet:
	extends Control
	var hud: ZonesWispsHud

	func _draw() -> void:
		hud._draw_on(self)


var _sheet: Sheet
var _guests: Array[ZonesWisps.Guest] = []
var _near: ZonesWisps.Guest
var _tamer: Vector2 = Vector2.ZERO
var _choosing: bool = false
var _frames: Array[Rect2] = []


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


func _process(_delta: float) -> void:
	_sheet.queue_redraw()


func on_guests_told(guests: Array[ZonesWisps.Guest]) -> void:
	_guests = guests


func on_prompt_changed(guest: ZonesWisps.Guest) -> void:
	_near = guest
	var message: HudMessage = null
	if guest != null:
		message = HudMessage.say("Portala con te: %s" % guest.kind.monster.name_at(0))
		message.key = "E"
	message_told.emit(HudMessage.Zone.PROMPT, SOURCE, message)


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


## Per le prove: dove sono i cartellini.
func frames() -> Array[Rect2]:
	return _frames


func _draw_on(canvas: Control) -> void:
	_frames = []
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _choosing:
		return
	for guest: ZonesWisps.Guest in _guests:
		if guest.is_taken or guest.flees or _tamer.distance_to(guest.at) > SEEN_FROM:
			continue
		var at: Vector3 = TerrainData.ground(terrain, guest.at, LIFT)
		if camera.is_position_behind(at):
			continue
		var rect: Rect2 = Rect2(Vector2.ZERO, ZonesFirstHud.tag_size(guest.kind, guest.kind.monster.name_at(0)))
		rect.position = camera.unproject_position(at) - Vector2(rect.size.x * 0.5, rect.size.y)
		# Uno che ne copre un altro sale.
		for other: Rect2 in _frames:
			if other.grow(4.0).intersects(rect):
				rect.position.y = other.position.y - rect.size.y - 6.0
		_frames.append(rect)
		ZonesFirstHud.draw_tag(canvas, rect, guest.kind, guest.kind.monster.name_at(0), true)
