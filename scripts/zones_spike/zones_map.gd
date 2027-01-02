class_name ZonesMap
extends CanvasLayer
## La mappa della brughiera (passo I3 dell'interfaccia): M, o "Mappa" dalla pausa. Un libro aperto
## coi pop-up, a sinistra (ZonesMapBoard), e di fianco tutto quello che si sa di ciò che si guarda
## (ZonesMapPage). Il gioco intanto è fermo. Quando aprirla e chiuderla lo decide PauseMenu; qui
## stanno lo stato, che arriva dai segnali, e lo sguardo: WASD, Tab, mouse. Un clic, o Invio, mette il
## segno su ciò che si guarda (lo tiene ZonesMark); di nuovo, lo toglie.

## Si vuole tornare indietro. Da collegare a PauseMenu.
signal back_wanted
## Per i suoni.
signal moved
signal marked
signal unmarked
## Da collegare a ZonesMark: si vuole il segno su questa cosa (null = via).
signal mark_wanted(thing: ZonesMapThing)

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
## Sotto alla pausa (105), sopra a tutto il resto della partita.
const LAYER: int = 104
const EDGE: float = 64.0
const BOTTOM: float = 1046.0
const KEY_SIZE: int = 24
const OCHRE: Color = Color(0.941, 0.596, 0.173)
const TAB_NAMES: Dictionary[ZonesMapThing.Group, String] = {
	ZonesMapThing.Group.PLACES: "luoghi", ZonesMapThing.Group.ABROAD: "eventi e attività",
}
const TAMER_FRAME: Vector2i = Vector2i(260, 360)

@export var config: ZonesConfig
@export var chart: TypeChart
@export var tamer_scene: PackedScene

var _state: ZonesMapState = ZonesMapState.new()
var _things: Array[ZonesMapThing] = []
var _looked: ZonesMapThing
var _is_open: bool = false
var _root: Control
var _board: ZonesMapBoard
var _page: ZonesMapPage
var _sheet: Control
var _figure: SubViewport
var _tamer: TamerModel
var _look: TamerLook
## Da dove si è mosso il mouse da quando è aperta, e se ora sceglie lui.
var _mouse_from: Vector2 = Vector2.INF
var _mouse_leads: bool = false
# I comandi in fondo che si possono premere col mouse: dove, e cosa fanno.
var _buttons: Array[Array] = []


func _ready() -> void:
	layer = LAYER
	visible = false
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(_night())
	_board = ZonesMapBoard.new()
	_board.setup(config.map_book)
	_page = ZonesMapPage.new()
	_sheet = Control.new()
	for part: Control in [_board, _page, _sheet]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		_root.add_child(part)
	_root.add_child(_board.pointer())
	_sheet.draw.connect(_draw_sheet)
	_page.tint(chart.elements())
	_build_figure()
	set_process(false)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _process(delta: float) -> void:
	_root.modulate.a = move_toward(_root.modulate.a, 1.0 if _is_open else 0.0, delta / (CONFIG.fade_seconds if _is_open else CONFIG.close_seconds))
	_board.advance(delta)
	# Qui il cursore è la mano del domatore.
	if _is_open and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	for part: Control in [_page, _sheet]:
		part.modulate.a = _board.opening().lettering()
	# Coperto del tutto, il mondo della partita non serve disegnarlo.
	get_viewport().disable_3d = _is_open and _root.modulate.a >= 1.0
	if not _is_open and _root.modulate.a <= 0.0:
		visible = false
		_board.stop()
		_figure.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_tamer.process_mode = Node.PROCESS_MODE_DISABLED
		set_process(false)


# Mentre è aperta nessun tasto e nessun clic arriva al gioco o alla pausa.
func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventMouseMotion:
		_on_mouse_moved((event as InputEventMouseMotion).position)
		return
	get_viewport().set_input_as_handled()
	# Un tasto o un clic saltano l'apertura; il tasto fa anche quello che deve fare.
	if event.is_pressed() and not event.is_echo() and not _board.opening().is_settled():
		_board.opening().hurry()
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			return
	if event is InputEventMouseButton:
		_on_click(event as InputEventMouseButton)
	elif event.is_action_pressed(&"pause_menu") or event.is_action_pressed(&"open_map_view"):
		back_wanted.emit()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_TAB:
		next_group()
	elif event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_mark(_looked)
	else:
		for way: Array in [[&"move_up", &"ui_up", Vector2.UP], [&"move_down", &"ui_down", Vector2.DOWN], [&"move_left", &"ui_left", Vector2.LEFT], [&"move_right", &"ui_right", Vector2.RIGHT]]:
			if event.is_action_pressed(way[0], true) or event.is_action_pressed(way[1], true):
				step(way[2])
				return


