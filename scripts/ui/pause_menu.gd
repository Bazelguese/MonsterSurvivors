class_name PauseMenu
extends CanvasLayer
## La pausa (Esc): la partita resta ferma dietro al domatore, e le voci sono strisce della sua
## sciarpa. Da qui si va a mappa, squadra, cimeli e opzioni, e si ricomincia o si esce, sempre con una
## conferma. La stessa conferma la chiedono R e C mentre si gioca.
## Quando si può aprire lo dice il Tempo (menu_allowed_changed). Disegno: MenuStage.

## La pausa è aperta: il gioco si ferma. Da collegare al Tempo.
signal menu_changed(active: bool)
## Il menu, o una sua pagina, copre lo schermo: l'interfaccia della partita si toglie (HudCurtain).
signal menu_shown_changed(shown: bool)
## La mappa va aperta o chiusa (ZonesMap, che finché è aperta tiene per sé tasti e mouse).
signal map_wanted(active: bool)
## Lo stesso per la pagina della squadra (CampMenu).
signal squad_wanted(active: bool)
## E per quella dei cimeli (ZonesBranch).
signal relics_wanted(active: bool)
signal setting_wanted(id: StringName, value: int)
signal defaults_wanted
signal restart_confirmed
signal change_confirmed
signal title_confirmed
## Per i suoni.
signal moved
signal chosen
signal went_back
signal refused

enum Page { NONE, ROOT, OPTIONS, QUIT, CONFIRM, MAP, SQUAD, RELICS }

## Le pagine che stanno in un nodo loro, che finché sono aperte tiene per sé tasti e mouse.
const ELSEWHERE: Array[Page] = [Page.MAP, Page.SQUAD, Page.RELICS]

const RESUME: StringName = &"resume"
const MAP: StringName = &"map"
const SQUAD: StringName = &"squad"
const RELICS: StringName = &"relics"
const OPTIONS: StringName = &"options"
const QUIT: StringName = &"quit"
const RESTART: StringName = &"restart"
const CHANGE: StringName = &"change"
const TITLE: StringName = &"title"
const LEAVE: StringName = &"leave"
const BACK: StringName = &"back"
const NAMES: Dictionary[StringName, String] = {
	RESUME: "Riprendi", MAP: "Mappa", SQUAD: "Squadra", RELICS: "Cimeli", OPTIONS: "Opzioni", QUIT: "Esci",
	RESTART: "Ricomincia", CHANGE: "Cambia squadra", TITLE: "Torna al titolo", LEAVE: "Chiudi il gioco", BACK: "Indietro",
}
const QUESTIONS: Dictionary[StringName, String] = {
	RESTART: "Ricominci da capo?", CHANGE: "Cambi squadra?", TITLE: "Torni al titolo?", LEAVE: "Chiudi il gioco?",
}
const SURE: Dictionary[StringName, String] = {
	RESTART: "Sì, ricomincia", CHANGE: "Sì, cambia", TITLE: "Sì, al titolo", LEAVE: "Sì, chiudi",
}
const LAYER: int = 105
const BONE: Color = Color(0.918, 0.875, 0.784)
const OCHRE: Color = Color(0.941, 0.596, 0.173)
const FAINT: Color = Color(0.72, 0.69, 0.635)
const EDGE: float = 64.0
const BOTTOM: float = 1046.0
const KEY_SIZE: int = 24
const NOTE_SIZE: int = 26
## Dove comincia, dall'alto, la frase dell'opzione: le strisce si fermano prima.
const NOTE_TOP: float = BOTTOM - 46.0 - NOTE_SIZE
const TITLE_SIZE: int = 62
const QUESTION_SIZE: int = 104
const QUESTION_AT: Vector2 = Vector2(800.0, 190.0)

@export var settings: SettingsConfig
## Se in questa partita c'è la mappa grande.
@export var has_map: bool = false
## E se ci sono i cimeli.
@export var has_relics: bool = false

@onready var _backdrop: ColorRect = $Backdrop
@onready var _stage: MenuStage = $Stage
@onready var _sheet: Control = $Sheet

var _page: Page = Page.NONE
var _rows: Array[MenuRow] = []
var _at: int = 0
var _allowed: bool = false
var _over: bool = false
## Cosa si sta per confermare, e se la domanda è arrivata da R o C (il no torna a giocare).
var _asked: StringName = &""
var _asked_in_play: bool = false
## La mappa è stata aperta giocando, con M: richiusa, si torna a giocare.
var _map_in_play: bool = false
## Aperta dal titolo: solo le opzioni, e tornando indietro si chiude.
var _only_options: bool = false
var _values: Dictionary[StringName, int] = {}
var _class_name: String = ""
var _look: TamerLook
var _elapsed: float = 0.0
var _duration: float = 0.0
var _fade: float = 0.0
var _dragging: bool = false
## Da quanti secondi è aperta la pagina, da dove si è mosso il mouse, e se ora sceglie lui.
var _page_age: float = 0.0
var _mouse_from: Vector2 = Vector2.INF
var _mouse_leads: bool = false


