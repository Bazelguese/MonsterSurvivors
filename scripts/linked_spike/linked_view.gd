extends CanvasLayer
## PROVA DA BUTTARE: quello che si vede dei colpi legati. I fili fra i nemici
## (nel Focus: come sarebbero dopo la coda e la mossa che si mira), accanto alla
## coda il carattere di ogni mossa e a quanti arriva, il riquadro del carattere
## della mossa scelta, e nella raffica "N LEGATI" a ogni colpo. Solo disegno.

const Rules := preload("res://scripts/linked_spike/link_rules.gd")
const LinkedHorde := preload("res://scripts/linked_spike/linked_horde.gd")
const LinkedSquad := preload("res://scripts/linked_spike/linked_squad.gd")

const PREVIEW_SECONDS: float = 0.08
const POP_SECONDS: float = 1.1
const THREAD: Color = Color(1.0, 0.86, 0.35)
const BROKEN: Color = Color(1.0, 0.35, 0.35)

var links: Rules
var horde: LinkedHorde
var wheel: TechniqueWheel

## Una riga di aiuto in basso a destra, fuori dal Focus.
var hint: String = ""

var _canvas: Control
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _aims: Dictionary = {}  # slot -> [a, b]
var _aim: Array = []
var _focus: bool = false
var _since: float = 0.0
var _preview: Dictionary = {}
var _moves: Array[TechniqueData] = []
var _move_owners: PackedInt32Array = PackedInt32Array()
var _pop: float = 0.0
var _pop_text: String = ""
var _pop_color: Color = THREAD
var _blasts: Array = []


func _ready() -> void:
	layer = 61
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_draw)


func on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func on_positions(positions: PackedVector2Array) -> void:
	_positions = positions


func on_queue(slots: PackedInt32Array) -> void:
	_queue = slots.duplicate()


func on_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	_aims[slot] = [a, b]


func on_aim(active: bool, _shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, _type: TypeData) -> void:
	_aim = [a, b] if active else []


func on_focus(active: bool) -> void:
	_focus = active
	_since = PREVIEW_SECONDS
	if not active:
		_preview = {}


func on_hit(count: int, _point: Vector2) -> void:
	_pop = POP_SECONDS
	_pop_text = "%d LEGATI" % count
	_pop_color = THREAD


func on_broken() -> void:
	_pop = POP_SECONDS
	_pop_text = "CATENA SPEZZATA"
	_pop_color = BROKEN


func on_burst(points: PackedVector2Array, radius: float, color: Color) -> void:
	_blasts.append([points, radius, color, 0.0])


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta, 0.0)
	for blast: Array in _blasts:
		blast[3] += delta
	_blasts = _blasts.filter(func(blast: Array) -> bool: return blast[3] < 0.6)
	_since += delta
	if _focus and links.enabled and _since >= PREVIEW_SECONDS:
		_since = 0.0
		_refresh_preview()
	_canvas.queue_redraw()


# La mossa scelta nella lista o quella che si mira (-1 = nessuna).
func current_slot() -> int:
	if wheel._state == TechniqueWheel.State.CHOSEN:
		return wheel._chosen
	if wheel._state == TechniqueWheel.State.TECHNIQUES and wheel._current < wheel._monster_techniques.size() and wheel._cursor < wheel._monster_techniques[wheel._current].size():
		return wheel._monster_techniques[wheel._current][wheel._cursor]
	return -1


func _refresh_preview() -> void:
	_moves = []
	_move_owners = PackedInt32Array()
	var aims: Array = []
	for slot: int in _queue:
		_moves.append(_techniques[slot])
		_move_owners.append(_owner_slots[slot])
		aims.append(_aims.get(slot, [_positions[_owner_slots[slot]], _positions[_owner_slots[slot]]]))
	if wheel._state == TechniqueWheel.State.CHOSEN and wheel._chosen != -1 and not _queue.has(wheel._chosen):
		var slot: int = wheel._chosen
		var at: Vector2 = _positions[_owner_slots[slot]]
		_moves.append(_techniques[slot])
		_move_owners.append(_owner_slots[slot])
		aims.append(_aim if not _aim.is_empty() else [at, at])
	_preview = horde.preview(_moves, _move_owners, aims)
	_preview["aims"] = aims


# --- Disegno ------------------------------------------------------------------------

