class_name ReserveStrip
extends CanvasLayer
## La riserva sullo schermo (docs/PIANO_RISERVA.md, passo R6; smalto, passi S1 e S2b), sotto il medaglione
## del domatore: un rombo per chi c'è, col suo muso, come la squadra. Acceso = si può cambiare; dopo un
## cambio si riaccende dal basso. Chi è a terra è spento. Tenendo premuto Tab si vedono anche i posti
## vuoti (room_changed), e si leggono i nomi, i livelli, la vita e quanto manca al cambio. In Focus
## sparisce: le stesse cose le dice la lista. Sa tutto dai segnali.

const FIRST: Vector2 = Vector2(152.0, 126.0)
const STEP: float = 78.0
const RADIUS: float = 32.0
const RIM: float = 7.0
const FACE_WIDTH: float = 44.0
const FACE_BOTTOM: float = 21.0
const FACE_OUT: float = 10.0
const DOWN_TINT: Color = Color(0.34, 0.34, 0.38)
## Le righe di Tab, sotto i rombi.
const ROWS_AT: Vector2 = Vector2(120.0, 194.0)
const ROW_STEP: float = 32.0
const ROW_SIZE: int = 28
const TURN: float = -0.03
const FADE_SECONDS: float = 0.25

var _reserve: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _sprites: Array[Texture2D] = []
var _elements: Dictionary[int, TypeData] = {}
var _owners: Dictionary[int, MonsterData] = {}
var _levels: Dictionary = {}
var _life: Dictionary = {}  # mostro -> Vector2(vita, massimo)
var _down: Dictionary = {}
var _swap_left: float = 0.0
var _swap_total: float = 1.0
# Quanti posti ha la riserva (0 = non si sa, o non ce n'è: niente da mostrare).
var _places: int = 0
var _focus: bool = false
var _camera_busy: bool = false
var _choosing: bool = false
var _canvas: Control
var _sheet: EnamelSheet
var _ink: Control
var _details: bool = false
var _look: String = ""


func _ready() -> void:
	add_to_group(HudCurtain.IN_MENU)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_sheet = EnamelSheet.new()
	_canvas.add_child(_sheet)
	_ink = Control.new()
	_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ink.draw.connect(_draw_ink)
	_canvas.add_child(_ink)
	_refresh()


func _process(delta: float) -> void:
	_canvas.modulate.a = move_toward(_canvas.modulate.a, 0.0 if _focus or _camera_busy or _choosing else 1.0, delta / FADE_SECONDS)
	var held: bool = HudPiece.details_held()
	if held != _details:
		_details = held
		_refresh()


## Da collegare al segnale choosing_changed del Tempo: mentre si sceglie il medaglione se ne va, e lei con lui.
func on_choosing_changed(active: bool) -> void:
	_choosing = active