func _ready() -> void:
	layer = LAYER
	_sheet.draw.connect(_draw_sheet)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_page_age += delta
	var covered: bool = _page != Page.NONE and _page not in ELSEWHERE
	_fade = move_toward(_fade, 1.0 if covered else 0.0, delta / _stage.config.fade_seconds)
	(_backdrop.material as ShaderMaterial).set_shader_parameter(&"shown", _fade)
	_sheet.modulate.a = _fade
	if not covered and _fade <= 0.0 and not _stage.is_running():
		visible = false
		set_process(false)


# Mentre è aperta nessun tasto e nessun clic arriva al gioco.
func _input(event: InputEvent) -> void:
	if _page == Page.NONE or _page in ELSEWHERE:
		return
	if event is InputEventMouseMotion:
		_on_mouse_moved((event as InputEventMouseMotion).position)
		return
	# Subito: col sì la scena si ricarica, e dopo questo nodo non sta più da nessuna parte.
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		_on_click(event as InputEventMouseButton)
	elif event.is_action_pressed(&"pause_menu"):
		back()
	elif event.is_action_pressed(&"move_up", true) or event.is_action_pressed(&"ui_up", true):
		_move(-1)
	elif event.is_action_pressed(&"move_down", true) or event.is_action_pressed(&"ui_down", true):
		_move(1)
	elif event.is_action_pressed(&"ui_accept"):
		_accept()
	elif _page == Page.OPTIONS and (event.is_action_pressed(&"move_left", true) or event.is_action_pressed(&"ui_left", true)):
		_change(-1)
	elif _page == Page.OPTIONS and (event.is_action_pressed(&"move_right", true) or event.is_action_pressed(&"ui_right", true)):
		_change(1)
	elif _page == Page.OPTIONS and event.is_action_pressed(&"restart_run"):
		defaults_wanted.emit()
		chosen.emit()
	elif _page == Page.ROOT and has_map and event.is_action_pressed(&"open_map_view"):
		_show_map()


func _unhandled_input(event: InputEvent) -> void:
	if _page == Page.NONE and _allowed and event.is_action_pressed(&"pause_menu"):
		get_viewport().set_input_as_handled()
		_begin()
		_show(Page.ROOT)
		chosen.emit()
	elif _page == Page.NONE and _allowed and has_map and event.is_action_pressed(&"open_map_view"):
		get_viewport().set_input_as_handled()
		_begin()
		_show_map(true)


# --- Collegamenti ------------------------------------------------------------------------

## Da collegare al segnale menu_allowed_changed del Tempo.
func on_menu_allowed_changed(allowed: bool) -> void:
	_allowed = allowed


## Da collegare al segnale settings_changed delle Opzioni.
func on_settings_changed(values: Dictionary[StringName, int]) -> void:
	_values = values
	if _page == Page.OPTIONS:
		for k: int in _rows.size():
			_rows[k] = _setting_row(settings.settings[k])
			_stage.rewrite(k, _rows[k])
		_sheet.queue_redraw()


## Da collegare al segnale look_chosen della schermata della squadra, che arriva prima della classe.
func on_look_chosen(look: TamerLook) -> void:
	_look = look


## Da collegare al segnale class_chosen della schermata della squadra.
func on_class_chosen(tamer_class: ClassData) -> void:
	_class_name = tamer_class.display_name if tamer_class != null else ""
	_stage.wear(_look, tamer_class)


## Da collegare ai segnali run_clock_changed e run_ended della partita.
func on_run_clock_changed(elapsed: float, duration: float) -> void:
	_elapsed = elapsed
	_duration = duration


func on_run_ended(_survived: bool, _seconds: float) -> void:
	_over = true


## Da collegare al segnale restart_asked della partita (R) e change_asked della schermata
## della squadra (C). A partita finita non c'è niente da perdere: è subito sì.
func on_restart_asked() -> void:
	_ask_in_play(RESTART)


func on_change_asked() -> void:
	_ask_in_play(CHANGE)


# --- Cosa si legge, per le prove --------------------------------------------------------

func page() -> Page:
	return _page


func rows() -> Array[MenuRow]:
	return _rows


func chosen_row() -> MenuRow:
	return _rows[_at] if _at < _rows.size() else null


func stage() -> MenuStage:
	return _stage


func question() -> String:
	return QUESTIONS[_asked] if _page == Page.CONFIRM else ""