func _draw() -> void:
	if links == null or not links.enabled:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_draw_threads(camera, _preview.get("linked", PackedVector2Array()) if _focus else horde.linked_positions())
	_draw_blasts(camera)
	if hint != "" and not _focus:
		var font: Font = ElectricUi.small_font()
		var lines: PackedStringArray = hint.split("\n")
		for k: int in lines.size():
			var at: Vector2 = Vector2(_canvas.size.x - 350.0, _canvas.size.y - 26.0 - 27.0 * (lines.size() - 1 - k))
			_canvas.draw_string_outline(font, at, lines[k], HORIZONTAL_ALIGNMENT_RIGHT, 320.0, 19, 6, Color(0.0, 0.0, 0.0, 0.8))
			_canvas.draw_string(font, at, lines[k], HORIZONTAL_ALIGNMENT_RIGHT, 320.0, 19, Color(1.0, 0.86, 0.35) if k == 0 else Color(1.0, 1.0, 1.0, 0.85))
	if _focus:
		_draw_sizes(camera)
		_draw_queue_tags()
		_draw_trait_card()
	if _pop > 0.0:
		var age: float = POP_SECONDS - _pop
		var size: int = int(lerpf(110.0, 72.0, minf(age / 0.18, 1.0)))
		var view: Vector2 = _canvas.size
		ElectricUi.say(_canvas, Vector2(view.x - 80.0, view.y * 0.82), _pop_text, size, Color(ElectricUi.style().white, minf(_pop / 0.3, 1.0)), Color(_pop_color, minf(_pop / 0.3, 1.0)), 1.0, 3.0)


func _draw_threads(camera: Camera3D, points: PackedVector2Array) -> void:
	if points.is_empty():
		return
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	var pairs: PackedVector2Array = LinkedHorde.web(points)
	# Un punto dietro la camera o lontanissimo non si può disegnare.
	var frame: Rect2 = Rect2(Vector2.ZERO, _canvas.size).grow(600.0)
	for k: int in range(0, pairs.size(), 2):
		if not _visible(camera, pairs[k], frame) or not _visible(camera, pairs[k + 1], frame):
			continue
		ElectricUi.link(_canvas, _on_screen(camera, pairs[k]), _on_screen(camera, pairs[k + 1]), THREAD, 3.0, pulse)
	for point: Vector2 in points:
		if _visible(camera, point, frame):
			ElectricUi.star(_canvas, _on_screen(camera, point), 6.0, THREAD)


func _visible(camera: Camera3D, point: Vector2, frame: Rect2) -> bool:
	return not camera.is_position_behind(TerrainData.ground(horde.terrain, point, 0.7)) and frame.has_point(_on_screen(camera, point))


func _on_screen(camera: Camera3D, point: Vector2) -> Vector2:
	return camera.unproject_position(TerrainData.ground(horde.terrain, point, 0.7))


func _draw_blasts(camera: Camera3D) -> void:
	for blast: Array in _blasts:
		var share: float = blast[3] / 0.6
		for point: Vector2 in blast[0]:
			var ring: PackedVector2Array = ElectricUi.ground_circle(camera, point, blast[1] * sqrt(share), 32, horde.terrain)
			ElectricUi.trace(_canvas, ring, ElectricUi.vivid(blast[2]), 5.0, 1.0 - share)


# Il contorno vero di una mossa che un carattere ha allargato.
func _draw_sizes(camera: Camera3D) -> void:
	var rows: Array = _preview.get("rows", [])
	for place: int in rows.size():
		var scale: float = rows[place].scale
		if is_equal_approx(scale, 1.0) or rows[place].neutral:
			continue
		var move: TechniqueData = _moves[place]
		var a: Vector2 = _preview.aims[place][0]
		var b: Vector2 = _preview.aims[place][1]
		var edge: PackedVector2Array
		var reach: float = a.distance_to(b) * (1.0 + (scale - 1.0) * 0.5)
		match move.shape:
			TechniqueData.Shape.LINE:
				edge = GroundShapes.strip_points(a, a + (b - a).normalized() * reach, move.width * scale)
			TechniqueData.Shape.CONE:
				edge = GroundShapes.sector_points(a, (b - a).normalized(), reach, minf(move.angle_degrees * scale, 360.0))
			_:
				edge = GroundShapes.circle_points(a, move.radius * scale)
		var screen: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in edge:
			screen.append(camera.unproject_position(TerrainData.ground(horde.terrain, p, 0.02)))
		if screen.size() > 1:
			screen.append(screen[0])
			ElectricUi.trace(_canvas, screen, ElectricUi.vivid(move.type.color), 4.0, 0.9)


