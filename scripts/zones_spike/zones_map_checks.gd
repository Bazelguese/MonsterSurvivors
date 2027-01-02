extends Node
## La prova della mappa (passo I3 dell'interfaccia), nella brughiera vera e coi tasti veri.
## Scena: scenes/tests/test_zones_map.tscn, e test_wood_map.tscn per il Bosco vecchio (stesse opzioni). Si lancia con --headless --fixed-fps 60; dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto); --only=shots soltanto le foto;
##                      --quarters invece i quattro quarti che cambiano, --mark il segno, sul libro e in partita
##   --codes=N          su quante partite controllare i nomi (di norma 150)
##   --class=0|1|2      Specialista, Stratega, Cacciatore
##   --part=1|2|3|4     solo aprire, chiudere e la mano | solo cosa si legge e si guarda | solo i nomi | solo il segno
##   --tour             il giro della mappa, da registrare con --write-movie <file>.avi --fixed-fps 30
##   --tour-hands       la mano che indica coi guanti della classe e di ogni set, da registrare allo stesso modo

## Quanti controlli ha ogni parte, senza l'ultimo (nessun errore).
const EXPECTED: Array[int] = [30, 42, 4, 39]
## In una terra senza ostacoli e senza il quarto che cambia ce ne sono meno, nella parte 2.
const WITHOUT_OBSTACLES: int = 2
const WITHOUT_QUARTER: int = 1
const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]

@onready var _tamer: Tamer = $Main/Tamer
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _pause: PauseMenu = $Main/PauseMenu
@onready var _map: ZonesMap = $Main/ZonesMap
@onready var _hud: Hud = $Main/Hud
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _mark: ZonesMark = $Main/ZonesMark
@onready var _radar: Minimap = $Main/Minimap
@onready var _event_hud: ZonesEventHud = $Main/ZonesEventHud

var _shots: String = ""
var _class: int = 1
var _codes: int = 150
var _part: int = 0
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
var _config: ZonesConfig
var _mouse_at: Vector2 = Vector2.ZERO


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	($Main/ZonesDraw as ZonesDraw).code = "MTQ7RA"


func _ready() -> void:
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in asked:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--codes="):
			_codes = int(arg.trim_prefix("--codes="))
		elif arg.begins_with("--part="):
			_part = int(arg.trim_prefix("--part="))
		elif arg.begins_with("--class="):
			_class = int(arg.trim_prefix("--class="))
	if asked.has("--tour-hands"):
		_tour_hands.call_deferred()
	elif asked.has("--tour"):
		_tour.call_deferred()
	elif asked.has("--quit-at-end"):
		_run.call_deferred()


