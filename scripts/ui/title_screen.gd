class_name TitleScreen
extends Node
## Il titolo, la prima cosa che si vede: Parti (la brughiera), Modalità, Opzioni, Esci. È leggero, così
## compare subito, e intanto legge in sottofondo la brughiera. Le altre scene si aprono con LoadingScreen,
## e qui si torna da ognuna (Esc, o "Torna al titolo"). Numeri e modalità: data/config/title.tres.

## Per i suoni.
signal moved
signal chosen
signal went_back

enum Page { ROOT, MODES }

const GO: StringName = &"go"
const MODES: StringName = &"modes"
const OPTIONS: StringName = &"options"
const QUIT: StringName = &"quit"
const BACK: StringName = &"back"
const BOSS: String = "res://scenes/boss_model.tscn"
const HOVER_FROM: float = 12.0

@export var config: TitleConfig
@export var default_class: ClassData

@onready var _root: Control = $Screen/Root
@onready var _backdrop: DuskBackdrop = $Screen/Root/Backdrop
@onready var _page: TitlePage = $Screen/Root/Page
@onready var _options: PauseMenu = $Options

var _rows: Array[MenuRow] = []
var _which: Page = Page.ROOT
var _at: int = 0
var _frames: int = 0
var _is_leaving: bool = false
var _in_options: bool = false
var _boss_asked: bool = false
var _boss: BossModel
var _boss_view: SubViewport
var _boss_picture: TextureRect
var _boss_seen: float = 0.0
var _tamer: TamerView
var _tamer_picture: TextureRect
var _words: float = 0.0
# Da quanto si vede questa pagina.
var _shown_for: float = 0.0
# Il cursore del mouse comanda solo dopo essersi mosso davvero.
var _mouse_from: Vector2 = Vector2.INF
var _mouse_leads: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_page.config = config
	_add_tamer()
	_options.menu_shown_changed.connect(_on_options_shown_changed)
	_show(Page.ROOT)
	_page.modulate.a = 0.0


func _process(delta: float) -> void:
	_frames += 1
	_shown_for += delta
	if _frames == config.read_after:
		LoadingScreen.prepare(config.main_mode.scene)
	_call_boss()
	_boss_seen = move_toward(_boss_seen, 0.0 if _is_leaving else 1.0, delta / (config.boss_out if _is_leaving else config.boss_in)) if _boss != null else 0.0
	if _boss != null:
		# Se ne va la sagoma, e per un attimo restano solo gli occhi.
		_boss_picture.modulate.a = smoothstep(0.0, 1.0, _boss_seen)
	_words = move_toward(_words, 0.0 if _is_leaving or _in_options else 1.0, delta / (config.words_out if _is_leaving else config.words_in))
	_page.modulate.a = _words
	_page.visible = _words > 0.0


# --- Tasti e mouse -------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _in_options or _is_leaving:
		return
	if event is InputEventMouseMotion:
		_point((event as InputEventMouseMotion).position)
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	# Prima di agire: se si cambia scena questo nodo non c'è più.
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		_click(event as InputEventMouseButton)
		return
	for mode: ModeData in config.modes:
		if event.is_action_pressed(mode.action):
			_leave_for(mode)
			return
	if event.is_action_pressed(&"move_up", true) or event.is_action_pressed(&"ui_up", true):
		_look(posmod(_at - 1, _rows.size()))
	elif event.is_action_pressed(&"move_down", true) or event.is_action_pressed(&"ui_down", true):
		_look(posmod(_at + 1, _rows.size()))
	elif event.is_action_pressed(&"pause_menu"):
		_back()
	elif event.is_action_pressed(&"ui_accept"):
		_accept()


func _point(place: Vector2) -> void:
	if not _mouse_leads:
		if _mouse_from == Vector2.INF:
			_mouse_from = place
		_mouse_leads = place.distance_to(_mouse_from) >= HOVER_FROM
	var under: int = _page.row_at(place)
	if _mouse_leads and under >= 0:
		_look(under)


func _click(click: InputEventMouseButton) -> void:
	if not click.pressed or _shown_for < config.click_wait:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		_back()
		return
	var under: int = _page.row_at(click.position)
	if click.button_index == MOUSE_BUTTON_LEFT and under >= 0:
		_look(under)
		_accept()


func _look(which: int) -> void:
	if which == _at:
		return
	_at = which
	_page.look(which)
	moved.emit()


# Esc: dalle modalità si torna alle voci; da lì il cursore va su "Esci", e per uscire serve Invio.
func _back() -> void:
	if _which == Page.MODES:
		went_back.emit()
		_show(Page.ROOT, MODES)
	else:
		_look(_rows.size() - 1)


