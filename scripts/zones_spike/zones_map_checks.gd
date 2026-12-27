extends Node
## La prova della mappa (passo I3 dell'interfaccia), nella brughiera vera e coi tasti veri.
## Scena: scenes/tests/test_zones_map.tscn. Si lancia con --headless --fixed-fps 60; dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto); --only=shots soltanto le foto;
##                      --quarters invece i quattro quarti che cambiano
##   --codes=N          su quante partite controllare i nomi (di norma 150)
##   --class=0|1|2      Specialista, Stratega, Cacciatore
##   --tour             il giro della mappa, da registrare con --write-movie <file>.avi --fixed-fps 30

const EXPECTED: int = 56
const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]

@onready var _tamer: Tamer = $Main/Tamer
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _pause: PauseMenu = $Main/PauseMenu
@onready var _map: ZonesMap = $Main/ZonesMap
@onready var _hud: Hud = $Main/Hud
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _event_hud: ZonesEventHud = $Main/ZonesEventHud

var _shots: String = ""
var _class: int = 1
var _codes: int = 150
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
var _config: ZonesConfig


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
		elif arg.begins_with("--class="):
			_class = int(arg.trim_prefix("--class="))
	if asked.has("--tour"):
		_tour.call_deferred()
	elif asked.has("--quit-at-end"):
		_run.call_deferred()


func _run() -> void:
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa
	await _start()
	if not OS.get_cmdline_user_args().has("--only=shots"):
		await _open_and_close()
		await _keys()
		await _mouse()
		_facts()
		_boss()
		_names()
		await _book()
		_check(_checks == EXPECTED - 1, "i controlli sono tutti", "%d su %d" % [_checks + 1, EXPECTED])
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
	_check(told.contains("Rompi %s con %s" % [place.obstacle.named, place.obstacle.keys()]), "l'ostacolo e chi lo rompe")
	s.monsters = {0: _opener(place.obstacle)}
	_check(_told(ZonesMapFacts.all(s), place.display_name).contains("%s può" % s.monsters[0].name_at(0)), "e chi della squadra ci riesce, per nome", _told(ZonesMapFacts.all(s), place.display_name))
	s.down = {0: true}
	_check(_told(ZonesMapFacts.all(s), place.display_name).contains("Nessuno dei tuoi può"), "non chi è a terra")
	s.down = {}
	_check(told.contains(place.trick.hint) and told.contains("altare ti aspetta"), "la sua cosa speciale e l'altare", told)
	_check(not _told(things, _config.strongholds[1].display_name).contains("altare"), "ma non l'altare di un altro luogo")
	told = _told(things, _config.strongholds[1].display_name)
	_check(told.contains("Libera") and told.contains("Premio già preso"), "di una libera: che è libera e il premio preso", told)
	_check(told.contains("%d%%" % roundi(_config.strongholds[1].obstacle.life_lost * 100.0)) and not told.contains("Rompi"), "e l'arena cambiata, senza ostacolo", told)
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
	_check(told.contains(_config.quarter.display_name) and told.contains(_config.quarter.hint) and told.contains(_config.quarter.side()), "il quarto che cambia: dov'è e la sua regola")


# Del boss solo quello che si sa.
func _boss() -> void:
	var s: ZonesMapState = _full_state(_config)
	var reveal: ZonesReveal = $Main/ZonesReveal
	s.sight = reveal.sight()
	s.lair_open = false
	var told: String = _told(ZonesMapFacts.all(s), "La tana")
	_check(told.contains("non si sa ancora") and told.contains(s.sight.next) and not told.contains(_config.boss.title_inside()) and told.contains("Chiusa: libera"), "della tana all'inizio: che è chiusa e che non si sa chi c'è", told)
	reveal._most = 5
	s.sight = reveal.sight()
	s.lair_open = true
	s.boss_life = 0.9
	told = _told(ZonesMapFacts.all(s), "La tana")
	var boss: BossData = _config.boss
	_check(told.contains(boss.title_inside()) and told.contains("%d di vita" % roundi(boss.max_hp * 0.9)) and told.contains("debole a") and told.contains("Squilibrio già preso") and told.contains(boss.attack_list()[0].display_name) and told.contains(boss.special.display_name), "con tutto svelato: chi è, vita, debolezze, Squilibrio, attacchi", told)
	reveal._most = 0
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
	# I quattro quarti, ognuno coi suoi pezzi, mai sopra un luogo.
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
			if not drawn.quarter.has(spot) or drawn.places.any(func(place: StrongholdData) -> bool: return spot.distance_to(place.center) < ZonesMapBook.BOOK.radii[place.landmark] * ZonesMapBook.BOOK.unit):
				wrong += 1
	_draw.only_quarter = -1
	_check(wrong == 0, "ginestra, fuoco, acqua e rovi stanno nel loro quarto, mai sopra un luogo", told)
	print("     ", ", ".join(told))
	_map.on_map_wanted(true)
	await _key(KEY_M)
	await _frames(30)
	_check(not book.is_running() and not get_viewport().disable_3d, "chiusa, torna tutto com'era")
	_check(_time.sim_speed == 1.0 and _hud.visible, "e si gioca")