func _run() -> void:
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa
	await _start()
	if not OS.get_cmdline_user_args().has("--only=shots"):
		var wanted: int = 0
		if _part in [0, 1]:
			await _open_and_close()
			await _opens()
			await _hand()
			wanted += EXPECTED[0]
		if _part in [0, 2]:
			await _keys()
			await _mouse()
			_facts()
			_boss()
			await _book()
			wanted += EXPECTED[1] - (0 if _draw.with_obstacles else WITHOUT_OBSTACLES) - (0 if _draw.with_quarter else WITHOUT_QUARTER)
		if _part in [0, 3]:
			_names()
			wanted += EXPECTED[2]
		if _part in [0, 4]:
			_routes()
			await _marking()
			await _followed()
			wanted += EXPECTED[3]
		_check(_checks == wanted, "i controlli sono tutti", "%d su %d" % [_checks, wanted])
	if not _shots.is_empty():
		await _photos()
	OS.remove_logger(_errors)
	_check(_errors.count == 0 and _errors.engine == 0, "nessun errore, di script o del motore", _errors.told_all())
	print("PROVA MAPPA: %d controlli, %d sbagliati" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _start() -> void:
	await _frames(5)
	for code: Key in [CLASS_KEYS[_class], KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(40)
	_config = _war.config
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)


# --- Aprire, chiudere, guardare --------------------------------------------------------------

func _open_and_close() -> void:
	_check(not _map.is_open() and not _map.visible, "all'inizio è chiusa")
	# Un segnale con un argomento di troppo si scopre solo quando parte: qui si contano prima.
	var wrong: PackedStringArray = PackedStringArray()
	for link: Dictionary in _map.get_incoming_connections():
		var told: Signal = link["signal"]
		for sent: Dictionary in told.get_object().get_signal_list():
			if sent["name"] == told.get_name() and (sent["args"] as Array).size() != (link["callable"] as Callable).get_argument_count():
				wrong.append("%s" % told.get_name())
	_check(wrong.is_empty() and _map.get_incoming_connections().size() > 30, "tutti i segnali che la riempiono combaciano", wrong)
	await _key(KEY_M)
	_check(_map.is_open() and _map.visible and _time.sim_speed == 0.0, "M la apre, e il gioco si ferma")
	await _frames(30)
	_check(not _hud.visible and not ($Main/Minimap as CanvasLayer).visible, "l'interfaccia della partita non c'è più")
	var near: float = INF
	for thing: ZonesMapThing in _map.things():
		if thing.group == ZonesMapThing.Group.PLACES:
			near = minf(near, thing.at.distance_to(_map.state().tamer))
	_check(_map.looked().at.distance_to(_map.state().tamer) == near, "si guarda il luogo più vicino", _map.looked().title)
	var at: Vector3 = _tamer.global_position
	await _key(KEY_1)
	await _key(KEY_SPACE)
	await _key(KEY_F)
	await _frames(30)
	_check(_tamer.global_position == at and _time.sim_speed == 0.0 and not _time.focus_active and _map.is_open(), "gli altri tasti non arrivano al gioco")
	await _key(KEY_M)
	_check(not _map.is_open() and _time.sim_speed == 1.0 and _pause.page() == PauseMenu.Page.NONE, "M la richiude, e si gioca")
	await _frames(30)
	_check(not _map.visible and _hud.visible and not _map.board().book().is_running() and not get_viewport().disable_3d, "e torna l'interfaccia, e il libro non si disegna più")
	await _key(KEY_M)
	await _key(KEY_ESCAPE)
	_check(not _map.is_open() and _pause.page() == PauseMenu.Page.NONE, "anche Esc")
	await _key(KEY_ESCAPE)
	await _key(KEY_M)
	await _key(KEY_ESCAPE)
	_check(not _map.is_open() and _pause.page() == PauseMenu.Page.ROOT and _time.sim_speed == 0.0, "aperta dalla pausa, torna alla pausa")
	await _key(KEY_ESCAPE)
	await _frames(20)


# Il domatore lo apre, la camera scende sulla pagina; si salta, e si richiude più in fretta.
func _opens() -> void:
	var opening: ZonesMapOpening = _map.board().opening()
	var book: ZonesMapBook = _map.board().book()
	var config: ZonesMapConfig = ZonesMapBook.CONFIG
	opening._times = 0
	for wanted: float in [config.open_seconds, config.again_seconds]:
		await _key(KEY_M)
		var frames: int = 4
		if wanted == config.open_seconds:
			_check(opening._tamer.visible and opening._tamer.triangles() == _map._tamer.triangles() and opening.lettering() == 0.0, "si comincia dal domatore, vestito com'è in partita, senza scritte")
		var low: float = INF
		var out: float = 0.0
		var jump: float = 0.0
		var before: Vector3 = opening.wrist("L")
		while not opening.is_settled() and frames < 300:
			await _frames(1)
			frames += 1
			low = minf(low, book.camera().position.y)
			var wrist: Vector3 = opening.wrist("L")
			jump = maxf(jump, wrist.distance_to(before))
			before = wrist
			# Nelle misure della copertina di sinistra: sotto, e non oltre il suo bordo.
			var held: Vector3 = book.left_cover().affine_inverse() * wrist
			out = maxf(out, maxf(held.y + _config.map_book.fold, maxf(held.x, -held.x - _config.map_book.size.x * 0.5)))
		_check(absf(frames / 60.0 - wanted) < 0.1 and low > 5.0, "aprirlo dura quanto deve", "%.2f secondi" % (frames / 60.0))
		_check(book.camera().transform.is_equal_approx(config.view()) and book.camera().fov == config.fov and opening.lettering() == 1.0 and book.is_flat(), "alla fine: libro aperto, la vista di sempre, le scritte")
		_check(out <= 0.0 and jump < 0.6, "la sinistra resta sotto il libro dal primo all'ultimo istante, senza salti", "%.2f, %.2f" % [out, jump])
		await _key(KEY_M)
		frames = 2
		while _map.visible and frames < 100:
			await _frames(1)
			frames += 1
		_check(frames / 60.0 < config.close_seconds + 0.1 and config.close_seconds < config.again_seconds, "e si chiude più in fretta", "%.2f secondi" % (frames / 60.0))
	await _key(KEY_M)
	var first: ZonesMapThing = _map.looked()
	_click(_map.board().spot_of(_of(ZonesMapThing.Group.PLACES).filter(func(thing: ZonesMapThing) -> bool: return thing != first)[0]), MOUSE_BUTTON_LEFT)
	_check(opening.is_settled() and _map.looked() == first and _map.is_open(), "un clic salta l'apertura, e non sceglie niente")
	await _key(KEY_M)
	await _frames(30)
	await _key(KEY_M)
	await _key(KEY_S)
	_check(opening.is_settled() and _map.is_open(), "anche un tasto la salta")
	await _key(KEY_M)
	await _frames(30)
	await _key(KEY_M)
	await _key(KEY_ESCAPE)
	_check(not _map.is_open(), "Esc mentre si apre lo richiude")
	await _frames(30)


# L'indice sta dove indica il mouse, su tutto lo schermo; è solo la mano, con quello che indossa.
func _hand() -> void:
	var board: ZonesMapBoard = _map.board()
	var hand: ZonesMapHand = board.hand()
	var eye: Camera3D = board.book().camera()
	await _key(KEY_M)
	board.opening().hurry()
	await _frames(2)
	# Il primo movimento segna solo da dove parte.
	_slide(Vector2(700.0, 500.0))
	_slide(Vector2(100.0, 100.0))
	var worst: float = 0.0
	var shown: bool = false
	for x: int in 7:
		for y: int in 5:
			var at: Vector2 = Vector2(60.0 + 300.0 * x, 60.0 + 225.0 * y)
			_slide(at)
			await _frames(45)
			worst = maxf(worst, eye.unproject_position(hand.tip()).distance_to(at))
			shown = shown or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	_check(worst < 12.0, "la punta dell'indice sta sotto al mouse", "%.1f pixel" % worst)
	_slide(Vector2(300.0, 300.0))
	await _frames(45)
	_slide(Vector2(900.0, 700.0))
	await _frames(4)
	_check(eye.unproject_position(hand.tip()).distance_to(Vector2(900.0, 700.0)) < 12.0, "e lo segue subito, come un cursore")
	_check((not shown or DisplayServer.get_name() == "headless") and board.pointer().get_index() == board.pointer().get_parent().get_child_count() - 1, "sta sopra a tutto, scritte comprese, al posto della freccia")
	var off: PackedStringArray = PackedStringArray()
	for thing: ZonesMapThing in _map.things():
		_map.look_at_thing(thing)
		board.point_thing(thing)
		await _frames(45)
		var tip: Vector2 = eye.unproject_position(hand.tip())
		var far: Vector2 = tip - board.spot_of(thing)
		if absf(far.x) > 30.0 or far.y < -5.0 or far.y > 130.0:
			off.append("%s %s" % [thing.title, far])
	_check(off.is_empty(), "coi tasti indica quello che si guarda, da sotto", off)
	var long: PackedStringArray = PackedStringArray()
	var poking: PackedStringArray = PackedStringArray()
	var longest: float = 0.0
	var seen: Dictionary[String, bool] = {}
	var bare: PackedStringArray = PackedStringArray()
	var sets: Array[GearSetData] = _tamer_model().wardrobe.own_sets()
	for one: GearSetData in sets:
		var look: TamerLook = TamerLook.new()
		look.put_all(one)
		_map.on_look_chosen(look)
		_map.on_class_chosen(preload("res://data/classes/stratega.tres"))
		var from: int = Time.get_ticks_usec()
		hand.dress(board.opening()._tamer)
		longest = maxf(longest, (Time.get_ticks_usec() - from) / 1000.0)
		seen["%s %s" % [hand.mesh().get_aabb(), hand.cloth()]] = true
		# Il tessuto è proprio quello che ha addosso in partita.
		if hand.cloth() != board.opening()._tamer.cloth or hand.mesh().get_faces().size() < 300:
			bare.append(one.title)
		await _frames(1)
		var box: Rect2 = Rect2(eye.unproject_position(hand.tip()), Vector2.ZERO)
		for at: Vector3 in hand.shape():
			box = box.expand(eye.unproject_position(at))
		if board.opening().highest("L") > 0.2:
			poking.append("%s %.2f" % [one.title, board.opening().highest("L")])
		if maxf(box.size.x, box.size.y) > 280.0 or box.size.y < 120.0:
			long.append("%s %s" % [one.title, box.size.round()])
	_check(poking.is_empty(), "nessun guanto buca la pagina da sotto", poking)
	_check(long.is_empty(), "è solo la mano: niente braccio lungo", long)
	_check(bare.is_empty() and seen.size() == sets.size(), "il guanto è quello che indossa", "%d diversi su %d %s, al più %d ms" % [seen.size(), sets.size(), bare, longest])
	_map.on_look_chosen(TamerLook.new())
	_map.on_class_chosen(preload("res://data/classes/stratega.tres"))
	await _key(KEY_M)
	await _frames(30)
	_check(Input.mouse_mode != Input.MOUSE_MODE_HIDDEN, "chiusa la mappa, la freccia torna")


func _keys() -> void:
	await _key(KEY_M)
	# Da ogni luogo si arriva a tutti gli altri.
	var lost: PackedStringArray = PackedStringArray()
	for group: ZonesMapThing.Group in [ZonesMapThing.Group.PLACES, ZonesMapThing.Group.ABROAD]:
		var all: Array[ZonesMapThing] = _of(group)
		var reached: Dictionary[ZonesMapThing, bool] = {all[0]: true}
		var due: Array[ZonesMapThing] = [all[0]]
		while not due.is_empty():
			var from: ZonesMapThing = due.pop_back()
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_map.look_at_thing(from)
				_map.step(way)
				if not reached.has(_map.looked()):
					reached[_map.looked()] = true
					due.append(_map.looked())
		for thing: ZonesMapThing in all:
			if not reached.has(thing):
				lost.append(thing.title)
		_check(all.size() > 5 and lost.is_empty(), "con WASD si arriva a tutto (gruppo %d)" % group, lost)
	_map.look_at_thing(_find("Torre caduta") if _find("Torre caduta") != null else _of(ZonesMapThing.Group.PLACES)[0])
	var before: ZonesMapThing = _map.looked()
	await _key(KEY_S)
	var down: ZonesMapThing = _map.looked()
	_check(down != before and _map.board().spot_of(down).y > _map.board().spot_of(before).y, "S va verso il basso", down.title)
	await _key(KEY_UP)
	_check(_map.board().spot_of(_map.looked()).y < _map.board().spot_of(down).y, "e la freccia in su risale", _map.looked().title)
	await _key(KEY_TAB)
	_check(_map.looked().group == ZonesMapThing.Group.ABROAD, "Tab passa a eventi e attività", _map.looked().title)
	await _key(KEY_TAB)
	_check(_map.looked().group == ZonesMapThing.Group.PLACES, "poi di nuovo ai luoghi")
	await _key(KEY_M)
	await _frames(20)


func _mouse() -> void:
	await _key(KEY_M)
	_map.board().opening().hurry()
	await _frames(20)
	var first: ZonesMapThing = _map.looked()
	var other: ZonesMapThing = _of(ZonesMapThing.Group.PLACES).filter(func(thing: ZonesMapThing) -> bool: return thing != first)[0]
	var spot: Vector2 = _map.board().spot_of(other)
	_slide(spot)
	_slide(spot + Vector2(5.0, 0.0))
	await _frames(2)
	_check(_map.looked() == first, "aperta la mappa, il mouse fermo non sposta lo sguardo")
	_slide(spot + Vector2(200.0, 200.0))
	_slide(spot)
	await _frames(2)
	_check(_map.looked() == other, "mosso, guarda quello che ha sotto", _map.looked().title)
	var missed: PackedStringArray = PackedStringArray()
	for thing: ZonesMapThing in _map.things():
		if thing.look in [ZonesMapThing.Look.PLACE, ZonesMapThing.Look.LAIR, ZonesMapThing.Look.QUIET, ZonesMapThing.Look.ERRAND] and _map.board().thing_at(_map.board().spot_of(thing)) != thing:
			missed.append(thing.title)
	_check(missed.size() <= 1, "ogni luogo e ogni segno si prende col mouse", missed)
	_sheet_click(1)
	await _frames(2)
	_check(_map.looked().group == ZonesMapThing.Group.ABROAD, "il comando Tab si può premere", _map.looked().title)
	_sheet_click(-1)
	await _frames(2)
	_check(not _map.is_open() and _time.sim_speed == 1.0, "e anche Esc")
	await _frames(20)
	await _key(KEY_M)
	_click(Vector2(1500.0, 800.0), MOUSE_BUTTON_RIGHT)
	await _frames(2)
	_check(not _map.is_open(), "il tasto destro torna indietro")
	await _frames(20)


# --- Cosa si legge ------------------------------------------------------------------------------

func _facts() -> void:
	var s: ZonesMapState = _full_state(_config)
	var things: Array[ZonesMapThing] = ZonesMapFacts.all(s)
	var place: StrongholdData = _config.strongholds[0]
	var told: String = _told(things, place.display_name)
	_check(told.contains("%s, %d nemici" % [place.element.display_name, s.armies[0]]), "di una roccaforte: elemento e nemici", told)
	_check(told.contains(place.prize.display_name) and told.contains(place.prize.sentence), "il premio e cosa fa")
	_check(told.contains("Rompi %s con %s" % [place.obstacle.named, place.obstacle.keys()]) if place.obstacle != null else not told.contains("Rompi"), "l'ostacolo e chi lo rompe")
	if place.obstacle != null:
		_openers(s, place)
	_check(told.contains(place.trick.hint) and told.contains("altare ti aspetta"), "la sua cosa speciale e l'altare", told)
	_check(not _told(things, _config.strongholds[1].display_name).contains("altare"), "ma non l'altare di un altro luogo")
	told = _told(things, _config.strongholds[1].display_name)
	_check(told.contains("Libera") and told.contains("Premio già preso"), "di una libera: che è libera e il premio preso", told)
	var changed: bool = _config.strongholds[1].obstacle == null or told.contains("%d%%" % roundi(_config.strongholds[1].obstacle.life_lost * 100.0))
	_check(changed and not told.contains("Rompi"), "e l'arena cambiata, senza ostacolo", told)
	told = _told(things, _config.strongholds[2].display_name)
	_check(told.contains("vuota") and told.contains("c'è solo il guardiano"), "di una con l'esercito via: che è vuota", told)
	_check(_config.quiet_places().all(func(quiet: StrongholdData) -> bool: return _told(things, quiet.display_name).contains(quiet.trick.hint)), "anche i luoghi senza esercito dicono la loro")
	# Le attività: tutte, coi loro premi.
	var silent: PackedStringArray = PackedStringArray()
	for thing: ZonesMapThing in things:
		if thing.look == ZonesMapThing.Look.ERRAND:
			var errand: ZonesErrandData = _config.errands[thing.index]
			var said: String = thing.told()
			var gift: String = errand.gift()
			if not said.contains(gift.substr(1)) or (errand.kind == ZonesErrandData.Kind.STONE and not said.contains(errand.element.display_name)) or (errand.kind == ZonesErrandData.Kind.VEIN and not said.contains(errand.title())) or (errand.passage != null and not said.contains(errand.passage.who)):
				silent.append(said)
	_check(silent.is_empty() and things.filter(func(thing: ZonesMapThing) -> bool: return thing.look == ZonesMapThing.Look.ERRAND).size() == _config.errands.size() - 1, "ogni attività dice cosa dà, quella finita non si guarda", silent)
	_check(things.any(func(thing: ZonesMapThing) -> bool: return thing.index == s.call and thing.told().contains("chiamando")), "quella che chiama lo dice")
	var left: Array[Array] = ZonesMapFacts.left(s)
	_check(left.size() == _config.errand_kinds.size() and left.reduce(func(sum: int, row: Array) -> int: return sum + row[0], 0) == _config.errands.size() - 1, "e di fianco c'è quante ne restano", left.map(func(row: Array) -> String: return row[1]))
	_check(left[0][1] == "2 branchi in fuga" and left[4][1] == "2 passaggi «Vai tu!»", "con le parole", left[0][1])
	# Il resto.
	told = "\n".join(things.map(func(thing: ZonesMapThing) -> String: return thing.told()))
	_check(told.contains(s.event.event.display_name) and s.event_lines.size() == 3 and Array(s.event_lines).all(func(line: String) -> bool: return told.contains(line)), "l'evento: cosa fare, cosa dà, cosa costa", s.event_lines)
	_check(told.contains("Temporale") and told.contains("Fuggiaschi") and told.contains("Ancora 42") and told.contains("Colonna in marcia") and told.contains("120 nemici"), "temporale, fuggiaschi e colonne, coi numeri")
	_check(not things.any(func(thing: ZonesMapThing) -> bool: return thing.look == ZonesMapThing.Look.QUARTER) if _config.quarter == null else told.contains(_config.quarter.display_name) and told.contains(_config.quarter.hint) and told.contains(_config.quarter.side()), "il quarto che cambia: dov'è e la sua regola")


# Chi della squadra rompe l'ostacolo di quel luogo.
func _openers(s: ZonesMapState, place: StrongholdData) -> void:
	s.monsters = {0: _opener(place.obstacle)}
	_check(_told(ZonesMapFacts.all(s), place.display_name).contains("%s può" % s.monsters[0].name_at(0)), "e chi della squadra ci riesce, per nome", _told(ZonesMapFacts.all(s), place.display_name))
	s.down = {0: true}
	_check(_told(ZonesMapFacts.all(s), place.display_name).contains("Nessuno dei tuoi può"), "non chi è a terra")
	s.down = {}


# Del boss solo quello che si sa.
func _boss() -> void:
	var s: ZonesMapState = _full_state(_config)
	var reveal: ZonesReveal = $Main/ZonesReveal
	s.sight = reveal.sight()
	s.lair_open = false
	var told: String = _told(ZonesMapFacts.all(s), "La tana")
	_check(told.contains("non si sa ancora") and told.contains(s.sight.next) and not told.contains(_config.boss.title_inside()) and told.contains("Chiusa: libera"), "della tana all'inizio: che è chiusa e che non si sa chi c'è", told)
	reveal._most = 5
	reveal._known = mini(5, ZonesReveal.FOR_ATTACKS)
	s.sight = reveal.sight()
	s.lair_open = true
	s.boss_life = 0.9
	told = _told(ZonesMapFacts.all(s), "La tana")
	var boss: BossData = _config.boss
	_check(told.contains(boss.title_inside()) and told.contains("%d di vita" % roundi(boss.max_hp * 0.9)) and told.contains("debole a") and told.contains("Squilibrio già preso") and told.contains(boss.attack_list()[0].display_name) and told.contains(boss.special.display_name), "con tutto svelato: chi è, vita, debolezze, Squilibrio, attacchi", told)
	reveal._most = 0
	reveal._known = mini(0, ZonesReveal.FOR_ATTACKS)
	# Tutto deve stare nella colonna, leggibile, anche il boss con la regola più lunga.
	var tight: PackedStringArray = PackedStringArray()
	for one: BossData in _config.bosses:
		s.sight.name_inside = one.title_inside()
		s.sight.elements = one.types
		s.sight.rule = one.rule.display_name if one.rule != null else ""
		s.sight.rule_text = one.rule.text if one.rule != null else ""
		s.sight.attacks = PackedStringArray(one.attack_list().map(func(attack: BossAttackData) -> String: return "%s (3 colpi)" % attack.display_name))
		s.sight.special = one.special.display_name
		_fits(ZonesMapFacts.all(s), s, tight)
	_check(tight.is_empty(), "nella colonna ci sta tutto, senza scendere sotto i %d punti" % ZonesMapPage.CONFIG.least_size, tight)


func _fits(things: Array[ZonesMapThing], s: ZonesMapState, tight: PackedStringArray) -> void:
	var page: ZonesMapPage = _map.page()
	for thing: ZonesMapThing in things:
		page.show_thing(thing, ZonesMapFacts.left(s))
		if page.end() > ZonesMapPage.CONFIG.page_bottom + 1.0 or page.smallest() < ZonesMapPage.CONFIG.least_size:
			tight.append("%s: fino a %d, %d punti" % [thing.title, page.end(), page.smallest()])


# Quello che c'è sul libro: tutto ciò che si può guardare ha la sua figura, e dice il vero.
func _book() -> void:
	var book: ZonesMapBook = _map.board().book()
	await _key(KEY_M)
	_map.board().opening().hurry()
	await _frames(30)
	_check(book.is_running() and get_viewport().disable_3d, "a mappa aperta il contrario")
	var s: ZonesMapState = _full_state(_config)
	var things: Array[ZonesMapThing] = ZonesMapFacts.all(s)
	_map.board().open(s, things)
	var signs: int = things.filter(func(thing: ZonesMapThing) -> bool: return ZonesMapBook.token_size(thing) > 0.0).size()
	_check(book.stands() == _config.places.size() + 1 and book.tokens() == signs and signs >= _config.errands.size(), "ogni luogo è in piedi, ogni segno ha il suo gettone", "%d luoghi, %d gettoni su %d" % [book.stands(), book.tokens(), signs])
	var places: Array[ZonesMapThing] = things.filter(func(thing: ZonesMapThing) -> bool: return thing.look == ZonesMapThing.Look.PLACE)
	var counts: Array = places.map(func(thing: ZonesMapThing) -> int: return book.figures_on(thing))
	_check(counts[0] == mini(ceili(640.0 / ZonesMapBook.CONFIG.enemies_each), ZonesMapBook.CONFIG.enemies_most) + 1 and counts[1] == 0 and counts[2] == 1, "tante figure quanti nemici; nessuna se è libera, solo il guardiano se sono via", counts)
	s.armies[0] = 90
	_map.board().open(s, things)
	_check(book.figures_on(places[0]) == 3, "e calano con loro", book.figures_on(places[0]))
	# Il conto di dove si vede una cosa è lo stesso della camera vera.
	var worst: float = 0.0
	for thing: ZonesMapThing in things:
		var foot: Vector3 = ZonesMapBook.above(ZonesMapBook.spot(thing, s), ZonesMapBook.token_size(thing) * 0.5)
		worst = maxf(worst, book.camera().unproject_position(foot).distance_to(_map.board().spot_of(thing)))
	_check(worst < 1.0, "ogni cosa sta dove la si cerca col mouse", "%.2f pixel" % worst)
	var far: Array = places.filter(func(thing: ZonesMapThing) -> bool: return not ZonesMapBoard.SHEET.encloses(_map.board().body_of(thing)))
	_check(far.is_empty(), "e nessun luogo esce dal foglio", far.map(func(thing: ZonesMapThing) -> String: return thing.title))
	if _draw.with_quarter:
		_quarters()
	_map.on_map_wanted(true)
	await _key(KEY_M)
	await _frames(30)
	_check(not book.is_running() and not get_viewport().disable_3d, "chiusa, torna tutto com'era")
	_check(_time.sim_speed == 1.0 and _hud.visible, "e si gioca")


# I quattro quarti, ognuno coi suoi pezzi, mai sopra un luogo.
func _quarters() -> void:
	var book: ZonesMapBook = _map.board().book()
	var squad: Array[MonsterData] = []
	squad.assign(_map.state().monsters.values())
	var told: PackedStringArray = PackedStringArray()
	var wrong: int = 0
	for kind: int in 4:
		_draw.only_quarter = kind
		var drawn: ZonesConfig = _draw.draw("QUARTO%d" % kind, squad)
		var other: ZonesMapState = _full_state(drawn)
		var from: int = Time.get_ticks_usec()
		_map.board().open(other, ZonesMapFacts.all(other))
		told.append("%s %d pezzi, %d ms" % [drawn.quarter.display_name, book.quarter_pieces().size(), (Time.get_ticks_usec() - from) / 1000])
		if book.quarter_pieces().size() < 80:
			wrong += 1
		for spot: Vector2 in book.quarter_pieces():
			if not drawn.quarter.has(spot) or drawn.places.any(func(place: StrongholdData) -> bool: return spot.distance_to(place.center) < _config.map_book.radii[place.landmark] * _config.map_book.unit):
				wrong += 1
	_draw.only_quarter = -1
	_check(wrong == 0, "ginestra, fuoco, acqua e rovi stanno nel loro quarto, mai sopra un luogo", told)
	print("     ", ", ".join(told))


# I nomi non si coprono mai, su tante partite.
func _names() -> void:
	var squad: Array[MonsterData] = []
	squad.assign(_map.state().monsters.values())
	var crossed: PackedStringArray = PackedStringArray()
	var outside: PackedStringArray = PackedStringArray()
	var hidden: PackedStringArray = PackedStringArray()
	var veiled: PackedStringArray = PackedStringArray()
	var all: int = 0
	var board: ZonesMapBoard = _map.board()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for n: int in _codes:
		var drawn: ZonesConfig = _draw.draw("NOMI%d" % n, squad)
		var s: ZonesMapState = _full_state(drawn, rng)
		# Una su due ha anche il segno, su un punto qualunque.
		if n % 2 == 1:
			s.mark = ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.POINT, _anywhere(rng, 16.0), "")
		board.open(s, ZonesMapFacts.all(s))
		if s.mark != null and board.tags().any(func(tag: ZonesMapNames.Tag) -> bool: return tag.rect.intersection(board.flag_rect()).get_area() > board.flag_rect().get_area() * 0.25):
			veiled.append(drawn.code)
		var tags: Array[ZonesMapNames.Tag] = board.tags()
		for a: int in tags.size():
			all += 1
			if not ZonesMapBoard.SHEET.encloses(tags[a].rect):
				outside.append("%s %s" % [drawn.code, tags[a].text])
			for b: int in a:
				if tags[a].rect.intersects(tags[b].rect):
					crossed.append("%s: %s e %s" % [drawn.code, tags[a].text, tags[b].text])
			for thing: ZonesMapThing in board._things:
				# Evento e temporale possono stare dovunque, anche sopra un luogo.
				if not tags[a].text in [s.event.event.display_name, "Temporale"] and board._is_mini(thing) and thing.title != tags[a].text and tags[a].rect.intersection(board.body_of(thing)).get_area() > tags[a].rect.get_area() * 0.4:
					hidden.append("%s: %s su %s" % [drawn.code, tags[a].text, thing.title])
	_check(crossed.is_empty(), "su %d partite nessun nome ne copre un altro" % _codes, crossed.slice(0, 6))
	_check(outside.is_empty(), "e nessuno esce dal plastico", outside.slice(0, 6))
	_check(veiled.is_empty(), "e nessuno copre la bandierina del segno", veiled)
	_check(hidden.is_empty(), "e nessun luogo ha il nome sopra la miniatura di un altro", "%d su %d: %s" % [hidden.size(), all, hidden.slice(0, 6)])