## Dal titolo: solo la pagina delle opzioni.
func open_options() -> void:
	_only_options = true
	_begin()
	_show(Page.OPTIONS)


## Torna indietro di una pagina; dalla prima si torna a giocare.
func back() -> void:
	went_back.emit()
	match _page:
		Page.ROOT:
			_end()
		Page.OPTIONS when _only_options:
			_end()
		Page.OPTIONS:
			_show(Page.ROOT, OPTIONS)
		Page.QUIT:
			_show(Page.ROOT, QUIT)
		Page.CONFIRM when _asked_in_play:
			_end()
		Page.CONFIRM:
			_show(Page.QUIT, _asked)
		Page.MAP:
			map_wanted.emit(false)
			if _map_in_play:
				_end()
			else:
				_show(Page.ROOT, MAP)
		Page.SQUAD:
			squad_wanted.emit(false)
			_show(Page.ROOT, SQUAD)
		Page.RELICS:
			relics_wanted.emit(false)
			_show(Page.ROOT, RELICS)


# --- Le pagine -----------------------------------------------------------------------------

func _begin() -> void:
	menu_changed.emit(true)
	menu_shown_changed.emit(true)


func _end() -> void:
	_page = Page.NONE
	_dragging = false
	_stage.close()
	menu_shown_changed.emit(false)
	menu_changed.emit(false)


func _ask_in_play(what: StringName) -> void:
	if _over:
		_confirm(what)
	elif _allowed and _page == Page.NONE:
		_begin()
		_asked = what
		_asked_in_play = true
		_show(Page.CONFIRM)
		chosen.emit()
	else:
		refused.emit()


func _show(page_wanted: Page, on: StringName = &"") -> void:
	_page = page_wanted
	visible = true
	set_process(true)
	_rows = []
	_dragging = false
	_page_age = 0.0
	_mouse_from = Vector2.INF
	_mouse_leads = false
	match _page:
		Page.ROOT:
			_add_row(RESUME)
			if has_map:
				_add_row(MAP)
			_add_row(SQUAD)
			if has_relics:
				_add_row(RELICS)
			_add_row(OPTIONS)
			_add_row(QUIT)
		Page.QUIT:
			for id: StringName in [RESTART, CHANGE, TITLE, LEAVE, BACK]:
				_add_row(id)
		Page.CONFIRM:
			# Parte dal no: un Invio di troppo non butta via la partita.
			_rows.append(MenuRow.of(BACK, "No, torna a giocare" if _asked_in_play else "No"))
			_rows.append(MenuRow.of(_asked, SURE[_asked]))
		Page.OPTIONS:
			for setting: SettingData in settings.settings:
				_rows.append(_setting_row(setting))
	_at = 0
	for k: int in _rows.size():
		if _rows[k].id == on:
			_at = k
	_stage.open(_rows, MenuStage.Layout.SIDE if _page == Page.OPTIONS else MenuStage.Layout.FAN, _at)
	_sheet.queue_redraw()


func _add_row(id: StringName) -> void:
	_rows.append(MenuRow.of(id, NAMES[id]))


func _setting_row(setting: SettingData) -> MenuRow:
	var now: int = _values.get(setting.id, setting.start)
	return MenuRow.of(setting.id, setting.display_name, setting.value_text(now), setting.share(now))


func _show_map(in_play: bool = false) -> void:
	_page = Page.MAP
	_map_in_play = in_play
	_stage.close()
	map_wanted.emit(true)
	chosen.emit()


func _show_squad() -> void:
	_page = Page.SQUAD
	_stage.close()
	squad_wanted.emit(true)


func _show_relics() -> void:
	_page = Page.RELICS
	_stage.close()
	relics_wanted.emit(true)


# --- Scegliere -------------------------------------------------------------------------------

func _move(step: int) -> void:
	_go(posmod(_at + step, _rows.size()))


func _go(index: int) -> void:
	if index == _at:
		return
	_at = index
	_stage.choose(_at)
	_sheet.queue_redraw()
	moved.emit()


func _accept() -> void:
	if _page == Page.OPTIONS:
		var setting: SettingData = settings.settings[_at]
		if not setting.words.is_empty():
			_toggle(setting)
		return
	var id: StringName = _rows[_at].id
	if id == BACK or id == RESUME:
		back()
		return
	chosen.emit()
	if _page == Page.CONFIRM:
		_confirm(id)
	elif id == MAP:
		_show_map()
	elif id == SQUAD:
		_show_squad()
	elif id == RELICS:
		_show_relics()
	elif id == OPTIONS:
		_show(Page.OPTIONS)
	elif id == QUIT:
		_show(Page.QUIT)
	else:
		_asked = id
		_asked_in_play = false
		_show(Page.CONFIRM)