## Da collegare al segnale field_changed della riserva.
func on_field_changed(_field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_reserve = reserve
	_refresh()


## Da collegare al segnale swap_recharge_changed della riserva.
func on_swap_recharge_changed(left: float, total: float) -> void:
	_swap_left = left
	_swap_total = maxf(total, 0.001)
	_refresh()


## Da collegare al segnale room_changed della riserva: da qui quanti posti ha
## (quelli liberi più quelli presi).
func on_room_changed(free: int, _next_monster: int) -> void:
	_places = free + _reserve.size()
	_refresh()


## Da collegare al segnale places_changed della riserva dove i posti possono
## crescere: un posto libero può essere in campo, e qui non conta.
func on_places_changed(_field_places: int, reserve_places: int, _more_field: bool, _more_reserve: bool) -> void:
	_places = reserve_places
	_refresh()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra:
## da qui l'elemento di ogni mostro e il suo muso.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		var element: TypeData = owners[k].primary_type
		_elements[owner_slots[k]] = element
		_owners[owner_slots[k]] = owners[k]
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


## Per le prove: "head" (a che punto è il cambio; "" se la riserva non ha posti), "places" (quanti
## posti ha), "rows" (chi c'è: nome, livello e vita, o "a terra"), "faces" (i loro disegni), "rects" (dove
## stanno i rombi), "swap_share" (quanto sono accesi), "lines" (le righe che si leggono adesso, solo con Tab),
## "rect" (il riquadro di tutto) e "alpha".
func shown() -> Dictionary:
	var rows: PackedStringArray = PackedStringArray()
	var faces: Array[Texture2D] = []
	var rects: Array[Rect2] = []
	for monster: int in _reserve:
		rows.append(_row(monster))
		faces.append(_picture(monster))
	var reach: Vector2 = Vector2.ONE * RADIUS
	var whole: Rect2 = Rect2()
	for k: int in _drawn_count():
		rects.append(Rect2(_spot(k) - reach, reach * 2.0))
		whole = rects[k] if k == 0 else whole.merge(rects[k])
	var lines: PackedStringArray = _lines()
	for k: int in lines.size():
		whole = whole.merge(Rect2(ROWS_AT + Vector2(0.0, (k - 1) * ROW_STEP), Vector2(Enamel.wide(lines[k], ROW_SIZE), ROW_STEP)))
	return {"head": _swap_text(), "places": _slot_count(), "rows": rows, "faces": faces, "rects": rects, "swap_share": _swap_share(),
			"lines": lines, "alpha": _canvas.modulate.a, "rect": whole}


func _refresh() -> void:
	if _sheet == null:
		return
	# Ridisegna solo se cambia quello che si vede: il conto alla rovescia arriva a ogni fotogramma.
	var look: String = "%d %d %s" % [_drawn_count(), int(_swap_share() * 20.0), "/".join(_lines())]
	for monster: int in _reserve:
		look += " %d %d %d" % [monster, int(_down.has(monster)), _picture(monster).get_instance_id() if _picture(monster) != null else 0]
	if look == _look:
		return
	_look = look
	_sheet.begin()
	for k: int in _drawn_count():
		var taken: bool = k < _reserve.size() and not _down.has(_reserve[k])
		HudStrip.rhombus(_sheet, _spot(k), RADIUS, Enamel.element(_elements.get(_reserve[k])) if taken else Enamel.CONFIG.off, _swap_share() if taken else 1.0, k, RIM)
	_sheet.commit()
	_ink.queue_redraw()


func _swap_text() -> String:
	if _slot_count() == 0:
		return ""
	if _reserve.is_empty():
		return "riserva vuota"
	return "cambio fra %d s" % ceili(_swap_left) if _swap_left > 0.0 else "cambio pronto: G nel Focus"


# Quanto sono accesi i rombi: del tutto = si può cambiare.
func _swap_share() -> float:
	if _reserve.is_empty():
		return 0.0
	return clampf(1.0 - _swap_left / _swap_total, 0.0, 1.0)


# Le righe di Tab: chi c'è, e il cambio.
func _lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if _details and _slot_count() > 0:
		for monster: int in _reserve:
			lines.append(_row(monster))
		lines.append(_swap_text())
	return lines


# Quanti rombi si disegnano: una per chi c'è; con Tab anche i posti vuoti.
func _drawn_count() -> int:
	return _slot_count() if _details else _reserve.size()


# I posti della riserva (mai meno dei mostri che ci sono).
func _slot_count() -> int:
	return maxi(_places, _reserve.size())


func _spot(k: int) -> Vector2:
	return FIRST + Vector2(k * STEP, 0.0)


func _picture(monster: int) -> Texture2D:
	return _sprites[monster] if monster < _sprites.size() else null


func _row(monster: int) -> String:
	var life: Vector2 = _life.get(monster, Vector2.ZERO)
	return "%s, livello %d, %s" % [_names[monster] if monster < _names.size() else "?", _levels.get(monster, 1),
			"a terra" if _down.has(monster) else "vita %d/%d" % [roundi(life.x), roundi(life.y)]]


func _draw_ink() -> void:
	for k: int in _reserve.size():
		var monster: int = _reserve[k]
		var picture: Texture2D = _picture(monster)
		if picture != null:
			var region: Rect2 = _owners[monster].face_of(picture) if _owners.has(monster) else Rect2()
			HudStrip.portrait(_ink, picture, region, _spot(k), RADIUS, HudStrip.face_wide(picture, region, FACE_WIDTH), FACE_BOTTOM, FACE_OUT, RIM,
					DOWN_TINT if _down.has(monster) else Color.WHITE)
	var lines: PackedStringArray = _lines()
	for k: int in lines.size():
		Enamel.write(_ink, ROWS_AT + Vector2(0.0, k * ROW_STEP), lines[k], ROW_SIZE, Enamel.CONFIG.bright if k == lines.size() - 1 else Enamel.CONFIG.paper, 0.0, TURN)