# --- Il segno ------------------------------------------------------------------------------------------

# La strada, su tante partenze: comincia e finisce dove deve, non allunga troppo, segue i sentieri.
func _routes() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var off: PackedStringArray = PackedStringArray()
	var long: PackedStringArray = PackedStringArray()
	var gaps: PackedStringArray = PackedStringArray()
	var walls: PackedStringArray = PackedStringArray()
	var on_road: float = 0.0
	var all: float = 0.0
	var slowest: float = 0.0
	var shut: PackedByteArray = PackedByteArray()
	shut.resize(_config.strongholds.size())
	var count: int = 300
	for n: int in count:
		var from: Vector2 = _anywhere(rng, 16.0)
		var to: Vector2 = _config.places[n % _config.places.size()].center if n % 2 == 0 else _anywhere(rng, 16.0)
		var began: int = Time.get_ticks_usec()
		var route: PackedVector2Array = ZonesRoute.find(_config, shut, from, to)
		slowest = maxf(slowest, (Time.get_ticks_usec() - began) / 1000.0)
		if route[0] != from or route[-1].distance_to(to) > 0.1:
			off.append("%s %s" % [from, to])
		if ZonesRoute.length(route) > from.distance_to(to) * _config.map_book.off_road + 0.5 and ZonesRoute._wall_toll(_config.map_book, from, to) == 0.0:
			long.append("%s %s: %d invece di %d" % [from, to, ZonesRoute.length(route), from.distance_to(to)])
		for k: int in route.size() - 1:
			var step: float = route[k].distance_to(route[k + 1])
			if ZonesRoute._wall_toll(_config.map_book, route[k], route[k + 1]) > 0.0:
				walls.append("%s %s" % [from, to])
			if step > 30.0 and k > 0 and k < route.size() - 2:
				gaps.append("%s %s: salta %d" % [from, to, step])
	_check(walls.is_empty(), "e non attraversa una parete", "%d: %s" % [walls.size(), walls.slice(0, 3)])
	_check(off.is_empty(), "la strada va da dove si è a dove si vuole andare", off.slice(0, 3))
	_check(long.is_empty(), "non allunga mai troppo", long.slice(0, 3))
	_check(gaps.is_empty(), "e non salta da un sentiero all'altro", gaps.slice(0, 3))
	# Quanto è lento un conto dipende dalla macchina: si guarda solo che non sia uno sproposito.
	_check(slowest < 40.0, "ed è svelta da trovare", "al più %.1f ms" % slowest)
	# Due luoghi con una roccaforte in mezzo: nemica le si gira al largo, libera ci si passa.
	var freed: PackedByteArray = shut.duplicate()
	freed.fill(1)
	var through: int = 0
	var around: int = 0
	var games: Array[ZonesConfig] = [_config]
	for n: int in 5:
		games.append(_draw.draw("STRADA%d" % n, [] as Array[MonsterData]))
	for a: StrongholdData in _config.places:
		for b: StrongholdData in _config.places:
			if a != b:
				var trail: PackedVector2Array = ZonesRoute.find(_config, shut, a.center, b.center)
				for k: int in trail.size() - 1:
					all += trail[k].distance_to(trail[k + 1])
					on_road += trail[k].distance_to(trail[k + 1]) if _off_road((trail[k] + trail[k + 1]) * 0.5) < 0.6 else 0.0
				# Su più sorteggi: con qualche terna di luoghi un altro giro non c'è.
				for drawn: ZonesConfig in games:
					through += _crossed(drawn, ZonesRoute.find(drawn, freed, a.center, b.center), a, b)
					around += _crossed(drawn, ZonesRoute.find(drawn, shut, a.center, b.center), a, b)
	_check(on_road > all * 0.7, "da un luogo all'altro va lungo i sentieri", "%d%%" % (on_road / all * 100.0))
	_check(around < through and through > 0, "passa meno in mezzo alle roccaforti nemiche che a quelle libere", "%d volte invece di %d" % [around, through])
	var line: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(10.0, 0.0), Vector2(10.0, 10.0)])
	_check(ZonesRoute.ahead(line, 15.0) == Vector2(10.0, 5.0) and ZonesRoute.ahead(line, 90.0) == Vector2(10.0, 10.0) and ZonesRoute.length(line) == 20.0, "e si sa cosa c'è più avanti")
	var still: PackedVector2Array = ZonesRoute.find(_config, shut, Vector2(33.0, 20.0), Vector2(33.0, 20.0))
	_check(still.size() >= 2 and ZonesRoute.length(still) < 0.1, "anche se si è già lì", still)


