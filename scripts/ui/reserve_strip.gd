class_name ReserveStrip
extends CanvasLayer
## La riserva sullo schermo (docs/PIANO_RISERVA.md, passo R6): una fascetta in
## basso a sinistra, accanto alla vita del domatore, con un riquadro piccolo per
## ogni mostro in riserva (ritratto, nome, livello, vita o "A TERRA") e sopra, a
## sinistra della striscia dei mostri, quanto manca al prossimo cambio. A riserva vuota non c'è. In Focus sparisce,
## come le caselle dei mostri: le stesse cose le dice la lista del Focus.
## Sa tutto dai segnali e non risponde a nessun tasto.

const CHIP_SIZE: Vector2 = Vector2(244.0, 46.0)
const CHIP_GAP: float = 4.0
## Distanza dai bordi sinistro e basso dello schermo.
const MARGIN: Vector2 = Vector2(22.0, 14.0)
const HEAD_SIZE: int = 16
const FADE_SECONDS: float = 0.25
const LIFE_COLOR: Color = Color(0.55, 1.0, 0.6)
const DOWN_COLOR: Color = Color(1.0, 0.45, 0.4)
const WAIT_COLOR: Color = Color(1.0, 0.75, 0.4)

var _reserve: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _sprites: Array[Texture2D] = []
var _colors: Dictionary = {}  # mostro -> colore del suo elemento
var _levels: Dictionary = {}
var _life: Dictionary = {}  # mostro -> Vector2(vita, massimo)
var _down: Dictionary = {}
var _swap_left: float = 0.0
var _focus: bool = false
var _camera_busy: bool = false
var _canvas: Control


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_strip)
	add_child(_canvas)


func _process(delta: float) -> void:
	_canvas.modulate.a = move_toward(_canvas.modulate.a, 0.0 if _focus or _camera_busy else 1.0, delta / FADE_SECONDS)


## Da collegare al segnale field_changed della riserva.
func on_field_changed(_field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_reserve = reserve
	_refresh()


## Da collegare al segnale swap_recharge_changed della riserva.
func on_swap_recharge_changed(left: float, _total: float) -> void:
	var before: String = _swap_text()
	_swap_left = left
	if _swap_text() != before:
		_refresh()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra:
## da qui il colore di ogni mostro.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		var element: TypeData = owners[k].primary_type
		_colors[owner_slots[k]] = element.color if element != null else Color.WHITE
	_refresh()


## Da collegare al segnale monster_names_changed della squadra.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names.duplicate()
	_refresh()


## Da collegare al segnale monster_sprites_changed della squadra.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_sprites = sprites
	_refresh()


## Da collegare al segnale level_changed dei livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	_levels[monster] = level
	_refresh()


## Da collegare al segnale life_changed di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	_life[monster] = Vector2(life, max_life)
	_refresh()


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth.
func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	_refresh()


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)
	_refresh()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus = active


## Da collegare al segnale view_mode_changed della camera (la raffica).
func on_view_mode_changed(mode: int) -> void:
	_camera_busy = mode != CameraRig.Mode.CLASSIC


## Per le prove: "head" (la riga sopra, "" a riserva vuota), "rows" (nome,
## livello e vita di ognuno) e "rects" (dove stanno i riquadri) e
## "head_right" (dove finisce la scritta del cambio).
func shown() -> Dictionary:
	var rows: PackedStringArray = PackedStringArray()
	var rects: Array[Rect2] = []
	for k: int in _reserve.size():
		rows.append("%s · Liv. %d · %s" % [_name(_reserve[k]), _levels.get(_reserve[k], 1), _life_text(_reserve[k])])
		rects.append(_chip_rect(k))
	return {"head": _swap_text(), "rows": rows, "rects": rects, "alpha": _canvas.modulate.a,
			"head_right": _head_point().x + ElectricUi.text_width(ElectricUi.small_font(), _swap_text(), HEAD_SIZE, 1.0)}


func _refresh() -> void:
	if _canvas != null:
		_canvas.queue_redraw()


