extends Node
## La prova della pagina Cimeli (passo I5 dell'interfaccia), nella brughiera vera e coi tasti veri.
## Scena: scenes/tests/test_zones_branch.tscn. Si lancia con --headless --fixed-fps 60; dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto); --only=shots soltanto le foto
##   --tour             il giro della pagina, da registrare con --write-movie <file>.avi --fixed-fps 30

const EXPECTED: int = 41

@onready var _tamer: Tamer = $Main/Tamer
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _pause: PauseMenu = $Main/PauseMenu
@onready var _branch: ZonesBranch = $Main/ZonesBranch
@onready var _relics: ZonesRelics = $Main/ZonesRelics
@onready var _altars: ZonesAltars = $Main/ZonesAltars

var _shots: String = ""
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
var _config: ZonesConfig
var _view: ZonesBranchView


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	($Main/ZonesDraw as ZonesDraw).code = "MTQ7RA"


func _ready() -> void:
	_view = _branch.view()
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in asked:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	($Main/ZonesDraw as ZonesDraw).run_drawn.connect(func(drawn: ZonesConfig) -> void: _config = drawn)
	if asked.has("--tour"):
		_tour.call_deferred()
	elif asked.has("--quit-at-end"):
		_run.call_deferred()


func _run() -> void:
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa; vuole --fixed-fps
	await _start()
	if not OS.get_cmdline_user_args().has("--only=shots"):
		await _open_and_close()
		await _real()
		await _keys()
		await _mouse()
		await _swing()
		_places()
		_page_fits()
		_branch_holds()
		_check(_checks == EXPECTED - 2, "i controlli sono tutti", "%d su %d" % [_checks + 2, EXPECTED])
	if not _shots.is_empty():
		await _photos()
	OS.remove_logger(_errors)
	_check(_errors.count == 0 and _errors.engine == 0, "nessun errore, di script o del motore", _errors.told_all())
	print("PROVA CIMELI: %d controlli, %d sbagliati" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _start() -> void:
	await _frames(5)
	for code: Key in [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(40)
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)


# --- Aprire e chiudere -----------------------------------------------------------------------

func _open_and_close() -> void:
	_check(not _branch.is_open() and not _branch.visible and not _view.is_running(), "all'inizio è chiusa, e non disegna")
	# Un segnale con un argomento di troppo si scopre solo quando parte: qui si contano prima.
	var wrong: PackedStringArray = PackedStringArray()
	for link: Dictionary in _branch.get_incoming_connections():
		var told: Signal = link["signal"]
		for sent: Dictionary in told.get_object().get_signal_list():
			if sent["name"] == told.get_name() and (sent["args"] as Array).size() != (link["callable"] as Callable).get_argument_count():
				wrong.append("%s" % told.get_name())
	_check(wrong.is_empty() and _branch.get_incoming_connections().size() >= 8, "tutti i segnali che la riempiono combaciano", wrong)
	await _open()
	_check(_branch.is_open() and _branch.visible and _pause.page() == PauseMenu.Page.RELICS and _time.sim_speed == 0.0, "dalla pausa, la quarta voce la apre, col gioco fermo")
	await _frames(30)
	_check(not ($Main/Hud as CanvasLayer).visible and not _pause.stage().is_running() and _view.is_running(), "si vede solo lei")
	_check(get_viewport().disable_3d, "e il mondo della partita non si disegna più")
	_check(_branch.shown().is_empty() and _view.hung().size() == 5 and _branch.page().told().contains("Nessun cimelio") and _branch.page().told().contains("lascia un altare"), "senza cimeli: cinque fili vuoti, e come si riempiono", _branch.page().told())
	for code: Key in [KEY_D, KEY_A, KEY_SPACE, KEY_F, KEY_1, KEY_M, KEY_R]:
		await _key(code)
	_check(_branch.is_open() and _pause.page() == PauseMenu.Page.RELICS and not _time.focus_active, "gli altri tasti non arrivano al gioco, e A e D senza cimeli non fanno niente")
	await _key(KEY_ESCAPE)
	_check(not _branch.is_open() and _pause.page() == PauseMenu.Page.ROOT and _pause.chosen_row().id == PauseMenu.RELICS, "Esc torna alla pausa, sulla voce di prima")
	await _frames(1)
	_check(not get_viewport().disable_3d, "e il mondo torna subito")
	await _frames(40)
	_check(not _branch.visible and not _view.is_running() and _view.hung().is_empty() and _pause.stage().is_running(), "svanita, il ramo si ferma")
	await _key(KEY_ESCAPE)
	await _frames(20)
	_check(_time.sim_speed == 1.0, "e si torna a giocare")


# --- Quello che dice è quello che sa la partita -------------------------------------------------

func _real() -> void:
	# Un altare vero, e il cimelio scelto lì davvero.
	_altars.on_guardian_down(0, _tamer_at() + Vector2(12.0, 0.0))
	_altars.on_guardian_settled(0)
	await _until(func() -> bool: return _branch.waiting() == 1 and _altars.altars()[0].state == ZonesAltars.State.WAITING)
	await _open()
	var said: String = _branch.page().told()
	_check(_branch.waiting() == 1 and _branch.coming() == 4 and _view.hung().size() == 5 and _view.hung()[0].is_ready and not _view.hung()[1].is_ready, "un altare che aspetta ha il suo filo, già acceso", "%d, %d" % [_branch.waiting(), _branch.coming()])
	_check(said.contains("Un altare ti aspetta") and said.contains("Quattro fili aspettano"), "e in basso si legge", said)
	await _back()
	_altars.opened.emit(0, _altars.altars()[0].from)
	await _frames(60)
	await _key(KEY_1)
	await _frames(10)
	await _until(func() -> bool: return _pause._allowed)
	var first: RelicData = _relics.owned[0]
	await _open()
	said = _branch.page().told()
	_check(_branch.looked() == first and _view.hung().size() == 5 and _branch.waiting() == 0, "preso il cimelio, pende da quel filo", said)
	_check(said.contains(first.sentence) and said.contains(first.duel_sentence.substr(1)) and said.contains("Contro il boss"), "con cosa fa nella partita e col boss", said)
	_check(not said.contains("altare ti aspetta") and said.contains("Quattro fili aspettano"), "e l'altare non aspetta più", said)
	await _back()
	_relics.on_theft_wanted()
	await _frames(4)
	await _open()
	said = _branch.page().told()
	_check(_branch.looked() == first and _view.hung()[0].is_lost and said.contains("Rubato") and said.contains(first.sentence) and _view.hung().size() == 5, "rubato: filo tagliato, e si legge come torna", said)
	await _back()
	_relics.on_loot_won()
	await _frames(4)
	await _open()
	_check(not _view.hung()[0].is_lost and not _branch.page().told().contains("Rubato"), "ripreso, torna com'era")
	await _back()
	# Il viandante: uno per un altro, i fili restano gli stessi.
	_relics.drop(first)
	_relics.take(_config.relics[3] if first != _config.relics[3] else _config.relics[4])
	await _frames(4)
	await _open()
	_check(_branch.shown().size() == 1 and _branch.looked() != first and _view.hung().size() == 5, "scambiato col viandante, i fili sono sempre cinque")
	await _back()


func _tamer_at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# --- Tasti e mouse ---------------------------------------------------------------------------------

func _keys() -> void:
	_fake(5, 1, 1, 0)
	await _open()
	var seen: Array[int] = []
	for k: int in 6:
		await _key(KEY_D)
		seen.append(_branch.shown().find(_branch.looked()))
	_check(seen == [1, 2, 3, 4, 5, 0], "D gira fra tutti, i rubati per ultimi", seen)
	await _key(KEY_A)
	await _key(KEY_LEFT)
	_check(_branch.shown().find(_branch.looked()) == 4, "A e le frecce tornano indietro")
	await _frames(60)
	var one: ZonesBranchView.Hung = _view.hung()[4]
	_check(one.size > _view.hung()[3].size * 2.0 and _view.is_settled(4), "chi si guarda è grande più del doppio degli altri", "%.0f e %.0f" % [one.size, _view.hung()[3].size])
	for k: int in 11:
		await _key(KEY_D)
	await _frames(70)
	_check(range(_view.hung().size()).all(func(k: int) -> bool: return _view.is_settled(k)), "anche scorrendo di fretta tutti finiscono al loro posto")
	await _back()


func _mouse() -> void:
	await _open()
	await _frames(60)
	_slide(_branch.tag_rects()[2].get_center())
	await _frames(4)
	_check(_branch.shown().find(_branch.looked()) == 0, "passando col mouse non si cambia")
	var missed: PackedStringArray = PackedStringArray()
	for k: int in 6:
		for on_name: bool in [true, false]:
			_branch.look_at_one((k + 1) % 6)
			await _frames(60)
			_click(_branch.tag_rects()[k].get_center() if on_name else _view.rect_of(k).get_center(), MOUSE_BUTTON_LEFT)
			if _branch.shown().find(_branch.looked()) != k:
				missed.append("%s (%s)" % [_branch.shown()[k].display_name, "nome" if on_name else "corpo"])
	_check(missed.is_empty(), "un clic sul nome o sul cimelio lo sceglie, ognuno", missed)
	_click(Vector2(1500.0, 700.0), MOUSE_BUTTON_LEFT)
	_check(_branch.shown().find(_branch.looked()) == 5 and _branch.is_open(), "un clic sulla colonna non fa niente")
	await _frames(2)
	_click((_branch.buttons()[0][0] as Rect2).get_center(), MOUSE_BUTTON_LEFT)
	_check(_branch.shown().find(_branch.looked()) == 0, "il comando A D si può premere")
	_click((_branch.buttons()[1][0] as Rect2).get_center(), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(not _branch.is_open() and _pause.page() == PauseMenu.Page.ROOT, "e anche Esc")
	await _key(KEY_ENTER)
	_click(Vector2(500.0, 450.0), MOUSE_BUTTON_LEFT)
	_check(_branch.shown().find(_branch.looked()) == 0, "appena aperta, il secondo di un doppio clic non conta")
	await _frames(30)
	_click(Vector2(700.0, 300.0), MOUSE_BUTTON_RIGHT)
	await _frames(2)
	_check(not _branch.is_open(), "il tasto destro torna indietro")
	await _frames(30)
	await _key(KEY_ESCAPE)
	await _frames(30)


# --- Il ramo ----------------------------------------------------------------------------------------

func _swing() -> void:
	await _open()
	var most: float = 0.0
	var turned: float = _view.hung()[0].turn
	for k: int in 240:
		if k % 30 == 0:
			_branch.step(1)
		await _frames(1)
		for one: ZonesBranchView.Hung in _view.hung():
			most = maxf(most, absf(one.swing))
	_check(most > 0.04 and most < _view.config.swing_most, "dondolano, e nemmeno scorrendo di fretta sbattono in fondo", "%.2f" % most)
	var calm: float = 0.0
	await _frames(420)
	for k: int in 240:
		await _frames(1)
		for one: ZonesBranchView.Hung in _view.hung():
			calm = maxf(calm, absf(one.swing))
	_check(calm > 0.004 and calm < 0.09, "lasciati stare, li muove appena il vento", "%.3f" % calm)
	var looked: int = _branch.shown().find(_branch.looked())
	turned = _view.hung()[looked].turn
	var other: float = _view.hung()[(looked + 1) % 5].turn
	await _frames(60)
	_check(absf(_view.hung()[looked].turn - turned) > 30.0 and absf(_view.hung()[(looked + 1) % 5].turn - other) < 30.0, "quello guardato gira su sé stesso, gli altri quasi no")
	await _back()


# Quanti si vuole, con chiunque guardato: niente si copre, niente esce, niente tocca la colonna.
func _places() -> void:
	var wrong: PackedStringArray = PackedStringArray()
	var looks: int = 0
	for total: int in range(0, 8):
		for empties: int in range(0, 6):
			if total + empties > 7 or total + empties == 0:
				continue
			for first: int in range(0, 15, 1 if total + empties < 7 else 2):
				_fake(total, 0, 0, empties, first)
				_branch.on_wanted(true)
				for looked: int in maxi(total, 1):
					if total > 0:
						_branch.look_at_one(looked)
					_view.settle()
					looks += 1
					_judge(looked, total, "%d cimeli, %d fili vuoti, da %d, guardato %d" % [total, empties, first, looked], wrong)
				_branch.on_wanted(false)
				_branch._put_away()
	_check(wrong.is_empty(), "%d rami: nomi e cimeli non si coprono, e niente tocca le scritte a destra" % looks, "%d: %s" % [wrong.size(), "\n     ".join(wrong.slice(0, 12))])


func _judge(looked: int, total: int, what: String, wrong: PackedStringArray) -> void:
	var tags: Array[Rect2] = _branch.tag_rects()
	var right: float = _view.config.page_left - 10.0
	for k: int in total:
		var body: Rect2 = _view.rect_of(k)
		if body.position.x < 0.0 or body.end.x > right or body.end.y > 1000.0:
			wrong.append("%s: %s esce (%s)" % [what, _branch.shown()[k].display_name, body])
		if k != looked and (tags[k].position.x < 0.0 or tags[k].end.x > right or tags[k].end.y > 1000.0):
			wrong.append("%s: il nome di %s esce (%s)" % [what, _branch.shown()[k].display_name, tags[k]])
		for j: int in total:
			if j == k:
				continue
			if k != looked and tags[k].intersects(_view.rect_of(j)):
				wrong.append("%s: il nome di %s sta su %s" % [what, _branch.shown()[k].display_name, _branch.shown()[j].display_name])
			if j > k and k != looked and j != looked and tags[k].intersects(tags[j]):
				wrong.append("%s: i nomi di %s e %s si coprono" % [what, _branch.shown()[k].display_name, _branch.shown()[j].display_name])
			if j > k and body.intersection(_view.rect_of(j)).get_area() > 0.12 * minf(body.get_area(), _view.rect_of(j).get_area()):
				wrong.append("%s: %s e %s si coprono" % [what, _branch.shown()[k].display_name, _branch.shown()[j].display_name])
	for k: int in range(total, _view.hung().size()):
		var end: Vector2 = _view.thread_end(k)
		if end.x > right - 20.0 and end.y > _view.config.page_top - 14.0:
			wrong.append("%s: un filo vuoto scende sul titolo (%s)" % [what, end])


func _page_fits() -> void:
	var tight: PackedStringArray = PackedStringArray()
	var silent: PackedStringArray = PackedStringArray()
	var lowest: float = 0.0
	var least: int = 100
	for k: int in _config.relics.size():
		for stolen: int in 2:
			_fake(1 - stolen, stolen, 1, 3, k)
			_branch.on_wanted(true)
			var page: ZonesBranchPage = _branch.page()
			lowest = maxf(lowest, page.end())
			least = mini(least, page.smallest())
			if page.end() > page.notes_top() - 6.0 or page.smallest() < 25:
				tight.append("%s: fino a %d, note da %d, %d punti" % [_branch.looked().display_name, page.end(), page.notes_top(), page.smallest()])
			if not page.told().contains(_branch.looked().sentence) or not page.told().contains(_branch.looked().duel_sentence.substr(1)):
				silent.append(_branch.looked().display_name)
			_branch.on_wanted(false)
			_branch._put_away()
	_check(tight.is_empty(), "le frasi di tutti e %d stanno sopra le note (fino a %d, %d punti)" % [_config.relics.size(), lowest, least], tight)
	_check(silent.is_empty(), "e ognuno dice cosa fa, nella partita e col boss", silent)
	_check(_config.relics.all(func(relic: RelicData) -> bool: return relic.model != null), "e ha il suo modello")
	_fake(2, 0, 0, 3)
	_branch.on_descended()
	_branch.on_wanted(true)
	_check(_view.hung().size() == 2 and not _branch.page().told().contains("aspetta"), "scesi nella tana, i fili che non si riempiono più spariscono", _branch.page().told())
	_branch.on_wanted(false)
	_branch._put_away()


# I fili si legano al ramo che si vede: dove dice la configurazione, il disegno è pieno.
func _branch_holds() -> void:
	var picture: Image = ($Main/ZonesBranch/Root/View/Branch as TextureRect).texture.get_image()
	var bare: PackedVector2Array = PackedVector2Array()
	var x: float = _view.config.from_x
	while x <= _view.config.threads_to_x:
		var at: Vector2 = Vector2(x, _view.branch_at(x).x)
		if picture.get_pixelv(Vector2i(at / ZonesBranchView.FRAME * Vector2(picture.get_size()))).a < 0.5:
			bare.append(at)
		x += 10.0
	_check(bare.size() <= 2, "il ramo passa dove si legano i fili", bare)


# --- Rami finti ------------------------------------------------------------------------------------

# owned cimeli, poi lost rubati, poi ready altari che aspettano e coming ancora da battere.
func _fake(owned: int, lost: int, ready: int, coming: int, first: int = 0) -> void:
	for link: Dictionary in _branch.get_incoming_connections():
		if (link["signal"] as Signal).get_object() not in [_pause, _branch._sheet]:
			(link["signal"] as Signal).disconnect(link["callable"])
	var all: Array[RelicData] = []
	for k: int in owned + lost:
		all.append(_config.relics[(first + k * (4 if first % 2 == 0 else 1)) % _config.relics.size()])
	_branch.on_relics_changed(all.slice(0, owned))
	_branch.on_relics_dimmed(all.slice(owned))
	var altars: Array[ZonesAltars.Altar] = []
	for k: int in ready:
		var altar: ZonesAltars.Altar = ZonesAltars.Altar.new()
		altar.state = ZonesAltars.State.WAITING
		altars.append(altar)
	_branch.on_altars_changed(altars)
	_branch._strongholds = coming
	_branch._is_late = false


func _tour() -> void:
	await _start()
	_fake(3, 0, 0, 2, 1)
	await _frames(20)
	await _key(KEY_ESCAPE)
	await _frames(25)
	for k: int in 3:
		await _key(KEY_S)
		await _frames(5)
	await _frames(12)
	await _key(KEY_ENTER)
	await _frames(70)
	for code: Key in [KEY_D, KEY_D]:
		await _key(code)
		await _frames(55)
	await _key(KEY_ESCAPE)
	await _frames(25)
	_fake(5, 1, 0, 0, 4)
	await _key(KEY_ENTER)
	await _frames(60)
	for code: Key in [KEY_D, KEY_D, KEY_D, KEY_D, KEY_D]:
		await _key(code)
		await _frames(45)
	await _key(KEY_ESCAPE)
	await _frames(20)
	await _key(KEY_ESCAPE)
	await _frames(20)
	get_tree().quit()


# --- Foto --------------------------------------------------------------------------------------------

func _photos() -> void:
	if _pause.page() == PauseMenu.Page.NONE:
		await _key(KEY_ESCAPE)
	await _photo("pausa")
	for shot: Array in [["niente", 0, 0, 0, 5, 0], ["uno", 1, 0, 1, 3, 14], ["tre", 3, 0, 0, 2, 1], ["cinque", 5, 0, 0, 0, 4], ["sei", 5, 1, 0, 0, 7], ["guai", 1, 2, 1, 1, 10]]:
		_fake(shot[1], shot[2], shot[3], shot[4], shot[5])
		_pause._show_relics()
		for k: int in maxi(shot[1] + shot[2], 1):
			if k > 0:
				_branch.look_at_one(k)
			await _photo("%s_%d" % [shot[0], k])
		_pause.back()
		await _frames(20)


func _photo(title: String) -> void:
	await _frames(70)
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi ----------------------------------------------------------------------------------------

# Dal gioco: Esc, giù fino a Cimeli, Invio.
func _open() -> void:
	for code: Key in [KEY_ESCAPE, KEY_S, KEY_S, KEY_S, KEY_ENTER]:
		await _key(code)
	await _frames(20)


func _back() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _frames(30)


func _until(done: Callable) -> void:
	for k: int in 900:
		if done.call():
			return
		await _frames(1)
	_check(false, "quello che si aspettava è arrivato")


func _slide(at: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	get_viewport().push_input(event, true)


func _click(at: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(right: bool, what: String, told: Variant = "") -> void:
	_checks += 1
	if not right:
		_failed += 1
	print("[%s] %s%s" % ["ok" if right else "NO", what, "" if right or str(told).is_empty() else " → %s" % str(told)])
