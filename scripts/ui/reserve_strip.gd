class_name ReserveStrip
extends CanvasLayer
## La riserva sullo schermo (docs/PIANO_RISERVA.md, passo R6). Dal 2026-12-24
## (deciso da Davide, esempio "A") è uno spicchio: un quarto di cerchio
## nell'angolo in basso a sinistra (HudCorner), di fronte a quello del domatore.
## Dentro, una medaglia tonda per ogni posto della riserva: il ritratto del
## mostro sul colore del suo elemento, la vita come anello attorno, il livello
## sotto; grigia con "A TERRA" se è a terra; tratteggiata con "vuoto" se il
## posto è libero. Lungo il bordo l'arco della ricarica del cambio e, piegata,
## la scritta che dice quanto manca. C'è anche a riserva vuota (coi posti
## vuoti), ma solo se la riserva ha dei posti (room_changed). In Focus
## sparisce, come le caselle dei mostri: le stesse cose le dice la lista del
## Focus. Sa tutto dai segnali e non risponde a nessun tasto.

## Le medaglie: a che distanza dall'angolo stanno, quanto sono grandi al
## massimo, fra quali gradi si distribuiscono e lo spessore dell'anello della vita.
const MEDAL_ORBIT: float = 146.0
const MEDAL_RADIUS: float = 42.0
const MEDAL_SPREAD: float = 42.0
const MEDAL_MIDDLE: float = 45.5
const RING_GAP: float = 5.0
const RING_WIDTH: float = 5.0
## L'arco della ricarica del cambio e la scritta piegata sotto di lui.
const SWAP_RADIUS: float = 224.0
const SWAP_THICKNESS: float = 10.0
const HEAD_RADIUS: float = 200.0
const HEAD_SIZE: int = 18
const FADE_SECONDS: float = 0.25
const LIFE_COLOR: Color = Color(0.55, 1.0, 0.6)
const MID_LIFE_COLOR: Color = Color(0.91, 0.88, 0.44)
const LOW_LIFE_COLOR: Color = Color(1.0, 0.6, 0.35)
## Sotto queste parti della vita massima l'anello diventa giallo, poi arancione
## (come nelle caselle dei mostri).
const MID_LIFE_SHARE: float = 0.6
const LOW_LIFE_SHARE: float = 0.35
const DOWN_COLOR: Color = Color(1.0, 0.45, 0.4)
const WAIT_COLOR: Color = Color(1.0, 0.75, 0.4)
const EMPTY_COLOR: Color = Color(0.99, 0.98, 0.95, 0.5)

var _reserve: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _sprites: Array[Texture2D] = []
var _colors: Dictionary = {}  # mostro -> colore del suo elemento
var _levels: Dictionary = {}
var _life: Dictionary = {}  # mostro -> Vector2(vita, massimo)
var _down: Dictionary = {}
var _swap_left: float = 0.0
var _swap_total: float = 1.0
# Quanti posti ha la riserva (0 = non si sa, o non ce n'è: niente spicchio).
var _places: int = 0
var _focus: bool = false
var _camera_busy: bool = false
var _canvas: Control


func _ready() -> void:
	add_to_group(HudCurtain.IN_MENU)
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


## Per le prove: "head" (la scritta piegata, "" se lo spicchio non c'è),
## "places" (quante medaglie, vuote comprese), "rows" (per ogni mostro in
## riserva: di chi è il ritratto, livello e vita, o "A TERRA"), "shares"
## (quanto è pieno l'anello della vita di ognuno), "rects" (dove stanno le
## medaglie, vuote comprese), "swap_share" (quanto è pieno l'arco del cambio),
## "rect" (il riquadro dello spicchio) e "alpha".
func shown() -> Dictionary:
	var rows: PackedStringArray = PackedStringArray()
	var shares: PackedFloat32Array = PackedFloat32Array()
	var rects: Array[Rect2] = []
	for k: int in _reserve.size():
		rows.append("%s · Liv. %d · %s" % [_name(_reserve[k]), _levels.get(_reserve[k], 1), _life_text(_reserve[k])])
		shares.append(_life_share(_reserve[k]))
	for k: int in _slot_count():
		var reach: float = _medal_radius() + RING_GAP + RING_WIDTH * 0.5
		rects.append(Rect2(_medal_point(k) - Vector2(reach, reach), Vector2(reach, reach) * 2.0))
	return {"head": _swap_text(), "places": _slot_count(), "rows": rows, "shares": shares, "rects": rects,
			"swap_share": _swap_share(), "alpha": _canvas.modulate.a,
			"rect": Rect2(0.0, _canvas.size.y - HudCorner.RADIUS, HudCorner.RADIUS, HudCorner.RADIUS)}


func _refresh() -> void:
	if _canvas != null:
		_canvas.queue_redraw()


# La scritta piegata lungo il bordo.
func _swap_text() -> String:
	if _slot_count() == 0:
		return ""
	if _reserve.is_empty():
		return "RISERVA VUOTA"
	return "CAMBIO FRA %d s" % ceili(_swap_left) if _swap_left > 0.0 else "CAMBIO PRONTO · G"


# Quanto è pieno l'arco del cambio: pieno = si può cambiare.
func _swap_share() -> float:
	if _reserve.is_empty():
		return 0.0
	return clampf(1.0 - _swap_left / _swap_total, 0.0, 1.0)


# Quante medaglie si disegnano: i posti della riserva (mai meno dei mostri che ci sono).
func _slot_count() -> int:
	return maxi(_places, _reserve.size())


func _name(monster: int) -> String:
	return _names[monster] if monster < _names.size() else "?"


