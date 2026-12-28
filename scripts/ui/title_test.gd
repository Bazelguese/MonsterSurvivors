extends Node
## Il titolo e il caricamento, coi tasti e col mouse: voci, modalità, opzioni, ogni scritta che si legge e
## non si copre; e un caricamento vero, letto a pezzi (--slow-loading). Dove porta ogni voce, e il ritorno,
## li prova test_start_scene.
## xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --fixed-fps 60 scenes/tests/test_title.tscn -- --quit-at-end --slow-loading
## Senza schermo (--headless) salta quello che si vede. Con --shots=<cartella> fotografa.
## Con --tour (e --write-movie) è da filmare: titolo, modalità, canyon, pausa, titolo, brughiera.

const TITLE: String = "res://scenes/title.tscn"
const CONFIG: TitleConfig = preload("res://data/config/title.tres")
const LOADING: LoadingConfig = preload("res://data/config/loading.tres")
const HUB: String = "res://scenes/hub.tscn"
const VIEW: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
## Dove non si deve scrivere: gli occhi del boss nella gabbia e nel volto, e il domatore.
const EYES: Rect2 = Rect2(1190.0, 230.0, 150.0, 300.0)

var _checks: int = 0
var _failures: int = 0
var _shots: String = ""
var _title: TitleScreen
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_begin.call_deferred()


func _begin() -> void:
	# La scena di prova lascia il posto: lei resta attaccata alla radice.
	var root: Window = get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().current_scene = null
	if OS.get_cmdline_user_args().has("--tour"):
		await _tour()
		get_tree().quit()
		return
	await _open_title()
	await _test_root()
	await _test_modes()
	await _test_options()
	await _test_loading()
	_check("nessun errore di script o del motore", _errors.told().is_empty(), _errors.told())
	print("TITOLO E CARICAMENTO: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)


# --- La prima pagina -----------------------------------------------------------------------

func _test_root() -> void:
	_check("le quattro voci, e si parte da Parti", _words() == ["Parti", "Modalità", "Opzioni", "Esci dal gioco"] and _title.looked() == 0, str(_words()))
	_check("il nome del gioco si legge", _says("Monster") and _says("Survivors"))
	_check("niente si copre, niente esce", _clash() == "", _clash())
	await _key(KEY_W)
	_check("W dalla prima va all'ultima", _title.looked() == 3)
	await _key(KEY_S)
	await _key(KEY_S)
	_check("S scende", _title.looked() == 1)
	await _key(KEY_ESCAPE)
	_check("Esc porta su Esci, e non chiude da solo", _title.looked() == 3 and _title.which_page() == TitleScreen.Page.ROOT)
	await _frames(20)
	await _mouse(_center(2), false)
	_check("il mouse appena mosso non comanda", _title.looked() == 3)
	await _mouse(_center(2) + Vector2(20.0, 0.0), false)
	_check("mosso davvero, accende la voce", _title.looked() == 2)
	if _has_screen():
		await _until(func() -> bool: return _title.boss_seen() >= 1.0)
		_check("il boss viene fuori dal sole", _title.boss_seen() >= 1.0)
	await _photo("1_titolo")


# --- Le modalità ---------------------------------------------------------------------------

func _test_modes() -> void:
	await _frames(30)
	await _mouse(_center(1), true)
	_check("un clic apre le modalità", _title.which_page() == TitleScreen.Page.MODES)
	_check("ci sono tutte, e Indietro", _words().size() == CONFIG.modes.size() + 1 and _words()[-1] == "Indietro", str(_words()))
	await _photo("2_modalita")
	var wrong: PackedStringArray = PackedStringArray()
	for k: int in CONFIG.modes.size():
		var mode: ModeData = CONFIG.modes[k]
		await _frames(2)
		if _title.looked() != k or not _says(mode.title) or not _says_all(mode.note) or not _says(mode.key) or not ResourceLoader.exists(mode.scene) or not InputMap.has_action(mode.action):
			wrong.append(mode.title)
		if _clash() != "":
			wrong.append("%s: %s" % [mode.title, _clash()])
		await _key(KEY_S)
	_check("di ognuna si legge tutto, e niente si copre", wrong.is_empty(), ", ".join(wrong))
	_check("quelle in prova lo dicono", _page_words().count(TitlePage.TRIAL_WORD) == CONFIG.modes.filter(func(mode: ModeData) -> bool: return mode.is_trial).size())
	_check("in fondo c'è Indietro", _title.looked() == CONFIG.modes.size())
	await _key(KEY_ENTER)
	_check("e Indietro torna alle voci, su Modalità", _title.which_page() == TitleScreen.Page.ROOT and _title.looked() == 1)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	_check("Esc anche", _title.which_page() == TitleScreen.Page.ROOT and _title.looked() == 1)


# --- Le opzioni ----------------------------------------------------------------------------

func _test_options() -> void:
	await _key(KEY_S)
	await _key(KEY_ENTER)
	await _frames(40)
	_check("Opzioni apre quelle della pausa", _title.options().page() == PauseMenu.Page.OPTIONS and not _title.page().visible)
	await _photo("3_opzioni")
	await _key(KEY_V)
	await _frames(20)
	_check("lì dentro i tasti delle modalità non fanno niente", _scene() == TITLE and _title.options().page() == PauseMenu.Page.OPTIONS)
	await _key(KEY_ESCAPE)
	await _frames(40)
	_check("Esc torna al titolo, su Opzioni", _title.options().page() == PauseMenu.Page.NONE and _title.page().visible and _title.looked() == 2)


# --- Il caricamento ------------------------------------------------------------------------

func _test_loading() -> void:
	for tip: String in LOADING.tips:
		var page: LoadingPage = LoadingPage.new()
		page.config = LOADING
		page.tell("Da un mostro solo", tip)
		if page.tip_lines().size() > 2 or not page.told().contains(tip):
			_check("il consiglio ci sta: %s" % tip, false)
		page.free()
	_check("i consigli ci sono", LOADING.tips.size() >= 10)
	for rig: String in LOADING.runners:
		var data: RigData = load(rig) as RigData
		_check("%s sa correre" % rig.get_file(), data != null and data.roles.has("gallop"))
	await _key(KEY_H)
	await _until(func() -> bool: return LoadingScreen.is_traveling())
	var screen: LoadingScreen = LoadingScreen._open
	_check("H carica l'hub, e il gioco di prima è fermo", screen != null and get_tree().paused and screen.page().told().contains("Visita l'hub"))
	var last: float = 0.0
	var went_back: bool = false
	var least: float = 1.0
	var steps: Dictionary[float, bool] = {}
	var early: bool = false
	var pictured: bool = false
	while LoadingScreen.is_traveling():
		went_back = went_back or screen.shown() < last - 0.0001
		last = screen.shown()
		steps[snappedf(last, 0.05)] = true
		if _scene() == HUB:
			least = minf(least, screen._root.modulate.a)
			early = early or not get_tree().paused and screen._done < 1.0
		if last > 0.45 and not pictured:
			pictured = true
			await _photo("4_carica")
		await get_tree().process_frame
	_check("si arriva, e il gioco riparte solo alla fine", _scene() == HUB and not get_tree().paused and not early)
	_check("la scena nuova non si vede montarsi", least >= 0.99, str(least))
	_check("chi corre non torna mai indietro, e arriva", not went_back and last > 0.9, "%.2f" % last)
	if OS.get_cmdline_user_args().has("--slow-loading"):
		_check("e si vede correre, non saltare", steps.size() >= 12, str(steps.size()))
	# Disegnare l'hub senza scheda video è lento, e qui non lo si guarda (vuole --fixed-fps).
	RenderingServer.render_loop_enabled = false
	await _frames(60)
	_check("poi se ne va del tutto", not is_instance_valid(screen))
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return _scene() == TITLE and not LoadingScreen.is_traveling())
	RenderingServer.render_loop_enabled = true
	_title = get_tree().current_scene as TitleScreen
	_check("Esc dall'hub riporta al titolo, sulla prima pagina", _title != null and _title.which_page() == TitleScreen.Page.ROOT)


