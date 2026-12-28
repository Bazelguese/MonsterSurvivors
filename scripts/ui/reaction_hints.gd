class_name ReactionHints
extends CanvasLayer
## Nel Focus, sopra i nemici: il nome della reazione che la mossa guardata farebbe, e su
## quanti. Un segnetto coi due colori sta su ognuno. Li conta l'orda (HordeHints).

const TEXT_SIZE: int = 24
const PAD: float = 12.0
const TAG_HEIGHT: float = 34.0
const GAP: float = 6.0
## Quanto resta lontana dal bordo dello schermo.
const EDGE: Vector2 = Vector2(24.0, 96.0)
const FADE_SECONDS: float = 0.12

@export var terrain: TerrainData

var _hints: Array[HordeHints.Hint] = []
var _shown: float = 0.0
## I cartellini disegnati, per le prove: [testo, riquadro].
var _tags: Array[Array] = []

@onready var _canvas: Control = %Canvas


func _ready() -> void:
	add_to_group(HudCurtain.IN_BURST)
	add_to_group(HudCurtain.IN_MENU)
	_canvas.draw.connect(_draw_hints)
	set_process(false)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 0.0 if _hints.is_empty() else 1.0, delta / FADE_SECONDS)
	_canvas.queue_redraw()
	if _hints.is_empty():
		set_process(false)


## Da collegare al segnale reaction_hints_told dell'orda.
func on_reaction_hints_told(hints: Array[HordeHints.Hint]) -> void:
	_hints = hints
	if hints.is_empty():
		_shown = 0.0
	set_process(true)


func shown_tags() -> Array[Array]:
	return _tags


static func text_of(hint: HordeHints.Hint) -> String:
	return "%s ×%d" % [hint.reaction.display_name, hint.count] if hint.count > 1 else hint.reaction.display_name


func _draw_hints() -> void:
	_tags = []
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _hints.is_empty():
		return
	var room: Rect2 = Rect2(EDGE, _canvas.size - EDGE * 2.0)
	for hint: HordeHints.Hint in _hints:
		for spot: Vector2 in hint.spots:
			var foot: Vector2 = _on_screen(camera, spot, 0.0)
			if foot.is_finite() and _canvas.get_rect().has_point(foot):
				_pair(foot, 5.0, hint.reaction, 0.85 * _shown)
	for hint: HordeHints.Hint in _hints:
		var head: Vector2 = _on_screen(camera, hint.at, hint.height)
		if not head.is_finite() or not _canvas.get_rect().grow(60.0).has_point(head):
			continue
		var text: String = text_of(hint)
		var wide: float = ElectricUi.text_width(ElectricUi.small_font(), text, TEXT_SIZE, 0.5) + PAD * 2.0 + 30.0
		var rect: Rect2 = Rect2(head.x - wide * 0.5, head.y - TAG_HEIGHT - 14.0, wide, TAG_HEIGHT)
		rect.position = rect.position.clamp(room.position, room.end - rect.size)
		# Due nomi non si coprono: quello dopo sale, o scende se in alto non c'è posto.
		var way: float = -1.0
		for k: int in 24:
			var hit: Rect2 = _under(rect)
			if hit.size == Vector2.ZERO:
				break
			rect.position.y = hit.position.y - rect.size.y - GAP if way < 0.0 else hit.end.y + GAP
			if rect.position.y < room.position.y:
				way = 1.0
				rect.position.y = room.position.y
		_tags.append([text, rect])
		var tint: Color = ElectricUi.vivid(hint.reaction.element_b.color)
		ElectricUi.panel(_canvas, rect, Color(0.05, 0.03, 0.1, 0.88), false, _shown)
		_canvas.draw_rect(Rect2(rect.position + Vector2(6.0, rect.size.y - 3.0), Vector2(rect.size.x - 12.0, 3.0)), Color(tint, _shown))
		_pair(rect.position + Vector2(PAD + 10.0, rect.size.y * 0.5), 6.0, hint.reaction, _shown)
		ElectricUi.write(_canvas, rect.position + Vector2(PAD + 30.0, rect.size.y * 0.5 + TEXT_SIZE * 0.34), text, TEXT_SIZE, Color(1.0, 0.98, 0.92, _shown), 0.0, 0.5)


func _under(rect: Rect2) -> Rect2:
	for tag: Array in _tags:
		if (tag[1] as Rect2).grow(GAP * 0.5).intersects(rect):
			return tag[1]
	return Rect2()


# I due elementi: due rombi accostati, col bordo scuro perché si vedano su tutto.
func _pair(at: Vector2, size: float, reaction: ReactionData, alpha: float) -> void:
	for k: int in 2:
		var element: TypeData = reaction.element_a if k == 0 else reaction.element_b
		var middle: Vector2 = at + Vector2(size * (1.1 if k == 1 else -1.1), 0.0)
		_diamond(middle, size + 2.0, Color(0.05, 0.03, 0.1, alpha))
		_diamond(middle, size, Color(ElectricUi.vivid(element.color), alpha))


func _diamond(at: Vector2, size: float, color: Color) -> void:
	_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -size), at + Vector2(size, 0.0), at + Vector2(0.0, size), at + Vector2(-size, 0.0)]), color)


# INF se è dietro la telecamera.
func _on_screen(camera: Camera3D, spot: Vector2, lift: float) -> Vector2:
	var place: Vector3 = TerrainData.ground(terrain, spot, lift)
	return Vector2.INF if camera.is_position_behind(place) else camera.unproject_position(place)