# --- Aprire e guardare --------------------------------------------------------------------

## Da collegare al segnale map_wanted della pausa.
func on_map_wanted(active: bool) -> void:
	_is_open = active
	if not active:
		_board.opening().close()
		_free_cursor()
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var ahead: Vector3 = -camera.global_basis.z
		_state.way = Vector2(ahead.x, ahead.z).normalized()
	_things = ZonesMapFacts.all(_state)
	_board.open(_state, _things)
	_mouse_from = Vector2.INF
	_mouse_leads = false
	_looked = null
	_look_at(_nearest(ZonesMapThing.Group.PLACES))
	_board.point_thing(_looked, true)
	_board.opening().open()
	visible = true
	_figure.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_tamer.process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)


## Tab: il prossimo gruppo, partendo da ciò che è più vicino.
func next_group() -> void:
	_lead_by_keys()
	var next: ZonesMapThing = _nearest(_next_group())
	if next != null and next != _looked:
		_look_at(next)
		moved.emit()


## Sposta lo sguardo da quella parte, su ciò che è più in linea e più vicino.
func step(way: Vector2) -> void:
	if _looked == null:
		return
	_lead_by_keys()
	var from: Vector2 = _board.spot_of(_looked)
	var best: ZonesMapThing
	var least: float = INF
	for thing: ZonesMapThing in _things:
		if thing == _looked or thing.group != _looked.group:
			continue
		var gap: Vector2 = _board.spot_of(thing) - from
		var along: float = gap.dot(way)
		var aside: float = absf(gap.dot(way.orthogonal()))
		if along > 4.0 and along + aside * 2.0 < least and aside < along * 2.5:
			least = along + aside * 2.0
			best = thing
	if best != null:
		_look_at(best)
		moved.emit()


# Coi tasti la mano va da una cosa all'altra; il mouse la riprende quando si muove davvero.
func _lead_by_keys() -> void:
	_mouse_leads = false
	_mouse_from = Vector2.INF


func _next_group() -> ZonesMapThing.Group:
	var group: int = _looked.group
	for n: int in TAB_NAMES.size():
		group = (group + 1) % TAB_NAMES.size()
		if _nearest(group) != null:
			break
	return group as ZonesMapThing.Group


# Il più vicino al domatore; fra ciò che è in giro, prima l'evento.
func _nearest(group: ZonesMapThing.Group) -> ZonesMapThing:
	var best: ZonesMapThing
	for thing: ZonesMapThing in _things:
		if thing.group != group:
			continue
		if thing.look == ZonesMapThing.Look.EVENT:
			return thing
		if best == null or _state.tamer.distance_to(thing.at) < _state.tamer.distance_to(best.at):
			best = thing
	return best


func _look_at(thing: ZonesMapThing) -> void:
	_looked = thing
	_board.look(thing)
	if not _mouse_leads:
		_board.point_thing(thing)
	_page.show_thing(thing, ZonesMapFacts.left(_state))
	_sheet.queue_redraw()


func _on_mouse_moved(at: Vector2) -> void:
	if not _mouse_leads:
		if _mouse_from == Vector2.INF:
			_mouse_from = at
		_mouse_leads = at.distance_to(_mouse_from) >= CONFIG.hover_from
	if _mouse_leads and _board.opening().is_settled():
		_point(at)
		_board.point_mouse(at)


func _free_cursor() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_click(click: InputEventMouseButton) -> void:
	if not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		back_wanted.emit()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		for button: Array in _buttons:
			if (button[0] as Rect2).has_point(click.position):
				(button[1] as Callable).call()
				return
		_mark_under(click.position)