func _accept() -> void:
	var row: MenuRow = _rows[_at]
	if row.id == BACK:
		_back()
		return
	chosen.emit()
	match row.id:
		GO:
			_leave_for(config.main_mode)
		MODES:
			_show(Page.MODES)
		OPTIONS:
			_in_options = true
			_options.open_options()
		QUIT:
			get_tree().quit()
		_:
			_leave_for(config.modes[_at])


# --- Le pagine -----------------------------------------------------------------------------

func _show(page_wanted: Page, on: StringName = &"") -> void:
	_which = page_wanted
	_shown_for = 0.0
	_mouse_from = Vector2.INF
	_mouse_leads = false
	_rows = []
	if _which == Page.ROOT:
		_rows = [MenuRow.of(GO, "Parti"), MenuRow.of(MODES, "Modalità"), MenuRow.of(OPTIONS, "Opzioni"), MenuRow.of(QUIT, "Esci dal gioco")]
	else:
		for mode: ModeData in config.modes:
			_rows.append(MenuRow.of(mode.action, mode.title))
		_rows.append(MenuRow.of(BACK, "Indietro"))
	_at = 0
	for k: int in _rows.size():
		if _rows[k].id == on:
			_at = k
	var shown: Array[ModeData] = []
	if _which == Page.MODES:
		shown = config.modes
	_page.tell(_rows, shown, _at)


func _on_options_shown_changed(shown: bool) -> void:
	if not shown:
		_in_options = false
		_show(Page.ROOT, OPTIONS)


# Prima se ne vanno il boss e le scritte: resta il tramonto, lo stesso del caricamento.
func _leave_for(mode: ModeData) -> void:
	_is_leaving = true
	while _words > 0.0 or _boss_seen > 0.0:
		await get_tree().process_frame
	LoadingScreen.travel(self, mode.scene, mode.title)


# --- Le figure -----------------------------------------------------------------------------

# Il boss si legge in sottofondo: il titolo compare prima di lui.
func _call_boss() -> void:
	if _boss != null or DisplayServer.get_name() == "headless" or _is_leaving:
		return
	if not _boss_asked:
		_boss_asked = _frames > 2 and ResourceLoader.load_threaded_request(BOSS) == OK
		return
	if ResourceLoader.load_threaded_get_status(BOSS) != ResourceLoader.THREAD_LOAD_LOADED:
		return
	_boss = (ResourceLoader.load_threaded_get(BOSS) as PackedScene).instantiate() as BossModel
	_boss_view = SubViewport.new()
	_boss_view.own_world_3d = true
	_boss_view.transparent_bg = true
	_boss_view.msaa_3d = Viewport.MSAA_4X
	_boss_view.size = Vector2i(roundi(config.boss_place.z * config.boss_wide), roundi(config.boss_place.z))
	_boss_view.add_child(_boss)
	_boss.rotation_degrees.y = config.boss_turn
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = config.boss_world
	camera.position = Vector3(0.0, config.boss_middle, 20.0)
	camera.current = true
	_boss_view.add_child(camera)
	add_child(_boss_view)
	_boss.shade(&"shadow_color", Color.TRANSPARENT)
	_boss_picture = DuskBackdrop.figure(_boss_view.get_texture())
	(_boss_picture.material as ShaderMaterial).set_shader_parameter(&"embers", 1.0)
	_boss_picture.modulate.a = 0.0
	# Subito sopra il cielo: gli alberi gli stanno davanti.
	_backdrop.add_child(_boss_picture)
	_backdrop.move_child(_boss_picture, 1)
	_backdrop.put(_boss_picture, config.boss_place, 1.0, (config.boss_world * 0.5 - config.boss_middle) / config.boss_world)


# Il domatore di spalle, vestito come l'ultima volta.
func _add_tamer() -> void:
	_tamer = TamerView.new()
	add_child(_tamer)
	var look: TamerLook = LastPlayed.look if LastPlayed.look != null else TamerLook.new()
	var tamer_class: ClassData = LastPlayed.tamer_class if LastPlayed.tamer_class != null else default_class
	_tamer.stand(look, tamer_class)
	# Lo stesso che si vede accanto alle opzioni.
	_options.on_look_chosen(look)
	_options.on_class_chosen(tamer_class)
	_tamer.aim(config.tamer_turn)
	_tamer.hold(true)
	_tamer_picture = DuskBackdrop.figure(_tamer.get_texture())
	(_tamer_picture.material as ShaderMaterial).set_shader_parameter(&"lit", config.tamer_light)
	_backdrop.add_child(_tamer_picture)
	_backdrop.put(_tamer_picture, config.tamer_place, 1.0, 1.0 - TamerView.FEET)


# --- Per le prove --------------------------------------------------------------------------

func page() -> TitlePage:
	return _page


func which_page() -> Page:
	return _which


func rows() -> Array[MenuRow]:
	return _rows


func looked() -> int:
	return _at


func boss_seen() -> float:
	return _boss_seen


func options() -> PauseMenu:
	return _options