# --- Da filmare ----------------------------------------------------------------------------

func _tour() -> void:
	await _open_title()
	await _until(func() -> bool: return _title.boss_seen() >= 1.0)
	await _frames(60)
	for step: Array in [[KEY_S, 20], [KEY_ENTER, 60], [KEY_S, 26], [KEY_S, 26], [KEY_S, 26], [KEY_S, 26], [KEY_S, 26]]:
		await _key(step[0])
		await _frames(step[1])
	await _key(KEY_ENTER)
	await _until(func() -> bool: return _scene() != TITLE and not LoadingScreen.is_traveling())
	await _frames(70)
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return _scene() == TITLE and not LoadingScreen.is_traveling())
	_title = get_tree().current_scene as TitleScreen
	await _until(func() -> bool: return _title.boss_seen() >= 1.0)
	await _frames(40)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return _scene() != TITLE and not LoadingScreen.is_traveling())
	await _frames(90)


# --- Attrezzi ------------------------------------------------------------------------------

func _open_title() -> void:
	get_tree().change_scene_to_file(TITLE)
	await _until(func() -> bool: return _scene() == TITLE)
	_title = get_tree().current_scene as TitleScreen
	await _frames(40)


func _has_screen() -> bool:
	return DisplayServer.get_name() != "headless"


func _scene() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""


func _words() -> Array:
	return _title.rows().map(func(row: MenuRow) -> String: return row.text)


# Quello che è scritto adesso. Senza schermo non si disegna: si chiede alla pagina di farlo lo stesso.
func _page_words() -> Array:
	return _title.page().written().map(func(one: Array) -> String: return one[0])


func _says(text: String) -> bool:
	return " ".join(_page_words()).contains(text)


func _says_all(text: String) -> bool:
	return " ".join(_page_words()).contains(" ".join(text.split("\n")))


# Cosa si copre o esce dallo schermo ("" = tutto a posto).
func _clash() -> String:
	var all: Array[Array] = _title.page().written()
	for a: int in all.size():
		if not VIEW.encloses(all[a][1]):
			return "\"%s\" esce" % all[a][0]
		if EYES.intersects(all[a][1]):
			return "\"%s\" copre il boss" % all[a][0]
		for b: int in range(a + 1, all.size()):
			if (all[a][1] as Rect2).intersects(all[b][1]):
				return "\"%s\" e \"%s\"" % [all[a][0], all[b][0]]
	return ""


func _center(which: int) -> Vector2:
	return _title.page().box(which).get_center()


func _mouse(place: Vector2, press: bool) -> void:
	var event: InputEventMouse
	if press:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		event = click
	else:
		event = InputEventMouseMotion.new()
	event.position = place
	event.global_position = place
	get_viewport().push_input(event, true)
	await _frames(2)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _until(is_done: Callable) -> void:
	for k: int in 6000:
		if is_done.call():
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _photo(title: String) -> void:
	if _shots.is_empty() or not _has_screen():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