# Un clic: il segno su quello che c'è sotto, o su quel punto di terra.
func _mark_under(at: Vector2) -> void:
	_board.hand().tap()
	var under: ZonesMapThing = _board.thing_at(at)
	# La bandierina può stare davanti a un'altra cosa: se si clicca lei, la si toglie.
	if _board.is_on_flag(at) and (under == null or _state.mark.look == ZonesMapThing.Look.POINT):
		_mark(_state.mark)
		return
	if under == null:
		var land: Vector2 = _board.land_under(at)
		if land != Vector2.INF:
			_mark(ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.POINT, land, ""))
		return
	if under != _looked:
		_look_at(under)
	_mark(under)


# Mette il segno lì, o lo toglie se c'era già.
func _mark(thing: ZonesMapThing) -> void:
	if thing == null:
		return
	var is_off: bool = thing.is_same(_state.mark)
	mark_wanted.emit(null if is_off else thing)
	if is_off:
		unmarked.emit()
	else:
		marked.emit()


func _point(at: Vector2) -> void:
	var under: ZonesMapThing = _board.thing_at(at)
	if under != null and under != _looked:
		_look_at(under)
		moved.emit()


# --- Per le prove --------------------------------------------------------------------------

func is_open() -> bool:
	return _is_open


func looked() -> ZonesMapThing:
	return _looked


func things() -> Array[ZonesMapThing]:
	return _things


func look_at_thing(thing: ZonesMapThing) -> void:
	_look_at(thing)


func board() -> ZonesMapBoard:
	return _board


func page() -> ZonesMapPage:
	return _page


func state() -> ZonesMapState:
	return _state


func buttons() -> Array[Array]:
	return _buttons


# --- Collegamenti ---------------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_state.on_run_drawn(drawn)


## Da look_chosen della schermata della squadra, che arriva prima della classe.
func on_look_chosen(look: TamerLook) -> void:
	_look = look


func on_class_chosen(tamer_class: ClassData) -> void:
	_tamer.wear_look(_look, tamer_class)
	# Sul libro è un omino di carta: l'ombra gliela fa la lanterna.
	_tamer.shade(&"shadow_color", Color.TRANSPARENT)
	_board.opening().dress(_look, tamer_class)


## Da ZonesMark: il segno, o null.
func on_mark_changed(mark: ZonesMapThing) -> void:
	_state.mark = mark
	if _is_open:
		_board.show_mark()
		_sheet.queue_redraw()


func on_run_clock_changed(elapsed: float, duration: float) -> void:
	_state.elapsed = elapsed
	_state.duration = duration


func on_tamer_position_changed(at: Vector3) -> void:
	_state.tamer = Vector2(at.x, at.z)


func on_armies_changed(armies: PackedInt32Array) -> void:
	_state.armies = armies


func on_marchers_changed(centers: PackedVector2Array, sizes: PackedInt32Array, kinds: PackedByteArray) -> void:
	_state.marcher_centers = centers
	_state.marcher_sizes = sizes
	_state.marcher_kinds = kinds


func on_stronghold_freed(index: int) -> void:
	_state.freed[index] = 1


func on_stronghold_retaken(index: int, _size: int) -> void:
	_state.freed[index] = 0


func on_aways_changed(indexes: PackedInt32Array) -> void:
	_state.away = indexes


func on_prize_states_changed(states: PackedByteArray) -> void:
	_state.prizes = states


func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	_state.altars = altars


func on_roads_changed(roads: Array[Vector4]) -> void:
	_state.free_roads = roads


func on_obstacles_changed(states: PackedByteArray, _keys: PackedByteArray) -> void:
	_state.obstacles = states


func on_ground_changed(index: int, ground: ZonesGroundData, _life_lost: float) -> void:
	_state.grounds[index] = ground


func on_ground_healed(index: int) -> void:
	_state.grounds.erase(index)


func on_lair_opened() -> void:
	_state.lair_open = true


func on_boss_strength_changed(life: float, _damage: float) -> void:
	_state.boss_life = life


func on_sight_changed(sight: ZonesReveal.Sight) -> void:
	_state.sight = sight


func on_errand_states_changed(done: PackedByteArray) -> void:
	_state.errands_done = done


func on_errand_spots_changed(spots: PackedVector2Array) -> void:
	_state.errand_spots = spots


func on_call_changed(errand: int) -> void:
	_state.call = errand


## Da ZonesEvents, e da ZonesEventHud le sue tre righe: cosa fare, cosa dà, cosa costa.
func on_event_shown(show: ZonesEvents.Show) -> void:
	_state.event = show