func _off_road(at: Vector2) -> float:
	var least: float = INF
	for road: PackedVector2Array in _config.map_book.roads:
		for k: int in road.size() - 1:
			least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, road[k], road[k + 1])))
	return least


# In quante altre roccaforti passa.
func _crossed(config: ZonesConfig, route: PackedVector2Array, a: StrongholdData, b: StrongholdData) -> int:
	var count: int = 0
	for place: StrongholdData in config.strongholds:
		if place.landmark not in [a.landmark, b.landmark] and Array(route).any(func(at: Vector2) -> bool: return place.depth(at) < -place.radius * 0.5):
			count += 1
	return count


# Mettere e togliere il segno, col mouse e coi tasti.
func _marking() -> void:
	var board: ZonesMapBoard = _map.board()
	var flag: ZonesMapFlag = board.book().flag()
	await _key(KEY_M)
	_check(_mark.mark() == null and not flag.is_up() and _radar.shown_mark() == Vector2.INF, "all'inizio non c'è nessun segno")
	var far: ZonesMapThing = _farthest()
	_click(board.spot_of(far), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(board.opening().is_settled() and _mark.mark() == null, "il clic che salta l'apertura non segna niente")
	_click(board.spot_of(far), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(_mark.mark() != null and _mark.mark().at == far.at and _map.looked() == far, "un clic su un luogo lo segna, e lo si legge", far.title)
	await _frames(90)
	var line: PackedVector3Array = flag.line()
	var from: Vector2 = _config.map_book.land_at(line[0])
	var to: Vector2 = _config.map_book.land_at(line[-1])
	_check(flag.is_up() and from.distance_to(_map.state().tamer) < 0.5 and to.distance_to(far.at) < 0.5, "il filo va dal domatore alla bandierina")
	var under: PackedFloat32Array = PackedFloat32Array()
	for at: Vector3 in line:
		under.append(at.y - _config.map_book.height_at(Vector2(at.x, at.z)))
	_check(Array(under).min() > 0.02 and Array(under).max() < 0.08, "e sta posato sulla pagina", "%.3f - %.3f" % [Array(under).min(), Array(under).max()])
	var top: Vector2 = board.book().camera().unproject_position(ZonesMapFlag.foot(_map.state()) + Vector3.UP * ZonesMap.CONFIG.flag_tall)
	_check(ZonesMapBoard.SHEET.has_point(top), "la bandierina sta nello schermo", top)
	await _key(KEY_M)
	await _frames(30)
	_check(_mark.mark() != null and _radar.shown_mark() != Vector2.INF and _radar.is_outside(far.at) and absf(_radar.shown_mark().length() - _radar.config.diameter * 0.5) < 1.0, "in partita è sul radar: lontano, sul bordo", _radar.shown_mark())
	_check(_radar.shown_mark().normalized().dot(_map.state().tamer.direction_to(far.at)) > 0.99, "nella sua direzione")
	await _frames(60)
	var route: PackedVector2Array = ZonesRoute.find(_config, _map.state().freed, _map.state().tamer, far.at)
	var goal: Vector2 = _map.state().tamer.direction_to(ZonesRoute.ahead(route, ZonesMap.CONFIG.arrow_ahead))
	_check(_mark.way().dot(goal) > 0.98, "e la freccia a terra segue la strada", "%s %s" % [_mark.way(), goal])
	await _key(KEY_M)
	board.opening().hurry()
	await _frames(10)
	_check(flag.is_up() and _map.state().mark != null, "riaperta la mappa, è ancora lì")
	var again: ZonesMapThing = _find(far.title)
	_map.look_at_thing(again)
	await _key(KEY_ENTER)
	_check(_mark.mark() == null and not flag.is_up(), "Invio sullo stesso luogo lo toglie")
	await _key(KEY_ENTER)
	_check(_mark.mark() != null and _mark.mark().is_same(again), "e lo rimette")
	# Un punto qualunque.
	var empty: Vector2 = _empty_spot()
	_click(empty, MOUSE_BUTTON_LEFT)
	await _frames(2)
	var land: Vector2 = board.land_under(empty)
	_check(_mark.mark().look == ZonesMapThing.Look.POINT and _mark.mark().at.distance_to(land) < 0.5 and _map.looked() == again, "un clic sull'erba segna quel punto, uno alla volta", land)
	_check(board.book().camera().unproject_position(ZonesMapFlag.foot(_map.state())).distance_to(empty) < 12.0, "proprio sotto al dito", board.book().camera().unproject_position(ZonesMapFlag.foot(_map.state())) - empty)
	_click(empty + Vector2(0.0, -20.0), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(_mark.mark() == null, "un clic sulla bandierina la toglie")
	_click(Vector2(1600.0, 700.0), MOUSE_BUTTON_LEFT)
	_click(Vector2(900.0, 12.0), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(_mark.mark() == null, "fuori dalla pagina il clic non segna niente")
	var button: Rect2 = _map.buttons()[1][0]
	_click(button.get_center(), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(_mark.mark() != null and _mark.mark().is_same(_map.looked()), "si può premere anche il comando in fondo")
	_check(_map.buttons()[2][0].end.x < ZonesMap.CONFIG.page_left, "e i comandi non arrivano alla colonna", _map.buttons()[2][0].end.x)
	await _key(KEY_ENTER)
	await _key(KEY_M)
	await _frames(20)


# Il più lontano dei luoghi.
func _farthest() -> ZonesMapThing:
	var best: ZonesMapThing
	for thing: ZonesMapThing in _of(ZonesMapThing.Group.PLACES):
		if best == null or thing.at.distance_to(_map.state().tamer) > best.at.distance_to(_map.state().tamer):
			best = thing
	return best


func _empty_spot() -> Vector2:
	for x: int in range(500, 1200, 30):
		for y: int in range(350, 800, 30):
			var at: Vector2 = Vector2(x, y)
			if _map.board().thing_at(at) == null and _map.board().land_under(at) != Vector2.INF and not _map.board().is_on_flag(at):
				return at
	return Vector2.ZERO


# Segue ciò che si muove; sparisce arrivando, o se quella cosa finisce.
func _followed() -> void:
	# La guerra e le attività vere ridirebbero la loro sopra a queste.
	for told: Signal in [_war.marchers_changed, ($Main/ZonesErrands as ZonesErrands).spots_changed, ($Main/ZonesErrands as ZonesErrands).states_changed, ($Main/ZonesEvents as ZonesEvents).event_shown, ($Main/ZonesStorm as ZonesStorm).storm_moved]:
		for link: Dictionary in told.get_connections():
			if (link["callable"] as Callable).get_object() == _mark:
				told.disconnect(link["callable"])
	var here: Vector2 = _map.state().tamer
	var spots: PackedVector2Array = PackedVector2Array([here + Vector2(60.0, 0.0), here + Vector2(0.0, 60.0)])
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.ERRAND, spots[1], "Élite", "", 1))
	spots[1] += Vector2(5.0, 0.0)
	_mark.on_errand_spots_changed(spots)
	_check(_mark.mark().at == spots[1] and _map.state().mark.at == spots[1], "segue un élite che si sposta, anche sulla mappa")
	_mark.on_errand_states_changed(PackedByteArray([1, 0]))
	_check(_mark.mark() != null, "un'altra attività finita non lo toglie")
	_mark.on_errand_states_changed(PackedByteArray([1, 1]))
	_check(_mark.mark() == null and _radar.shown_mark() == Vector2.INF, "la sua sì, anche dal radar")
	# Le bande cambiano numero quando ne finisce un'altra.
	var kinds: PackedByteArray = PackedByteArray([ZonesWar.Kind.COLUMN, ZonesWar.Kind.PATROL, ZonesWar.Kind.COLUMN])
	_mark.on_marchers_changed(PackedVector2Array([here + Vector2(90.0, 0.0), here + Vector2(0.0, 82.0), here + Vector2(0.0, 80.0)]), PackedInt32Array([50, 9, 60]), kinds)
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.MARCH, here + Vector2(0.0, 80.0), "Colonna in marcia", "", 2))
	_mark.on_marchers_changed(PackedVector2Array([here + Vector2(0.0, 79.0), here + Vector2(2.0, 76.0)]), PackedInt32Array([9, 60]), PackedByteArray([ZonesWar.Kind.PATROL, ZonesWar.Kind.COLUMN]))
	_check(_mark.mark() != null and _mark.mark().at == here + Vector2(2.0, 76.0), "segue la sua colonna, non chi le passa accanto")
	_mark.on_marchers_changed(PackedVector2Array([here + Vector2(0.0, 79.0)]), PackedInt32Array([9]), PackedByteArray([ZonesWar.Kind.PATROL]))
	_check(_mark.mark() == null, "e finita quella sparisce")
	var show: ZonesEvents.Show = _show_of(_config, ZonesEventData.Kind.RALLY)
	show.at = here + Vector2(70.0, 0.0)
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.EVENT, show.at, show.event.display_name))
	show.at += Vector2(4.0, 4.0)
	_mark.on_event_shown(show)
	var moved: bool = _mark.mark() != null and _mark.mark().at == show.at
	_mark.on_event_shown(null)
	_check(moved and _mark.mark() == null, "un evento lo segue finché dura")
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.STORM, here + Vector2(150.0, 0.0), "Temporale"))
	_mark.on_storm_moved(here + Vector2(140.0, 0.0), 40.0, 1.0)
	moved = _mark.mark() != null and _mark.mark().at == here + Vector2(140.0, 0.0)
	_mark.on_storm_moved(here, 40.0, 0.0)
	_check(moved and _mark.mark() == null, "e il temporale")
	# Arrivare.
	var place: StrongholdData = _config.strongholds[-1]
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.PLACE, place.center, place.display_name, "", _config.strongholds.size() - 1))
	_mark.on_tamer_position_changed(Vector3(place.center.x + place.radius * 3.0, 0.0, place.center.y))
	moved = _mark.mark() != null
	_mark.on_tamer_position_changed(Vector3(place.center.x + 4.0, 0.0, place.center.y))
	_check(moved and _mark.mark() == null, "entrati nel luogo, il segno sparisce")
	_mark.on_tamer_position_changed(Vector3(here.x, 0.0, here.y))
	var point: Vector2 = here + Vector2(ZonesMap.CONFIG.mark_near + 3.0, 0.0)
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.POINT, point, ""))
	await _frames(20)
	_check(_mark.mark() != null and not _radar.is_outside(point) and _radar.shown_mark().distance_to(Vector2((point.x - here.x) * _radar.zoom(), 0.0)) < 2.0, "da vicino il radar lo mostra al suo posto", _radar.shown_mark())
	_tamer.global_position.x += 5.0
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(4)
	_check(_mark.mark() == null, "e arrivando sul punto sparisce")
	await _frames(40)
	_check(_mark.way() == Vector2.ZERO and not _mark.is_processing(), "con la sua freccia")
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.LAIR, _config.lair, "La tana"))
	_mark.on_arena_entered(0)
	_check(_mark.mark() == null, "scesi nella tana, nessun segno")


