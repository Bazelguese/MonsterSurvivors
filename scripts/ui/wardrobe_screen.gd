class_name WardrobeScreen
extends Control
## Il guardaroba del domatore (docs/superpowers/specs/2026-12-26-set-domatore-design.md, passo V5), aperto dalla
## scelta della squadra, nello stile delle altre schermate: a sinistra il poster col domatore che gira vestito
## così, a destra un set per casella: in cima gli abiti della classe, sotto una riga per tema (tre set). Le righe
## che non ci stanno si scorrono, col cursore o con la rotella. Si cambia tutto insieme o un pezzo per volta (le linguette, Q ed E); il mouse
## su una casella la fa provare, il clic la mette. I tasti glieli passa la schermata della squadra (take).
## Gira a tempo reale.

signal look_changed(look: TamerLook)
signal closed
signal choice_changed(added: bool)

const TABS: PackedStringArray = ["Set intero", "Testa", "Mani", "Vestito"]
const PART_NAMES: PackedStringArray = ["testa", "mani", "vestito"]
const TAB_COLOR: Color = Color(0.93, 0.62, 0.22)
const BACK_COLOR: Color = Color(0.04, 0.045, 0.08, 1.0)
const COLUMNS: int = 3
## Quante righe si vedono insieme.
const ROWS: int = 5
const TILE_SIZE: Vector2 = Vector2(328.0, 112.0)
const TILE_GAP: Vector2 = Vector2(8.0, 16.0)
const TILES_TOP: float = 292.0
const TAB_SIZE: Vector2 = Vector2(214.0, 46.0)
const TABS_TOP: float = 218.0
const EDGE_MARGIN: float = 26.0
const FOOT_TOP: float = 956.0
const RAIL_WIDTH: float = 8.0
const RAIL_GAP: float = 18.0
const FIGURE: Rect2 = Rect2(-905.0, 4.0, 640.0, 640.0)

var _wardrobe: TamerWardrobeData
var _class: ClassData
var _look: TamerLook = TamerLook.new()
## Quello che si sta provando col mouse (null = niente).
var _tried: TamerLook
## I set delle caselle; il primo è null, gli abiti della classe.
var _choices: Array[TamerSetData] = [null]
var _tab: int = 0
var _cursor: int = 0
var _hover: int = -1
## La prima riga che si vede.
var _first_row: int = 0

var _poster: ChoicePoster
var _header: ChoiceHeader
var _view: TamerView
var _tabs: Array[ChoiceTile] = []
var _tiles: Array[ChoiceTile] = []
var _rail: Control
var _random: ChoiceMini
var _done: ChoiceButton


func setup(wardrobe: TamerWardrobeData) -> void:
	_wardrobe = wardrobe
	for one: TamerSetData in wardrobe.sets:
		if not one.of_class:
			_choices.append(one)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	var back: ColorRect = _sheet(ColorRect.new())
	back.color = BACK_COLOR
	_poster = ChoicePoster.new()
	_poster.fade_bottom = false
	_poster.detail_height = 150.0
	_poster.picture_place = FIGURE
	_sheet(_poster)
	_view = TamerView.new()
	add_child(_view)
	_header = _sheet(ChoiceHeader.new())
	for k: int in TABS.size():
		var tab: ChoiceTile = ChoiceTile.new()
		tab.setup(TAB_SIZE, "", TABS[k], "", TAB_COLOR)
		tab.pressed.connect(_pick_tab.bind(k))
		add_child(tab)
		_tabs.append(tab)
	for k: int in _choices.size():
		var tile: ChoiceTile = ChoiceTile.new()
		tile.pressed.connect(_pick.bind(k))
		tile.mouse_entered.connect(_try.bind(k))
		tile.mouse_exited.connect(_untry.bind(k))
		add_child(tile)
		_tiles.append(tile)
	_rail = _sheet(Control.new())
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail.draw.connect(_draw_rail)
	_random = ChoiceMini.new()
	_random.setup("N", "A caso")
	_random.pressed.connect(_shuffle)
	add_child(_random)
	_done = ChoiceButton.new()
	_done.setup("Invio", "Va bene così", "torna alla squadra", Color(1.0, 0.8, 0.3))
	_done.pressed.connect(close)
	add_child(_done)
	resized.connect(_place)
	_place()


func _sheet(sheet: Control) -> Control:
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	return sheet