# I nomi non si coprono mai, su tante partite.
func _names() -> void:
	var squad: Array[MonsterData] = []
	squad.assign(_map.state().monsters.values())
	var crossed: PackedStringArray = PackedStringArray()
	var outside: PackedStringArray = PackedStringArray()
	var hidden: PackedStringArray = PackedStringArray()
	var all: int = 0
	var board: ZonesMapBoard = _map.board()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for n: int in _codes:
		var drawn: ZonesConfig = _draw.draw("NOMI%d" % n, squad)
		var s: ZonesMapState = _full_state(drawn, rng)
		board.open(s, ZonesMapFacts.all(s))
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
	_check(hidden.is_empty(), "e nessun luogo ha il nome sopra la miniatura di un altro", "%d su %d: %s" % [hidden.size(), all, hidden.slice(0, 6)])


# Una partita con dentro di tutto.
func _full_state(drawn: ZonesConfig, rng: RandomNumberGenerator = null) -> ZonesMapState:
	var s: ZonesMapState = ZonesMapState.new()
	s.on_run_drawn(drawn)
	s.tamer = drawn.start if rng == null else Vector2(rng.randf_range(-220.0, 220.0), rng.randf_range(-220.0, 220.0))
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
	s.event.at = Vector2(60.0, 60.0) if rng == null else Vector2(rng.randf_range(-200.0, 200.0), rng.randf_range(-200.0, 200.0))
	_event_hud._show = s.event
	s.event_lines = _event_hud.lines()
	_event_hud._show = null
	s.marcher_centers = PackedVector2Array([Vector2(-60.0, -20.0), Vector2(60.0, -130.0), Vector2(40.0, 30.0)])
	s.marcher_sizes = PackedInt32Array([42, 120, 12])
	s.marcher_kinds = PackedByteArray([ZonesWar.Kind.FUGITIVES, ZonesWar.Kind.COLUMN, ZonesWar.Kind.PATROL])
	s.storm_at = Vector2(-40.0, 120.0) if rng == null else Vector2(rng.randf_range(-230.0, 230.0), rng.randf_range(-230.0, 230.0))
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
	if OS.get_cmdline_user_args().has("--quarters"):
		await _quarter_photos()
		return
	_look("")
	await _photo("1_inizio")
	_fake()
	for pair: Array in [["2_roccaforte", _config.strongholds[0].display_name], ["3_libera", _config.strongholds[1].display_name], ["4_tana", "La tana"], ["5_evento", _map.state().event.event.display_name], ["6_temporale", "Temporale"], ["7_quarto", _config.quarter.display_name], ["8_cimeli", "Cimeli"], ["9_fuggiaschi", "Fuggiaschi"], ["10_quieto", _config.quiet_places()[0].display_name]]:
		_look(pair[1])
		await _photo(pair[0])
	for thing: ZonesMapThing in _map.things():
		if thing.look == ZonesMapThing.Look.ERRAND and _config.errands[thing.index].passage != null:
			_map.look_at_thing(thing)
			await _photo("11_passaggio")
			break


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
	s.sight = reveal.sight()
	reveal._most = 0
	# La guerra vera ridirebbe le sue bande sopra a queste.
	if _war.marchers_changed.is_connected(_map.on_marchers_changed):
		_war.marchers_changed.disconnect(_map.on_marchers_changed)
	_map._state = s
	_map.on_map_wanted(true)


func _look(called: String) -> void:
	var found: ZonesMapThing = _find(called)
	if found != null:
		_map.look_at_thing(found)


func _tour() -> void:
	await _start()
	await _wait(1.0)
	await _key(KEY_M)
	await _wait(1.6)
	for code: Key in [KEY_D, KEY_S, KEY_A, KEY_W, KEY_W]:
		await _key(code)
		await _wait(0.9)
	_fake()
	await _wait(2.0)
	for code: Key in [KEY_D, KEY_S, KEY_TAB, KEY_D, KEY_S, KEY_TAB]:
		await _key(code)
		await _wait(1.3)
	await _key(KEY_ESCAPE)
	await _wait(1.0)
	get_tree().quit()


# --- Attrezzi ----------------------------------------------------------------------------------------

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