# Una partita con dentro di tutto.
func _full_state(drawn: ZonesConfig, rng: RandomNumberGenerator = null) -> ZonesMapState:
	var s: ZonesMapState = ZonesMapState.new()
	s.on_run_drawn(drawn)
	s.tamer = drawn.start if rng == null else _anywhere(rng, 16.0)
	s.duration = 1200.0
	s.elapsed = 440.0
	s.monsters = _map.state().monsters.duplicate()
	s.stages.resize(6)
	s.obstacles.resize(s.armies.size())
	s.armies[0] = 640
	s.freed[1] = 1
	s.prizes[1] = ZonesPrizes.State.TAKEN
	if drawn.strongholds[1].obstacle != null:
		s.obstacles[1] = ZonesObstacles.State.BROKEN
		s.grounds[1] = drawn.strongholds[1].obstacle.grounds[0]
	s.away = PackedInt32Array([2])
	var altar: ZonesAltars.Altar = ZonesAltars.Altar.new()
	altar.at = drawn.strongholds[0].center + Vector2(6.0, 4.0)
	altar.state = ZonesAltars.State.WAITING
	s.altars = [altar]
	s.errands_done.resize(drawn.errands.size())
	for errand: ZonesErrandData in drawn.errands:
		s.errand_spots.append(errand.stops[0] if not errand.stops.is_empty() else errand.at)
	if not drawn.errands.is_empty():
		s.errands_done[0] = 1
		s.call = 1
	var links: Array[Vector4] = []
	for road: Vector4 in drawn.paths:
		if Vector2(road.x, road.y) == drawn.strongholds[1].center or Vector2(road.z, road.w) == drawn.strongholds[1].center:
			links.append(road)
	s.free_roads = links
	s.event = _show_of(drawn, ZonesEventData.Kind.RALLY)
	s.event.at = drawn.middle + Vector2(60.0, 60.0) if rng == null else _anywhere(rng, 36.0)
	_event_hud._show = s.event
	s.event_lines = _event_hud.lines()
	_event_hud._show = null
	s.marcher_centers = PackedVector2Array([drawn.middle + Vector2(-60.0, -20.0), drawn.middle + Vector2(60.0, -130.0), drawn.middle + Vector2(40.0, 30.0)])
	s.marcher_sizes = PackedInt32Array([42, 120, 12])
	s.marcher_kinds = PackedByteArray([ZonesWar.Kind.FUGITIVES, ZonesWar.Kind.COLUMN, ZonesWar.Kind.PATROL])
	s.storm_at = drawn.middle + Vector2(-40.0, 120.0) if rng == null else _anywhere(rng, 6.0)
	s.storm_radius = drawn.storm_radius
	s.storm_strength = 1.0
	s.lair_open = true
	s.boss_life = 0.75
	return s