func on_moor_awake_changed(active: bool) -> void:
	_state.moor_awake = active


func on_moor_tamed() -> void:
	_state.moor_tamed = true


func on_event_told(lines: PackedStringArray) -> void:
	_state.event_lines = lines


func on_storm_moved(center: Vector2, radius: float, strength: float) -> void:
	_state.storm_at = center
	_state.storm_radius = radius
	_state.storm_strength = strength


## La squadra: chi c'è, cresciuto quanto, e chi è a terra.
func on_techniques_changed(_techniques: Array[TechniqueData], owners: Array[MonsterData], slots: PackedInt32Array) -> void:
	_state.monsters = {}
	for k: int in owners.size():
		_state.monsters[slots[k]] = owners[k]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_state.stages = stages


func on_monster_knocked_out(monster: int) -> void:
	_state.down[monster] = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_state.down.erase(monster)


# --- Disegno ----------------------------------------------------------------------------------

# Il buio attorno al libro, appena più chiaro dove c'è lui.
func _night() -> TextureRect:
	var dark: GradientTexture2D = GradientTexture2D.new()
	dark.fill = GradientTexture2D.FILL_RADIAL
	dark.fill_from = Vector2(0.35, 0.5)
	dark.fill_to = Vector2(1.0, 0.75)
	dark.gradient = Gradient.new()
	dark.gradient.set_color(0, Color(0.062, 0.066, 0.075))
	dark.gradient.set_color(1, Color(0.016, 0.018, 0.024))
	var rect: TextureRect = TextureRect.new()
	rect.texture = dark
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	return rect


# Il domatore vero, in piccolo, con la testa della sua classe.
func _build_figure() -> void:
	_figure = SubViewport.new()
	_figure.own_world_3d = true
	_figure.transparent_bg = true
	_figure.size = TAMER_FRAME
	# Un fotogramma subito, mentre si sceglie la squadra: gli shader si preparano lì.
	_figure.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_figure)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.5
	_figure.add_child(eye)
	var tilted: Basis = Basis(Vector3.RIGHT, deg_to_rad(-22.0))
	eye.transform = Transform3D(tilted, Vector3(0.0, 0.98, 0.0) + tilted.z * 6.0)
	_tamer = tamer_scene.instantiate() as TamerModel
	_figure.add_child(_tamer)
	_tamer.face_now(Vector2(0.35, 1.0))
	_tamer.feet_light().visible = false
	_tamer.process_mode = Node.PROCESS_MODE_DISABLED
	_board.tamer_picture = _figure.get_texture()
	_board.opening().setup(_board.book(), _board.hand(), tamer_scene)


func _draw_sheet() -> void:
	if _looked == null:
		return
	var font: Font = ElectricUi.small_font()
	for row: Array in [["%s alla fine" % _clock(maxf(_state.duration - _state.elapsed, 0.0)), 62.0], ["Partita %s" % config.code, 92.0]]:
		var wide: float = ElectricUi.text_width(font, row[0], KEY_SIZE)
		_text(font, Vector2(1860.0 - wide, row[1]), row[0], ZonesMapPage.FAINT)
	_buttons.clear()
	var at: Vector2 = Vector2(EDGE, BOTTOM)
	for word: Array in [["W A S D", "sposta lo sguardo", Callable()], ["TAB", TAB_NAMES[_next_group()], next_group], ["CLIC O INVIO", "togli il segno" if _looked.is_same(_state.mark) else "segna la strada", _mark_looked], ["ESC", "indietro", back_wanted.emit]]:
		var from: Vector2 = at
		_text(font, at, word[0], OCHRE)
		at.x += ElectricUi.text_width(font, word[0], KEY_SIZE) + 8.0
		_text(font, at, word[1], ZonesMapPage.FAINT)
		at.x += ElectricUi.text_width(font, word[1], KEY_SIZE)
		if not word[2].is_null():
			_buttons.append([Rect2(from.x - 10.0, BOTTOM - 28.0, at.x - from.x + 20.0, 40.0), word[2]])
		at.x += 34.0


func _mark_looked() -> void:
	_mark(_looked)


func _text(font: Font, at: Vector2, text: String, color: Color) -> void:
	_sheet.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, KEY_SIZE, 8, Color(0.0, 0.0, 0.0, 0.75))
	_sheet.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, KEY_SIZE, color)


func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