func _life_text(monster: int) -> String:
	var life: Vector2 = _life.get(monster, Vector2.ZERO)
	return "A TERRA" if _down.has(monster) else "%d/%d" % [roundi(life.x), roundi(life.y)]


func _life_share(monster: int) -> float:
	var life: Vector2 = _life.get(monster, Vector2.ZERO)
	return 0.0 if _down.has(monster) else clampf(life.x / maxf(life.y, 1.0), 0.0, 1.0)


# Il colore della vita secondo quanta ne resta.
func _life_color(share: float) -> Color:
	if share < LOW_LIFE_SHARE:
		return LOW_LIFE_COLOR
	return MID_LIFE_COLOR if share < MID_LIFE_SHARE else LIFE_COLOR


# Di quanti gradi dista una medaglia dalla successiva.
func _medal_step() -> float:
	var count: int = _slot_count()
	return 0.0 if count < 2 else minf(MEDAL_SPREAD, 50.0 / (count - 1))


# Il centro della medaglia numero k: la prima è la più bassa, le altre salgono
# lungo il cerchio.
func _medal_point(k: int) -> Vector2:
	var degrees: float = MEDAL_MIDDLE + (k - (_slot_count() - 1) * 0.5) * _medal_step()
	return HudCorner.point(HudCorner.Hand.LEFT, _canvas.size, MEDAL_ORBIT, degrees)


# Quanto è grande una medaglia: con più di due posti si stringono per non toccarsi.
func _medal_radius() -> float:
	if _slot_count() < 2:
		return MEDAL_RADIUS
	var chord: float = 2.0 * MEDAL_ORBIT * sin(deg_to_rad(_medal_step()) * 0.5)
	return minf(MEDAL_RADIUS, chord * 0.5 - RING_GAP - RING_WIDTH * 0.5 - 1.0)


func _draw_strip() -> void:
	var count: int = _slot_count()
	if count == 0:
		return
	var side: HudCorner.Hand = HudCorner.Hand.LEFT
	var full: Vector2 = _canvas.size
	HudCorner.disc(_canvas, side, full)
	var tint: Color = WAIT_COLOR if _swap_left > 0.0 else LIFE_COLOR
	if _reserve.is_empty():
		tint = EMPTY_COLOR
	HudCorner.gauge(_canvas, side, full, SWAP_RADIUS, SWAP_THICKNESS, _swap_share(), tint)
	HudCorner.curved(_canvas, ElectricUi.small_font(), side, full, HEAD_RADIUS, 45.0, _swap_text(), HEAD_SIZE, tint)
	for k: int in count:
		if k < _reserve.size():
			_draw_medal(_medal_point(k), _medal_radius(), _reserve[k])
		else:
			_draw_empty(_medal_point(k), _medal_radius())


# Un mostro della riserva: ritratto sul suo colore, anello della vita, livello.
func _draw_medal(at: Vector2, radius: float, monster: int) -> void:
	var down: bool = _down.has(monster)
	var tint: Color = ElectricUi.vivid(_colors.get(monster, Color.WHITE))
	var fill: Color = Color(0.3, 0.3, 0.35) if down else ElectricUi.dim(tint).darkened(0.35)
	var ring: float = radius + RING_GAP
	_canvas.draw_circle(at, ring + RING_WIDTH * 0.5 + 2.0, HudCorner.OUTLINE_COLOR)
	_canvas.draw_circle(at, radius, fill)
	_canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(0.6, 0.6, 0.66) if down else tint, 2.5, true)
	var picture: Texture2D = _sprites[monster] if monster < _sprites.size() else null
	if picture != null:
		var room: float = radius * 1.7
		var picture_size: Vector2 = picture.get_size() * minf(room / picture.get_width(), room / picture.get_height())
		_canvas.draw_texture_rect(picture, Rect2(at - picture_size * 0.5, picture_size), false, Color(0.5, 0.5, 0.55) if down else Color.WHITE)
	var white: Color = ElectricUi.style().white
	var small: Font = ElectricUi.small_font()
	if down:
		HudCorner.ink(_canvas, small, at + Vector2(0.0, 5.0), "A TERRA", ElectricUi.fit(small, "A TERRA", 16, radius * 1.9, 0.5, 9), DOWN_COLOR.lightened(0.3), 0.5, 0.5)
	else:
		# L'anello della vita parte dall'alto e gira in senso orario.
		var share: float = _life_share(monster)
		if share > 0.001:
			_canvas.draw_arc(at, ring, -PI * 0.5, -PI * 0.5 + TAU * share, maxi(int(48 * share), 4), _life_color(share), RING_WIDTH, true)
	var level: String = "Liv. %d" % _levels.get(monster, 1)
	HudCorner.ink(_canvas, small, at + Vector2(0.0, radius + 3.0), level, ElectricUi.fit(small, level, 16, radius * 1.9, 0.5, 9), white, 0.5, 0.5)


# Un posto libero: un cerchio tratteggiato.
func _draw_empty(at: Vector2, radius: float) -> void:
	_canvas.draw_circle(at, radius, Color(0.0, 0.0, 0.0, 0.45))
	var dashes: int = 14
	for k: int in dashes:
		var from: float = TAU * k / dashes
		_canvas.draw_arc(at, radius, from, from + TAU / dashes * 0.55, 5, EMPTY_COLOR, 2.5, true)
	var small: Font = ElectricUi.small_font()
	HudCorner.ink(_canvas, small, at + Vector2(0.0, 6.0), "vuoto", ElectricUi.fit(small, "vuoto", 17, radius * 1.7, 0.5, 9), Color(EMPTY_COLOR, 0.75), 0.5, 0.5)