func _show_of(drawn: ZonesConfig, kind: ZonesEventData.Kind) -> ZonesEvents.Show:
	var show: ZonesEvents.Show = ZonesEvents.Show.new()
	for event: ZonesEventData in drawn.events:
		if event.kind == kind:
			show.event = event
	show.phase = ZonesEvents.Phase.RUNNING
	show.left = 48.0
	show.total = 60.0
	show.count = 7
	show.goal = 20
	show.reward = show.event.reward
	show.side = "a nord-est"
	return show


func _opener(obstacle: ZonesObstacleData) -> MonsterData:
	for monster: MonsterData in (preload("res://data/config/roster.tres")).monsters:
		if obstacle.opens_to(monster):
			return monster
	return null


# --- Foto e filmato -------------------------------------------------------------------------------

func _photos() -> void:
	await _key(KEY_M)
	if OS.get_cmdline_user_args().has("--opening"):
		await _opening_photos()
		return
	if OS.get_cmdline_user_args().has("--hands"):
		await _hand_photos()
		return
	_map.board().opening().hurry()
	if OS.get_cmdline_user_args().has("--mark"):
		await _mark_photos()
		return
	if OS.get_cmdline_user_args().has("--quarters"):
		await _quarter_photos()
		return
	_look("")
	await _photo("1_inizio")
	_fake()
	for pair: Array in [["2_roccaforte", _config.strongholds[0].display_name], ["3_libera", _config.strongholds[1].display_name], ["4_tana", "La tana"], ["5_evento", _map.state().event.event.display_name], ["6_temporale", "Temporale"], ["7_quarto", _config.quarter.display_name if _config.quarter != null else ""], ["8_cimeli", "Cimeli"], ["9_fuggiaschi", "Fuggiaschi"], ["10_quieto", _config.quiet_places()[0].display_name], ["12_ultima", _config.strongholds[-1].display_name]]:
		if _find(pair[1]) != null:
			_look(pair[1])
			await _photo(pair[0])
	for thing: ZonesMapThing in _map.things():
		if thing.look == ZonesMapThing.Look.ERRAND and _config.errands[thing.index].passage != null:
			_map.look_at_thing(thing)
			await _photo("11_passaggio")
			break