## Si apre con quello che indossa adesso, sopra gli abiti di questa classe.
func open(look: TamerLook, tamer_class: ClassData) -> void:
	_look = look.copy()
	_class = tamer_class
	_tried = null
	_hover = -1
	visible = true
	_dress_tiles()
	_find_cursor()
	_refresh(true)


func close() -> void:
	if not visible:
		return
	visible = false
	_view.stop()
	closed.emit()


func is_open() -> bool:
	return visible


## Un tasto, dalla schermata della squadra.
func take(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"open_wardrobe") or (event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus")):
		close()
	elif event.is_action_pressed(&"wardrobe_random"):
		_shuffle()
	elif event.is_action_pressed(&"focus_technique_1"):
		_pick_tab(posmod(_tab - 1, TABS.size()))
	elif event.is_action_pressed(&"focus_technique_2"):
		_pick_tab(posmod(_tab + 1, TABS.size()))
	elif event.is_action_pressed(&"move_left", true):
		_step(-1)
	elif event.is_action_pressed(&"move_right", true):
		_step(1)
	elif event.is_action_pressed(&"move_up", true):
		_step_row(-1)
	elif event.is_action_pressed(&"move_down", true):
		_step_row(1)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_to(_first_row + (1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		accept_event()


## Per le prove.
func look() -> TamerLook:
	return _look


func tiles() -> Array[ChoiceTile]:
	return _tiles


func tabs() -> Array[ChoiceTile]:
	return _tabs


func poster() -> ChoicePoster:
	return _poster


func view() -> TamerView:
	return _view


func buttons() -> Array[Control]:
	return [_random, _done]


# Di lato si va in giro.
func _step(by: int) -> void:
	_pick(posmod(_cursor + by, _choices.size()))


# Su e giù si resta nella colonna; in cima e in fondo ci si ferma.
func _step_row(by: int) -> void:
	var to: int = _row_of(_cursor) + by
	if to == 0:
		_pick(0)
	elif to > 0 and to < _row_count():
		_pick(mini(1 + (to - 1) * COLUMNS + _column_of(_cursor), _choices.size() - 1))


# Gli abiti della classe stanno da soli nella prima riga: così sotto ogni riga è un tema.
func _row_of(index: int) -> int:
	@warning_ignore("integer_division")
	return 0 if index <= 0 else 1 + (index - 1) / COLUMNS


func _column_of(index: int) -> int:
	return 0 if index <= 0 else (index - 1) % COLUMNS


func _row_count() -> int:
	return _row_of(_choices.size() - 1) + 1


func _scroll_to(row: int) -> void:
	var to: int = clampi(row, 0, maxi(_row_count() - ROWS, 0))
	if to != _first_row:
		_first_row = to
		_place()


# Il cursore si vede sempre.
func _show_cursor() -> void:
	var row: int = _row_of(_cursor)
	_scroll_to(clampi(_first_row, row - ROWS + 1, row))


func _pick_tab(tab: int) -> void:
	_tab = tab
	_tried = null
	choice_changed.emit(true)
	_find_cursor()
	_refresh()


func _pick(index: int) -> void:
	_cursor = index
	_show_cursor()
	_tried = null
	_look = _with(index)
	choice_changed.emit(true)
	look_changed.emit(_look)
	_refresh()


func _shuffle() -> void:
	_look = TamerLook.new()
	for slot: int in PART_NAMES.size():
		_look.put(slot, _choices.pick_random())
	_tried = null
	choice_changed.emit(true)
	look_changed.emit(_look)
	_find_cursor()
	_refresh()


# Il mouse su una casella: si vede addosso, finché ci resta.
func _try(index: int) -> void:
	_hover = index
	_tried = _with(index)
	_refresh()


func _untry(index: int) -> void:
	if _hover == index:
		_hover = -1
		_tried = null
		_refresh()


# Quello che indosserebbe scegliendo questa casella.
func _with(index: int) -> TamerLook:
	var out: TamerLook = _look.copy()
	if _tab == 0:
		out.put_all(_choices[index])
	else:
		out.put(_tab - 1, _choices[index])
	return out


# Il cursore parte da quello che c'è addosso.
func _find_cursor() -> void:
	_cursor = _choices.find(_look.sets[maxi(_tab - 1, 0)])
	_show_cursor()


func _dress_tiles() -> void:
	for k: int in _tiles.size():
		var one: TamerSetData = _choices[k] if _choices[k] != null else _own()
		_tiles[k].setup(TILE_SIZE, "", one.title if k > 0 else "Di classe", one.theme if k > 0 else _class_name(), one.color, one.face)


func _own() -> TamerSetData:
	return _class.tamer_set if _class != null else _wardrobe.sets[0]


func _class_name() -> String:
	return _class.display_name if _class != null else ""


func _refresh(restart: bool = false) -> void:
	for k: int in _tabs.size():
		_tabs[k].set_chosen(k == _tab)
	for k: int in _tiles.size():
		var parts: PackedStringArray = PackedStringArray()
		for slot: int in PART_NAMES.size():
			if _look.sets[slot] == _choices[k]:
				parts.append(PART_NAMES[slot])
		var worn: bool = parts.size() == PART_NAMES.size() if _tab == 0 else _look.sets[_tab - 1] == _choices[k]
		_tiles[k].set_chosen(worn, "✓" if parts.size() == PART_NAMES.size() else " + ".join(parts))
	_header.announce("Guardaroba", "WASD, il mouse o la rotella: cosa mette · Q / E tutto o un pezzo · N a caso", restart, SquadSelect.HEADER_SIZE)
	_show_poster(restart)


func _show_poster(restart: bool) -> void:
	var shown: TamerLook = _tried if _tried != null else _look
	_view.show_look(shown, _class)
	# Un pezzo per volta: il poster parla di quello che si sta scegliendo.
	var leading: TamerSetData = shown.sets[maxi(_tab - 1, 0)]
	var one: TamerSetData = leading if leading != null else _own()
	var title: String = "Mescolato" if not shown.is_whole() else one.title if leading != null else "Di classe"
	var info: PackedStringArray = PackedStringArray()
	if not shown.is_whole():
		for slot: int in PART_NAMES.size():
			info.append("%s: %s" % [PART_NAMES[slot], shown.sets[slot].title if shown.sets[slot] != null else "di classe"])
	_poster.show_choice(one.color.darkened(0.25), _view.get_texture(), PackedColorArray(), title, " · ".join(info) if not info.is_empty() else _class_name(), one.phrase, restart)


func _place() -> void:
	for k: int in _tabs.size():
		_tabs[k].position = Vector2(_left_at(TABS_TOP + TAB_SIZE.y) + k * (TAB_SIZE.x + 8.0), TABS_TOP)
	for k: int in _tiles.size():
		var row: int = _row_of(k) - _first_row
		_tiles[k].visible = row >= 0 and row < ROWS
		var top: float = _row_top(row)
		_tiles[k].position = Vector2(_left_at(top + TILE_SIZE.y) + _column_of(k) * (TILE_SIZE.x + TILE_GAP.x), top)
	_rail.queue_redraw()
	_random.position = Vector2(_left_at(FOOT_TOP + 71.0), FOOT_TOP + 25.0)
	_done.position = Vector2(size.x * 0.5 + ChoiceHeader.RIGHT - ChoiceButton.BUTTON_SIZE.x, FOOT_TOP)


func _row_top(row: int) -> float:
	return TILES_TOP + row * (TILE_SIZE.y + TILE_GAP.y)


# A destra delle caselle: quali righe si vedono, fra tutte. Segue il taglio del poster come loro.
func _draw_rail() -> void:
	var rows: int = _row_count()
	if rows <= ROWS:
		return
	var high: float = _row_top(ROWS) - TILE_GAP.y - TILES_TOP
	_draw_rail_part(0.0, high, Color(1.0, 1.0, 1.0, 0.16))
	_draw_rail_part(high * _first_row / rows, high * (_first_row + ROWS) / rows, TAB_COLOR)


func _draw_rail_part(from: float, to: float, color: Color) -> void:
	var x: float = COLUMNS * (TILE_SIZE.x + TILE_GAP.x) + RAIL_GAP
	var up: Vector2 = Vector2(_left_at(TILES_TOP + from) + x, TILES_TOP + from)
	var down: Vector2 = Vector2(_left_at(TILES_TOP + to) + x, TILES_TOP + to)
	_rail.draw_colored_polygon(PackedVector2Array([up, up + Vector2(RAIL_WIDTH, 0.0), down + Vector2(RAIL_WIDTH, 0.0), down]), color)


func _left_at(bottom: float) -> float:
	return ChoicePoster.edge_at(size.x, bottom) + EDGE_MARGIN