func _confirm(what: StringName) -> void:
	match what:
		RESTART:
			restart_confirmed.emit()
		CHANGE:
			change_confirmed.emit()
		TITLE:
			title_confirmed.emit()
		LEAVE:
			get_tree().quit()


func _change(step: int) -> void:
	var setting: SettingData = settings.settings[_at]
	if setting.words.is_empty():
		_want(setting, _values.get(setting.id, setting.start) + step)
	else:
		_toggle(setting)


func _toggle(setting: SettingData) -> void:
	_want(setting, setting.lowest + posmod(_values.get(setting.id, setting.start) - setting.lowest + 1, setting.words.size()))


func _want(setting: SettingData, wanted: int) -> void:
	if wanted < setting.lowest or wanted > setting.highest or _is_locked(setting):
		refused.emit()
		return
	if wanted != _values.get(setting.id, setting.start):
		setting_wanted.emit(setting.id, wanted)
		moved.emit()


func _is_locked(setting: SettingData) -> bool:
	return setting.id == SettingsSystem.FULLSCREEN and not SettingsSystem.has_own_window()


func _on_mouse_moved(at: Vector2) -> void:
	if _rows.is_empty():
		return
	if _dragging:
		_pour(at)
		return
	if not _mouse_leads:
		if _mouse_from == Vector2.INF or _page_age < _stage.config.click_wait:
			_mouse_from = at
		_mouse_leads = at.distance_to(_mouse_from) >= _stage.config.hover_from
		if not _mouse_leads:
			return
	var under: int = _stage.strip_at(at)
	if under >= 0:
		_go(under)


func _on_click(click: InputEventMouseButton) -> void:
	if click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		back()
		return
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	_dragging = false
	var under: int = _stage.strip_at(click.position)
	if not click.pressed or under < 0 or _page_age < _stage.config.click_wait:
		return
	# Un clic a mouse fermo non conferma: porta solo sulla striscia, che così si vede scelta.
	var only_points: bool = _page == Page.CONFIRM and under != _at
	_go(under)
	if only_points:
		return
	if _page == Page.OPTIONS and settings.settings[_at].words.is_empty():
		_dragging = true
		_pour(click.position)
	else:
		_accept()


# La stoffa si tinge fin dove arriva il mouse.
func _pour(at: Vector2) -> void:
	var setting: SettingData = settings.settings[_at]
	var wanted: int = clampi(roundi(_stage.share_at(_at, at) * setting.highest), setting.lowest, setting.highest)
	_want(setting, wanted)


# --- Le scritte fuori dalla stoffa --------------------------------------------------------------

func _draw_sheet() -> void:
	match _page:
		Page.ROOT:
			_write_top()
			_keys(["W S", "scegli", "INVIO", "apri", "ESC", "torna a giocare"])
		Page.QUIT:
			_write_top()
			_keys(["W S", "scegli", "INVIO", "apri", "ESC", "indietro"])
		Page.CONFIRM:
			_text(_stage.config.font, QUESTION_AT, QUESTIONS[_asked], QUESTION_SIZE, BONE)
			_text(ElectricUi.small_font(), QUESTION_AT + Vector2(4.0, 58.0), "Questa partita finisce qui, a %s." % _clock(_elapsed), 34, FAINT)
			_keys(["W S", "scegli", "INVIO", "conferma", "ESC", "torna a giocare" if _asked_in_play else "indietro"])
		Page.OPTIONS:
			var setting: SettingData = settings.settings[_at]
			_text(ElectricUi.small_font(), Vector2(EDGE, BOTTOM - 46.0), setting.locked_note if _is_locked(setting) else setting.note, NOTE_SIZE, BONE)
			_keys(["W S", "scegli", "A D", "cambia" if not setting.words.is_empty() else "scolora o tingi", "R", "rimetti tutto com'era", "ESC", "indietro"])


func _write_top() -> void:
	_text(_stage.config.font, Vector2(EDGE, 100.0), _class_name, TITLE_SIZE, BONE)
	if _duration > 0.0:
		_text(ElectricUi.small_font(), Vector2(EDGE + 2.0, 142.0), "%s alla fine" % _clock(_duration - _elapsed), 28, FAINT)


# I tasti in ocra e cosa fanno, uno dopo l'altro.
func _keys(words: PackedStringArray) -> void:
	var at: Vector2 = Vector2(EDGE, BOTTOM)
	for k: int in words.size():
		_text(ElectricUi.small_font(), at, words[k], KEY_SIZE, OCHRE if k % 2 == 0 else FAINT)
		at.x += ElectricUi.small_font().get_string_size(words[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, KEY_SIZE).x + (8.0 if k % 2 == 0 else 34.0)


func _text(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	_sheet.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 8, Color(0.0, 0.0, 0.0, 0.75))
	_sheet.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