# L'apertura, fermata in dodici momenti.
func _opening_photos() -> void:
	var opening: ZonesMapOpening = _map.board().opening()
	_fake()
	# --set=N: con addosso quel set, per gli elmi grossi.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--set="):
			var look: TamerLook = TamerLook.new()
			look.put_all(_tamer_model().wardrobe.own_sets()[int(arg.trim_prefix("--set="))])
			_map.on_look_chosen(look)
			_map.on_class_chosen(preload("res://data/classes/stratega.tres"))
	_map.set_process(false)
	_map._root.modulate.a = 1.0
	for k: int in 12:
		opening._share = k / 11.0
		opening._show()
		_map._board.advance(0.0)
		_map._board.advance(0.0)
		await _photo("a%02d" % k)
	_map.set_process(true)


# La mano, con addosso set diversi e in posti diversi.
func _hand_photos() -> void:
	_fake()
	_map.board().opening().hurry()
	var sets: Array[GearSetData] = _tamer_model().wardrobe.own_sets()
	var spots: Array[Vector2] = [Vector2(960.0, 380.0), Vector2(420.0, 480.0), Vector2(1090.0, 500.0), Vector2(720.0, 260.0), Vector2(700.0, 760.0)]
	# --few: solo i primi tre, per provare in fretta.
	for k: int in 3 if OS.get_cmdline_user_args().has("--few") else sets.size() + 1:
		var look: TamerLook = TamerLook.new()
		if k > 0:
			look.put_all(sets[k - 1])
		_map.on_look_chosen(look)
		_map.on_class_chosen(preload("res://data/classes/stratega.tres"))
		_map.board().point_mouse(spots[k % spots.size()])
		await _photo("m%02d_%s" % [k, "classe" if k == 0 else sets[k - 1].title.to_snake_case()])


func _tamer_model() -> TamerModel:
	return _map._tamer