func _swap_text() -> String:
	if _reserve.is_empty():
		return ""
	return "Cambio fra %d s" % ceili(_swap_left) if _swap_left > 0.0 else "Cambio pronto: Focus, G"


func _name(monster: int) -> String:
	return _names[monster] if monster < _names.size() else "?"


func _life_text(monster: int) -> String:
	var life: Vector2 = _life.get(monster, Vector2.ZERO)
	return "A TERRA" if _down.has(monster) else "%d/%d" % [roundi(life.x), roundi(life.y)]


# I riquadri in fila da sinistra, nell'ordine della riserva.
func _chip_rect(k: int) -> Rect2:
	return Rect2(Vector2(MARGIN.x + k * (CHIP_SIZE.x + CHIP_GAP), _canvas.size.y - MARGIN.y - CHIP_SIZE.y), CHIP_SIZE)


# Dove comincia la scritta del cambio.
func _head_point() -> Vector2:
	return Vector2(MARGIN.x, _chip_rect(0).position.y - 10.0)


func _draw_strip() -> void:
	if _reserve.is_empty():
		return
	ElectricUi.write(_canvas, _head_point(), _swap_text(), HEAD_SIZE, WAIT_COLOR if _swap_left > 0.0 else LIFE_COLOR)
	for k: int in _reserve.size():
		_draw_chip(_chip_rect(k), _reserve[k])


func _draw_chip(rect: Rect2, monster: int) -> void:
	var down: bool = _down.has(monster)
	var tint: Color = ElectricUi.vivid(_colors.get(monster, Color.WHITE))
	var white: Color = ElectricUi.style().white
	# Il riquadro senza le righe veloci dentro: qui le scritte sono piccole.
	var fill: Color = Color(0.35, 0.35, 0.4) if down else ElectricUi.dim(tint).darkened(0.35)
	var shape: PackedVector2Array = ElectricUi.shape(rect)
	ElectricUi.outline(_canvas, shape, Color(fill, ElectricUi.style().glow_near_alpha), ElectricUi.style().glow_near)
	_canvas.draw_colored_polygon(shape, fill)
	ElectricUi.outline(_canvas, shape, fill.lightened(0.5), 1.5)
	var picture: Texture2D = _sprites[monster] if monster < _sprites.size() else null
	if picture != null:
		var room: Vector2 = Vector2(42.0, 40.0)
		var size: Vector2 = picture.get_size() * minf(room.x / picture.get_width(), room.y / picture.get_height())
		_canvas.draw_texture_rect(picture, Rect2(rect.position + Vector2(14.0, 3.0) + (room - size) * 0.5, size), false, Color(0.45, 0.45, 0.5) if down else Color.WHITE)
	var left: float = rect.position.x + 62.0
	var right: float = rect.end.x - 14.0
	var small: Font = ElectricUi.small_font()
	var level: String = "Liv. %d" % _levels.get(monster, 1)
	ElectricUi.write(_canvas, Vector2(right, rect.position.y + 19.0), level, 14, white, 1.0)
	var room_left: float = right - left - ElectricUi.text_width(small, level, 14, 1.0) - 8.0
	ElectricUi.write(_canvas, Vector2(left, rect.position.y + 19.0), _name(monster), ElectricUi.fit(small, _name(monster), 17, room_left, 1.0), white)
	# Sotto, la barretta della vita e il numero (o "A TERRA").
	var life: Vector2 = _life.get(monster, Vector2.ZERO)
	var text: String = _life_text(monster)
	ElectricUi.write(_canvas, Vector2(right - 8.0, rect.position.y + 38.0), text, 14, DOWN_COLOR.lightened(0.3) if down else white, 1.0)
	if down:
		return
	var bar: Rect2 = Rect2(left, rect.position.y + 29.0, right - 8.0 - left - ElectricUi.text_width(small, text, 14, 1.0) - 10.0, 7.0)
	_canvas.draw_rect(bar, Color(0.0, 0.0, 0.0, 0.6))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * (life.x / maxf(life.y, 1.0)), bar.size.y)), LIFE_COLOR)