# A sinistra di ogni posto della coda: il carattere (acceso se vale) e quanti ne prende.
func _draw_queue_tags() -> void:
	var rows: Array = _preview.get("rows", [])
	for place: int in rows.size():
		var rect: Rect2 = wheel._queue_rect(place)
		var x: float = rect.position.x - 26.0
		var y: float = rect.position.y + rect.size.y * 0.5 + 8.0
		var row: Dictionary = rows[place]
		var text: String = "aiuta" if row.neutral else "ne prende %d" % row.struck
		var color: Color = ElectricUi.style().white
		if row.broken:
			text = "spezza la catena · %d" % row.struck
			color = BROKEN
		elif row.reach > row.struck:
			text = "%d → ARRIVA A %d" % [row.struck, row.reach]
			color = THREAD
		_text(Vector2(x, y), text, 24, color)
		x -= ElectricUi.text_width(ElectricUi.small_font(), text, 24, 1.0) + 26.0
		for item: Array in links.traits_at(_moves, _move_owners, place):
			var label: String = (Rules.TRAITS[item[0]][0] as String).to_upper()
			_text(Vector2(x, y), label, 20, THREAD if item[1] else Color(1.0, 1.0, 1.0, 0.45))
			x -= ElectricUi.text_width(ElectricUi.small_font(), label, 20, 1.0) + 18.0


func _text(at: Vector2, value: String, size: int, color: Color) -> void:
	var font: Font = ElectricUi.small_font()
	var left: Vector2 = at - Vector2(ElectricUi.text_width(font, value, size, 1.0), 0.0)
	_canvas.draw_string_outline(font, left, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0.0, 0.0, 0.0, 0.85 * color.a))
	_canvas.draw_string(font, left, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# In basso a sinistra: carattere e gemma della mossa evidenziata, e se adesso
# varrebbero messa in fondo alla coda.
func _draw_trait_card() -> void:
	var slot: int = current_slot()
	if slot < 0 or slot >= _techniques.size():
		return
	var moves: Array[TechniqueData] = []
	var owners: PackedInt32Array = PackedInt32Array()
	for queued: int in _queue:
		moves.append(_techniques[queued])
		owners.append(_owner_slots[queued])
	var place: int = _queue.find(slot)
	if place == -1:
		place = moves.size()
		moves.append(_techniques[slot])
		owners.append(_owner_slots[slot])
	var move: TechniqueData = _techniques[slot]
	var tint: Color = ElectricUi.vivid(move.type.color)
	var lines: Array = []
	for item: Array in links.traits_at(moves, owners, place):
		var data: Array = Rules.TRAITS[item[0]]
		lines.append([(data[0] as String).to_upper() + ("  ·  vale adesso" if item[1] else "  ·  adesso no"), 26, tint.darkened(0.45) if item[1] else Color(0.45, 0.45, 0.5)])
		lines.append(["%s: %s" % [(data[2] as String).capitalize() if data[2] == "sempre" else (data[2] as String).left(1).to_upper() + (data[2] as String).substr(1), data[3]], 19, ElectricUi.style().black])
	var gem: int = links.gem_of(move)
	if gem != Rules.Gem.NONE:
		lines.append(["GEMMA %s: %s (%s)" % [(Rules.GEMS[gem][0] as String).to_upper(), Rules.GEMS[gem][1], Rules.GEMS[gem][2]], 17, Color(0.5, 0.2, 0.6)])
	var width: float = 660.0
	var height: float = 20.0
	for line: Array in lines:
		line[1] = ElectricUi.fit(ElectricUi.small_font(), line[0], line[1], width - 60.0, 0.5, 12)
		height += line[1] + 9.0
	var rect: Rect2 = Rect2(56.0, _canvas.size.y - height - 110.0, width, height)
	ElectricUi.note(_canvas, rect, tint)
	var y: float = rect.position.y + 8.0
	for line: Array in lines:
		y += line[1] + 4.0
		ElectricUi.write(_canvas, Vector2(rect.position.x + 28.0, y), line[0], line[1], line[2], 0.0, 0.5)
		y += 5.0