# Il segno: su un luogo lontano, mentre si stende, su un punto qualunque; poi in partita.
func _mark_photos() -> void:
	_fake()
	_map.board().opening().hurry()
	var far: ZonesMapThing = _farthest()
	_map.look_at_thing(far)
	_mark.on_mark_wanted(far)
	await _photo("k1_luogo")
	_slide(Vector2(300.0, 300.0))
	var empty: Vector2 = _empty_spot() + Vector2(200.0, 60.0)
	_slide(empty)
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.POINT, _map.board().land_under(empty), ""))
	_map.board().book().flag()._laid = 0.55
	await _photo("k2_punto")
	_look(_config.strongholds[0].display_name)
	_mark.on_mark_wanted(_map.looked())
	await _photo("k3_roccaforte")
	_mark.on_mark_wanted(far)
	await _key(KEY_M)
	await _frames(60)
	await _photo("k4_partita")
	_mark.on_mark_wanted(ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.POINT, Vector2(_tamer.global_position.x, _tamer.global_position.z) + Vector2(18.0, -12.0), ""))
	await _photo("k5_partita_vicino")


# I quattro quarti che cambiano, ognuno guardato e no.
func _quarter_photos() -> void:
	var squad: Array[MonsterData] = []
	squad.assign(_map.state().monsters.values())
	for kind: int in 4:
		_draw.only_quarter = kind
		_config = _draw.draw("QUARTO%d" % kind, squad)
		_fake()
		_look("La tana")
		await _photo("q%d_%s" % [kind, _config.quarter.display_name.to_snake_case()])
		_look(_config.quarter.display_name)
		await _photo("q%d_guardato" % kind)


# Mette nella mappa aperta una partita con dentro di tutto.
func _fake() -> void:
	var s: ZonesMapState = _full_state(_config)
	var reveal: ZonesReveal = $Main/ZonesReveal
	reveal._most = 4
	reveal._known = mini(4, ZonesReveal.FOR_ATTACKS)
	s.sight = reveal.sight()
	reveal._most = 0
	reveal._known = mini(0, ZonesReveal.FOR_ATTACKS)
	# La guerra vera ridirebbe le sue bande sopra a queste.
	if _war.marchers_changed.is_connected(_map.on_marchers_changed):
		_war.marchers_changed.disconnect(_map.on_marchers_changed)
	_map._state = s
	_map.on_map_wanted(true)


func _look(called: String) -> void:
	var found: ZonesMapThing = _find(called)
	if found != null:
		_map.look_at_thing(found)


# Il segno, dall'inizio alla fine: un luogo, un punto, via la bandierina, poi in partita fino ad arrivarci.
func _tour() -> void:
	await _start()
	await _wait(1.0)
	await _key(KEY_M)
	await _wait(2.2)
	_mouse_at = Vector2(1000.0, 640.0)
	_slide(_mouse_at - Vector2(100.0, 0.0))
	await _glide(_map.board().spot_of(_farthest()))
	_click(_mouse_at, MOUSE_BUTTON_LEFT)
	await _wait(2.6)
	for thing: ZonesMapThing in [_find("La tana"), _of(ZonesMapThing.Group.ABROAD)[1]]:
		await _glide(_map.board().spot_of(thing))
		_click(_mouse_at, MOUSE_BUTTON_LEFT)
		await _wait(2.0)
	await _glide(_empty_spot())
	_click(_mouse_at, MOUSE_BUTTON_LEFT)
	await _wait(1.8)
	_click(_mouse_at, MOUSE_BUTTON_LEFT)
	await _wait(1.0)
	# Un posto vicino, per arrivarci davvero.
	var goal: Vector2 = Vector2.INF
	for turn: int in 16:
		var land: Vector2 = _map.state().tamer + Vector2.from_angle(-1.2 + turn * TAU / 16.0) * 40.0
		var seen: Vector2 = ZonesMap.CONFIG.spot_of(_config.map_book.ground(land), ZonesMapBoard.FRAME)
		if goal == Vector2.INF and _map.board().thing_at(seen) == null and _map.board().land_under(seen) != Vector2.INF:
			goal = seen
	await _glide(goal)
	_click(_mouse_at, MOUSE_BUTTON_LEFT)
	await _wait(1.6)
	await _key(KEY_ESCAPE)
	await _wait(1.2)
	# Si va dove dice la freccia.
	for k: int in 900:
		if _mark.mark() == null:
			break
		for pair: Array in [[&"move_right", _mark.way().x], [&"move_left", -_mark.way().x], [&"move_down", _mark.way().y], [&"move_up", -_mark.way().y]]:
			if pair[1] > 0.3:
				Input.action_press(pair[0])
			else:
				Input.action_release(pair[0])
		await _frames(1)
	print("ARRIVATO" if _mark.mark() == null else "NON ARRIVATO")
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(action)
	await _wait(1.2)
	get_tree().quit()


func _tour_hands() -> void:
	await _start()
	_fake()
	await _wait(0.5)
	print("TAGLIO %d" % Engine.get_process_frames())
	var looks: Array[TamerLook] = [TamerLook.new()]
	for one: GearSetData in _tamer_model().wardrobe.own_sets():
		looks.append(TamerLook.new())
		looks[-1].put_all(one)
	for k: int in looks.size():
		_map.on_look_chosen(looks[k])
		_map.on_class_chosen(preload("res://data/classes/stratega.tres"))
		await _key(KEY_M)
		await _wait(2.4 if k == 0 else 1.6)
		_mouse_at = Vector2(1000.0, 640.0)
		for n: int in 2:
			var place: StrongholdData = _config.strongholds[(k * 2 + n) % _config.strongholds.size()]
			await _glide(_map.board().spot_of(_find(place.display_name)))
			_click(_mouse_at, MOUSE_BUTTON_LEFT)
			await _wait(0.9)
		await _key(KEY_ESCAPE)
		await _wait(0.6)
	get_tree().quit()


# Il mouse va lì, dolce.
func _glide(to: Vector2) -> void:
	var from: Vector2 = _mouse_at
	for frame: int in 24:
		_mouse_at = from.lerp(to, smoothstep(0.0, 1.0, (frame + 1) / 24.0))
		_slide(_mouse_at)
		await _frames(1)
	await _wait(0.5)


# --- Attrezzi ----------------------------------------------------------------------------------------

# Un punto qualunque della terra dove si può stare, a tanto dal bordo della pagina.
func _anywhere(rng: RandomNumberGenerator, margin: float) -> Vector2:
	var area: Rect2 = _config.map_book.area.grow(-margin)
	var at: Vector2 = Vector2.INF
	while at == Vector2.INF or not _config.map_book.holds(at):
		at = Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
	return at


func _of(group: ZonesMapThing.Group) -> Array[ZonesMapThing]:
	return _map.things().filter(func(thing: ZonesMapThing) -> bool: return thing.group == group)


func _find(called: String) -> ZonesMapThing:
	for thing: ZonesMapThing in _map.things():
		if thing.title == called:
			return thing
	return null


func _told(things: Array[ZonesMapThing], called: String) -> String:
	for thing: ZonesMapThing in things:
		if thing.title == called:
			return thing.told()
	return ""


func _sheet_click(which: int) -> void:
	var button: Rect2 = _map.buttons()[0 if which == 1 else -1][0]
	_click(button.get_center(), MOUSE_BUTTON_LEFT)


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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _photo(called: String) -> void:
	await _frames(50)
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, called])
	RenderingServer.render_loop_enabled = false


func _check(good: bool, what: String, more: Variant = "") -> void:
	_checks += 1
	if not good:
		_failed += 1
	print("%s %s%s" % ["[ok]" if good else "[NO]", what, "" if (good and str(more).length() > 90) or str(more).is_empty() else ": " + str(more)])
