class_name ZonesChecks
extends Node
## I controlli della prova sulla brughiera (docs/PIANO_ZONE.md). Si lancia
## da scenes/tests/test_zones_checks.tscn, con --headless --fixed-fps 60 e, dopo --:
## --only=ground|ride|war|guard|draw|prize|growth|lair|giant (senza: tutti), --quit-at-end;
## --only=places a parte, perché vuole altre roccaforti: gli altri gruppi giocano sempre
## con Cerchio, Quercia e Fonte;
## --only=tricks le cose speciali dei luoghi, e --only=tricks_new quelle che vogliono i nuovi;
## --only=altars gli altari dei cimeli;
## --only=errands le quattro attività (negli altri gruppi non ci sono);
## --only=trip è il viaggio fino al duello e ritorno (ZonesTrip). Con uno schermo,
## --only=shots --shots=<cartella> --part=0..117 salva le schermate da guardare;
## --only=boss chi c'è nella tana e come le roccaforti lo svelano.
## --boss=<nome> mette un altro boss (un file di data/bosses/) nella tana.

const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const EXPECTED: Dictionary[String, int] = {"ground": 9, "ride": 13, "war": 12, "guard": 18, "draw": 13, "prize": 22, "growth": 8, "lair": 20, "giant": 37, "blows": 21, "surface": 22, "places": 12, "tricks": 22, "tricks_new": 9, "errands": 44, "relics": 48, "altars": 35, "events": 27, "events_hunt": 25, "events_charge": 25, "events_trader": 17, "events_gusher": 11, "events_thieves": 22, "events_assault": 17, "events_moon": 20, "events_storm": 17, "events_fog": 20, "events_rare": 27, "events_colossus": 28, "events_muster": 26, "events_war": 39, "events_scenes": 15, "events_visit": 0, "events_wisps": 22, "events_star": 15, "events_dare": 24, "events_night": 29, "events_awake": 23, "storm": 29, "obstacles": 44, "passages": 39, "day": 13, "gaits": 20, "road": 17, "quarter_bloom": 13, "quarter_fire": 14, "quarter_flood": 7, "quarter_infested": 10, "rush": 0, "boss": 15, "shots": 0, "body": 24, "film": 0, "entrance": 25, "entrance_skip": 10, "entrance_own": 22, "fall": 17, "fall_skip": 6, "rise": 20}
## Le roccaforti delle prove: posti nell'elenco dei luoghi.
## I gruppi che vogliono i cinque luoghi nuovi: si lanciano a parte, uno alla volta.
const APART: PackedStringArray = ["shots", "film", "rise", "boss", "blows", "body", "surface", "entrance", "entrance_skip", "entrance_own", "fall", "fall_skip", "places", "tricks_new", "errands", "relics", "altars", "events", "events_hunt", "events_charge", "events_trader", "events_gusher", "events_thieves", "events_assault", "events_moon", "events_storm", "events_fog", "events_rare", "events_colossus", "events_muster", "events_war", "events_scenes", "events_visit", "events_wisps", "events_star", "events_dare", "events_night", "events_awake", "storm", "obstacles", "passages", "day", "gaits", "road", "quarter_bloom", "quarter_fire", "quarter_flood", "quarter_infested", "rush"]
const OLD_PLACES: PackedInt32Array = [0, 1, 2]
const NEW_PLACES: PackedInt32Array = [3, 4, 5, 6, 7]
const MAX_SLOPE: float = 30.0
const MAX_STEP: float = 1.5

@onready var _game: Node = $Main
@onready var _tamer: Tamer = $Main/Tamer
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _horde: ZonesHorde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _guard: ZonesGuard = $Main/ZonesGuard
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _hud: ZonesHud = $Main/ZonesHud
@onready var _moor: ZonesMoor = $Main/Moor
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _prizes: ZonesPrizes = $Main/ZonesPrizes
@onready var _screen: ZonesPrizeScreen = $Main/ZonesPrizeScreen
@onready var _lair: ZonesLair = $Main/ZonesLair
@onready var _lair_screen: ZonesLairScreen = $Main/ZonesLairScreen
@onready var _tricks: ZonesTricks = $Main/ZonesTricks
@onready var _giant: ZonesGiant = $Main/ZonesGiant
@onready var _giant_view: ZonesGiantView = $Main/ZonesGiantView
@onready var _giant_hud: ZonesGiantHud = $Main/ZonesGiantHud
@onready var _errands: ZonesErrands = $Main/ZonesErrands
@onready var _errand_hud: ZonesErrandHud = $Main/ZonesErrandHud
@onready var _pack: ZonesPack = $Main/Summons
@onready var _trick_view: ZonesTrickView = $Main/ZonesTrickView
@onready var _run_system: RunSystem = $Main/RunSystem
@onready var _gate: DuelGate = $Main/DuelGate
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _evolution: EvolutionSystem = $Main/EvolutionSystem
@onready var _moves: MovesSystem = $Main/MovesSystem
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _relics: ZonesRelics = $Main/ZonesRelics
@onready var _altars: ZonesAltars = $Main/ZonesAltars
@onready var _altar_view: ZonesAltarView = $Main/ZonesAltarView
@onready var _relic_screen: ZonesRelicScreen = $Main/ZonesRelicScreen
@onready var _map: ZonesMap = $Main/ZonesMap
@onready var _branch: ZonesBranch = $Main/ZonesBranch
@onready var _events: ZonesEvents = $Main/ZonesEvents
@onready var _event_hud: ZonesEventHud = $Main/ZonesEventHud
@onready var _event_view: ZonesEventView = $Main/ZonesEventView
@onready var _obstacles: ZonesObstacles = $Main/ZonesObstacles
@onready var _passages: ZonesPassages = $Main/ZonesPassages
@onready var _passage_hud: ZonesPassageHud = $Main/ZonesPassageHud
@onready var _passage_view: ZonesPassageView = $Main/ZonesPassageView
@onready var _obstacle_view: ZonesObstacleView = $Main/ZonesObstacleView
@onready var _obstacle_hud: ZonesObstacleHud = $Main/ZonesObstacleHud
@onready var _loot_view: ZonesLootView = $Main/ZonesLootView
@onready var _shield_view: ZonesShieldView = $Main/ZonesShieldView
@onready var _trail_view: ZonesTrailView = $Main/ZonesTrailView
@onready var _storm: ZonesStorm = $Main/ZonesStorm
@onready var _storm_view: ZonesStormView = $Main/ZonesStormView
@onready var _day: ZonesDay = $Main/ZonesDay
@onready var _quarter: ZonesQuarter = $Main/ZonesQuarter
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _pact_screen: PactScreen = $Main/PactScreen
@onready var _evolution_screen: EvolutionScreen = $Main/EvolutionScreen
@onready var _all_out: AllOutSystem = $Main/AllOutSystem
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _monster_bars: MonsterBars = $Main/MonsterBars
@onready var _entrance: ZonesEntrance = $Main/ZonesEntrance
@onready var _entrance_view: ZonesEntranceView = $Main/ZonesEntranceView
@onready var _config: ZonesConfig = _war.config
# Quante ne vuole il boss che si fa vivo: dipende da quale.
var _visit_wanted: int = 0

var _only: String = ""
var _shots: String = ""
var _part: int = 0
var _checks: int = 0
var _failures: int = 0
var _heard: Array = []
# Gli errori di tutto il lancio, di script e del motore: non fermano la scena, quindi si contano.
var _errors: ScriptErrors = ScriptErrors.new()


# Qui si parla d'altro: la squadra si sceglie intera, coi soliti tasti. Prima che la
# schermata si prepari.
func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	# I premi girati accanto alla loro luce hanno la loro prova (test_prize_film.tscn).
	($Main/CardScene as CardScene).prize_config = null
	# La notte scorsa di chi gioca non si tocca: un file di prova, e dentro qualcuno solo per chi ne parla.
	LastNightSandbox.enter()
	if OS.get_cmdline_user_args().has("--only=events_night") or OS.get_cmdline_user_args().has("--part=135"):
		_lose_last_night()
	# La scena dell'evoluzione ha la sua prova (test_evolution_scene.tscn).
	($Main/EvolutionScene as EvolutionScene).plays = false
	# E nella tana c'è sempre Rampasso, o quello di --boss= (lo legge ZonesDraw).
	($Main/ZonesDraw as ZonesDraw).only_boss = preload("res://data/bosses/rampasso.tres")
	if OS.get_cmdline_user_args().has("--only=entrance_own"):
		($Main/ZonesDraw as ZonesDraw).only_boss = load("res://data/bosses/padrone.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--part="):
			_part = int(arg.trim_prefix("--part="))
	if _only == "trip":
		get_tree().root.add_child.call_deferred(ZonesTrip.new())
		return
	_run.call_deferred()


func _run() -> void:
	# Il domatore non muore e nessuno prende esperienza: niente ferma la prova.
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	_draw.code = "PROVA2"
	_draw.only_places = NEW_PLACES if _only in ["places", "tricks_new"] or (_only == "shots" and (_part >= 13 and _part < 24 or _part >= 29 and _part < 37 or _part >= 53 and _part < 56)) else OLD_PLACES
	if _only == "shots" and _part >= 112:
		_draw.only_places = PackedInt32Array([0, 1, 2, 4, 5])
	_draw.with_events = _only == "altars" or _only.begins_with("events") or _only == "rush" or (_only == "shots" and (_part >= 46 and _part < 50 or _part >= 56 and _part < 84 or _part >= 118))
	_draw.with_visit = _only == "events_visit" or (_only == "shots" and _part >= 128 and _part < 131)
	_draw.with_storm = _only in ["storm", "events_storm"] or (_only == "shots" and _part >= 61 and _part < 65)
	_draw.with_obstacles = _only in ["altars", "obstacles"] or (_only == "shots" and (_part >= 50 and _part < 56 or _part >= 84 and _part < 90))
	if _only == "shots" and _draw.with_obstacles:
		_draw.config.obstacle_kinds = [_draw.config.obstacle_kinds[_shot_kind()]]
	_draw.with_errands = (_only == "shots" and _part >= 112) or _only in ["altars", "boss", "errands", "passages", "road", "events", "events_charge", "rush"] or (_only == "shots" and _part == 102) or (_only == "shots" and _part >= 46 and _part < 50) or (_only == "shots" and _part >= 37 and _part < 44)
	_draw.with_quarter = _only.begins_with("quarter") or (_only == "shots" and _part >= 80 and _part < 84)
	if _draw.with_quarter:
		_draw.only_area = 3
		_draw.only_quarter = _part - 80 if _only == "shots" else ["quarter_bloom", "quarter_fire", "quarter_flood", "quarter_infested"].find(_only)
		_draw.with_errands = _only == "quarter_infested" or _part == 83
	_draw.with_relics = _only in ["altars", "relics", "events_hunt", "events_trader", "events_thieves", "storm"] or (_only == "shots" and (_part >= 44 and _part < 46 or _part >= 56 and _part < 84 or _part >= 115))
	if _only == "passages" or (_only == "shots" and _part >= 90 and _part < 93):
		_draw.with_errands = true
		_draw.only_passage = 1 if _only == "passages" else (_part - 90) % 3
	# La scena dell'ingresso dura: chi parla d'altro la salta.
	_entrance.plays = _only in ["entrance", "entrance_skip", "entrance_own", "fall", "fall_skip", "rise", "film"] and not OS.get_cmdline_user_args().has("--no-entrance")
	($Main/ZonesEventScene as ZonesEventScene).plays = _only == "events_scenes" or (_only == "shots" and _part >= 118 and _part < 124 or _part in [128, 135])
	# La soglia ha la sua prova (test_lair_threshold): qui la conferma si apre sul gioco.
	($Main/ZonesThreshold as ZonesThreshold).plays = false
	# La scena di luce dell'evoluzione la guarda test_evolution_scene.
	($Main/EvolutionScene as EvolutionScene).plays = false
	# Con lo schermo finto disegnare è lento: si disegna solo quando si fotografa (_still).
	if _only == "shots" and (_part >= 61 or (_part >= 24 and _part <= 30)):
		RenderingServer.render_loop_enabled = false
	await _frames(5)
	for code: Key in _look_keys():
		await _key(code)
	await SquadKeys.play(self, _squad_keys())
	await _frames(5)
	_config = _war.config
	# --hour=0|1|2: la luce di quell'ora, per qualunque foto.
	var hour: int = int(_option("--hour=", 0.0))
	if hour > 0:
		_day._ahead = _config.hours[hour].from + _config.hour_seconds
	var wanted: int = 0
	for group: String in EXPECTED:
		if _only == group or (_only.is_empty() and not group in APART):
			wanted += EXPECTED[group]
			await call("_%s_checks" % group)
			wanted += _visit_wanted
	if _checks != wanted:
		_check("i controlli sono tutti", false, "%d su %d" % [_checks, wanted])
	# Uno in più in ogni lancio, oltre a quelli del gruppo.
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("PROVA BRUGHIERA: %d controlli, %d sbagliati" % [_checks, _failures])
	LastNightSandbox.leave()
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _failures > 0 else 0)


# --look=N: prima, dal guardaroba, l'N-esimo set.
func _look_keys() -> Array[Key]:
	var keys: Array[Key] = []
	var look: int = int(_option("--look=", 0.0))
	if look > 0:
		keys.resize(look)
		keys.fill(KEY_D)
		keys.push_front(KEY_G)
		keys.append(KEY_ENTER)
	return keys


# --class=0|1|2: un'altra classe (due mostri, tre, quattro). Di norma lo Specialista.
func _squad_keys() -> Array[Key]:
	match int(_option("--class=", 1.0)):
		0:
			return [KEY_C, KEY_1, KEY_2, KEY_ENTER, KEY_ENTER, KEY_ENTER]
		2:
			return [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]
	return START_KEYS


# --- La terra ---------------------------------------------------------------------------

func _ground_checks() -> void:
	var terrain: TerrainData = _tamer.terrain
	var arena: ArenaConfig = _tamer.arena
	var without: PackedStringArray = PackedStringArray()
	for node: Node in _game.get_children():
		if (&"terrain" in node and node.get(&"terrain") != terrain) or (&"arena" in node and node.get(&"arena") != arena):
			without.append(node.name)
	_check("tutti i sistemi hanno la brughiera e la sua misura", without.is_empty(), ", ".join(without))
	_check("il rilievo copre tutta la mappa, da 480", arena.size == 480.0 and terrain.size >= arena.size, "%s" % terrain.size)
	var steep: float = 0.0
	var side: int = int(arena.size)
	for z: int in range(-side / 2, side / 2, 2):
		for x: int in range(-side / 2, side / 2, 2):
			var at: Vector2 = Vector2(x, z)
			var here: float = terrain.height_at(at)
			steep = maxf(steep, maxf(absf(terrain.height_at(at + Vector2.RIGHT) - here), absf(terrain.height_at(at + Vector2.DOWN) - here)))
	_check("nessun pendio oltre 30 gradi", rad_to_deg(atan(steep)) <= MAX_SLOPE, "%.1f" % rad_to_deg(atan(steep)))
	var worst: float = 0.0
	for place: StrongholdData in _config.places:
		if place.landmark != StrongholdData.Landmark.RIDGE:
			for n: int in 400:
				worst = maxf(worst, absf(terrain.height_at(place.center + place.spread(n * 2.4, n / 400.0))))
	_check("i luoghi sono quasi in piano, tranne la Cresta", worst <= MAX_STEP and terrain.height_at(_config.places[4].center) > 2.0, "%.2f" % worst)
	_check("tre roccaforti con eserciti da 600, 700 e 800", _war.army(0) == 600 and _war.army(1) == 700 and _war.army(2) == 800)
	_check("dura 20 minuti", $Main/RunSystem.wave.duration_seconds == 1200.0)
	var apart: float = 1000.0
	for a: int in 3:
		apart = minf(apart, _config.strongholds[a].center.distance_to(_config.lair))
		for b: int in a:
			apart = minf(apart, _config.strongholds[a].center.distance_to(_config.strongholds[b].center))
	_check("i luoghi non si toccano", apart > 80.0, "%.0f" % apart)
	_check("si parte dal punto sorteggiato, lontani dai nemici", _at().distance_to(_config.start) < 1.0 and _horde._count == 0, "%d nemici" % _horde._count)
	await _put(Vector2(300.0, 0.0))
	await _walk(Vector2.RIGHT, 20)
	_check("dal bordo non si esce", _at().x <= 240.0, "%.1f" % _at().x)


# --- La sella ---------------------------------------------------------------------------

func _ride_checks() -> void:
	var refused: Array[String] = []
	_ride.refused.connect(func(why: String) -> void: refused.append(why))
	await _put(Vector2(60.0, 60.0))
	var foot: float = await _speed(Vector2.RIGHT, 20)
	_check("a piedi va a 6", absf(foot - 6.0) < 0.2, "%.2f" % foot)
	await _mount(KEY_1)
	var first: int = _ride.mounted()
	_check("1 fa salire sul primo mostro", first == 0 and _tamer.seat_height() > 0.2, "dorso a %.2f" % _tamer.seat_height())
	var start: float = await _speed(Vector2.LEFT, 6)
	await _walk(Vector2.LEFT, int(_config.momentum_seconds * 60.0) + 10)
	var full: float = await _speed(Vector2.LEFT, 20)
	_check("parte da 8 e arriva a 12", absf(start - 8.0) < 0.4 and absf(full - 12.0) < 0.2 and _ride.momentum() >= 1.0, "%.2f, %.2f" % [start, full])
	var beast: Vector2 = _squad._world_positions[first]
	_check("il mostro sta sotto al domatore", beast.distance_to(_at()) < 0.3, "%.2f" % beast.distance_to(_at()))
	# Chi sta davanti vola via, ed è contato come colpito dal mostro.
	var hit: Array[int] = [0]
	_horde.trampled.connect(func(count: int, _center: Vector2) -> void: hit[0] += count)
	_disarm()
	_horde.on_band_wanted(50, _at() + Vector2(-7.0, 0.0), _crowd(8, 1.2), null, 0.0, 0.0)
	await _walk(Vector2.LEFT, 50)
	_check("a slancio pieno travolge chi ha davanti", hit[0] >= 6, "%d su 8" % hit[0])
	await _frames(15)
	_check("fermandosi lo slancio finisce", _ride.momentum() == 0.0)
	await _mount(KEY_2)
	_check("2 cambia mostro", _ride.mounted() == 1)
	await _mount(KEY_2)
	_check("lo stesso tasto fa scendere", _ride.mounted() == -1 and _tamer.seat_height() == 0.0 and absf(await _speed(Vector2.UP, 10) - 6.0) < 0.3)
	# La carica d'ingresso: si arriva al galoppo da est del Cerchio.
	var place: StrongholdData = _config.strongholds[0]
	await _put(place.center + Vector2(place.radius + 42.0, 0.0))
	await _mount(KEY_1)
	hit[0] = 0
	await _walk(Vector2.LEFT, 185)
	var before: int = hit[0]
	for k: int in 120:
		if _ride.mounted() < 0:
			break
		await _walk(Vector2.LEFT, 1)
	await _frames(2)
	_check("entrando si scende, e la carica stende chi aspettava", _ride.mounted() == -1 and hit[0] - before >= 5, "%d travolti" % (hit[0] - before))
	refused.clear()
	await _mount(KEY_1)
	_check("in terra nemica non si sale", _ride.mounted() == -1 and refused.size() == 1, ", ".join(refused))
	# Nel Focus i tasti 1-4 servono ad altro.
	await _put(Vector2(60.0, 60.0))
	_ride.on_choosing_changed(true)
	await _mount(KEY_1)
	_ride.on_choosing_changed(false)
	_check("mentre si sceglie i tasti non fanno salire", _ride.mounted() == -1)
	# Un gruppo arriva in una roccaforte in cui non si è mai stati (la Fonte).
	var spring: StrongholdData = _config.strongholds[2]
	await _put(spring.center + Vector2(spring.radius + _config.wake_distance + 4.0, 0.0))
	_horde.on_band_wanted(60, spring.center + Vector2(20.0, 0.0), _crowd(8, 3.0), null, 0.0, 0.0)
	_horde.on_band_merged(60, 2)
	await _frames(5)
	var astray: int = 0
	for i: int in _horde._count:
		if _horde._band[i] == 2 and (_horde._guides[i].distance_to(spring.center) > spring.radius or _horde._guided[i] == 0):
			astray += 1
	_check("chi arriva in un luogo mai visto si schiera lì", _horde.band_alive(2) == 8 and astray == 0, "%d fuori posto" % astray)
	# Uno è negli artigli del pipistrello mentre la sua banda arriva: torna giù in quella nuova.
	_horde.on_band_wanted(61, spring.center + Vector2(-20.0, 0.0), _crowd(1, 0.5), null, 0.0, 0.0)
	_horde._prey.grab(0, _horde._pos[_horde._count - 1], 60.0, false)
	await _frames(3)
	var held: int = _horde._prey.count_of(0)
	_horde.on_band_merged(61, 2)
	_horde._prey.let_go(0)
	await _frames(40)
	_check("una preda che torna giù ritrova la banda in cui la sua è finita", held == 1 and _horde.band_alive(61) == 0 and _horde.band_alive(2) == 9, "%d prese, %d nella vecchia, %d nella nuova" % [held, _horde.band_alive(61), _horde.band_alive(2)])


# --- Gli eserciti --------------------------------------------------------------------------

func _war_checks() -> void:
	var kills: Array[int] = [0]
	_horde.band_lost.connect(func(_band: int, amount: int) -> void: kills[0] += amount)
	_disarm()
	var oak: StrongholdData = _config.strongholds[1]
	await _put(oak.center + Vector2(0.0, oak.radius + 18.0))
	await _frames(60)
	_check("avvicinandosi l'esercito si schiera, ma solo una parte", _war.in_field(1) == oak.field and _war.army(1) == 700, "%d in campo, %d in tutto" % [_war.in_field(1), _war.army(1)])
	await _frames(60)
	var out: float = 0.0
	for i: int in _horde._count:
		if _horde._band[i] == 1:
			out = maxf(out, _horde._pos[i].distance_to(oak.center))
	_check("finché non si entra tengono il posto", out < oak.radius + 3.0, "il più lontano a %.1f" % out)
	kills[0] = 0
	_horde.on_trample_requested(oak.center + Vector2(0.0, 18.0), Vector2.UP, 6.0, 1000.0, 0)
	await _frames(4)
	_check("ogni battuto scala il numero", kills[0] > 5 and _war.army(1) == 700 - kills[0], "%d battuti, ne restano %d" % [kills[0], _war.army(1)])
	await _frames(150)
	_check("i posti vuoti si riempiono", _war.in_field(1) == oak.field, "%d in campo" % _war.in_field(1))
	await _put(oak.center + Vector2(0.0, oak.radius - 4.0))
	await _frames(240)
	var close: int = 0
	for i: int in _horde._count:
		if _horde._pos[i].distance_to(_at()) < 14.0:
			close += 1
	_check("entrati, attaccano", close > 60, "%d vicini" % close)
	_check("le pattuglie rientrano a difendere", _patrols(1) == 0 and _patrols(0) == _config.patrols_per_stronghold)
	_check("i conti tornano", _war._alive() == _living() and _horde.band_alive(1) == _war.in_field(1), "%d contati, %d vivi" % [_war._alive(), _living()])
	var kept: int = _war.army(1)
	kills[0] = 0
	await _put(Vector2(0.0, 0.0))
	await _frames(20)
	_check("lontani spariscono, e tornano nel numero senza contare", _war.in_field(1) == 0 and _war.army(1) == kept and kills[0] == 0 and _living() == 0, "%d" % _war.army(1))
	# Una pattuglia: compare intera, e battuta scala l'esercito di casa.
	var patrol: ZonesWar.March = _war.marches()[0]
	await _put(patrol.center + Vector2(30.0, 0.0) * signf(-patrol.center.x))
	await _frames(10)
	kills[0] = 0
	var home: int = _war.army(patrol.place)
	_horde.on_trample_requested(patrol.center, Vector2.UP, 9.0, 1000.0, 0)
	await _frames(4)
	_check("una pattuglia è parte dell'esercito", kills[0] == _config.patrol_size and _war.army(patrol.place) == home - kills[0], "%d battuti" % kills[0])
	# Una colonna parte dalla tana e arriva.
	await _put(Vector2(200.0, 200.0))
	_war.debug_send_column()
	var column: ZonesWar.March = _war.marches()[-1]
	var target: int = column.place
	var had: int = _war.army(target)
	_check("una colonna di 150 parte dalla tana", column.is_column and column.size == 150 and column.center == _config.lair)
	for n: int in 200:
		_war._march(1.0)
	_check("e rinforza la roccaforte più vicina", _war.army(target) == had + 150, "%d" % _war.army(target))
	# Il caso peggiore: la Fonte (260) con pattuglie e una colonna addosso.
	var spring: StrongholdData = _config.strongholds[2]
	_war.debug_send_column()
	for march: ZonesWar.March in _war.marches():
		march.center = spring.center + Vector2(spring.radius + 20.0, 10.0)
	await _put(spring.center + Vector2(spring.radius + 24.0, 0.0))
	await _frames(90)
	_check("mai più di 300 vivi", _living() > 250 and _living() <= _config.max_alive, "%d" % _living())


# --- Il guardiano e i fuggiaschi ---------------------------------------------------------------

func _guard_checks() -> void:
	var freed: Array[int] = []
	var stopped: Array[int] = []
	var alarms: Array[int] = []
	var kills: Array[int] = [0]
	_war.stronghold_freed.connect(func(index: int) -> void: freed.append(index))
	_war.fugitives_stopped.connect(func(target: int) -> void: stopped.append(target))
	_war.alarm_raised.connect(func(target: int, _amount: int) -> void: alarms.append(target))
	_horde.band_lost.connect(func(_band: int, amount: int) -> void: kills[0] += amount)
	_disarm()
	var stones: StrongholdData = _config.strongholds[0]
	# Sotto il 20%, ma da fuori: non esce.
	_war.debug_set_army(0, 110)
	await _put(stones.center + Vector2(0.0, stones.radius + 12.0))
	await _frames(200)
	_check("finché non si entra il guardiano non esce", _guard.state_of(0) == ZonesGuard.State.HOLDING)
	await _put(stones.center + Vector2(0.0, stones.radius - 5.0))
	await _frames(10)
	_check("al 20%, entrati, viene annunciato", _guard.state_of(0) == ZonesGuard.State.COMING and _hud.news() == "Esce il guardiano!", _hud.news())
	await _frames(int(_config.guardian_seconds * 60.0) + 5)
	var who: int = _guardian()
	_check("nasce in mezzo, dell'elemento del luogo, con 300 di vita", who >= 0 and _horde._pos[who].distance_to(stones.center) < 4.0 and _horde.enemy_types[_horde._type[who]].types[0] == stones.element and _horde._hp[who] == 300.0)
	# Chi si batte adesso: ne restano sempre abbastanza da scappare.
	for n: int in 8:
		_horde.on_trample_requested(stones.center, Vector2.UP, 60.0, 1000.0, 0)
		await _frames(30)
	_check("i superstiti non scendono in campo: 24 per ogni altra roccaforte", _war.army(0) == 48 and freed.is_empty(), "%d" % _war.army(0))
	_war.debug_set_army(0, 80)
	await _frames(60)
	# Si esce: il guardiano torna in mezzo e tiene la sua vita.
	_wound(200.0)
	await _put(stones.center + Vector2(0.0, stones.radius + 20.0))
	await _frames(300)
	_check("se si esce torna in mezzo, ferito com'era", _guardian() >= 0 and _horde._pos[_guardian()].distance_to(stones.center) < 6.0 and _horde._hp[_guardian()] <= 100.0, "a %.1f dal centro" % _horde._pos[_guardian()].distance_to(stones.center))
	await _put(stones.center + Vector2(0.0, 12.0))
	await _frames(30)
	var most: int = _living()
	_wound(1000.0)
	await _frames(4)
	_check("caduto lui, la roccaforte è libera", freed == [0] and _war.army(0) == 0 and _war.is_free(0))
	var groups: Array[ZonesWar.March] = _runners()
	_check("i superstiti fanno due gruppi, per le altre due", groups.size() == 2 and groups[0].size + groups[1].size == 80 and groups[0].place != groups[1].place and groups[0].waiting, "%d gruppi" % groups.size())
	_check("nessuno è perso né doppio", _war._alive() == _living() and _living() <= most + 80, "%d contati, %d vivi" % [_war._alive(), _living()])
	_check("l'onda del verde corre", _moor.freed_reach(0) > 0.0, "%.0f" % _moor.freed_reach(0))
	await _frames(420)
	var hp: float = _tamer.hp
	_check("aspettano fuori dal bordo finché il patto non è deciso", groups[0].waiting and groups[0].center.distance_to(stones.center) > stones.radius and _spread(groups[0]) < 9.0, "il più lontano a %.1f" % _spread(groups[0]))
	_guard.on_pact_declined(_horde._guardians.keys()[0])
	await _frames(int(_config.escape_delay * 60.0) + 5)
	_check("tre secondi dopo il patto scappano", not groups[0].waiting and _hud.news() == "I superstiti scappano!", _hud.news())
	var from: Vector2 = groups[0].center
	await _frames(60)
	_check("corrono a 9, e i loro stanno al passo", absf(from.distance_to(groups[0].center) - 9.0) < 0.3 and (groups[0].field == 0 or _spread(groups[0]) < 12.0), "%.2f, il più lontano a %.1f" % [from.distance_to(groups[0].center), _spread(groups[0])])
	# Il primo gruppo si prende al galoppo.
	var target: int = groups[0].place
	var other: int = groups[1].place
	var had: int = _war.army(other)
	await _put(groups[0].center + Vector2(6.0, 0.0))
	await _frames(10)
	kills[0] = 0
	_horde.on_trample_requested(groups[0].center, Vector2.UP, 2.5, _config.trample_damage, 0)
	await _frames(3)
	var first: int = kills[0]
	for n: int in 12:
		if not stopped.is_empty():
			break
		_horde.on_trample_requested(groups[0].center, Vector2.UP, 6.0, _config.trample_damage, 0)
		await _frames(3)
	_check("travolti cadono al primo colpo, e a metà il gruppo è fermato", first > 0 and stopped == [target] and _hud.news() == "Fuggiaschi fermati!", "%d al primo colpo, %d in tutto" % [first, kills[0]])
	await _frames(600)
	_check("chi si disperde sparisce", _runners().size() <= 1 and _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.kind == ZonesWar.Kind.SCATTERED).is_empty())
	_check("e non fanno male", _tamer.hp >= hp, "%.0f, era %.0f" % [_tamer.hp, hp])
	for n: int in 60:
		_war._march(0.5)
	_check("il secondo gruppo arriva: 150 in più, solo lì", alarms == [other] and _war.army(other) == had + 150 and _war.army(target) == _config.strongholds[target].army, "%s, %d" % [alarms, _war.army(other)])
	_war.debug_send_column()
	_check("le colonne vanno dove c'è ancora da difendere", _war.marches()[-1].place != 0)
	# La seconda: guardiano più duro. L'ultima: si disperdono tutti.
	_war.debug_set_army(target, 60)
	await _put(_config.strongholds[target].center + Vector2(0.0, 14.0))
	await _frames(int(_config.guardian_seconds * 60.0) + 40)
	var second: float = _horde._hp[_guardian()] if _guardian() >= 0 else 0.0
	_wound(5000.0)
	await _frames(5)
	_war._marches.clear()
	_war.debug_set_army(other, 60)
	await _put(_config.strongholds[other].center + Vector2(0.0, 14.0))
	await _frames(int(_config.guardian_seconds * 60.0) + 40)
	var third: float = _horde._hp[_guardian()] if _guardian() >= 0 else 0.0
	_wound(5000.0)
	await _frames(5)
	_check("ogni guardiano è più duro; dopo l'ultimo nessuno dà l'allarme", second == 420.0 and third == 540.0 and _war.freed_count() == 3 and _runners().is_empty(), "%.0f, %.0f, libere %d" % [second, third, _war.freed_count()])


# Il guardiano vivo, come posto nell'orda (-1 = nessuno).
func _guardian() -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] >= 0 and _horde._hp[i] > 0.0:
			return i
	return -1


func _wound(damage: float) -> void:
	if _guardian() >= 0:
		_horde._apply_damage(_guardian(), damage, 0, false, 1.0, false)


func _runners() -> Array[ZonesWar.March]:
	return _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.kind == ZonesWar.Kind.FUGITIVES)


# Quanto sta lontano dal centro del gruppo il più lontano dei suoi.
func _spread(march: ZonesWar.March) -> float:
	var far: float = 0.0
	for i: int in _horde._count:
		if _horde._band[i] == march.band and _horde._hp[i] > 0.0:
			far = maxf(far, _horde._pos[i].distance_to(march.center))
	return far


# --- Il sorteggio -------------------------------------------------------------------------------

func _draw_checks() -> void:
	var squad: Array[MonsterData] = _squad.monsters.duplicate()
	_check("luoghi, premi e guardiani hanno tutti la stessa carta", _guard.config == _config and _hud.config == _config and _prizes.config == _config and _config.code == "PROVA2", _config.code)
	_check("i file di partenza non si toccano", _draw.config != _config and _draw.config.strongholds.is_empty() and _draw.config.places[0].element == null and _draw.config.code.is_empty())
	_check("stesso codice, stessa mappa; anche scritto in minuscolo", _told(_draw.draw("PROVA2", squad)) == _told(_config))
	_draw.only_places = PackedInt32Array()
	var maps: Dictionary[String, bool] = {}
	var seen: Dictionary = {}
	var wrong: int = 0
	var twins: int = 0
	var lame: int = 0
	var unfair: int = 0
	for n: int in 400:
		# Squadre da due a quattro mostri diversi, come nel gioco.
		var some: Array[MonsterData] = []
		for k: int in 2 + n % 3:
			some.append(_roster()[(n * 5 + k * 3) % _roster().size()])
		var drawn: ZonesConfig = _draw.draw("C%d" % n, some)
		maps[_told(_draw.draw("C%d" % n, squad))] = true
		var elements: Dictionary = {}
		var prizes: Dictionary = {}
		for place: StrongholdData in drawn.strongholds:
			elements[place.element] = true
			prizes[place.prize] = true
		twins += 1 if elements.size() < 5 else 0
		lame += 1 if prizes.size() < 5 else 0
		var last: float = 0.0
		var names: Dictionary = {}
		for k: int in drawn.strongholds.size():
			var place: StrongholdData = drawn.strongholds[k]
			var far: float = place.center.distance_to(drawn.start)
			wrong += 1 if far < last or place.army != 600 + 100 * k or place.field > 300 else 0
			last = far
			names[place.landmark] = true
			seen[place.landmark] = true
		wrong += 1 if names.size() != 5 or drawn.quiet_places().size() != 3 else 0
		seen[drawn.start] = true
		seen[drawn.lair] = true
		unfair += 1 if not _draw.beats(some, drawn.strongholds[0].guardian) and not _draw.beats(some, drawn.strongholds[1].guardian) else 0
	_check("codici diversi, mappe diverse", maps.size() > 200, "%d su 400" % maps.size())
	_check("mai due luoghi dello stesso elemento", twins == 0)
	_check("cinque roccaforti, cinque premi diversi, Cura compresa", lame == 0)
	_check("cinque luoghi su otto, e più lontano dalla partenza vuol dire più nemici", wrong == 0, "%d sbagliati" % wrong)
	_check("prima o poi escono tutti: 8 luoghi, 4 partenze, 3 tane", seen.size() == 15, "%d" % seen.size())
	_check("uno dei due luoghi vicini lo batte sempre la squadra", unfair == 0, "%d su 400" % unfair)
	_draw.code = ""
	var before: Array = []
	var stale: int = 0
	for n: int in 60:
		var now: Array = _draw.pick(squad).strongholds.map(func(place: StrongholdData) -> int: return place.landmark)
		stale += 1 if n > 0 and now.filter(func(mark: int) -> bool: return not before.has(mark)).size() < 2 else 0
		before = now
	_check("ogni partita ha almeno due roccaforti diverse da quella prima", stale == 0, "%d su 60" % stale)
	var close: float = 1000.0
	for start: Vector2 in _config.starts:
		for place: StrongholdData in _config.places:
			close = minf(close, place.depth(start))
	_check("da ogni partenza i luoghi sono almeno a 40", close > 40.0, "%.0f" % close)
	var tight: float = 1000.0
	for a: int in _config.places.size():
		for b: int in a:
			tight = minf(tight, _config.places[a].center.distance_to(_config.places[b].center) - _config.places[a].radius - _config.places[b].radius)
		for lair: Vector2 in _config.lairs:
			tight = minf(tight, _config.places[a].depth(lair))
	_check("gli otto luoghi e le tre tane non si toccano", tight > 30.0, "%.0f" % tight)
	await _frames(1)
	_check("le roccaforti di prima non cambiano a metà partita", _war.config == _config and _config.strongholds.size() == 3)


func _told(drawn: ZonesConfig) -> String:
	var words: PackedStringArray = PackedStringArray()
	for place: StrongholdData in drawn.strongholds:
		words.append("%s %s %s %s" % [place.display_name, place.element.display_name, place.guardian.resource_path, place.prize.display_name])
	return " | ".join(words)


func _roster() -> Array[MonsterData]:
	var all: Array[MonsterData] = []
	for guardian: EnemyData in _draw.config.guardians:
		all.append(guardian.monster)
	return all


func _prize_of(kind: ZonesPrizeData.Kind) -> ZonesPrizeData:
	for prize: ZonesPrizeData in _config.prizes:
		if prize.kind == kind:
			return prize
	return null


# --- I premi --------------------------------------------------------------------------------------

# Un foglio su cui far disegnare un pezzo dell'HUD con una telecamera scelta dalla prova.
class Easel extends Control:
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


# Il premio acceso visto quasi di fianco, come capita girando la telecamera: sullo schermo finisce
# a centinaia di migliaia di pixel, dove un simbolo non si riesce a disegnare (da 100 mila in su, e
# solo in diagonale: per questo la telecamera sta di lato e più in basso). Tutti i premi, a distanze
# che in partita ci sono (60 unità di lato, 40 sotto, davanti da 0,2 a poco più del minimo).
func _prize_aside_check() -> void:
	var home: StrongholdData = _config.strongholds[0]
	var lit: Vector3 = TerrainData.ground(_hud.terrain, home.center + home.prize_spot, ZonesHud.PRIZE_HEIGHT)
	var mine: ZonesPrizeData = home.prize
	var side: Camera3D = Camera3D.new()
	add_child(side)
	var easel: Easel = Easel.new()
	easel.size = get_viewport().get_visible_rect().size
	var away: PackedFloat32Array = PackedFloat32Array()
	easel.paint = func(canvas: Control) -> void:
		for kind: ZonesPrizeData.Kind in ZonesPrizeData.Kind.values():
			home.prize = _prize_of(kind)
			for depth: float in [0.2, 0.1, 0.06]:
				side.global_position = lit + Vector3(60.0, -40.0, depth)
				if not side.is_position_behind(lit):
					away.append(side.unproject_position(lit).length())
				_hud._draw_prize(canvas, side, 0)
		home.prize = mine
	var before: int = _errors.engine
	add_child(easel)
	await _frames(3)
	var nearest: float = 0.0
	for far: float in away:
		nearest = far if nearest == 0.0 else minf(nearest, far)
	_check("un premio acceso lontanissimo fuori dallo schermo non rompe il disegno", away.size() == 3 * ZonesPrizeData.Kind.size() and nearest > 1e5 and _errors.engine == before, "da %.0f pixel in su, %s" % [nearest, _errors.told_all()])
	easel.queue_free()
	side.queue_free()


func _prize_checks() -> void:
	_disarm()
	var kinds: Array[ZonesPrizeData.Kind] = [ZonesPrizeData.Kind.CURE, ZonesPrizeData.Kind.EVOLUTION, ZonesPrizeData.Kind.MOVES]
	for k: int in 3:
		_config.strongholds[k].prize = _prize_of(kinds[k])
	await _put(_prizes.spot(0))
	await _frames(3)
	_check("prima che sia libera il premio è spento", _prizes.state_of(0) == ZonesPrizes.State.DARK and _prizes._prompt == -1)
	_war.debug_set_army(0, 60)
	await _frames(int(_config.guardian_seconds * 60.0) + 40)
	_wound(5000.0)
	await _frames(20)
	_check("finché il patto non è deciso resta spento", _war.is_free(0) and _prizes.state_of(0) == ZonesPrizes.State.DARK)
	_guard.on_pact_declined(_horde._guardians.keys()[0])
	await _frames(2)
	_check("deciso il patto si accende", _prizes.state_of(0) == ZonesPrizes.State.LIT and _hud.news() == "Il premio è acceso: Cura", _hud.news())
	await _prize_aside_check()
	# Il corpo del guardiano chiede ancora E: prima se ne va.
	_horde.elite_removed.emit(_horde._guardians.keys()[0], Vector2.ZERO, 0.0) if _prizes._pact_near else null
	_prizes.on_pact_prompt_changed(-1)
	await _put(_prizes.spot(0) + Vector2(_config.prize_reach + 1.0, 0.0))
	await _frames(2)
	var far: int = _prizes._prompt
	await _put(_prizes.spot(0))
	_check("si prende solo da vicino", far == -1 and _prizes._prompt == 0)
	# Cura: tutti sani, non si spreca. La riserva: un mostro in più (F8).
	await _key(KEY_F8)
	await _frames(5)
	_health.on_squad_healed()
	_tamer.on_heal_requested(1.0)
	await _key(KEY_E)
	_check("se state tutti bene la Cura resta accesa", _prizes.state_of(0) == ZonesPrizes.State.LIT and _hud.news() == "State già tutti bene", _hud.news())
	var count: int = _health._life.size()
	_tamer.hp = int(_tamer.data.max_hp * 0.7)
	_tamer.hp_changed.emit(_tamer.hp, _tamer.data.max_hp)
	for monster: int in [0, 1, count - 1]:
		_health._set_life(monster, 3.0)
	_health._knock_out(1)
	await _frames(2)
	var fell: bool = _health._down[1] == 1
	await _key(KEY_E)
	var whole: int = 0
	for monster: int in count:
		whole += 1 if _health._down[monster] == 0 and is_equal_approx(_health._life[monster], _health._max_life[monster]) else 0
	_check("cura tutti, riserva compresa, e rialza chi è a terra", fell and count == 4 and whole == count and _tamer.hp == _tamer.data.max_hp, "%d sani su %d" % [whole, count])
	await _frames(3)
	_check("un premio si prende una volta sola", _prizes.state_of(0) == ZonesPrizes.State.TAKEN and _prizes._prompt == -1)
	# Evoluzione.
	await _light_up(1)
	await _key(KEY_E)
	_check("la scelta ferma il gioco", _screen.page() == ZonesPrizeScreen.Page.WHO and _time.sim_speed == 0.0 and _screen.choice_count() == count)
	await _frames(25)
	await _key(KEY_4)
	_check("chi è in riserva non si può scegliere", _screen.page() == ZonesPrizeScreen.Page.WHO and _screen.facts()[3].tag == "In riserva", _screen.facts()[3].tag)
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check("Esc: il premio resta e il gioco riparte", _screen.page() == ZonesPrizeScreen.Page.CLOSED and _prizes.state_of(1) == ZonesPrizes.State.LIT and _time.sim_speed == 1.0)
	await _key(KEY_E)
	await _frames(25)
	await _key(KEY_2)
	await _frames(30)
	var opened: bool = _evolution._current == 1 and _time.sim_speed == 0.0 and _evolution_screen.shown_page() == "strada"
	await _pick_path()
	await _frames(10)
	_check("il mostro scelto evolve subito, a livello 1", opened and _squad_stage(1) == 1 and _prizes.state_of(1) == ZonesPrizes.State.TAKEN, "stadio %d" % (_squad_stage(1) + 1))
	await _light_up(1)
	var stages: PackedInt32Array = _prizes._stages.duplicate()
	# In campo sono già cresciuti tutti, in riserva no: non c'è chi scegliere.
	_prizes.on_monster_stages_changed(PackedInt32Array([2, 2, 2, 0]))
	await _key(KEY_E)
	await _frames(10)
	_check("nessuno in campo può evolvere: non si apre, dice perché e il premio resta", _screen.page() == ZonesPrizeScreen.Page.CLOSED and _prizes.state_of(1) == ZonesPrizes.State.LIT and _time.sim_speed == 1.0 and _hud.news() == "In campo sono già tutti all'ultimo stadio", _hud.news())
	if _screen.page() != ZonesPrizeScreen.Page.CLOSED:
		await _frames(25)
		await _key(KEY_ESCAPE)
	await _frames(3)
	_prizes.on_monster_stages_changed(PackedInt32Array([2, 2, 2, 2]))
	var had: int = _levels.level_of(0)
	await _key(KEY_E)
	await _frames(25)
	await _key(KEY_1)
	await _frames(10)
	_check("tutti all'ultimo stadio: due livelli a uno", _levels.level_of(0) == had + 2 and _prizes.state_of(1) == ZonesPrizes.State.TAKEN, "da %d a %d" % [had, _levels.level_of(0)])
	_prizes.on_monster_stages_changed(stages)
	await _close_learning()
	# Mosse scordate, con un posto libero.
	await _light_up(2)
	await _key(KEY_E)
	await _frames(25)
	await _key(KEY_1)
	await _frames(25)
	var first: TechniqueData = _screen.moves()[0] if not _screen.moves().is_empty() else null
	_check("si sceglie fra quelle non ancora arrivate", _screen.page() == ZonesPrizeScreen.Page.MOVE and _screen.moves().size() > 0 and _screen.moves().size() <= _config.prize_moves, "%d" % _screen.moves().size())
	await _key(KEY_ESCAPE)
	await _frames(5)
	_check("Esc torna ai mostri", _screen.page() == ZonesPrizeScreen.Page.WHO)
	await _frames(20)
	await _key(KEY_1)
	await _frames(25)
	await _key(KEY_1)
	await _frames(5)
	_check("con un posto libero la impara subito", first != null and _knows(0, first) and _prizes.state_of(2) == ZonesPrizes.State.TAKEN)
	# Coi posti pieni: rifiutare non consuma il premio.
	for n: int in 6:
		if _moves._free_slots(0) <= 0:
			break
		_moves.on_gift_moves_wanted()
		_moves.on_move_gifted(0, _next_move(0))
		await _frames(3)
	await _light_up(2)
	var wanted: TechniqueData = _next_move(0)
	await _pick_move(0)
	_check("coi posti pieni si chiede quale lascia", $Main/LearnMoveScreen.shown_page() != "" and _time.sim_speed == 0.0, $Main/LearnMoveScreen.shown_page())
	_moves.on_refuse_chosen()
	# La telecamera torna su, e poi si gioca (CardScene).
	await _frames(30)
	_check("se la rifiuta il premio resta", _prizes.state_of(2) == ZonesPrizes.State.LIT and _time.sim_speed == 1.0 and _hud.news() == "Mossa rifiutata", _hud.news())
	await _pick_move(0)
	var gone: TechniqueData = null
	for move: TechniqueData in _moves._moves[0]:
		if not _squad.monsters[0].is_signature(move):
			gone = move
	_moves.on_replace_chosen(gone)
	# La telecamera torna su, e poi si gioca (CardScene).
	await _frames(30)
	_check("presa al posto di un'altra, il premio è finito", _knows(0, wanted) and not _knows(0, gone) and _prizes.state_of(2) == ZonesPrizes.State.TAKEN)
	var lost: Array = []
	_moves.gift_moves_listed.connect(func(forgotten: Array, _coming: Array) -> void: lost.assign(forgotten[0]), CONNECT_ONE_SHOT)
	_moves.on_gift_moves_wanted()
	_check("e quella lasciata si può ritrovare", lost.has(gone) and not lost.has(wanted), "%d scordate" % lost.size())
	_check("alla fine niente è rimasto aperto", _screen.page() == ZonesPrizeScreen.Page.CLOSED and _prizes._teaching.is_empty() and _prizes._open == -1 and _time.sim_speed == 1.0)


func _light_up(index: int) -> void:
	_prizes._states[index] = ZonesPrizes.State.DARK
	_prizes.on_guardian_settled(index)
	await _put(_prizes.spot(index))
	await _frames(5)


func _pick_move(monster: int) -> void:
	# Dopo una scena il premio si può prendere quando la telecamera è tornata.
	for n: int in 200:
		if _prizes._prompt >= 0:
			break
		await _frames(1)
	await _key(KEY_E)
	await _frames(25)
	await _key([KEY_1, KEY_2, KEY_3][monster])
	await _frames(25)
	await _key(KEY_1)
	await _frames(5)


# Le mosse arrivate coi due livelli: si rifiutano.
func _close_learning() -> void:
	for n: int in 20:
		await _frames(3)
		if _time.sim_speed == 1.0:
			return
		_moves.on_refuse_chosen()


func _knows(monster: int, move: TechniqueData) -> bool:
	return (_moves._moves[monster] as Array).has(move)


# La prima mossa dell'elenco del premio.
func _next_move(monster: int) -> TechniqueData:
	var found: Array = []
	_moves.gift_moves_listed.connect(func(forgotten: Array, coming: Array) -> void: found.assign(forgotten[monster] + coming[monster]), CONNECT_ONE_SHOT)
	_moves.on_gift_moves_wanted()
	return found[0] if not found.is_empty() else null


func _squad_stage(monster: int) -> int:
	return _evolution._stage[monster]


# --- La crescita ------------------------------------------------------------------------------------

func _growth_checks() -> void:
	var rules: MonsterLevelsConfig = _levels.config
	_check("il primo livello costa 15, poi 17 in più ogni volta", _levels.needed_for(1) == 15.0 and _levels.needed_for(2) == 32.0 and _levels.needed_for(9) == 151.0, "%s" % _levels.needed_for(9))
	# Senza livelli in mezzo: si conta l'esperienza di 12 nemici, tutti battuti dal primo.
	var spread: PackedFloat32Array = _grown([1, 1, 1], [], 12)
	_check("metà a chi colpisce, metà divisa fra tutti", _near(spread, [8.0, 2.0, 2.0]), "%s" % spread)
	var totals: PackedStringArray = PackedStringArray()
	var each: Array[float] = []
	for size: int in [2, 3, 4]:
		var levels: Array = []
		levels.resize(size)
		levels.fill(1)
		var got: PackedFloat32Array = _grown(levels, [], 12)
		var sum: float = 0.0
		for amount: float in got:
			sum += amount
		each.append(sum / size)
		totals.append("%d: %.1f" % [size, sum / size])
	_check("con 2, 3 o 4 mostri si cresce uguale", is_equal_approx(each[0], each[1]) and is_equal_approx(each[1], each[2]), ", ".join(totals))
	spread = _grown([1, 1, 1, 1], [3], 12)
	_check("la riserva prende metà di chi combatte", _near(spread, [8.0, 2.0, 2.0, 2.0]), "%s" % spread)
	spread = _grown([5, 2, 3], [], 12)
	_check("chi è indietro di tre livelli prende il doppio", _near(spread, [8.0, 4.0, 2.0]), "%s" % spread)
	# L'impresa del furetto e della talpa: dal 9, non prima.
	var told: PackedStringArray = PackedStringArray()
	var early: int = 0
	var late: int = 0
	var feats: int = 0
	for data: MonsterData in _roster():
		for stage: int in range(1, data.stages.size()):
			var next: StageData = data.stages[stage]
			if next.evolution != StageData.Evolution.FEAT or next.fallback_level <= 0:
				continue
			feats += 1
			var before: Array = _feat_done(data, stage, next.fallback_level - rules.feat_lead - 1)
			early += 1 if before[0] else 0
			if before[1] != "":
				told.append(before[1])
			late += 0 if _feat_done(data, stage, next.fallback_level - rules.feat_lead)[0] else 1
	_check("un'impresa fatta presto aspetta", feats > 0 and early == 0, "%d imprese" % feats)
	_check("e arriva tre livelli prima della riserva", late == 0, "%d in ritardo" % late)
	_check("la scheda lo dice", told.size() == feats and told[0].contains("impresa fatta, al Liv. "), told[0] if not told.is_empty() else "")


# Quanta esperienza prende ogni mostro da tanti nemici battuti dal primo.
func _grown(levels: Array, reserve: Array, count: int) -> PackedFloat32Array:
	var system: MonsterLevels = MonsterLevels.new()
	system.config = _levels.config.duplicate()
	system.config.first_level_xp = 100000.0
	system._level = PackedInt32Array(levels)
	system._xp.resize(levels.size())
	system._field = PackedInt32Array(range(levels.size()).filter(func(k: int) -> bool: return not reserve.has(k)))
	var sources: PackedInt32Array = PackedInt32Array()
	sources.resize(count)
	system.on_enemies_defeated_by(sources, [], [], PackedByteArray(), PackedByteArray(), PackedVector2Array())
	var got: PackedFloat32Array = system._xp.duplicate()
	system.free()
	return got


func _near(got: PackedFloat32Array, wanted: Array) -> bool:
	for k: int in wanted.size():
		if absf(got[k] - float(wanted[k])) > 0.01:
			return false
	return got.size() == wanted.size()


# Un mostro con l'impresa già fatta a quel livello: [evolve?, cosa dice la scheda].
func _feat_done(data: MonsterData, stage: int, level: int) -> Array:
	var system: EvolutionSystem = EvolutionSystem.new()
	system.levels_config = _levels.config
	system._ensure_size(1)
	system._squad.resize(1)
	system._squad[0] = data
	system._stage[0] = stage - 1
	system._level[0] = level
	system._progress[0] = 100000
	system._check(0)
	var result: Array = [not system._pending.is_empty(), system.progress_text(0)]
	system.free()
	return result


# --- La tana e il boss ----------------------------------------------------------------------

func _lair_checks() -> void:
	_disarm()
	var asked: Array[float] = []
	_run_system.boss_requested.connect(func(at: float) -> void: asked.append(at))
	await _put(_config.lair)
	await _frames(3)
	_check("con nessuna roccaforte libera la tana è chiusa", not _lair.is_open() and not _lair._prompt and _hud._lair_state() == "Chiusa: libera 2 roccaforti", _hud._lair_state())
	_war.stronghold_freed.emit(0)
	await _frames(3)
	_check("con una resta chiusa", not _lair.is_open() and not _lair._prompt and _hud._lair_state() == "Chiusa: libera una roccaforte", _hud._lair_state())
	_war.stronghold_freed.emit(1)
	await _frames(3)
	_check("con due si apre, e lo si legge", _lair.is_open() and _lair._prompt and _hud._news_more.begins_with("La tana del boss si è aperta"), _hud._news_more)
	await _put(_config.lair + Vector2(0.0, _config.lair_radius + _config.lair_reach + 1.0))
	await _frames(3)
	_check("da fuori non si entra", not _lair._prompt)
	await _put(_config.lair)
	await _frames(3)
	await _key(KEY_E)
	await _frames(3)
	_check("E chiede conferma e ferma il gioco", _lair_screen.is_open() and _time.sim_speed == 0.0 and asked.is_empty())
	var facts: Array = _lair_screen.facts()
	_check("la conferma dice il boss di adesso e delle 20:00", facts[0].rows[0][2] == "2250" and facts[0].rows[1][2] == "85%" and facts[1].rows[0][2] == "3000" and facts[1].who == "Boss alle 20:00", facts[0].summary())
	_check("e cosa si lascia indietro", facts[0].sentence == "Lasci indietro una roccaforte da liberare.", facts[0].sentence)
	_check("con i premi accesi lo dice", ZonesLairScreen._left_behind(1, 2, 0) == "Lasci indietro una roccaforte da liberare e 2 premi accesi." and ZonesLairScreen._left_behind(0, 0, 0).begins_with("Niente"))
	await _frames(25)
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check("Esc: non si entra e il gioco riparte", not _lair_screen.is_open() and _time.sim_speed == 1.0 and asked.is_empty() and _lair._prompt)
	# La forza: ferma fino a 8:00, piena a 20:00, a metà strada nel mezzo.
	var strengths: Array[Vector2] = []
	for at: float in [0.0, 480.0, 840.0, 1200.0]:
		_lair.on_run_clock_changed(at, 1200.0)
		var setup: DuelSetup = _gate.snapshot()
		strengths.append(Vector2(setup.boss_life_multiplier, setup.boss_damage_multiplier))
	_check("il boss cresce da 8:00 a 20:00", strengths[0].is_equal_approx(Vector2(1.125, 0.85)) and strengths[1].is_equal_approx(Vector2(1.125, 0.85)) and strengths[2].is_equal_approx(Vector2(1.3125, 0.925)) and strengths[3].is_equal_approx(Vector2(1.5, 1.0)), "%s" % [strengths])
	var heard: PackedStringArray = PackedStringArray()
	_lair.told.connect(func(what: String, _more: String, _color: Color) -> void: heard.append(what))
	_lair._elapsed = 470.0
	_lair._left = 730.0
	for at: int in range(471, 1200):
		_lair.on_run_clock_changed(at, 1200.0)
	_check("ogni avviso una volta sola", heard == PackedStringArray(["Il boss comincia a crescere", "Il boss arriva tra 5 minuti", "Il boss arriva tra un minuto", "Il boss arriva tra 10 secondi"]), ", ".join(heard))
	_check("il duello torna nella brughiera", _gate.snapshot().back_scene == ZonesTrip.MOOR)
	_strength_checks()
	# Si entra davvero.
	await _key(KEY_E)
	await _frames(30)
	await _key(KEY_1)
	await _frames(3)
	_check("Entra adesso: si scende dal gigante, niente duello ancora", asked.is_empty() and not _lair_screen.is_open() and _giant.phase >= ZonesGiant.Phase.ENTERING)
	_check("e da lì la tana non chiede più", not _lair._prompt)
	# A tempo scaduto il boss arriva da solo (se non si è scesi: lì l'orologio è fermo).
	_run_system.on_clock_held(false)
	_run_system._over = false
	_run_system.on_sim_speed_changed(1.0)
	_run_system._elapsed = _run_system._duration - 0.05
	var out: Array[int] = [0]
	_run_system.time_ran_out.connect(func() -> void: out[0] += 1)
	await _frames(15)
	_check("a 20:00 il tempo scade una volta, e nessun duello senza il gigante", out[0] == 1 and asked.is_empty(), "%d, %s" % [out[0], asked])


# --- Il gigante ----------------------------------------------------------------------------

func _giant_checks() -> void:
	_disarm()
	var asked: Array[float] = []
	_run_system.boss_requested.connect(func(at: float) -> void: asked.append(at))
	var hurt: Array[float] = []
	_giant.tamer_struck.connect(func(damage: float) -> void: hurt.append(damage))
	var granted: Array[float] = []
	_giant.focus_granted.connect(func(amount: float) -> void: granted.append(amount))
	var struck: PackedInt32Array = PackedInt32Array()
	_giant.monster_struck.connect(func(monster: int, _damage: float, _type: TypeData, _physical: bool) -> void: struck.append(monster))
	var center: Vector2 = _config.lair
	_check("finché la tana è chiusa il gigante non c'è", _giant.phase == ZonesGiant.Phase.HIDDEN and not _giant_view.visible)
	# F7 porta davanti alla tana aperta, senza chiamare il boss.
	await _key(KEY_F7)
	await _frames(20)
	_check("F7 porta davanti alla tana aperta", _lair._prompt and asked.is_empty() and _at().distance_to(center) > _config.lair_radius, "a %.1f" % _at().distance_to(center))
	_check("coi mostri accanto", _squad._world_positions[0].distance_to(_at()) < 10.0, "%.1f" % _squad._world_positions[0].distance_to(_at()))
	_check("la tana aperta è vuota: la sua orda, e un lembo di sciarpa", _giant.phase == ZonesGiant.Phase.BURIED and not _giant_view.visible and _entrance_view.has_scarf() and _giant._alive == _config.giant_field, "%d attorno" % _giant._alive)
	_check("e in mezzo non c'è nessuno", _crowd_near(center, ZonesGiant.CLEAR - 1.0) == 0)
	await _mount(KEY_1)
	_check("in sella si può entrare", _ride.mounted() == 0 and _lair._prompt)
	await _key(KEY_E)
	await _frames(30)
	await _key(KEY_1)
	await _frames(5)
	var clock: float = _run_system._elapsed
	_check("confermato, si scende di sella e lui è lì (qui senza la scena)", _giant.phase == ZonesGiant.Phase.CALM and _giant_view.visible and _ride.mounted() < 0 and _at().distance_to(center) < _entrance.entrance_of().shots[-1].tamer_to.length() + 1.0, "%s a %.1f" % [_giant.phase, _at().distance_to(center)])
	_check("con la sua barra, e quante tacche ci vogliono", _giant_hud.shown().contains("0/"), _giant_hud.shown())
	_check("e la fascia della tana lascia il posto alla sua barra", _hud._descended)
	await _frames(60)
	_check("il varco si richiude", _lair._over and _lair_plugs_up())
	await _put(center + Vector2(200.0, 0.0))
	await _walk(Vector2.RIGHT, 5)
	_check("dalla tana non si esce", _at().distance_to(center) <= _config.lair_radius, "a %.1f" % _at().distance_to(center))
	_check("la camera tiene dentro il gigante", _rig._shared == _giant.spot() and _rig._target()[2] >= _config.giant_camera.x)
	# La zampata schivata.
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	await _put(center + Vector2(10.0, 0.0))
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
	_check("prima segna l'area, dove sta il domatore", _giant._paw.distance_to(_at()) < 0.5 and _tricks._guests.size() == 1 and (_tricks._guests[0] as ZonesTricks.Mark).harms, _giant_hud.shown())
	await _frames(2)
	_check("e l'area si vede, col segno del boss", _trick_view.shown() == 1 and _trick_view.shown_with(_trick_view.boss_look) == 1)
	var aimed: Vector2 = _giant._paw
	for m: int in _squad._world_positions.size():
		_giant._monsters[m] = center + Vector2(-15.0, 0.0)
	await _put(center + Vector2(-9.0, 9.0))
	await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING)
	_check("chi esce dall'area non si fa niente, e prende Focus", hurt.is_empty() and is_equal_approx(granted[0], _config.giant_dodge_focus), "%s" % [granted])
	_check("e la zampa resta piantata dov'era l'area", _giant.phase == ZonesGiant.Phase.STUCK and _giant.open_paw() == aimed)
	await _frames(2)
	var part: String = _config.boss.lair_part().trim_prefix("la ").trim_prefix("l'").capitalize()
	var off: float = Vector2(_giant_view.strikes_at().x, _giant_view.strikes_at().z).distance_to(aimed)
	_check("la parte che colpisce è lì, e la riga dice di colpirla", off < 1.0 and _giant_hud.shown().contains(part + " piantata"), "%s, a %.2f" % [_giant_hud.shown(), off])
	# Le tacche: una per mossa, due con la debolezza, niente da chi non la prende.
	var plain: TechniqueData = _hitter(false)
	var strong: TechniqueData = _hitter(true)
	_time.shot_landed.emit(0, plain, aimed, aimed, aimed)
	_check("una mossa a segno fa una tacca", _giant.hits == 1)
	_time.shot_landed.emit(0, strong, aimed, aimed, aimed)
	_check("due se è la sua debolezza", _giant.hits == 3, "%s: %d" % [strong.display_name, _giant.hits])
	var wide: Vector2 = aimed + Vector2(plain.radius + _config.paw_radius + 0.5, 0.0)
	_time.shot_landed.emit(0, plain, wide, wide, wide)
	_check("una mossa fuori non fa niente", _giant.hits == 3)
	_shape_checks()
	_dozing_checks()
	# Chi sta ancora facendo uno scatto suo prima lo finisce.
	for n: int in 90:
		if Array(_squad._world_positions).all(func(at: Vector2) -> bool: return at.distance_to(aimed) < _config.paw_near + 0.5):
			break
		await _frames(1)
	var far: Array = Array(_squad._world_positions).map(func(at: Vector2) -> float: return at.distance_to(aimed))
	_check("i mostri le corrono addosso", far.max() < _config.paw_near + 0.5, "%.2f" % far.max())
	_giant._scene = true
	_giant._left = 0.01
	await _frames(5)
	_giant_hud.on_focus_changed(true)
	var own: Array[TechniqueData] = _giant._techniques
	_giant._techniques = [strong]
	_giant.on_aim_moved(0, aimed, aimed)
	var said: String = _giant_hud.aim_line()
	_giant.on_aim_moved(0, aimed + Vector2(60.0, 0.0), aimed + Vector2(60.0, 0.0))
	_giant._techniques = own
	_check("mirando dice se prende la zampa", said == "Prende %s: +2 tacche" % _config.boss.lair_part() and _giant_hud.aim_line() == "", said)
	_giant_hud.on_focus_changed(false)
	_check("a raffica in corso la zampa aspetta", _giant.phase == ZonesGiant.Phase.STUCK)
	_giant._scene = false
	await _frames(5)
	_time.shot_landed.emit(0, strong, aimed, aimed, aimed)
	_check("a zampa alzata non si fanno tacche", _giant.phase == ZonesGiant.Phase.LIFTING and _giant.hits == 3)
	# La zampata presa.
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
	await _put(_giant._paw)
	for m: int in _giant._monsters.size():
		_giant._monsters[m] = _giant._paw
	_giant.set_process(false)
	var harm: float = [_config.giant_damage, _config.giant_sweep_damage, _config.giant_line_damage][_giant.blow()]
	_giant._slam()
	_giant.set_process(true)
	_check("chi resta dentro la prende, senza apertura", hurt.size() == 1 and is_equal_approx(hurt[0], harm * _config.boss_damage.x) and _giant.phase == ZonesGiant.Phase.LIFTING, "%s" % [hurt])
	_check("feriti anche i mostri nell'area", struck == PackedInt32Array(range(_giant._monsters.size())), "%s" % [struck])
	# L'ultima tacca.
	_check("mentre lo si affronta l'orologio è fermo", is_equal_approx(_run_system._elapsed, clock))
	_giant._begin(ZonesGiant.Phase.STUCK, 3.0)
	_giant.hits = _config.giant_stagger - 1
	_time.shot_landed.emit(0, strong, _giant._paw, _giant._paw, _giant._paw)
	_check("all'ultima tacca è finito, senza passare il massimo", _giant.phase == ZonesGiant.Phase.SPENT and _giant.hits == _config.giant_stagger and asked.is_empty())
	await _until(func() -> bool: return not asked.is_empty())
	_check("e poi chiama il duello, una volta", asked.size() == 1 and _giant.phase == ZonesGiant.Phase.DONE)
	_floored_checks()
	_check("che comincia col boss a terra", _gate.snapshot().boss_starts_down and not DuelSetup.new().boss_starts_down)


# I tre colpi e la rabbia (D10).
func _blows_checks() -> void:
	_disarm()
	var hurt: Array[float] = []
	_giant.tamer_struck.connect(func(damage: float) -> void: hurt.append(damage))
	var granted: Array[float] = []
	_giant.focus_granted.connect(func(amount: float) -> void: granted.append(amount))
	var shown: Array = []
	_giant.strike_shown.connect(func(_s: int, _a: Vector2, _b: Vector2, _size: float, _c: Color, _v: int, sheet: VfxSheet) -> void: shown.append(sheet))
	var center: Vector2 = _config.lair
	_lair._open_up()
	_lair.on_entered()
	await _put(center + Vector2(10.0, 0.0))
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	# La spazzata: mezzo giro davanti, salvo proprio sotto di lui.
	await _next_blow(ZonesGiant.Blow.SWEEP)
	var spot: Vector2 = _giant.spot()
	var way: Vector2 = spot.direction_to(_at())
	var mark: ZonesTricks.Mark = _tricks._guests[0]
	_check("la spazzata segna mezzo giro davanti a lui, vuoto sotto", mark.shape == ZonesTricks.Shape.SECTOR and mark.size == 180.0 and mark.hole == _config.giant_sweep.x and mark.harms and absf(mark.sweep) == 1.0)
	_check("e la riga dice come evitarla", _giant_hud.shown().contains("sotto") and _giant_hud.shown().contains("spalle"), _giant_hud.shown())
	_check("davanti prende, sotto e alle spalle no", _giant.threatens(spot + way * 9.0) and _giant.threatens(spot + way.rotated(1.4) * 9.0) and not _giant.threatens(spot + way * 3.0) and not _giant.threatens(spot - way * 9.0))
	_horde.on_band_wanted(ZonesGiant.BAND, Vector2.ZERO, PackedVector2Array([spot + way * 9.0, spot - way * 9.0, spot + way.rotated(1.2) * 8.0]), null, 0.0, 0.0)
	await _frames(1)
	var ones: PackedInt32Array = PackedInt32Array([_horde._count - 3, _horde._count - 2, _horde._count - 1])
	var lives: Array = Array(ones).map(func(i: int) -> float: return _horde._hp[i])
	_horde.on_fan_struck(spot, spot + way * _config.giant_sweep.y, _config.giant_sweep.x, 180.0, 1.0, 0.0, 77)
	_check("l'orda la prende solo davanti", _horde._hp[ones[0]] < lives[0] and _horde._hp[ones[1]] == lives[1] and _horde._hp[ones[2]] < lives[2])
	await _put(spot + way * 2.5)
	await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING)
	_check("chi gli va sotto non si fa niente, e la zampa resta piantata di lato", hurt.is_empty() and granted.size() == 1 and _giant.phase == ZonesGiant.Phase.STUCK and absf(way.angle_to(_giant.open_paw() - spot)) > 1.0, "%s" % [hurt])
	_check("nella tana, dove la si può colpire", _giant.open_paw().distance_to(center) < _config.lair_radius, "%.1f" % _giant.open_paw().distance_to(center))
	# La mossa della sua linea.
	var move: TechniqueData = _config.boss.line_move
	if _config.boss == load("res://data/bosses/rampasso.tres"):
		_check("la mossa della linea è una dell'élite della stessa linea", move != null and load("res://data/enemies/corruption_elite.tres").elite_techniques.has(move))
	else:
		_check("la mossa della linea è di uno dei suoi elementi", _config.boss.types.has(move.type))
	await _put(_giant.spot() + Vector2(0.0, 9.0))
	await _next_blow(ZonesGiant.Blow.LINE)
	spot = _giant.spot()
	way = spot.direction_to(_at())
	mark = _tricks._guests[0]
	var strip: bool = move.shape == TechniqueData.Shape.LINE
	var fan: bool = move.shape == TechniqueData.Shape.CONE
	var long: bool = is_equal_approx(mark.a.distance_to(mark.b), move.attack_range * _config.giant_line_scale)
	var same: bool = is_equal_approx(mark.size, move.radius * _config.giant_line_scale)
	if strip:
		same = mark.shape == ZonesTricks.Shape.STRIP and is_equal_approx(mark.size * 2.0, move.width * _config.giant_line_scale) and long
	elif fan:
		same = mark.shape == ZonesTricks.Shape.SECTOR and is_equal_approx(mark.size, move.angle_degrees) and long
	_check("segna la stessa forma, più grande", same, "larga %.1f, lunga %.1f" % [mark.size * 2.0, mark.a.distance_to(mark.b)])
	_check("e la riga ne dice il nome", _giant_hud.shown().contains(move.display_name) and _giant_hud.shown().contains("di lato" if strip or fan else "cerchio"), _giant_hud.shown())
	shown.clear()
	await _put(spot + way * 6.0 + way.orthogonal() * (mark.size + 1.5))
	await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING)
	_check("di lato non prende, e lascia la zampa", hurt.is_empty() and _giant.phase == ZonesGiant.Phase.STUCK)
	if move.is_physical():
		_check("un colpo dato con la mano non ha disegni: lo fa il modello", shown.is_empty())
	else:
		_check("col disegno della mossa", shown.size() == 1 and shown[0] == _config.boss.line_sheet() and (shown[0] != null or move.vfx != TechniqueData.Vfx.AUTO))
	# Presi: ognuno col suo danno.
	for one: Array in [[ZonesGiant.Blow.SWEEP, _config.giant_sweep_damage], [ZonesGiant.Blow.LINE, _config.giant_line_damage]]:
		hurt.clear()
		await _put(_giant.spot() + Vector2(0.0, 8.0))
		await _next_blow(one[0])
		await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING)
		_check("%s presa: il suo danno, niente apertura" % ZonesGiant.Blow.keys()[one[0]].to_lower(), hurt.size() == 1 and is_equal_approx(hurt[0], one[1] * _giant._damage) and _giant.phase == ZonesGiant.Phase.LIFTING, "%s" % [hurt])
	# A turno, tutti e tre.
	var seen: Array = []
	_giant._next = 0
	for n: int in 3:
		_giant._at = _giant._home
		_giant.on_tamer_position_changed(Vector3(_giant._at.x + 9.0, 0.0, _giant._at.y))
		_giant._again = false
		_giant._aim()
		seen.append(_giant.blow())
	_check("li usa tutti e tre, a turno", seen == [ZonesGiant.Blow.STOMP, ZonesGiant.Blow.SWEEP, ZonesGiant.Blow.LINE], "%s" % [seen])
	_giant.on_tamer_position_changed(Vector3(_giant._at.x + 1.0, 0.0, _giant._at.y))
	_giant._next = 1
	_giant._aim()
	_check("chi gli sta sotto non riceve una spazzata a vuoto", _giant.blow() != ZonesGiant.Blow.SWEEP and _giant.threatens(_giant._tamer))
	var plain: BossData = _config.boss.duplicate()
	plain.line_move = null
	var own: ZonesConfig = _giant.config
	_giant.config = own.duplicate()
	_giant.config.boss = plain
	_giant._set_blow(ZonesGiant.Blow.LINE)
	_check("un boss senza mossa della linea pesta", _giant.blow() == ZonesGiant.Blow.STOMP)
	_giant.config = own
	# La rabbia.
	await _put(center + Vector2(9.0, 0.0))
	_giant._begin(ZonesGiant.Phase.STUCK, 0.05)
	_giant.hits = ceili(_config.giant_stagger * _config.giant_rage_at)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.RAGING or _giant.phase == ZonesGiant.Phase.WARNING)
	_check("a metà barra si arrabbia", _giant.phase == ZonesGiant.Phase.RAGING and _giant.is_angry() and _giant_hud.shown().contains("due colpi"), _giant_hud.shown())
	granted.clear()
	hurt.clear()
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
	await _dodge_giant()
	_check("schivato il primo ne arriva un altro, senza apertura", _giant.phase == ZonesGiant.Phase.LIFTING and granted.size() == 1 and _giant_hud.shown().contains("un altro"), _giant_hud.shown())
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
	_check("la riga lo dice", _giant_hud.shown().contains("Ancora!"), _giant_hud.shown())
	await _dodge_giant()
	_check("schivato anche il secondo, la zampa resta piantata", hurt.is_empty() and _giant.phase == ZonesGiant.Phase.STUCK and granted.size() == 2, "%s" % [hurt])
	_giant._left = 0.05
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING or _giant.phase == ZonesGiant.Phase.RAGING)
	_check("si arrabbia una volta sola", _giant.phase == ZonesGiant.Phase.WARNING)


# Il prossimo colpo del gigante è questo, e sta per arrivare.
func _next_blow(blow: ZonesGiant.Blow) -> void:
	_giant._next = blow
	_giant._begin(ZonesGiant.Phase.CALM, 0.05)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
	await _frames(2)


# Il domatore passa dove il colpo non arriva, e lo si aspetta.
func _dodge_giant() -> void:
	var spot: Vector2 = _giant.spot()
	for n: int in 16:
		var at: Vector2 = spot + Vector2.from_angle(TAU * n / 16.0) * 9.0
		if not _giant.threatens(at) and at.distance_to(_giant._home) < _config.lair_radius - 2.0:
			await _put(at)
			break
	await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING)
	await _frames(1)


# Il suo corpo in 3D (passo B5): la mano arriva proprio dove dice il gigante, quando lo dice lui.
func _body_checks() -> void:
	_disarm()
	# Prende venti colpi di fila: nessuno deve cadere, o la partita finisce.
	for told: Signal in [_giant.tamer_struck, _giant.monster_struck, _horde.tamer_hit]:
		for link: Dictionary in told.get_connections():
			told.disconnect(link["callable"])
	var body: ZonesGiantBody = _giant_view.body()
	_check("il gigante ha il suo corpo", body != null)
	if body == null:
		return
	var model: BossModel = body.model()
	var center: Vector2 = _config.lair
	await _put(center + Vector2(10.0, 0.0))
	_lair._open_up()
	await _frames(3)
	_check("prima di entrare non si vede: è sotto terra", _giant.phase == ZonesGiant.Phase.BURIED and not _giant_view.visible and _entrance_view.has_scarf())
	_lair.on_entered()
	await _frames(2)
	_check("entrati, è in piedi dalla parte del varco", _giant_view.visible and body._stand.distance_to(center + center.direction_to(Vector2.ZERO) * _entrance.entrance_of().boss_ahead) < 1.0 and not model.is_down(), str(body._stand - center))
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	await _frames(30)
	var walks: bool = model.current_movement() == BossModel.WALK
	_check("cammina incontro al domatore", walks or body._stand.distance_to(_at()) < _config.giant_near + 1.0, model.current_movement())
	# Ogni colpo, da vicino e da lontano, da più parti.
	for blow: ZonesGiant.Blow in [ZonesGiant.Blow.STOMP, ZonesGiant.Blow.SWEEP, ZonesGiant.Blow.LINE]:
		var called: String = ["manata", "spazzata", "colpo della linea"][blow]
		var worst: float = 0.0
		var stuck: float = 0.0
		var step: float = 0.0
		var arms: Dictionary[String, bool] = {}
		var same: bool = true
		var closed: float = 0.0
		for far: float in [3.0, 7.0, 12.0]:
			for turn: float in [0.4, 2.5, 4.6]:
				await _put(_giant.spot() + Vector2.from_angle(turn) * far)
				await _next_blow(blow)
				var hand: String = body._hand
				var before: Vector2 = body._stand
				var wait: Array[float] = [0.0]
				while _giant.phase == ZonesGiant.Phase.WARNING:
					await _frames(1)
					wait[0] = maxf(wait[0], body._stand.distance_to(before))
					before = body._stand
				step = maxf(step, wait[0])
				same = same and body._hand == hand
				arms[hand] = true
				worst = maxf(worst, _hand_off(body))
				# Resta piantata anche se il colpo ha preso: qui si guarda dove sta la mano.
				_giant._begin(ZonesGiant.Phase.STUCK, 1.0)
				await _frames(12)
				stuck = maxf(stuck, _hand_off(body))
				closed = maxf(closed, model.position.distance_to(TerrainData.ground(_giant_view.terrain, body._stand)))
		_check("%s: quando colpisce la mano è lì" % called, worst < 1.2, "al peggio a %.2f" % worst)
		_check("%s: e lì resta piantata" % called, stuck < 0.8, "al peggio a %.2f" % stuck)
		_check("%s: si sposta correndo, mai di colpo" % called, step < 1.2, "al più %.2f a fotogramma" % step)
		_check("%s: la mano che minaccia è quella che colpisce, e le usa tutte e due" % called, same and arms.size() == 2, str(arms.keys()))
		_check("%s: il corpo sta sul terreno" % called, closed < 2.0, "%.2f" % closed)
	_check("dove batte la terra si apre", body.crater().standing() > 0 and body.rubble() != null)
	_giant._begin(ZonesGiant.Phase.CALM, 3.0)
	await _frames(70)
	_check("poi si richiude", body.crater().standing() == 0, str(body.crater().standing()))
	_giant._begin(ZonesGiant.Phase.STUCK, 1.0)
	await _frames(6)
	_giant._at = body._stand
	_giant._begin(ZonesGiant.Phase.LIFTING, _config.giant_lift)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	_check("e libera la mano anche se non deve spostarsi", not model.current_movement() in [BossModel.STUCK, BossModel.STUCK_LEFT], model.current_movement())
	_giant.enraged.emit()
	_giant._begin(ZonesGiant.Phase.RAGING, _config.giant_rage)
	await _frames(3)
	_check("si infuria: urla, e la massa resta accesa", model.current_movement() == BossModel.ROAR and model.ember > 0.0)
	_giant._begin(ZonesGiant.Phase.FALLING, 0.0)
	body.act(BossModel.FALL, 0.0, _giant.spot(), Vector2.UP)
	await _frames(3)
	_check("e cade", model.current_movement() == BossModel.FALL)


# Un combattimento nella tana da registrare col Movie Maker di Godot (--only=film --part=0..3): quattro
# pezzi, da montare. Le righe TAGLIO dicono i fotogrammi buoni. Con --no-entrance si comincia già in battaglia.
func _film_checks() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	for told: Signal in [_giant.tamer_struck, _giant.monster_struck, _horde.tamer_hit]:
		for link: Dictionary in told.get_connections():
			told.disconnect(link["callable"])
	if _part == 9:
		await _rise_shots()
		return
	if _part >= 4:
		await _entrance_film()
		return
	var plain: TechniqueData = _hitter(false)
	if _part == 3:
		var spot: int = int(_option("--spot=", -1.0))
		await _put(_rise_spots()[spot] if spot >= 0 else Vector2(60.0, 60.0))
		_look(Vector2.UP)
		# Prima se ne va il suggerimento dei tasti; poi si vede il posto com'era.
		await _frames(300)
		var from: int = _roll()
		await _frames(40)
		_run_system._elapsed = 1199.95
		await _frames(50)
		await _glide(_giant._home + Vector2(0.0, _config.giant_rise_radius + 2.0))
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
		await _film_blow(plain, 2)
		_cut(from)
		return
	_lair._open_up()
	await _put(_config.lair + Vector2(0.0, 13.0))
	_look(Vector2.UP)
	if _part == 0:
		_giant_view.visible = true
		await _frames(20)
		var start: int = _roll()
		await _frames(45)
		_lair.on_entered()
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
		_giant._next = ZonesGiant.Blow.STOMP
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
		await _film_blow(plain, 2)
		_cut(start)
		return
	_lair.on_entered()
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	if _part == 2:
		_giant.hits = ceili(_config.giant_stagger * _config.giant_rage_at)
		_giant.stagger_changed.emit(_giant.hits, _config.giant_stagger)
		_giant._begin(ZonesGiant.Phase.STUCK, 0.05)
	else:
		_giant._next = ZonesGiant.Blow.SWEEP
	var began: int = _roll()
	for n: int in 2:
		if _part == 2 and n == 1:
			_giant.hits = _config.giant_stagger - 1
		elif n == 1:
			_giant._next = ZonesGiant.Blow.LINE
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
		await _film_blow(plain, 1)
	if _part == 2 and _giant.phase < ZonesGiant.Phase.SPENT:
		_giant._fall()
	_cut(began)


# Il domatore esce di corsa dall'area, poi le mosse prendono la mano rimasta a terra.
func _film_blow(move: TechniqueData, hits: int) -> void:
	await _frames(12)
	var away: Vector2 = _at()
	for far: float in [2.5, 4.0, 6.0, 8.0, 11.0, 14.0]:
		for n: int in 16:
			var at: Vector2 = _at() + Vector2.from_angle(PI * 0.5 + TAU * n / 16.0) * far
			if away == _at() and not _giant.threatens(at) and at.distance_to(_giant._home) < _config.lair_radius - 2.0:
				away = at
	await _glide(away)
	await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING)
	if _giant.phase != ZonesGiant.Phase.STUCK:
		return
	await _frames(25)
	for n: int in hits:
		# Solo a lui: dal Tempo partirebbe anche il lampo che chiude una raffica, che qui non c'è.
		_giant.on_shot_landed(0, move, _giant._paw, _giant._paw, _giant._paw)
		await _frames(14)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM or _giant.phase >= ZonesGiant.Phase.SPENT)
	await _frames(25)


func _glide(to: Vector2) -> void:
	while _at().distance_to(to) > 0.2:
		var at: Vector2 = _at().move_toward(to, 7.0 * get_process_delta_time())
		_tamer.global_position = Vector3(at.x, 0.0, at.y)
		_tamer._stand_on_ground()
		_tamer.position_changed.emit(_tamer.global_position)
		await get_tree().process_frame


func _roll() -> int:
	# --blind: si registrano solo i suoni.
	RenderingServer.render_loop_enabled = not "--blind" in OS.get_cmdline_user_args()
	return Engine.get_process_frames()


func _cut(from: int) -> void:
	print("TAGLIO %d %d %d" % [_part, from + 4, Engine.get_process_frames()])


# La scena in cui il boss entra nella tana, guardata tutta.
func _entrance_checks() -> void:
	_lair._open_up()
	var center: Vector2 = _config.lair
	var way: Vector2 = center.direction_to(Vector2.ZERO)
	await _put(center + way * (_config.lair_radius + 4.0))
	await _frames(60)
	_check("la tana aperta è vuota, con la sciarpa in mezzo", not _giant_view.visible and _entrance_view.has_scarf() and _giant._alive > 60, "%d attorno" % _giant._alive)
	await _mount(KEY_1)
	# Un mostro ferito: la sua barretta nella scena non si vede.
	_health._set_life(1, 9.0)
	await _frames(2)
	var life: Array = [_tamer.hp, _health._life.duplicate()]
	var shots: PackedInt32Array = PackedInt32Array()
	var seen_from: int = 99
	var gap: float = 0.0
	var eye: float = 99.0
	var off: float = -99.0
	var fast: float = 0.0
	var turned: float = 0.0
	var named: String = ""
	var scarf_in: bool = false
	var scarf_out: bool = true
	var clock: float = _run_system._elapsed
	var frames: int = 0
	var worst_step: String = ""
	var bright: int = 0
	_lair.on_entered()
	await _frames(1)
	_check("confermato, il gioco è fermo e si guarda la scena", _entrance.is_playing() and _time.sim_speed == 0.0 and _ride.mounted() < 0 and not _monster_bars.visible, "%.2f" % _time.sim_speed)
	var model: BossModel = _giant_view.body().model()
	var before: Vector2 = _at()
	var index: int = 0
	var turn: float = _tamer._model.rotation.y
	Input.action_press(&"move_right")
	var scene: Array[ZonesShot] = _entrance.config.shots
	var slowest: float = 1.0
	var hits: PackedVector2Array = PackedVector2Array()
	var struck: Callable = func(strength: float) -> void:
		if strength >= 1.0:
			hits.append(Vector2(_hand_off_spot(scene), _at().distance_to(_entrance._ground(scene[_entrance.shot_index()].slam_spot))))
	_giant_view.planted.connect(struck)
	var dodged: int = -1
	# Per quanto il domatore guarda dalla parte sbagliata, quando ha avuto il tempo di girarsi; e quanto si spostano i mostri.
	var away_for: float = 0.0
	var astray: float = 0.0
	var astray_in: String = ""
	var strayed: float = 0.0
	var places: PackedVector2Array = PackedVector2Array()
	var clear: float = 99.0
	var clear_in: String = ""
	while _entrance.is_playing() and frames < 60 * 60:
		var shot: int = _entrance.shot_index()
		var plan: ZonesShot = scene[shot]
		var since: float = _entrance._at - (plan.tamer_look_then_at if plan.tamer_look_then_at > 0.0 and _entrance._at > plan.tamer_look_then_at else 0.0)
		# Una cosa svelta la insegue: conta per quanto tempo guarda altrove. Gli ultimi gradi li fanno gli occhi: il boss in piedi è quasi sopra di lui, e il collo arriva a 62.
		away_for = away_for + 1.0 / 60.0 if shot == index and since > 0.7 and _tamer._model.gaze_off() > 18.0 else 0.0
		if away_for > astray:
			astray = away_for
			astray_in = "inquadratura %d a %.1f, di %.0f gradi" % [shot + 1, _entrance._at, _tamer._model.gaze_off()]
		if places.is_empty() and frames > 5:
			places = _squad._world_positions.duplicate()
		for i: int in places.size():
			strayed = maxf(strayed, places[i].distance_to(_squad._world_positions[i]) if not _squad._is_out(i) else 0.0)
		slowest = minf(slowest, _entrance._pace)
		if _tamer._model.current_movement() == TamerModel.DODGE and dodged < 0:
			dodged = shot
		if dodged >= 0:
			var room: Array = _room_to_boss(model)
			if room[0] < clear:
				clear = room[0]
				clear_in = "inquadratura %d a %.2f, %s" % [shot + 1, _entrance._at, room[1]]
		if not shot in shots:
			shots.append(shot)
		if _giant_view.visible:
			seen_from = mini(seen_from, shot)
			gap = maxf(gap, model.face_gap())
		eye = minf(eye, _rig.global_position.y - _tamer.terrain.height_at(Vector2(_rig.global_position.x, _rig.global_position.z)))
		off = maxf(off, _at().distance_to(center) - _config.lair_radius)
		if shot == index:
			if _at().distance_to(before) * 60.0 > fast and not scene[shot].tamer_darts:
				fast = _at().distance_to(before) * 60.0
				worst_step = "inquadratura %d" % (shot + 1)
			turned = maxf(turned, absf(angle_difference(turn, _tamer._model.rotation.y)) * 60.0)
		scarf_in = scarf_in or (shot == 1 and _entrance_view.has_scarf())
		scarf_out = scarf_out and (shot < 3 or not _entrance_view.has_scarf())
		bright += 1 if _entrance_view.light_share() >= 1.0 else 0
		if not _entrance_view.shown_name().is_empty():
			named = _entrance_view.shown_name()
		index = shot
		before = _at()
		turn = _tamer._model.rotation.y
		if frames in [90, 400, 900]:
			for code: Key in [KEY_SPACE, KEY_ESCAPE, KEY_M, KEY_E, KEY_Q, KEY_1]:
				await _key(code)
			before = _at()
			turn = _tamer._model.rotation.y
		await _frames(1)
		frames += 1
	Input.action_release(&"move_right")
	_giant_view.planted.disconnect(struck)
	_check("tutte le inquadrature, in ordine", shots == PackedInt32Array(range(scene.size())), str(shots))
	_check("lui si vede solo da quando la mano sale", seen_from == 3, str(seen_from))
	_check("il colpo cade una volta sola, dov'era il domatore, e lui non c'è più", hits.size() == 1 and hits[0].x < 1.0 and hits[0].y > 1.7, str(hits))
	_check("si è buttato di lato, al rallentatore", dodged >= 0 and scene[dodged].tamer_darts and slowest < 0.3, "inquadratura %d, tempo a %.2f" % [dodged + 1, slowest])
	_check("buttandosi non attraversa mai braccia e mani del boss", clear > 0.3, "%.2f, %s" % [clear, clear_in])
	_check("la maschera non si apre mai", gap < 0.02, "%.3f" % gap)
	_check("la telecamera non va mai sotto terra", eye >= CameraRig.SCENE_MARGIN - 0.05, "%.2f" % eye)
	_check("il domatore resta nella tana, e cammina piano anche tenendo premuto un tasto", off < 0.0 and fast < 1.6 and fast > 0.9, "%.2f al secondo, %s" % [fast, worst_step])
	_check("guarda sempre quello che deve guardare", astray < 0.5, "%.2f secondi, %s" % [astray, astray_in])
	_check("i suoi mostri restano dove stanno, da uno stacco all'altro", strayed < 0.3, "%.2f" % strayed)
	_check("la luna non cambia posto", scene.all(func(one: ZonesShot) -> bool: return one.slam_at > 1.0 or one.moon_behind == scene[0].moon_behind))
	_check("si volta senza scatti", turned < 9.0, "%.1f" % turned)
	_check("la sciarpa c'è, poi la terra se la mangia", scarf_in and scarf_out)
	_check("la luce della scena resta accesa fino in fondo", bright >= frames - 2, "%d su %d" % [bright, frames])
	_check("compare il suo nome", named == _config.boss.title(), named)
	_check("nessuno si è fatto male, e l'orologio è fermo", _tamer.hp == life[0] and _health._life == life[1] and _run_system._elapsed == clock)
	await _entrance_end_checks()
	_check("i tasti premuti nella scena non hanno fatto niente", not _time.focus_active and not _time._menu)


# Quanto spazio c'è fra le ossa del domatore e quelle di braccia e mani del boss, e quali sono le più vicine.
func _room_to_boss(model: BossModel) -> Array:
	var mine: Array = _bars(_tamer._model._skeleton, ["hips-chest", "chest-head", "thighL-shinL", "shinL-footL", "thighR-shinR", "shinR-footR", "foreL-handL", "foreR-handR"])
	var links: Array = []
	for arm: String in ["FL", "FR", "BL", "BR"]:
		links.append("fore%s-hand%s" % [arm, arm])
		for i: int in 5:
			links.append("hand%s-f%s%da" % [arm, arm, i])
			links.append("f%s%da-f%s%db" % [arm, i, arm, i])
	var best: Array = [99.0, ""]
	for his: Array in _bars(model._skeleton, links):
		for own: Array in mine:
			var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(his[1], his[2], own[1], own[2])
			if near[0].distance_to(near[1]) < best[0]:
				best = [near[0].distance_to(near[1]), "%s e %s" % [his[0], own[0]]]
	return best


# Un dito finisce più in là del suo ultimo osso: si allunga di altrettanto.
func _bars(skeleton: Skeleton3D, links: Array) -> Array:
	var bars: Array = []
	for link: String in links:
		var ends: PackedStringArray = link.split("-")
		var from: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(ends[0])).origin
		var to: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(ends[1])).origin
		bars.append([link, from, to + (to - from if ends[1].begins_with("f") and ends[1].ends_with("b") else Vector3.ZERO)])
	return bars


# L'ingresso di un boss che ha una scena sua (il Padrone, il Coro). Il colpo o glielo devia un mostro, e il domatore non si muove, o il domatore si butta: lo dicono le inquadrature.
func _entrance_own_checks() -> void:
	_lair._open_up()
	var center: Vector2 = _config.lair
	await _put(center + center.direction_to(Vector2.ZERO) * (_config.lair_radius + 4.0))
	await _frames(60)
	var life: Array = [_tamer.hp, _health._life.duplicate(), _run_system._elapsed]
	var scene: Array[ZonesShot] = _entrance.entrance_of().shots
	_check("ha una scena tutta sua", scene != _entrance.config.shots and scene.size() > 10, str(scene.size()))
	var parried: bool = scene.any(func(one: ZonesShot) -> bool: return one.parried_by >= 0)
	var slows: bool = scene.any(func(one: ZonesShot) -> bool: return one.slow.z > 0.0)
	var body: ZonesGiantBody = _giant_view.body()
	var model: BossModel = body.model()
	var parries: Array[Vector3] = []
	_entrance.boss_parried.connect(func(_to: Vector2) -> void:
		parries.append(_entrance.parried_hand))
	var hits: Array[float] = []
	_giant_view.planted.connect(func(strength: float) -> void:
		if strength >= 1.0:
			hits.append(_at().distance_to(Vector2(body.strikes_at().x, body.strikes_at().z))))
	var shots: PackedInt32Array = PackedInt32Array()
	var index: int = -1
	var before: Vector2 = Vector2.ZERO
	var places: PackedVector2Array = PackedVector2Array()
	var boss_place: Vector3 = Vector3.ZERO
	var turn: float = 0.0
	var worst: Dictionary[String, float] = {"eye": 99.0, "fast": 0.0, "turned": 0.0, "away": 0.0, "strayed": 0.0, "slid": 0.0, "leap": 0.0}
	var where: Dictionary[String, String] = {"eye": "", "fast": "", "turned": "", "away": "", "strayed": "", "slid": ""}
	var away_for: float = 0.0
	var named: String = ""
	var slowest: float = 1.0
	var torn: bool = false
	var frames: int = 0
	var dodged: bool = false
	var cuts: SceneCutWatch = _watch_cuts()
	Input.action_press(&"move_right")
	_lair.on_entered()
	await _frames(1)
	while _entrance.is_playing() and frames < 60 * 90:
		cuts.look("--tell" in OS.get_cmdline_user_args())
		var shot: int = _entrance.shot_index()
		var plan: ZonesShot = scene[shot]
		var spot: String = "inquadratura %d a %.2f" % [shot + 1, _entrance._at]
		if not shot in shots:
			shots.append(shot)
		var eye: float = _rig.global_position.y - _tamer.terrain.height_at(Vector2(_rig.global_position.x, _rig.global_position.z))
		if eye < worst["eye"]:
			worst["eye"] = eye
			where["eye"] = spot
		# Il collo arriva a 62 gradi: con lui quasi sopra gli ultimi li fanno gli occhi.
		var since: float = _entrance._at - (plan.tamer_look_then_at if plan.tamer_look_then_at > 0.0 and _entrance._at > plan.tamer_look_then_at else 0.0)
		away_for = away_for + 1.0 / 60.0 if shot == index and since > 0.7 and _tamer._model.gaze_off() > 18.0 else 0.0
		if away_for > worst["away"]:
			worst["away"] = away_for
			where["away"] = "%s, di %.0f gradi" % [spot, _tamer._model.gaze_off()]
		dodged = dodged or _tamer._model.current_movement() == TamerModel.DODGE
		if shot == index:
			var speed: float = _at().distance_to(before) * 60.0
			if speed > worst["fast"] and not plan.tamer_darts:
				worst["fast"] = speed
				where["fast"] = spot
			var spin: float = absf(angle_difference(turn, _tamer._model.rotation.y)) * 60.0
			if spin > worst["turned"]:
				worst["turned"] = spin
				where["turned"] = spot
			# Lui non lo si vede mai spostarsi: a ogni buio è da un'altra parte.
			if plan.boss_seen and plan.slam_at <= 0.0:
				var slid: float = body.global_position.distance_to(boss_place)
				if slid > worst["slid"]:
					worst["slid"] = slid
					where["slid"] = spot
		# Fra un buio e l'altro i mostri non si muovono (chi gli salta sulla mano sì). La prima inquadratura è la camminata.
		var leaps: bool = _squad._stage_leaper >= 0
		if leaps:
			for i: int in _squad._world_positions.size():
				if _squad._place_of(i) == _squad._stage_leaper:
					worst["leap"] = maxf(worst["leap"], _squad._leap_lift[i])
		if shot == 0 or shot == 1 and index == 0 or plan.dark.x >= 1.0 or places.is_empty() or leaps:
			places = _squad._world_positions.duplicate()
		else:
			for i: int in places.size():
				if not _squad._is_out(i) and places[i].distance_to(_squad._world_positions[i]) > worst["strayed"]:
					worst["strayed"] = places[i].distance_to(_squad._world_positions[i])
					where["strayed"] = spot
		slowest = minf(slowest, _entrance._pace)
		torn = torn or model.face_gap() > 0.02
		if not _entrance_view.shown_name().is_empty():
			named = _entrance_view.shown_name()
		index = shot
		before = _at()
		boss_place = body.global_position
		turn = _tamer._model.rotation.y
		if frames in [90, 900, 2100]:
			for code: Key in [KEY_SPACE, KEY_ESCAPE, KEY_M, KEY_E, KEY_Q, KEY_1]:
				await _key(code)
			before = _at()
			boss_place = body.global_position
			turn = _tamer._model.rotation.y
			index = _entrance.shot_index()
		await _frames(1)
		frames += 1
	Input.action_release(&"move_right")
	_check("tutte le inquadrature, in ordine", shots == PackedInt32Array(range(scene.size())), str(shots))
	_check("la telecamera non va mai sotto terra", worst["eye"] >= CameraRig.SCENE_MARGIN - 0.05, "%.2f, %s" % [worst["eye"], where["eye"]])
	_check("il domatore guarda sempre quello che deve guardare", worst["away"] < 0.5, "%.2f secondi, %s" % [worst["away"], where["away"]])
	_check("cammina piano, e si butta solo se nessuno devia il colpo", worst["fast"] < 1.6 and dodged != parried, "%.2f al secondo, %s" % [worst["fast"], where["fast"]])
	_check("si volta senza scatti", worst["turned"] < 9.0, "%.1f, %s" % [worst["turned"], where["turned"]])
	_check("lui non lo si vede mai spostarsi", worst["slid"] < 0.05, "%.2f, %s" % [worst["slid"], where["slid"]])
	_check("i mostri restano dove stanno, fra un buio e l'altro", worst["strayed"] < 0.3, "%.2f, %s" % [worst["strayed"], where["strayed"]])
	var meant: Vector3 = Vector3.INF
	for one: ZonesShot in scene:
		if one.parried_by >= 0:
			meant = _entrance._spot(one.parry_at)
	_check("un mostro gli prende la mano, una volta sola, proprio dov'è la mano", parries.size() == 1 and parries[0].distance_to(meant) < 1.6 and worst["leap"] > 3.0 or not parried and parries.is_empty(), "%s, a %s, alto %.1f" % [parries.size(), parries[0] - meant if not parries.is_empty() else Vector3.INF, worst["leap"]])
	_check("il colpo cade di fianco al domatore, vicino ma non addosso", hits.size() == 1 and hits[0] > 1.8 and hits[0] < 4.0, str(hits))
	_check("al rallentatore, se la scena ce l'ha", (slowest < 0.3) == slows, "%.2f" % slowest)
	_check("la faccia non si strappa", not torn)
	_check_cuts(cuts)
	_check("compare il suo nome", named == _config.boss.title(), named)
	_check("nessuno si è fatto male, e l'orologio è fermo", _tamer.hp == life[0] and _health._life == life[1] and _run_system._elapsed == life[2])
	await _entrance_end_checks(_entrance.entrance_of())
	_check("i tasti premuti nella scena non hanno fatto niente", not _time.focus_active and not _time._menu)


# La stessa scena saltata con Invio, con la vena del sonno spezzata.
func _entrance_skip_checks() -> void:
	$Main/ZonesErrands.sleep_broken.emit()
	_lair._open_up()
	await _put(_config.lair + _config.lair.direction_to(Vector2.ZERO) * (_config.lair_radius + 4.0))
	await _frames(60)
	_lair.on_entered()
	await _frames(4)
	await _key(KEY_ENTER)
	_check("un Invio premuto subito non la salta", _entrance.is_playing())
	await _frames(200)
	_check("un altro tasto nemmeno", _entrance.is_playing())
	await _key(KEY_ENTER)
	await _frames(1)
	_check("Invio la salta", not _entrance.is_playing() and _entrance_view.light_share() == 0.0 and not _entrance_view.has_scarf())
	await _entrance_end_checks(_entrance.entrance_of())
	_check("con la vena del sonno esce intontito, e si può colpire", _giant.phase == ZonesGiant.Phase.DOZING and _giant.is_open())


# Davanti a lui, a un colpo dalla fine; attorno restano pochi nemici. Il duello qui non si apre: si guarda chi lo chiede.
func _before_the_fall() -> Array[float]:
	var asked: Array[float] = []
	for link: Dictionary in _run_system.boss_requested.get_connections():
		_run_system.boss_requested.disconnect(link["callable"])
	_run_system.boss_requested.connect(func(at: float) -> void: asked.append(at))
	_entrance.plays = false
	_lair._open_up()
	_lair.on_entered()
	await _put(_config.lair + Vector2(0.0, 9.0))
	await _until(func() -> bool: return _giant.is_fighting())
	_entrance.plays = true
	for i: int in _horde._count:
		if _horde._band[i] == ZonesGiant.BAND and i % 9 != 0:
			_horde._hp[i] = 0.0
			_horde._dead_pending += 1
			_horde.band_returned.emit(ZonesGiant.BAND, 1)
	_giant._begin(ZonesGiant.Phase.STUCK, 3.0)
	_giant.hits = _config.giant_stagger - 1
	return asked


func _alive_around() -> int:
	var count: int = 0
	for i: int in _horde._count:
		count += 1 if _horde._hp[i] > 0.0 and _horde._band[i] == ZonesGiant.BAND else 0
	return count


# La scena in cui cade, guardata tutta, fino al duello che riparte dai suoi occhi.
func _fall_checks() -> void:
	_disarm()
	var asked: Array[float] = await _before_the_fall()
	var life: Array = [_tamer.hp, _health._life.duplicate(), _run_system._elapsed]
	# Come se la raffica si stesse ancora guardando.
	_time.on_scene_held(true)
	_time.shot_landed.emit(0, _hitter(false), _giant._paw, _giant._paw, _giant._paw)
	_giant_view.body().model().ember = _config.boss.body.lair_rage_glow
	await _frames(60)
	_check("aspetta la fine della raffica", _giant.phase == ZonesGiant.Phase.SPENT and not _entrance.is_playing())
	_time.on_scene_held(false)
	await _until(func() -> bool: return _entrance.is_playing())
	var many: int = _alive_around()
	_check("attorno c'è di nuovo un'orda", many >= _config.giant_fall_crowd - 5, "%d" % many)
	_check("mentre si guarda non si apre nessuna schermata", _time.sim_speed == 0.0 and _time._scene and not $Main/VolumeEffects.visible and not $Main/AttackEffects.visible)
	var model: BossModel = _giant_view.body().model()
	_check("quando crolla la rabbia di metà barra gli si spegne in gola", model.ember == 0.0 or not _config.boss.body.comes_in_dark(), "%.2f" % model.ember)
	var shots: PackedInt32Array = PackedInt32Array()
	var gap: float = 0.0
	var eye: float = 99.0
	var dark: float = 1.0
	var lit: float = 0.0
	var flew: int = 0
	var left: int = 999
	var seen: float = 0.0
	var frames: int = 0
	var scene: ZonesEntranceConfig = _entrance.fall_of()
	var shuts: bool = scene.shots.any(func(one: ZonesShot) -> bool: return one.eyes_shut != Vector2.ZERO)
	_check("la scena è la sua", scene == (_config.boss.body.fall_scene if _config.boss.body.fall_scene != null else _entrance.fall_config))
	var cuts: SceneCutWatch = _watch_cuts()
	Input.action_press(&"move_right")
	while _entrance.is_playing() and frames < 60 * 20:
		cuts.look("--tell" in OS.get_cmdline_user_args())
		var shot: int = _entrance.shot_index()
		if not shot in shots:
			shots.append(shot)
		gap = maxf(gap, model.face_gap())
		eye = minf(eye, _rig.global_position.y - _tamer.terrain.height_at(Vector2(_rig.global_position.x, _rig.global_position.z)))
		var on_now: float = _giant_view.body()._lit
		if shot == 1:
			dark = minf(dark, on_now)
			left = mini(left, _alive_around())
		elif shot == scene.shots.size() - 1:
			lit = maxf(lit, on_now)
			var eyes: PackedVector3Array = model.eyes()
			for at: Vector3 in eyes:
				var on: Vector2 = _rig.unproject_position(at) / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)
				seen = maxf(seen, maxf(absf(on.x), absf(on.y)))
		var up: int = 0
		for i: int in _horde._count:
			up += 1 if _horde._hp[i] > 0.0 and _horde._lift_left[i] > 0.0 else 0
		flew = maxi(flew, up)
		if frames == 90:
			for code: Key in [KEY_SPACE, KEY_ESCAPE, KEY_M, KEY_E, KEY_Q, KEY_1]:
				await _key(code)
		await _frames(1)
		frames += 1
	Input.action_release(&"move_right")
	_check("tutte le inquadrature, in ordine, e dura quanto deve", shots == PackedInt32Array(range(scene.shots.size())) and absf(frames / 60.0 - scene.seconds()) < 1.0, "%s, %.1f s" % [shots, frames / 60.0])
	_check("la maschera resta chiusa", gap < 0.02, "%.3f" % gap)
	_check_cuts(cuts)
	_check("la telecamera non va mai sotto terra", eye >= CameraRig.SCENE_MARGIN - 0.05, "%.2f" % eye)
	_check("l'onda li fa volare via tutti", flew >= many - 2, "%d su %d" % [flew, many])
	_check("poi non c'è più nessuno", left == 0, "%d" % left)
	_check("i suoi occhi si spengono e si riaccendono" if shuts else "i suoi occhi non si spengono mai", (dark < 0.01) == shuts and lit > 0.99, "%.1f, %.1f" % [dark, lit])
	_check("la telecamera gli finisce negli occhi", seen < 0.4, "%.2f" % seen)
	_check("nessuno si è fatto male, e l'orologio è fermo", _tamer.hp == life[0] and _health._life == life[1] and _run_system._elapsed == life[2])
	await _fall_end_checks(asked)


# La stessa scena saltata con Invio.
func _fall_skip_checks() -> void:
	_disarm()
	var asked: Array[float] = await _before_the_fall()
	_time.shot_landed.emit(0, _hitter(false), _giant._paw, _giant._paw, _giant._paw)
	await _until(func() -> bool: return _entrance.is_playing())
	await _frames(4)
	await _key(KEY_ENTER)
	_check("un Invio premuto subito non la salta", _entrance.shot_index() == 0)
	await _frames(80)
	await _key(KEY_ENTER)
	await _frames(8)
	_check("Invio la salta", not _entrance.is_playing())
	_check("anche saltata, attorno non c'è più nessuno", _alive_around() == 0)
	await _fall_end_checks(asked)


# Come finisce, che la si guardi o la si salti.
func _fall_end_checks(asked: Array[float]) -> void:
	_check("il duello è chiesto una volta", asked.size() == 1 and _giant.phase == ZonesGiant.Phase.DONE, "%d" % asked.size())
	_check("col boss a terra e i suoi occhi accesi davanti alla telecamera", _gate.snapshot().boss_starts_down and _gate._on_eyes and _giant_view.body()._lit > 0.99 and _rig.global_position.distance_to(_entrance._eyes) < 2.0, "%.1f" % _rig.global_position.distance_to(_entrance._eyes))
	await _frames(30)
	_check("e fino ad allora resta tutto fermo lì", _time.sim_speed == 0.0 and _rig.global_position.distance_to(_entrance._eyes) < 2.0)


# Alle 20:00: la versione corta, in tanti posti della mappa; una volta guardata tutta, dal posto peggiore.
func _rise_checks() -> void:
	_disarm()
	var worst: float = 0.0
	var where: Vector2 = Vector2.ZERO
	var plain: float = 0.0
	var spots: PackedVector2Array = _rise_spots()
	_entrance._now = _entrance.rise_of()
	var solids: PackedVector3Array = _moor._solids
	for at: Vector2 in spots:
		# Quelle dentro l'anello sprofondano, e l'anello si alza.
		_entrance._solids = _moor.solids_around(at)
		var ahead: float = _entrance._now.boss_ahead
		var way: Vector2 = _entrance._clearest(Vector2.UP, func(to: Vector2) -> Vector2: return at - to * ahead)
		var left: float = _covered(at, way)
		plain += _covered(at, Vector2.UP)
		if left > 0.6:
			print("coperto %s %.2f (girata a caso %.2f)" % [at, left, _covered(at, Vector2.UP)])
		if left > worst:
			worst = left
			where = at
	_entrance._solids = solids
	_check("dovunque sbuchi, niente colline o costruzioni davanti alla telecamera", worst < 0.6 and plain > worst, "%d posti, al peggio %.2f a %s; girata a caso %.1f in tutto" % [spots.size(), worst, where, plain])
	if where == Vector2.ZERO:
		where = _config.strongholds[1].center
	await _put(where)
	await _frames(60)
	_run_system._elapsed = 1199.95
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.RISING)
	var spot: Vector2 = _giant.spot()
	await _put(spot + Vector2(0.0, _config.giant_rise_radius + 2.0))
	await _until(func() -> bool: return _entrance.is_playing())
	var life: Array = [_tamer.hp, _health._life.duplicate()]
	_check("sbuca lui, e comincia la scena", _giant.phase == ZonesGiant.Phase.ENTERING and _time.sim_speed == 0.0 and _giant_view.visible == _entrance.rise_of().shots[0].boss_seen)
	_check("le costruzioni attorno sono sprofondate", _moor._sunk >= 1.0 and ($Main/ZonesObstacleView as Node3D).position.y < -20.0 and _moor.rock_material.get_shader_parameter(&"sunk").w > 20.0)
	_check("finirà dov'era il cerchio", _entrance.boss_at().distance_to(spot) < 0.1, "%.2f" % _entrance.boss_at().distance_to(spot))
	_check("i suoi sono già lì attorno", _alive_around() > 30, "%d" % _alive_around())
	var model: BossModel = _giant_view.body().model()
	var shots: PackedInt32Array = PackedInt32Array()
	var gap: float = 0.0
	var eye: float = 99.0
	var named: String = ""
	var frames: int = 0
	var scene: ZonesEntranceConfig = _entrance.rise_of()
	var moved: float = 0.0
	var apart: float = 99.0
	var stood: Vector2 = Vector2.INF
	var cuts: SceneCutWatch = _watch_cuts()
	Input.action_press(&"move_right")
	while _entrance.is_playing() and frames < 60 * 20:
		cuts.look("--tell" in OS.get_cmdline_user_args())
		var stand: Vector2 = _giant_view.body()._stand if _giant_view.visible and scene.shots[_entrance.shot_index()].boss_seen else Vector2.INF
		if stand != Vector2.INF:
			moved = maxf(moved, stand.distance_to(stood) if stood != Vector2.INF else 0.0)
			apart = minf(apart, stand.distance_to(_at()))
		stood = stand
		if not _entrance.shot_index() in shots:
			shots.append(_entrance.shot_index())
		gap = maxf(gap, model.face_gap())
		eye = minf(eye, _rig.global_position.y - _tamer.terrain.height_at(Vector2(_rig.global_position.x, _rig.global_position.z)))
		if not _entrance_view.shown_name().is_empty():
			named = _entrance_view.shown_name()
		await _frames(1)
		frames += 1
	Input.action_release(&"move_right")
	_check("tutte le inquadrature, e dura quanto deve", shots == PackedInt32Array(range(scene.shots.size())) and absf(frames / 60.0 - scene.seconds()) < 1.0, "%s, %.1f s" % [shots, frames / 60.0])
	_check("finché lo si vede non cambia mai posto, e il domatore non lo tocca", moved < 0.05 and apart > 1.6 or not _config.boss.body.comes_in_dark(), "%.2f, %.2f" % [moved, apart])
	_check("la maschera resta chiusa", gap < 0.02, "%.3f" % gap)
	_check_cuts(cuts)
	_check("la telecamera non va mai sotto terra", eye >= CameraRig.SCENE_MARGIN - 0.05, "%.2f" % eye)
	_check("compare il suo nome", named == _config.boss.title(), named)
	_check("nessuno si è fatto male", _tamer.hp == life[0] and _health._life == life[1])
	_check("il domatore resta dentro l'anello di massi", _at().distance_to(_giant._home) < _config.lair_radius, "%.1f" % _at().distance_to(_giant._home))
	await _entrance_end_checks(_entrance.rise_of())
	# Anche la caduta, fuori dalla tana, si gira dalla parte libera.
	_entrance.on_fall_wanted(_giant._home)
	var hidden: float = 0.0
	for shot: ZonesShot in _entrance.fall_of().shots:
		hidden += _entrance._hidden(shot) if not shot.on_eyes else 0.0
	_check("anche quando cade", _entrance.is_playing() and hidden < 0.6, "%.2f" % hidden)


func _watch_cuts() -> SceneCutWatch:
	var fighter: ChoirFighter = _giant_view.body().model() as ChoirFighter
	var watch: SceneCutWatch = SceneCutWatch.new(_entrance, _rig, fighter._choir if fighter != null else null)
	add_child(watch)
	return watch


func _check_cuts(cuts: SceneCutWatch) -> void:
	_check("a ogni stacco tutti si mettono in posa per la telecamera nuova, nessun fotogramma storto", cuts.cuts > 1 and cuts.late == 0 and cuts.jumped < 0.15 and cuts.moved < 0.25 and cuts.turned < 20.0, "%d stacchi, %d in ritardo, la telecamera salta di %.2f; una maschera si sposta di %.2f e gira di %.0f gradi (%s)" % [cuts.cuts, cuts.late, cuts.jumped, cuts.moved, cuts.turned, cuts.where])
	cuts.queue_free()


# Quanto è coperta la scena corta, se sbuca in at ed è girata così.
func _covered(at: Vector2, way: Vector2) -> float:
	_entrance._face(way)
	_entrance._home = at - _entrance._way * _entrance.rise_of().boss_ahead
	var sum: float = 0.0
	for shot: ZonesShot in _entrance.rise_of().shots:
		sum += _entrance._hidden(shot)
	return sum


# Dove si prova: il centro degli otto luoghi, e una griglia su tutta la mappa.
func _rise_spots() -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for place: StrongholdData in _config.places:
		spots.append(place.center)
	var most: float = _giant.arena.size * 0.5 - _config.lair_radius - ZonesGiant.ARRIVES.y
	for x: int in 7:
		for z: int in 7:
			spots.append(Vector2(lerpf(-most, most, x / 6.0), lerpf(-most, most, z / 6.0)))
	return spots


# --only=film --part=9 --shots=<cartella> --spot=N (0-7 i luoghi, poi la griglia): la scena corta e la caduta, lì.
func _rise_shots() -> void:
	await _put(_rise_spots()[int(_option("--spot=", 0.0))])
	_look(Vector2.UP)
	await _frames(60)
	_run_system._elapsed = 1199.95
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.RISING)
	await _frames(60)
	await _still("sbuca_0_trema")
	await _put(_giant.spot() + Vector2(0.0, _config.giant_rise_radius + 2.0))
	await _until(func() -> bool: return _entrance.is_playing())
	await _stills("sbuca", _entrance.rise_of(), int(_option("--frames=", 3.0)))
	await _frames(100)
	await _still("sbuca_9_gioco")
	_giant._begin(ZonesGiant.Phase.STUCK, 3.0)
	_giant._begin(ZonesGiant.Phase.SPENT, _config.giant_spent)
	await _until(func() -> bool: return _entrance.is_playing())
	await _stills("sbuca_cade", _entrance.fall_of(), 2)


# Tante foto per inquadratura della scena che si gioca.
func _stills(called: String, scene: ZonesEntranceConfig, each: int) -> void:
	for index: int in scene.shots.size():
		for k: int in each:
			await _until(func() -> bool: return _entrance.shot_index() > index or not _entrance.is_playing() or _entrance._at >= scene.shots[index].seconds * (k + 0.5) / each and _entrance.shot_index() == index)
			await _still("%s_%d_%d" % [called, index + 1, k])
	await _until(func() -> bool: return not _entrance.is_playing())


# Dove si trovano tutti alla fine, che la si guardi o la si salti.
func _entrance_end_checks(scene: ZonesEntranceConfig = _entrance.config) -> void:
	var last: ZonesShot = scene.shots[-1]
	_check("il boss è dalla parte del varco, il domatore davanti", _giant_view.visible and _giant.spot().distance_to(_entrance.boss_at()) < 1.5 and _at().distance_to(_entrance._ground(last.tamer_to)) < 1.0, "%.1f, %.1f" % [_giant.spot().distance_to(_entrance.boss_at()), _at().distance_to(_entrance._ground(last.tamer_to))])
	var far: float = 0.0
	for k: int in _squad._world_positions.size():
		if not _squad._is_out(k):
			far = maxf(far, _squad._world_positions[k].distance_to(_entrance._ground(last.monsters[_squad._place_of(k)])))
	_check("i mostri dove li ha lasciati la scena", far < 3.0, "%.1f" % far)
	await _frames(20)
	var ready: int = 0
	for i: int in _horde._count:
		if _horde._band[i] == ZonesGiant.BAND and _horde._guided[i] == 0:
			ready += 1
	_check("si combatte: il gioco va, l'orda attacca", _giant.is_fighting() and _time.sim_speed == 1.0 and ready > 40, "%d nemici" % ready)
	_check("i segni sopra i nemici e i cerchi sotto i mostri ci sono di nuovo", float(_horde._material.get_shader_parameter(&"icons_off")) == 0.0 and (_squad._views[0].get_node("Halo") as Node3D).visible and _monster_bars.visible and not ($Main/HudCurtain as HudCurtain)._menu)
	await _frames(150)
	_check("la telecamera è tornata quella di sempre, girata verso di lui", _rig.fov == _rig.config.fov_degrees and _rig._eye_tilt > 30.0 and _rig._eye_tilt < 55.0 and _rig.global_position.y > 8.0, "%.1f gradi, lente %.1f" % [_rig._eye_tilt, _rig.fov])
	var from: Vector2 = _at()
	await _walk(Vector2.RIGHT, 20)
	_check("e il domatore si muove", _at().distance_to(from) > 0.8, "%.1f" % _at().distance_to(from))


# Si salta all'inquadratura prima di first; l'orda sta dove l'hanno lasciata quelle saltate.
func _skip_shots(first: int) -> void:
	if first <= 1:
		return
	await _frames(3)
	for past: ZonesShot in _entrance.entrance_of().shots.slice(0, first - 1):
		if past.crowd_hole > 0.0:
			_entrance.crowd_hushed.emit(_entrance._home, past.crowd_hole, _entrance._way, past.crowd_lane, false)
	_entrance._at = 0.0
	_entrance._start_shot(first - 1)


# L'ingresso del boss, in quattro pezzi (--part=4..7; 8 = tutto, o da --first= a --last=, contate da 1). Con --shots
# fotografa invece di filmare: quante per inquadratura lo dice --frames=.
func _entrance_film() -> void:
	_lair._open_up()
	await _put(_config.lair + _config.lair.direction_to(Vector2.ZERO) * (_config.lair_radius + 6.0))
	_look(-_config.lair.direction_to(Vector2.ZERO))
	await _frames(150)
	var many: int = _entrance.entrance_of().shots.size()
	var first: int = (_part - 4) * many / 4 if _part < 8 else int(_option("--first=", 1.0)) - 1
	var last: int = (_part - 3) * many / 4 - 1 if _part < 8 else int(_option("--last=", many)) - 1
	if _shots.is_empty():
		var from: int = _roll() if _part == 4 or _part == 8 and first == 0 else -1
		if from >= 0:
			await _frames(40)
		_lair.on_entered()
		await _skip_shots(first)
		if from < 0:
			await _until(func() -> bool: return _entrance.shot_index() >= first)
			from = _roll()
		await _until(func() -> bool: return _entrance.shot_index() > last or not _entrance.is_playing())
		if last == many - 1:
			await _frames(130)
		_cut(from)
		return
	var each: int = int(_option("--frames=", 3.0))
	_entrance.boss_parried.connect(func(_to: Vector2) -> void:
		var off: Vector3 = _entrance.parried_hand - TerrainData.ground(_entrance.terrain, _entrance._home)
		print("MANO PRESA in %.2f, %.2f, %.2f" % [Vector2(off.x, off.z).dot(_entrance._side), _entrance.parried_hand.y - TerrainData.height(_entrance.terrain, Vector2(_entrance.parried_hand.x, _entrance.parried_hand.z)), Vector2(off.x, off.z).dot(_entrance._way)]))
	_lair.on_entered()
	await _skip_shots(first)
	for index: int in range(first, last + 1):
		for k: int in each:
			await _until(func() -> bool: return _entrance.shot_index() > index or _entrance._at >= _entrance.entrance_of().shots[index].seconds * (k + 0.5) / each and _entrance.shot_index() == index)
			await _still("ingresso_%02d_%d" % [index + 1, k])
	if last == many - 1:
		await _until(func() -> bool: return not _entrance.is_playing())
		await _frames(25)
		await _still("ingresso_98_esce")
		await _frames(90)
		await _still("ingresso_99_gioco")


# Nell'ingresso: quanto è lontana la mano che colpisce dal punto del colpo.
func _hand_off_spot(scene: Array[ZonesShot]) -> float:
	var at: Vector3 = _giant_view.body().strikes_at()
	return Vector2(at.x, at.z).distance_to(_entrance._ground(scene[_entrance.shot_index()].slam_spot))


# Quanto è lontana la mano dal punto dove deve stare, in piano.
func _hand_off(body: ZonesGiantBody) -> float:
	var at: Vector3 = body.strikes_at()
	return Vector2(at.x, at.z).distance_to(_giant._paw)


# Alle 20:00 sbuca lui, in mezzo a una roccaforte in piena battaglia (D10).
func _surface_checks() -> void:
	_disarm()
	var asked: Array[float] = []
	_run_system.boss_requested.connect(func(at: float) -> void: asked.append(at))
	var hurt: Array[float] = []
	_giant.tamer_struck.connect(func(damage: float) -> void: hurt.append(damage))
	var dims: Array[float] = [0.0]
	_giant.dimmed.connect(func(amount: float) -> void: dims.append(amount))
	var place: StrongholdData = _config.strongholds[1]
	await _put(place.center + Vector2(4.0, 0.0))
	await _frames(90)
	_guard._call(1)
	_guard._left[1] = 0.05
	await _until(func() -> bool: return Array(_horde._elite_id.slice(0, _horde._count)).any(func(id: int) -> bool: return id >= 0))
	var before: int = _living()
	var skip: InputEventKey = InputEventKey.new()
	skip.physical_keycode = KEY_F7
	skip.keycode = KEY_F7
	skip.shift_pressed = true
	skip.pressed = true
	Input.parse_input_event(skip)
	await _frames(3)
	_check("Maiusc+F7 porta a dieci secondi dalla fine", _run_system._elapsed > 1188.0 and _run_system._elapsed < 1191.0 and _giant.phase == ZonesGiant.Phase.HIDDEN and asked.is_empty(), "%.1f" % _run_system._elapsed)
	_run_system._elapsed = 1199.95
	await _frames(6)
	_check("a tempo scaduto la terra trema sotto il domatore, niente duello", _giant.phase == ZonesGiant.Phase.RISING and _giant._home.distance_to(_at()) < 1.0 and asked.is_empty(), _giant_hud.shown())
	_check("lo dice, col cerchio da cui uscire", _giant_hud.shown().contains(_config.boss.body.rise_warning) and _trick_view.shown() == 1 and _giant.threatens(_at()), _giant_hud.shown())
	_check("lui ancora non si vede, la tana è spenta", not _giant_view.visible and _lair._over and not $Main/ZonesLairView._pillar.visible)
	_check("si resta nella battaglia, un anello di massi la chiude", ($Main/ZonesLairView as ZonesLairView)._ring.size() > 20)
	await _frames(30)
	var fight: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._guided[i] == 0:
			fight += 1
	_check("chi c'era scappa, anche il guardiano", before > 50 and fight == 0 and _living() > 10, "%d prima, %d ancora addosso" % [before, fight])
	await _put(_giant._home + Vector2(_config.giant_rise_radius + 3.0, 0.0))
	await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.RISING)
	await _frames(3)
	_check("esce dalla terra, e chi si è spostato non si fa niente", _giant.phase == ZonesGiant.Phase.CALM and _giant_view.visible and hurt.is_empty())
	_check("la luna si spegne solo per chi arriva col buio, e poi si riaccende", (dims.max() > 0.99) == _config.boss.body.comes_in_dark() and dims[-1] == 0.0, "%.2f, %.2f" % [dims.max(), dims[-1]])
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	await _frames(60 * 4)
	var elites: int = 0
	var army: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			elites += 1 if _horde._elite_id[i] >= 0 else 0
			army += 1 if _horde._band[i] == ZonesGiant.BAND else 0
	_check("dopo un po' il guardiano non c'è più, e ci sono i suoi", elites == 0 and army > 40, "%d élite, %d suoi" % [elites, army])
	_prizes._states[1] = ZonesPrizes.State.LIT
	_prizes._tamer = _prizes.spot(1)
	_prizes._process(0.0)
	_check("i premi rimasti non si prendono più", _prizes._prompt < 0)
	_check("e nessun altro esce", _guard.state_of(1) != ZonesGuard.State.COMING and _events.phase() == ZonesEvents.Phase.IDLE)
	await _put(_giant._home + Vector2(200.0, 0.0))
	await _walk(Vector2.RIGHT, 5)
	_check("dalla battaglia non si esce", _at().distance_to(_giant._home) <= _config.lair_radius, "a %.1f" % _at().distance_to(_giant._home))
	_check("coi massi tutti fuori", _ring_up())
	_check("l'orologio è fermo a 20:00", is_equal_approx(_run_system._elapsed, 1200.0) and _run_system._held)
	var setup: DuelSetup = _gate.snapshot()
	_check("il boss è a forza piena", is_equal_approx(setup.boss_life_multiplier, _config.boss_life.y) and is_equal_approx(setup.boss_damage_multiplier, 1.0) and is_equal_approx(_giant._damage, 1.0))
	_giant._begin(ZonesGiant.Phase.STUCK, 3.0)
	_giant.hits = _config.giant_stagger - 1
	_time.shot_landed.emit(0, _hitter(true), _giant._paw, _giant._paw, _giant._paw)
	await _until(func() -> bool: return not asked.is_empty())
	_check("caduto, si apre il duello con lui a terra, una volta", asked.size() == 1 and is_equal_approx(asked[0], 1200.0) and _gate.snapshot().boss_starts_down, "%s" % [asked])
	_surface_alone_checks()


func _ring_up() -> bool:
	var view: ZonesLairView = $Main/ZonesLairView
	return view._ring_share >= 1.0 and view._ring.all(func(rock: MeshInstance3D) -> bool: return rock.position.y > TerrainData.ground(view.terrain, Vector2(rock.position.x, rock.position.z)).y - 0.2)


# Un gigante a parte: vicino al bordo, chi non si sposta, il sonno spezzato, chi è già sceso.
func _surface_alone_checks() -> void:
	var other: ZonesGiant = ZonesGiant.new()
	other.chart = _giant.chart
	other.slam_type = _giant.slam_type
	other.arena = _giant.arena
	add_child(other)
	other.set_process(false)
	other.on_run_drawn(_config)
	other.on_sleep_broken()
	var hurt: Array[float] = []
	other.tamer_struck.connect(func(damage: float) -> void: hurt.append(damage))
	other.on_tamer_position_changed(Vector3(238.0, 0.0, -238.0))
	other.on_time_ran_out()
	var most: float = maxf(absf(other._home.x), absf(other._home.y)) + _config.lair_radius
	_check("vicino al bordo la battaglia sta tutta nella mappa", most < 240.0 and other._at.distance_to(other._home) < _config.lair_radius, "%.0f" % most)
	other.on_tamer_position_changed(Vector3(other._at.x, 0.0, other._at.y))
	# Durante una raffica aspetta.
	other.on_scene_changed(true)
	other._process(_config.giant_rise + 0.1)
	_check("a raffica in corso non sbuca", other.phase == ZonesGiant.Phase.RISING and hurt.is_empty())
	other.on_scene_changed(false)
	other._process(_config.giant_spent + 0.1)
	_check("chi non si sposta viene colpito", hurt.size() == 1 and is_equal_approx(hurt[0], _config.giant_damage * other._damage), "%s" % [hurt])
	other.on_entrance_ended(other.spot())
	_check("sonno spezzato: uscito, resta intontito e si può colpire", other.phase == ZonesGiant.Phase.DOZING and other.is_open())
	other._process(_config.giant_doze + 0.1)
	_check("poi combatte", other.phase == ZonesGiant.Phase.CALM and other._home != _config.lair)
	other.free()
	var down: ZonesGiant = ZonesGiant.new()
	add_child(down)
	down.set_process(false)
	down.on_run_drawn(_config)
	down.on_lair_opened()
	down.on_descended()
	down.on_time_ran_out()
	_check("se si è già scesi non sbuca", down.phase == ZonesGiant.Phase.ENTERING and down._home == _config.lair)
	down.free()


# Il duello che comincia a terra: il primo turno è tutto del giocatore, poi si rialza.
func _floored_checks() -> void:
	var setup: DuelSetup = _gate.snapshot()
	var duel: DuelSystem = DuelSystem.new()
	duel.config = (load("res://data/config/duel.tres") as DuelConfig).duplicate()
	duel.chart = load("res://data/types/chart.tres")
	duel.boss = _config.boss
	duel.all_out = load("res://data/config/all_out.tres")
	duel.waits_for_scene = false
	add_child(duel)
	duel.set_process(false)
	var story: PackedStringArray = PackedStringArray()
	duel.boss_downed.connect(func(down: bool) -> void: story.append("giù" if down else "su"))
	duel.boss_attack_started.connect(func(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: story.append("attacca"))
	duel.start(setup)
	_check("nel duello è a terra dal primo turno", duel._down and duel._round == 1 and story == PackedStringArray(["giù"]), "%s, giro %d" % [story, duel._round])
	duel._open_attacks()
	for n: int in 400:
		if duel._round > 1:
			break
		duel._process(0.05)
	_check("salta il suo turno e si rialza al giro dopo", duel._round == 2 and not duel._down and story == PackedStringArray(["giù", "su"]), "%s, giro %d" % [story, duel._round])
	duel.free()


# Una mossa in cerchio che fa danno: la debolezza del boss, o no.
func _hitter(weak: bool) -> TechniqueData:
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		for file: String in ResourceLoader.list_directory("res://data/moves/" + folder):
			if not file.ends_with(".tres"):
				continue
			var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
			if move != null and move.shape == TechniqueData.Shape.CIRCLE and move.strikes_at_launch() and move.split_strikes < 2 \
					and _giant.chart.hits_weakness(move.type, _config.boss.types) == weak:
				return move
	return null


# Con le vene del sonno e degli occhi spezzate: un gigante a parte, passo per passo.
func _dozing_checks() -> void:
	var other: ZonesGiant = ZonesGiant.new()
	other.chart = _giant.chart
	other.slam_type = _giant.slam_type
	add_child(other)
	other.set_process(false)
	other.on_run_drawn(_config)
	other.on_eyes_broken(_config.vein_ease)
	other.on_sleep_broken()
	other.on_lair_opened()
	other.on_descended()
	other.on_tamer_position_changed(Vector3(_config.lair.x, 0.0, _config.lair.y))
	other._process(0.1)
	other.on_entrance_ended(_config.lair)
	_check("sonno spezzato: esce, ma è intontito, e si può colpire", other.phase == ZonesGiant.Phase.DOZING and other.is_fighting() and other.open_paw() == _config.lair)
	var move: TechniqueData = _hitter(false)
	other.on_shot_landed(0, move, _config.lair, _config.lair, _config.lair)
	other.on_shot_landed(0, move, _config.lair, _config.lair, _config.lair)
	_check("le mosse fanno tacche mentre è intontito", other.hits == 2, str(other.hits))
	other._scene = true
	other._process(_config.giant_doze + 0.1)
	var waits: bool = other.phase == ZonesGiant.Phase.DOZING
	other._scene = false
	other._process(0.1)
	other.on_shot_landed(0, move, _config.lair, _config.lair, _config.lair)
	_check("poi combatte, finita la raffica, e le tacche restano", waits and other.phase == ZonesGiant.Phase.CALM and other.hits == 2)
	other._process(_config.giant_calm + 0.1)
	_check("occhi spezzati: il cerchio della zampata avvisa più a lungo", other.phase == ZonesGiant.Phase.WARNING and is_equal_approx(other._length, _config.giant_warning * _config.vein_ease), "%.2f s" % other._length)
	other.free()


# Le altre forme: linea, cono, senza mira; e chi non colpisce.
func _shape_checks() -> void:
	var wrong: PackedStringArray = PackedStringArray()
	var move: TechniqueData = TechniqueData.new()
	move.effect = TechniqueData.Effect.DAMAGE
	move.shape = TechniqueData.Shape.LINE
	move.width = 1.0
	var paw: Vector2 = Vector2(6.0, 0.0)
	for row: Array in [["linea", Vector2(12.0, 0.0), true], ["linea corta", Vector2(3.0, 0.0), false], ["linea di lato", Vector2(0.0, 12.0), false]]:
		if ZonesGiant.reaches(move, Vector2.ZERO, Vector2.ZERO, row[1], paw, 2.0) != row[2]:
			wrong.append(row[0])
	move.shape = TechniqueData.Shape.CONE
	move.angle_degrees = 60.0
	for row: Array in [["cono", Vector2(5.0, 0.0), true], ["cono corto", Vector2(3.0, 0.0), false], ["cono all'indietro", Vector2(-9.0, 0.0), false]]:
		if ZonesGiant.reaches(move, Vector2.ZERO, Vector2.ZERO, row[1], paw, 2.0) != row[2]:
			wrong.append(row[0])
	move.shape = TechniqueData.Shape.NO_AIM
	move.attack_range = 0.0
	for row: Array in [["attorno", 5.0, true], ["attorno, piccola", 2.0, false]]:
		move.radius = row[1]
		if ZonesGiant.reaches(move, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, paw, 2.0) != row[2]:
			wrong.append(row[0])
	move.radius = 9.0
	move.damage = 4.0
	# Il cerchio attorno al domatore (Gatekeeper) si misura da lui, non dal mostro.
	move.from_tamer = true
	if ZonesGiant.reaches(move, paw, Vector2(-9.0, 0.0), Vector2(-9.0, 0.0), paw, 2.0) or not ZonesGiant.reaches(move, Vector2(-30.0, 0.0), Vector2.ZERO, Vector2.ZERO, paw, 2.0):
		wrong.append("attorno al domatore")
	move.from_tamer = false
	move.effect = TechniqueData.Effect.NEEDLE_STORM
	if not ZonesGiant.reaches(move, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, paw, 2.0):
		wrong.append("aghi")
	move.effect = TechniqueData.Effect.SHIELD
	if ZonesGiant.reaches(move, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, paw, 2.0):
		wrong.append("scudo")
	_check("ogni forma prende la zampa quando ci arriva", wrong.is_empty(), ", ".join(wrong))


func _crowd_near(point: Vector2, radius: float) -> int:
	return 1 if _horde.nearest_enemy_position(point, radius) != Vector2.INF else 0


func _lair_plugs_up() -> bool:
	var view: ZonesLairView = $Main/ZonesLairView
	return view._share < 0.8 and view._plugs[0].visible and not view._pillar.visible


# Nel duello i due moltiplicatori valgono per la vita e per ogni colpo del boss.
func _strength_checks() -> void:
	var hits: Array = []
	for strength: Vector2 in [Vector2.ONE, Vector2(0.5, 0.7)]:
		var setup: DuelSetup = _gate.snapshot()
		setup.boss_life_multiplier = strength.x
		setup.boss_damage_multiplier = strength.y
		var duel: DuelSystem = DuelSystem.new()
		duel.config = load("res://data/config/duel.tres")
		duel.chart = load("res://data/types/chart.tres")
		duel.boss = _config.boss
		duel.all_out = load("res://data/config/all_out.tres")
		add_child(duel)
		duel.set_process(false)
		duel.start(setup)
		var row: PackedInt32Array = PackedInt32Array([duel._boss_max_hp])
		for attack: BossAttackData in [_config.boss.attacks[0], _config.boss.special]:
			duel._attack = attack
			row.append(duel.hit_size(0, 1.0))
			row.append(duel.hit_size(1, 1.0))
		hits.append(row)
		duel.free()
	_check("nel duello la vita del boss è dimezzata", hits[1][0] * 2 == hits[0][0], "%d e %d" % [hits[0][0], hits[1][0]])
	_check("i suoi colpi sul domatore fanno il 70%", absf(hits[1][1] - hits[0][1] * 0.7) <= 1.0 and hits[1][1] < hits[0][1], "%d e %d" % [hits[0][1], hits[1][1]])
	_check("e anche quelli sui mostri", absf(hits[1][2] - hits[0][2] * 0.7) <= 1.0 and hits[1][2] < hits[0][2], "%d e %d" % [hits[0][2], hits[1][2]])
	_check("e l'attacco speciale", absf(hits[1][3] - hits[0][3] * 0.7) <= 1.0 and hits[1][3] < hits[0][3], "%d e %d" % [hits[0][3], hits[1][3]])
	_check("altrove il boss resta intero", DuelSetup.new().boss_life_multiplier == 1.0 and DuelSetup.new().boss_damage_multiplier == 1.0 and DuelSetup.new().back_scene.is_empty())


# --- I cinque luoghi nuovi -------------------------------------------------------------------

func _places_checks() -> void:
	_check("si parte dal punto sorteggiato, coi mostri accanto", _at().distance_to(_config.start) < 0.5 and _squad._world_positions[0].distance_to(_at()) < 8.0, "%s, mostro a %.1f" % [_at(), _squad._world_positions[0].distance_to(_at())])
	_check("cinque eserciti, da 600 a 1000", _war._armies == PackedInt32Array([600, 700, 800, 900, 1000]), "%s" % [_war._armies])
	var off: float = 0.0
	var outside: int = 0
	for place: StrongholdData in _config.places:
		for n: int in 72:
			off = maxf(off, absf(place.depth(place.center + place.rim(n * TAU / 72.0))))
			outside += 1 if place.depth(place.center + place.spread(n * 2.4, n / 72.0)) > 0.01 else 0
	_check("bordo e interno tornano, anche nell'ovale della Cresta", off < 0.05 and outside == 0, "%.3f, %d fuori" % [off, outside])
	var ridge: StrongholdData = _place_of(StrongholdData.Landmark.RIDGE)
	var way: Vector2 = Vector2.from_angle(deg_to_rad(ridge.turn))
	_check("la Cresta è lunga 80 e larga 26", absf(ridge.depth(ridge.center + way * 45.0) - 5.0) < 0.01 and absf(ridge.depth(ridge.center + way.orthogonal() * 18.0) - 5.0) < 0.01)
	for mark: StrongholdData.Landmark in [StrongholdData.Landmark.RIDGE, StrongholdData.Landmark.BOG]:
		var place: StrongholdData = _place_of(mark)
		var used: Dictionary[int, int] = {}
		var astray: int = 0
		for n: int in 300:
			var at: Vector2 = _war._arrival(_config.strongholds.find(place), 0.0)
			var best: int = 0
			for k: int in place.gates.size():
				if at.distance_to(place.gates[k]) < at.distance_to(place.gates[best]):
					best = k
			used[best] = used.get(best, 0) + 1
			astray += 1 if at.distance_to(place.gates[best]) > place.gate_spread + 0.01 else 0
		_check("%s: si arriva solo da %d punti" % [place.display_name, place.gates.size()], used.size() == place.gates.size() and astray == 0, "%s" % [used])
	# In partita: dentro la Cresta i posti vuoti si riempiono dalle punte, davanti e dietro.
	_disarm()
	var index: int = _config.strongholds.find(ridge)
	await _put(ridge.center + way * (ridge.radius + 12.0))
	await _frames(30)
	await _put(ridge.center)
	await _frames(30)
	_check("dentro la Cresta l'esercito tiene il campo", _war.in_field(index) > 100 and _living() <= 300, "%d in campo" % _war.in_field(index))
	_horde.on_trample_requested(ridge.center, way, 40.0, 100000.0, 0)
	await _frames(3)
	var near: Array[float] = [1000.0]
	_war.band_wanted.connect(func(band: int, center: Vector2, posts: PackedVector2Array, _kind: Variant, _share: float, _slow: float) -> void:
		if band == index:
			for post: Vector2 in posts:
				near[0] = minf(near[0], absf((center + post - ridge.center).dot(way))))
	await _frames(90)
	_check("sulla Cresta i rinforzi arrivano in fila dalle punte", near[0] > 25.0 and near[0] < 1000.0, "il più vicino al centro nasce a %.0f" % near[0])
	# I due premi nuovi.
	var tasks: Array[ZonesPrizeData.Kind] = [ZonesPrizeData.Kind.LEVELS, ZonesPrizeData.Kind.FOCUS]
	await _key(KEY_F8)
	await _frames(5)
	for k: int in 2:
		_config.strongholds[k].prize = _prize_of(tasks[k])
	var levels: Array = range(_squad.monsters.size()).map(func(n: int) -> int: return _levels.level_of(n))
	await _use_prize(0)
	var after: Array = range(_squad.monsters.size()).map(func(n: int) -> int: return _levels.level_of(n))
	_check("Due livelli: salgono tutti, riserva compresa", levels.size() == 4 and after == levels.map(func(level: int) -> int: return level + 2) and _prizes.state_of(0) == ZonesPrizes.State.TAKEN, "%s, %s" % [levels, after])
	var most: float = _time.config.focus_max
	var had: float = _time.focus
	await _use_prize(1)
	_check("Focus: il massimo sale di 40, e la parte nuova è piena", _time.config.focus_max == most + 40.0 and _time.focus >= minf(had + 40.0, most + 40.0) - 0.5, "%.0f, ora %.0f" % [most, _time.config.focus_max])
	var duel: DuelSystem = DuelSystem.new()
	duel.config = load("res://data/config/duel.tres")
	duel.chart = load("res://data/types/chart.tres")
	duel.boss = _config.boss
	duel.all_out = load("res://data/config/all_out.tres")
	add_child(duel)
	duel.set_process(false)
	duel.start(_gate.snapshot())
	_check("e vale anche nel duello", duel._focus_max == duel.config.focus_max + 40.0, "%.0f" % duel._focus_max)
	duel.free()
	_check("sulla mappa i tre luoghi senza esercito restano, spenti", _hud.config.quiet_places().map(func(place: StrongholdData) -> int: return place.landmark) == [0, 1, 2])


func _place_of(mark: StrongholdData.Landmark) -> StrongholdData:
	for place: StrongholdData in _config.strongholds:
		if place.landmark == mark:
			return place
	return null


# Accende il premio e lo prende con E.
func _use_prize(index: int) -> void:
	_guard.guardian_settled.emit(index)
	_prizes.on_pact_prompt_changed(-1)
	await _put(_prizes.spot(index))
	await _until_free()
	await _key(KEY_E)
	await _frames(5)


# Finché il gioco è fermo per qualcosa (al massimo tre secondi).
func _until_free() -> void:
	for n: int in 180:
		await _frames(1)
		if _prizes._prompt >= 0:
			return


# --- Le cose speciali dei luoghi ---------------------------------------------------------------

func _tricks_checks() -> void:
	_disarm()
	var hurt: Array[int] = [0]
	_tricks.tamer_struck.connect(func(amount: float) -> void: hurt[0] += roundi(amount))
	var hits: Array[int] = [0]
	_horde.place_hit.connect(func(count: int) -> void: hits[0] += count)
	_check("ogni luogo ha la sua cosa speciale e la sua frase", _config.places.all(func(place: StrongholdData) -> bool: return place.trick != null and not place.trick.hint.is_empty()))
	_check("ogni colpo si vede almeno 2 secondi prima", _config.places.all(func(place: StrongholdData) -> bool: return place.trick.enemy_damage <= 0.0 or place.trick.warning >= 2.0))
	# Il Cerchio: una linea che esce fra due folle.
	var stones: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.STONES)
	var off: float = 0.0
	for k: int in 6:
		off = maxf(off, stones.trick.spots[k].distance_to(-stones.trick.spots[k + 6]))
	_check("dodici pietre, ognuna ha quella di fronte", stones.trick.spots.size() == 12 and off < 0.01)
	await _put(stones.place.center)
	await _frames(20)
	_horde.on_trample_requested(stones.place.center, Vector2.UP, 60.0, 100000.0, 0)
	await _frames(5)
	var way: Vector2 = stones.trick.spots[0].normalized()
	var echoes: Array[Array] = []
	_tricks.echo_requested.connect(func(_shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, attack: AttackInfo) -> void: echoes.append([a, b, attack.damage]))
	var move: TechniqueData = load("res://data/moves/fire/flame_lance.tres")
	var blow: AttackInfo = AttackInfo.new(20.0, move.type, true)
	blow.technique = move
	blow.can_react = true
	_horde.on_band_wanted(60, stones.spot(6) + way * 6.0, _crowd(12, 1.0), null, 0.0, 0.0)
	_horde.on_band_ordered(60, false)
	var from: Vector2 = stones.place.center + way * 8.0
	_game.get_node(^"CombatSystem").area_damage_requested.emit(TechniqueData.Shape.LINE, from, from + way * 12.0, 2.0, blow)
	_check("una tecnica che tocca una pietra riparte da quella di fronte, a metà danno", echoes.size() == 1 and echoes[0][0].distance_to(stones.spot(6)) < 0.01 and (echoes[0][1] - echoes[0][0]).distance_to(way * 12.0) < 0.01 and echoes[0][2] == 10.0, "%s" % [echoes])
	await _frames(2)
	_check("e prende la folla che sta di là", _horde.band_alive(60) < 12, "%d vivi su 12" % _horde.band_alive(60))
	_game.get_node(^"CombatSystem").area_damage_requested.emit(TechniqueData.Shape.LINE, from, from + way * 12.0, 2.0, blow)
	_check("una volta sola per lancio", echoes.size() == 1)
	await _frames(60)
	_game.get_node(^"CombatSystem").area_damage_requested.emit(TechniqueData.Shape.CIRCLE, stones.place.center, stones.place.center, 5.0, blow)
	_check("chi non tocca pietre non riparte", echoes.size() == 1)
	_tricks.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, stones.spot(3), stones.spot(3), 3.0, move.type)
	await _frames(2)
	_check("mirando si vede già da dove riparte", _trick_view.shown() == 1 and _tricks._aim.a.distance_to(stones.spot(9)) < 0.01)
	_tricks.on_aim_area_changed(false, TechniqueData.Shape.CIRCLE, Vector2.ZERO, Vector2.ZERO, 0.0, null)
	# La Quercia.
	var oak: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.OAK)
	await _put(oak.place.center + Vector2(0.0, 5.0))
	oak.left = oak.trick.warning + 0.2
	await _frames(20)
	_check("tre secondi prima del fulmine il segno è a terra", _trick_view.shown() == 1 and _trick_view.shown_with(_trick_view.place_look) == 1 and oak.left > 2.0)
	_horde.on_band_wanted(61, oak.place.center, _crowd(30, 8.0), null, 0.0, 0.0)
	_horde.on_band_wanted(62, oak.place.center + Vector2(0.0, 26.0), _crowd(10, 1.0), null, 0.0, 0.0)
	_horde.on_band_ordered(62, false)
	hurt[0] = 0
	await _until(func() -> bool: return oak.left > 10.0)
	await _frames(3)
	_check("il fulmine batte chi sta sotto l'albero, non chi sta lontano", _horde.band_alive(61) == 0 and _horde.band_alive(62) == 10, "%d e %d vivi" % [_horde.band_alive(61), _horde.band_alive(62)])
	_check("al domatore fa poco", hurt[0] > 0 and hurt[0] <= 12, "%d" % hurt[0])
	oak.freed = true
	oak.left = 0.05
	_horde.on_trample_requested(_at(), Vector2.UP, 60.0, 100000.0, 0)
	_horde.on_band_wanted(63, oak.place.center, _crowd(10, 4.0), null, 0.0, 0.0)
	_tamer.on_heal_requested(1.0)
	var life: int = _tamer.hp
	await _frames(4)
	_check("libera, la Quercia colpisce solo i nemici", _horde.band_alive(63) == 0 and _tamer.hp == life, "%d vivi, %d di %d" % [_horde.band_alive(63), _tamer.hp, life])
	oak.freed = false
	# La Fonte.
	var springs: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.SPRINGS)
	var turn: int = springs.turn
	await _put(springs.place.center)
	await _until(func() -> bool: return springs.turn != turn)
	turn = springs.turn
	await _put(springs.spot(turn) + Vector2(1.0, 0.0))
	springs.left = 0.1
	_horde.on_band_wanted(64, springs.spot(turn), _crowd(8, 2.0), null, 0.0, 1.0)
	var stood: Vector2 = _at()
	await _frames(12)
	var flying: int = 0
	for i: int in _horde._count:
		flying += 1 if _horde._band[i] == 64 and _horde._lift_left[i] > 0.0 else 0
	_check("la pozza erutta: chi non muore vola", flying > 0, "%d in volo" % flying)
	await _frames(20)
	_check("e butta fuori il domatore", _at().distance_to(stood) > 2.0, "%.1f" % _at().distance_to(stood))
	_check("poi tocca a un'altra pozza", springs.turn == (turn + 1) % 3)
	# Luoghi senza esercito: funzionano lo stesso.
	var mill: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.MILL)
	mill.angle = 0.0
	await _put(mill.place.center + Vector2(12.0, 1.8))
	_horde.on_band_wanted(65, mill.place.center + Vector2(8.0, 2.5), _crowd(8, 1.0), null, 0.0, 1.0)
	hurt[0] = 0
	hits[0] = 0
	stood = _at()
	await _frames(70)
	_check("la pala del mulino spinge via nemici e domatore", hits[0] > 0 and hurt[0] > 0 and hurt[0] <= 10 and _at().y > stood.y + 2.0, "%d nemici, %d danni, spostato di %.1f" % [hits[0], hurt[0], _at().y - stood.y])
	var column: ZonesWar.March = _war._new_march(ZonesWar.Kind.COLUMN, 0, mill.place.center)
	column.size = 150
	await _put(Vector2(-60.0, 60.0))
	mill.angle = TAU - 0.01
	await _frames(10)
	_check("una colonna lontana che ci passa ne perde qualcuno", column.size == 150 - mill.trick.toll, "%d" % column.size)
	var nest: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.NEST)
	await _put(nest.place.center)
	nest.left = nest.trick.warning + 0.1
	await _frames(12)
	_check("l'ombra della madre si annuncia con una striscia", _trick_view.shown() == 1 and nest.from != Vector2.INF)
	# Dritta sul domatore: chi lo insegue resta sotto l'ombra.
	nest.from = _at() + Vector2(0.0, -38.0)
	nest.to = _at() + Vector2(0.0, 38.0)
	_horde.on_band_wanted(66, nest.from.lerp(nest.to, 0.5), _crowd(20, 4.0), null, 0.0, 0.0)
	_horde.on_band_ordered(66, false)
	await _until(func() -> bool: return nest.flown > nest.from.distance_to(nest.to) * 0.62)
	_check("e spazza chi ci sta sotto", _horde.band_alive(66) == 0, "%d vivi" % _horde.band_alive(66))
	# Il fango.
	var bog: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.BOG)
	await _put(bog.spot(0))
	await _frames(5)
	var slow: float = await _speed(Vector2.UP, 6)
	_check("nel fango il domatore va piano", absf(slow - 6.0 * bog.trick.mud_pace) < 0.3, "%.1f" % slow)
	await _put(bog.spot(0))
	_ride._mount(0)
	_ride._squad[0].stages[_ride._stages[0]].floats = true
	_ride._tell_pace()
	var high: float = _tamer._pace
	_ride._squad[0].stages[_ride._stages[0]].floats = false
	_ride._tell_pace()
	_check("chi vola non lo sente, chi cammina sì", absf(high - _config.ride_speed / 6.0) < 0.05 and _tamer._pace < high, "%.2f e %.2f" % [high, _tamer._pace])
	_ride.dismount()
	# La campana di un luogo senza esercito chiama la colonna.
	var tower: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.TOWER)
	column.center = Vector2(60.0, -60.0)
	await _put(tower.spot(0) + Vector2(1.0, 0.5))
	await _key(KEY_E)
	_check("senza esercito la campana chiama la colonna in marcia", column.detour == tower.place.center and _hud.news() == "La colonna ti ha sentito", _hud.news())


func _tricks_new_checks() -> void:
	_disarm()
	var tower: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.TOWER)
	await _put(tower.place.center + Vector2(0.0, tower.place.radius + 10.0))
	await _frames(60)
	await _put(tower.place.center)
	await _frames(90)
	var few: int = _war.in_field(tower.index)
	_check("alla Torre sono pochi finché non si suona", few > 0 and few <= tower.trick.crowd, "%d" % few)
	_check("entrando si legge la frase del luogo", _hud._news_hint == tower.trick.hint)
	await _put(tower.spot(0) + Vector2(1.0, 0.5))
	await _frames(3)
	_check("vicino alla campana c'è il tasto", _tricks.can_ring() and _hud._bell_at != Vector2.INF)
	await _key(KEY_E)
	await _frames(3)
	var many: int = _war.in_field(tower.index)
	_check("la campana ne chiama 100 insieme", many >= few + 95 and _hud.news() == "100 in arrivo!", "da %d a %d, %s" % [few, many, _hud.news()])
	_horde.on_trample_requested(_at(), Vector2.UP, 80.0, 100000.0, 0)
	await _frames(300)
	_check("poi dieci secondi di calma", _war.in_field(tower.index) == 0 and not _tricks.can_ring(), "%d in campo" % _war.in_field(tower.index))
	await _frames(400)
	_check("e poi ricominciano ad arrivare, e si può risuonare", _war.in_field(tower.index) > 0 and _tricks.can_ring(), "%d in campo" % _war.in_field(tower.index))
	# La Torbiera: si chiudono le pozze.
	var bog: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.BOG)
	await _put(bog.place.center + Vector2(0.0, bog.place.radius + 5.0))
	await _frames(30)
	await _put(bog.place.center)
	for round: int in 9:
		_horde.on_band_wanted(70, bog.spot(round % 4), _crowd(35, 3.0), null, 0.0, 0.0)
		_horde.on_trample_requested(bog.spot(round % 4), Vector2.UP, 9.0, 100000.0, 0)
		await _frames(3)
		if round == 4:
			_check("abbastanza caduti attorno a una pozza: si chiude", bog.dry == PackedByteArray([1, 0, 0, 0]) and _war._gates[bog.index].size() == 3 and _moor._pools.any(func(pool: Vector4) -> bool: return pool.w == 2.0), "%s, caduti %s" % [bog.dry, bog.kills])
	for more: int in 3:
		_horde.on_band_wanted(70, bog.spot(3), _crowd(35, 3.0), null, 0.0, 0.0)
		_horde.on_trample_requested(bog.spot(3), Vector2.UP, 9.0, 100000.0, 0)
		await _frames(3)
	_check("l'ultima resta aperta", bog.dry.count(1) == 3 and _war._gates[bog.index].size() == 1, "%s, caduti %s" % [bog.dry, bog.kills])
	var last: Vector2 = _war._gates[bog.index][0]
	var astray: int = 0
	for n: int in 50:
		astray += 1 if _war._arrival(bog.index, 0.0).distance_to(last) > bog.place.gate_spread + 0.01 else 0
	_check("e adesso escono tutti da lì", astray == 0)


func _until(done: Callable) -> void:
	for n: int in 1800:
		if done.call():
			return
		await _frames(1)


# --- Le attività --------------------------------------------------------------------------------

func _errands_checks() -> void:
	_errand_draw_checks()
	_disarm()
	var told: PackedStringArray = PackedStringArray()
	_errands.told.connect(func(what: String, _more: String, _color: Color) -> void: told.append(what))
	await _pack_checks(told)
	await _vein_checks(told)
	await _stone_checks(told)
	await _roamer_checks(told)
	await _call_checks(told)


func _errand_draw_checks() -> void:
	var counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
	for errand: ZonesErrandData in _config.errands:
		counts[errand.kind] += 1
	_check("quattordici attività: tre branchi, tre élite, due vene, quattro pietre, due passaggi", counts == PackedInt32Array([3, 3, 2, 4, 2]), str(counts))
	var close: int = 0
	var clash: int = 0
	var shorts: int = 0
	var kinds_near: float = INF
	var again: ZonesConfig = _draw.draw(_config.code, _squad.monsters)
	var same: bool = again.errands.size() == _config.errands.size()
	for k: int in again.errands.size():
		same = same and again.errands[k].at == _config.errands[k].at and again.errands[k].element == _config.errands[k].element
	_check("stesso codice, stesse attività", same, _config.code)
	for n: int in 100:
		var drawn: ZonesConfig = _draw.draw("ATT%03d" % n, _squad.monsters)
		var taken: Array = drawn.strongholds.map(func(place: StrongholdData) -> TypeData: return place.element)
		for i: int in drawn.errands.size():
			var one: ZonesErrandData = drawn.errands[i]
			for place: StrongholdData in drawn.places:
				close += 1 if place.center.distance_to(one.at) < place.radius + 20.0 else 0
			for j: int in i:
				kinds_near = minf(kinds_near, one.at.distance_to(drawn.errands[j].at))
			if one.kind == ZonesErrandData.Kind.ELITE:
				clash += 1 if one.element in taken else 0
				shorts += 1 if one.stops.size() < 2 else 0
	_check("in cento partite nessuna sta addosso a un luogo o a un'altra", close == 0 and kinds_near > 35.0, "%d, la più vicina a %.0f" % [close, kinds_near])
	_check("gli élite vaganti sono di elementi che nessuna roccaforte ha, e hanno un giro", clash == 0 and shorts == 0, "%d e %d" % [clash, shorts])


func _errand(kind: ZonesErrandData.Kind) -> int:
	for k: int in _config.errands.size():
		if _config.errands[k].kind == kind and not _errands.is_done(k):
			return k
	return -1


# Quanti vivi ha in campo la guardia di un'attività.
func _guards(k: int) -> int:
	return _horde.band_alive(_war.guard_of(k).band) if _war.guard_of(k) != null else 0


func _pack_checks(told: PackedStringArray) -> void:
	var k: int = _errand(ZonesErrandData.Kind.PACK)
	var at: Vector2 = _config.errands[k].at
	_check("ogni branco ha sei creature, e non segue ancora nessuno", _pack.calm_spots(k).size() == 6 and _pack.fighting() == 0, "%d" % _pack.creature_count())
	await _put(at + Vector2(34.0, 0.0))
	await _frames(60)
	var before: PackedVector2Array = _pack.calm_spots(k)
	var chased: Vector2 = _war.guard_of(k).center
	await _frames(90)
	var now: PackedVector2Array = _pack.calm_spots(k)
	_check("da lontano corre in cerchio con gli inseguitori dietro", before[0].distance_to(now[0]) > 4.0 and _war.guard_of(k).center.distance_to(chased) > 4.0 and now[0].distance_to(at) < 12.0, "%.1f" % before[0].distance_to(now[0]))
	_check("gli inseguitori sono 60, 45 in campo", _war.guard_of(k).size == 60 and _guards(k) == 45, "%d e %d" % [_war.guard_of(k).size, _guards(k)])
	await _put(at + Vector2(10.0, 0.0))
	await _frames(30)
	_check("arrivati lì se la prendono col domatore", _war.guard_of(k).attacks, "")
	_check("in alto si legge cosa fare", _errand_hud.near() == k and _errand_hud.task_line(k) == "Ferma chi lo insegue: ancora 48", _errand_hud.task_line(k))
	for n: int in 400:
		if _errands.is_done(k):
			break
		_horde.on_trample_requested(_at(), Vector2.UP, 20.0, 100000.0, 0)
		await _frames(10)
	_check("fermati quattro su cinque il branco è salvo", _errands.is_done(k) and told.has("Il branco è salvo!") and _war.guard_of(k) == null, "")
	_check("e combatte col domatore", _pack.fighting() == 6, str(_pack.fighting()))
	await _put(at + Vector2(60.0, 0.0))
	await _frames(150)
	_check("gli tiene dietro anche se corre lontano", Array(_pack._pos).filter(func(spot: Vector2) -> bool: return spot.distance_to(_at()) < 13.0).size() == 6, str(Array(_pack._pos).map(func(spot: Vector2) -> int: return roundi(spot.distance_to(_at())))))
	for i: int in _pack._bites.size():
		if not _pack._calm.has(_pack._group[i]):
			_pack._bites[i] = 2
	_horde.on_band_wanted(70, _at(), _crowd(40, 5.0), null, 0.0, 0.0)
	var alive: int = _horde.band_alive(70)
	await _until(func() -> bool: return _pack.fighting() == 0)
	_check("morde, e ogni morso gli costa vita: alla fine cade", _pack.fighting() == 0 and alive == 40, "")
	await _frames(60)
	_check("gli altri due branchi corrono ancora", _pack.creature_count() == 12, str(_pack.creature_count()))
	_horde.on_trample_requested(_at(), Vector2.UP, 20.0, 100000.0, 0)


# In tante partite escono tutte e cinque, sempre due diverse, e il guscio serve a chi c'è.
func _vein_draw_check() -> void:
	var seen: Dictionary[int, int] = {}
	var wrong: int = 0
	var shells: Dictionary[TypeData, bool] = {}
	for n: int in 80:
		var veins: Array = _draw.draw("VENA%02d" % n, _squad.monsters).errands.filter(func(errand: ZonesErrandData) -> bool: return errand.kind == ZonesErrandData.Kind.VEIN)
		wrong += 0 if veins.size() == 2 and veins[0].vein != veins[1].vein else 1
		for one: ZonesErrandData in veins:
			seen[one.vein] = seen.get(one.vein, 0) + 1
			shells[one.shell] = true
	var team: Array = _squad.monsters.map(func(one: MonsterData) -> TypeData: return one.primary_type)
	var all: Array[TypeData] = _draw.chart.shell_of(_config.boss.types)
	var useful: Array = all.filter(func(element: TypeData) -> bool: return team.has(element))
	_check("in ottanta partite escono tutte e cinque le vene, due diverse per volta", wrong == 0 and seen.size() == 5 and shells.keys().all(func(element: TypeData) -> bool: return (all if useful.is_empty() else useful).has(element)), "%s, guscio %s" % [seen, shells.keys().map(func(one: TypeData) -> String: return one.display_name)])


func _vein_checks(told: PackedStringArray) -> void:
	_vein_draw_check()
	var life: float = _gate.snapshot().boss_life_multiplier
	var ease_before: float = _gate.snapshot().special_ease
	for n: int in 2:
		var k: int = _errand(ZonesErrandData.Kind.VEIN)
		var errand: ZonesErrandData = _config.errands[k]
		errand.vein = [ZonesErrandData.Vein.HEART, ZonesErrandData.Vein.EYES][n]
		await _put(errand.at + Vector2(6.0, 0.0))
		await _frames(30)
		var move: TechniqueData = _hitter(false)
		if n == 0:
			_check("cento guardie, sessanta in campo", _war.guard_of(k).size == 100 and _guards(k) == 60, "%d" % _guards(k))
			_time.shot_landed.emit(0, move, errand.at + Vector2(40.0, 0.0), errand.at + Vector2(40.0, 0.0), errand.at + Vector2(40.0, 0.0))
			_check("una mossa lontana non la tocca", _errands._tasks[k].hits == 0, "")
			_errands._techniques = [move]
			_errands.on_aim_moved(0, errand.at, errand.at)
			_check("mirando si legge che la prende", _errand_hud._aim == "Prende la vena: 1 su 6", _errand_hud._aim)
			_errands.on_aim_moved(-1, Vector2.ZERO, Vector2.ZERO)
			_check("smesso di mirare, più niente", _errand_hud._aim.is_empty(), "")
		for hit: int in _config.vein_hits - 1:
			_time.shot_landed.emit(0, move, errand.at, errand.at, errand.at)
		if n == 0:
			_check("cinque mosse non bastano", not _errands.is_done(k), "")
		_time.shot_landed.emit(0, move, errand.at, errand.at, errand.at)
		await _frames(3)
		_check("la sesta spezza la %s" % errand.title().to_lower(), _errands.is_done(k) and told.has("%s spezzata!" % errand.title()) and _war.guard_of(k) == null, "")
	_check("cuore: il boss ha il 15% di vita in meno", is_equal_approx(_gate.snapshot().boss_life_multiplier, life * 0.85), "%.3f -> %.3f" % [life, _gate.snapshot().boss_life_multiplier])
	_check("occhi: nel duello l'attacco speciale è più debole", ease_before == 1.0 and is_equal_approx(_gate.snapshot().special_ease, _config.vein_ease), "%.2f" % _gate.snapshot().special_ease)
	# Le altre tre, sulla stessa vena.
	var last: int = 0
	for k: int in _config.errands.size():
		if _config.errands[k].kind == ZonesErrandData.Kind.VEIN:
			last = k
	var before: DuelSetup = _gate.snapshot()
	var wants: PackedStringArray = PackedStringArray()
	for vein: int in [ZonesErrandData.Vein.SHELL, ZonesErrandData.Vein.RAGE, ZonesErrandData.Vein.SLEEP]:
		_config.errands[last].vein = vein
		_errands._tasks[last].hits = _config.vein_hits - 1
		_errands._strike_vein(last)
		wants.append(_config.errands[last].gift())
	var after: DuelSetup = _gate.snapshot()
	_check("guscio, collera e sonno: il duello lo sa", before.boss_bare_to == null and not before.boss_stays_calm and not before.boss_sleeps and after.boss_bare_to == _config.errands[last].shell and after.boss_bare_to != null and after.boss_stays_calm and after.boss_sleeps, "")
	_check("e ognuna dice cosa toglie", wants[0] == "Il boss non resiste più %s" % after.boss_bare_to.to_name() and wants[1] != wants[2], str(wants))
	_lair_screen.on_confirm_offered(0.6375, 0.85, 0, 0, 0)
	var facts: ChoiceFacts = _lair_screen.facts()[0]
	_check("e la conferma della tana lo dice", str(facts.rows).contains("cuore, occhi, guscio (%s), collera e sonno" % after.boss_bare_to.display_name), str(facts.rows))
	_lair_screen._open_seconds = 1.0
	_lair_screen._pick(1)
	await _frames(5)


func _stone_checks(told: PackedStringArray) -> void:
	var k: int = _errand(ZonesErrandData.Kind.STONE)
	var errand: ZonesErrandData = _config.errands[k]
	await _put(errand.at + Vector2(8.0, 0.0))
	await _frames(40)
	var same: TechniqueData = _hitter(false).duplicate()
	same.type = errand.element
	var other: TechniqueData = same.duplicate()
	for one: EnemyData in _config.guardians:
		if one.types[0] != errand.element:
			other.type = one.types[0]
			break
	_errands._techniques = [same, other]
	_errands.on_aim_moved(0, errand.at, errand.at)
	_check("mirando con lo stesso elemento si legge che non si sveglia", not _errand_hud._aim_good and _errand_hud._aim.begins_with("Stesso elemento"), _errand_hud._aim)
	_errands.on_aim_moved(1, errand.at, errand.at)
	_check("con un altro, quale reazione farebbe", _errand_hud._aim_good and _errand_hud._aim.contains(_errands.reaction_of(errand.element, other.type).display_name), _errand_hud._aim)
	_time.shot_landed.emit(0, same, errand.at, errand.at, errand.at)
	_check("lo stesso elemento la lascia dormire", not _errands.is_done(k) and told.has("La pietra dorme ancora"), "")
	var reacted: PackedInt32Array = PackedInt32Array([0])
	_horde.reactions_triggered.connect(func(_reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void: reacted[0] += positions.size())
	var near: int = 0
	for i: int in _horde._count:
		near += 1 if _horde._pos[i].distance_to(errand.at) <= _config.stone_radius else 0
	_time.shot_landed.emit(0, other, errand.at, errand.at, errand.at)
	await _frames(3)
	_check("un altro la sveglia: la reazione prende tutti quelli attorno", _errands.is_done(k) and reacted[0] >= near * 0.8 and near >= 30, "%d su %d" % [reacted[0], near])
	_time.shot_landed.emit(0, other, errand.at, errand.at, errand.at)
	await _frames(2)
	_check("una volta sola", _errands._touched(other, errand.at, errand.at, errand.at) == -1, "")
	_horde.on_trample_requested(_at(), Vector2.UP, 20.0, 100000.0, 0)


func _roamer_checks(told: PackedStringArray) -> void:
	var k: int = _errand(ZonesErrandData.Kind.ELITE)
	var task: ZonesErrands.Task = _errands._tasks[k]
	var from: Vector2 = task.center
	_check("camminava già da solo, prima che lo vedessimo", task.center.distance_to(task.errand.at) > 1.0 or task.step != 1 or task.stop != 1, "%.0f" % task.center.distance_to(task.errand.at))
	await _put(task.center + Vector2(30.0, 0.0))
	await _frames(40)
	_check("da vicino c'è, coi suoi trenta", _guardian() >= 0 and task.is_out and _guards(k) == 30, "%d, %s, %d vivi" % [_guards(k), [_war.guard_of(k).size, _war.guard_of(k).field, _war.guard_of(k).center.distance_to(_at())] if _war.guard_of(k) != null else null, _war._alive()])
	var i: int = _guardian()
	_check("cammina coi suoi", i >= 0 and _horde._pos[i].distance_to(task.center) < 6.0 and not task.is_alerted, "")
	_wound(_horde._kind_max_hp[_horde._type[i]] * 0.5)
	await _put(task.center + Vector2(90.0, 0.0))
	await _frames(20)
	_check("lontano sparisce, e nessuno lo conta battuto", _guardian() < 0 and not task.is_done and _horde._elites_alive == 0, "")
	_check("ma si ricorda le ferite", absf(task.life - 0.5) < 0.02, "%.2f" % task.life)
	await _put(task.center + Vector2(10.0, 0.0))
	await _frames(40)
	_check("tornati lì, combatte ferito", _guardian() >= 0 and task.is_alerted and absf(_horde._hp[_guardian()] / _horde._kind_max_hp[_horde._type[_guardian()]] - 0.5) < 0.05, "")
	var pact: PackedInt32Array = PackedInt32Array([0])
	_horde.elite_defeated.connect(func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null) -> void: pact[0] += 1)
	_wound(100000.0)
	await _frames(5)
	_check("battuto: gli altri scappano, e si può fare il patto", task.is_done and told.has("Élite vagante battuto!") and _war.guard_of(k) == null and pact[0] == 1, "")
	# Gli altri due, messi vicini, si azzuffano.
	var one: int = _errand(ZonesErrandData.Kind.ELITE)
	var other: int = -1
	for n: int in _config.errands.size():
		if n != one and _config.errands[n].kind == ZonesErrandData.Kind.ELITE and not _errands.is_done(n):
			other = n
	await _put(from + Vector2(200.0, 0.0) if from.x < 0.0 else from - Vector2(200.0, 0.0))
	_errands._tasks[other].center = _errands._tasks[one].center + Vector2(16.0, 0.0)
	_errands._tasks[one].is_alerted = false
	_errands._tasks[other].is_alerted = false
	await _until(func() -> bool: return _errands._tasks[one].rest > 0.0)
	_check("due élite vicini si azzuffano: perdono vita, ma non muoiono", absf(_errands.life_of(one) - _config.brawl_floor) < 0.05 and absf(_errands.life_of(other) - _config.brawl_floor) < 0.05 and not _errands.is_done(one), "%.2f e %.2f" % [_errands.life_of(one), _errands.life_of(other)])


func _call_checks(told: PackedStringArray) -> void:
	var calls: PackedInt32Array = PackedInt32Array()
	_errands.call_changed.connect(func(errand: int) -> void: calls.append(errand))
	_errands._end_call()
	calls.clear()
	_errands._next_call = 0.05
	await _frames(10)
	var k: int = _errands.calling()
	_check("una chiamata dice cosa e da che parte", k >= 0 and calls.size() == 1 and told[-1].begins_with(_config.errands[k].call) and told[-1].contains(" a "), told[-1])
	_errands._next_call = 0.01
	await _frames(10)
	_check("mai due insieme", calls.size() == 1, str(calls))
	_errands._call_left = 0.02
	await _frames(5)
	_check("scade da sola, e l'attività resta lì", _errands.calling() == -1 and not _errands.is_done(k), "")
	_errands.on_arena_entered(-1)
	_errands._next_call = 0.0
	await _frames(10)
	_check("nella tana del gigante non chiama più nessuno", _errands.calling() == -1, "")


# --- I cimeli ---------------------------------------------------------------------------

func _relics_checks() -> void:
	_disarm()
	_relic_draw_checks()
	await _relic_choice_checks()
	await _relic_focus_checks()
	await _relic_reaction_checks()
	await _relic_squad_checks()
	await _relic_tamer_checks()
	await _relic_army_checks()
	await _relic_mark_checks()


func _relic(kind: RelicData.Kind) -> RelicData:
	return RelicData.find(_config.relics, kind)


func _take(kind: RelicData.Kind) -> RelicData:
	_relics.take(_relic(kind))
	return _relic(kind)


func _relic_draw_checks() -> void:
	_check("quindici cimeli, ognuno col suo modello, la foto e le due frasi", _config.relics.size() == 15 and _config.relics.all(func(one: RelicData) -> bool: return one.picture != null and one.model != null and one.cloth != null and not one.sentence.is_empty() and not one.duel_sentence.is_empty()), "%d" % _config.relics.size())
	var wrong: int = 0
	var seen: Dictionary = {}
	for n: int in 200:
		var three: Array[RelicData] = _relics.pick()
		var families: Dictionary = {}
		for one: RelicData in three:
			seen[one.kind] = true
			families[one.family] = int(families.get(one.family, 0)) + 1
		wrong += 0 if three.size() == 3 and families.values().max() <= 2 and three[0] != three[1] and three[1] != three[2] and three[0] != three[2] else 1
	_check("in duecento offerte sempre tre diversi, mai tutti della stessa famiglia", wrong == 0, "%d sbagliate" % wrong)
	_check("il Fischietto non esce a riserva vuota, il Corno senza branchi", not seen.has(RelicData.Kind.WHISTLE) and not seen.has(RelicData.Kind.HORN), "")
	_relics.on_pack_changed(6)
	_check("con un branco salvo il Corno può uscire", _relics.can_serve(_relic(RelicData.Kind.HORN)), "")
	_relics.on_pack_changed(0)
	_relics.on_run_drawn(_config)
	var first: Array[RelicData] = _relics.pick()
	_relics.on_run_drawn(_config)
	_check("stesso codice, stesse offerte", _relics.pick() == first, "%s" % [first.map(func(one: RelicData) -> String: return one.display_name)])
	_relics.on_run_drawn(_config)


func _relic_choice_checks() -> void:
	_relics.on_choosing_changed(true)
	_relics.on_altar_opened(0, "Bottino: prova")
	await _frames(10)
	_check("finché c'è un'altra scelta aperta il cimelio aspetta", not _relic_screen.is_open(), "")
	_relics.on_choosing_changed(false)
	_guard.guardian_settled.emit(0)
	await _use_altar(0)
	_check("poi si apre la scelta e il gioco è fermo", _relic_screen.is_open() and _relic_screen.choice_count() == 3 and _time.sim_speed == 0.0, "%d" % _relic_screen.choice_count())
	var facts: Array = _relic_screen.facts()
	_check("ogni fascia dice cosa fa nella partita e nel duello", facts.all(func(one: ChoiceFacts) -> bool: return not one.sentence.is_empty() and one.duel.begins_with("Nel duello: ")), "")
	var wanted: RelicData = _relics.offers()[1]
	await _key(KEY_ESCAPE)
	_check("con Esc non si scappa", _relic_screen.is_open(), "")
	await _key(KEY_2)
	await _frames(5)
	_check("il tasto 2 prende il secondo, e il gioco riparte", not _relic_screen.is_open() and _relics.owned.size() == 1 and _relics.owned[0] == wanted and _time.sim_speed > 0.0, wanted.display_name)
	_check("in alto si legge quale", _hud.news() == wanted.display_name, _hud.news())
	_check("e il duello lo sa", _gate.snapshot().relics == _relics.owned, "")
	_guard.guardian_settled.emit(1)
	await _use_altar(1)
	_check("il secondo guardiano ne offre altri tre, non quello preso", _relics.offers().size() == 3 and not _relics.offers().has(wanted), "")
	await _key(KEY_1)
	_check("e sono due", _relics.owned.size() == 2, "")
	# Da qui ognuno per conto suo.
	_relics.owned.clear()
	_relics.first_free_changed.emit(false)
	_relics.regen_changed.emit(1.0)
	_relics.rider_fights_changed.emit(false)
	_relics.relics_changed.emit(_relics.owned)
	_horde._double = false


func _relic_focus_checks() -> void:
	_take(RelicData.Kind.HOURGLASS)
	_time.focus = 20.0
	await _frames(60)
	_check("Clessidra: il Focus non si ricarica più da solo", _time.focus == 20.0, "%.1f" % _time.focus)
	_time.on_focus_granted(10.0)
	_check("ma le altre fonti sì", _time.focus == 30.0, "%.1f" % _time.focus)
	await _key(KEY_SPACE)
	var wheel: TechniqueWheel = $Main/TechniqueWheel
	_check("la lista del Focus dice zero", _time.focus_active and wheel._cost_of(0) == 0.0, "%.0f" % wheel._cost_of(0))
	_squad.on_technique_confirmed(0, _at() + Vector2(2.0, 0.0), _at() + Vector2(5.0, 0.0))
	await _frames(1)
	var after_one: float = _time.focus
	_check("la prima è gratis, la seconda si paga", after_one == 30.0 and wheel._cost_of(1) > 0.0, "%.0f, poi %.0f" % [after_one, wheel._cost_of(1)])
	await _key(KEY_SPACE)
	await _frames(240)
	_relics.first_free_changed.emit(false)
	_relics.regen_changed.emit(1.0)
	var strings: RelicData = _take(RelicData.Kind.STRINGS)
	var comet: RelicData = _take(RelicData.Kind.COMET)
	var given: Array[float] = []
	_relics.focus_granted.connect(func(amount: float) -> void: given.append(amount))
	var echoes: Array = []
	_relics.echo_requested.connect(func(_shape: TechniqueData.Shape, a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void: echoes.append([a, attack.damage]))
	_relics.on_focus_changed(true)
	for k: int in 3:
		var move: TechniqueData = TechniqueData.new()
		move.type = _roster()[k].primary_type
		var attack: AttackInfo = AttackInfo.new(100.0, move.type)
		attack.technique = move
		attack.can_react = true
		var spot: Vector2 = _at() + Vector2(10.0 * k, 0.0)
		_relics.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 2.0, attack)
		_relics.on_technique_launched(0, move, spot, spot, spot)
		await _frames(2)
	_check("Tre corde: tre elementi ridanno 30 Focus, una volta", given.size() == 1 and given[0] == strings.amount, "%s" % [given])
	await _frames(int(comet.seconds * 60.0) + 10)
	_check("Cometa: solo la terza si ripete, lì e a metà danno", echoes.size() == 1 and echoes[0][1] == 50.0 and (echoes[0][0] as Vector2).distance_to(_at() + Vector2(20.0, 0.0)) < 0.01, "%s" % [echoes])


# Nemici fermi qui attorno, con tanta vita; restituisce i loro numeri.
func _targets(count: int, wide: float, life: float) -> Array[int]:
	_horde.on_trample_requested(_at(), Vector2.UP, 60.0, 1000000.0, 0)
	await _frames(90)
	_horde.on_band_wanted(70, _at() + Vector2(0.0, -6.0), _crowd(count, wide), null, 0.0, 0.0)
	await _frames(10)
	var found: Array[int] = []
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0 and _horde._pos[i].distance_to(_at() + Vector2(0.0, -6.0)) < wide + 4.0:
			_horde._hp[i] = life
			_horde._mark[i] = 0
			found.append(i)
	return found


func _hit_all(element: TypeData, damage: float, reacts: bool = true) -> void:
	var attack: AttackInfo = AttackInfo.new(damage, element)
	attack.can_react = reacts
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _at() + Vector2(0.0, -6.0), _at() + Vector2(0.0, -6.0), 9.0, attack)


func _relic_reaction_checks() -> void:
	await _put(_config.start + Vector2(30.0, 0.0))
	var pair: ReactionData = (load("res://data/types/chart.tres") as TypeChart).reactions[0]
	var bangs: Array = []
	_horde.reactions_triggered.connect(func(reaction: ReactionData, spots: PackedVector2Array, _to: PackedVector2Array, _who: int) -> void: bangs.append([reaction, spots.size()]))
	var some: Array[int] = await _targets(6, 1.5, 100000.0)
	_hit_all(pair.element_a, 1.0)
	_hit_all(pair.element_b, 1.0)
	var clean: int = some.filter(func(i: int) -> bool: return _horde._mark[i] == 0).size()
	_check("senza cimeli la reazione consuma il segno", bangs.size() == 1 and clean == some.size(), "%d reazioni, %d puliti su %d" % [bangs.size(), clean, some.size()])
	_take(RelicData.Kind.MORTAR)
	_hit_all(pair.element_a, 1.0)
	_hit_all(pair.element_b, 1.0)
	var kept: int = some.filter(func(i: int) -> bool: return _horde._mark[i] == _horde._type_index[pair.element_b]).size()
	_check("Mortaio: resta il segno del secondo elemento", kept == some.size(), "%d su %d" % [kept, some.size()])
	bangs.clear()
	_hit_all(pair.element_a, 1.0)
	_check("e basta una mossa per la reazione dopo", bangs.size() == 1, "%d" % bangs.size())
	_relics.owned.clear()
	var glass: RelicData = _take(RelicData.Kind.GLASS)
	for i: int in some:
		_horde._mark[i] = 0
	bangs.clear()
	_hit_all(pair.element_a, 1.0)
	_hit_all(pair.element_b, 1.0)
	var at_once: int = bangs.size()
	await _frames(int(glass.seconds * 60.0) + 6)
	_check("Vetro: la prima reazione scoppia ancora poco dopo", at_once == 1 and bangs.size() == 2 and bangs[0][0] == bangs[1][0], "%d, poi %d" % [at_once, bangs.size()])
	_hit_all(pair.element_a, 1.0)
	_hit_all(pair.element_b, 1.0)
	await _frames(40)
	_check("la seconda no, fino al prossimo Focus", bangs.size() == 3, "%d" % bangs.size())
	_relics.on_focus_changed(true)
	_check("aprendo il Focus torna pronto", _horde._double, "")
	_horde._double = false
	_relics.owned.clear()
	_take(RelicData.Kind.SEED)
	some = await _targets(8, 1.5, 100000.0)
	_horde._set_mark(some[0], _horde._type_index[pair.element_a])
	_horde._hp[some[0]] = 0.5
	var at: Vector2 = _horde._pos[some[0]]
	var one: AttackInfo = AttackInfo.new(5.0, null)
	_horde.hit_first_enemy(at, 0.05, one)
	await _frames(3)
	var marked: int = 0
	for i: int in _horde._count:
		marked += 1 if _horde._hp[i] > 0.0 and _horde._mark[i] == _horde._type_index[pair.element_a] else 0
	_check("Seme: chi cade passa il segno ai tre più vicini", marked == 3, "%d" % marked)


func _relic_squad_checks() -> void:
	_relics.owned.clear()
	var power: float = _squad._techniques[0].damage
	var kept: Array = []
	_squad.power_multipliers_changed.connect(func(powers: PackedFloat32Array) -> void: kept.assign(Array(powers)))
	_take(RelicData.Kind.CHAIR)
	_check("Sedia: con tutti in piedi non cambia niente", _squad._techniques[0].damage == power, "")
	_take(RelicData.Kind.BELL)
	_squad._cooldown_left.fill(9.0)
	_health._knock_out(1)
	await _frames(3)
	_check("con uno a terra gli altri fanno il 40% in più", is_equal_approx(_squad._techniques[0].damage, power * 1.4), "%.1f -> %.1f" % [power, _squad._techniques[0].damage])
	_check("e la forza che va nel duello resta quella vera", not kept.is_empty() and kept[0] < 1.4 * _squad._stat_multiplier(0, MonsterData.Stat.POWER) / 1.4 + 0.001, "%s" % [kept])
	_check("Campanella: le mosse sono tutte pronte", _squad._cooldown_left.count(0.0) == _squad._cooldown_left.size(), "%s" % [_squad._cooldown_left])
	_health.on_squad_healed()
	await _frames(3)
	_check("rialzato lui, tutto come prima", is_equal_approx(_squad._techniques[0].damage, power), "%.1f" % _squad._techniques[0].damage)
	await _key(KEY_F8)
	await _frames(5)
	_check("con qualcuno in riserva il Fischietto può uscire", _relics.can_serve(_relic(RelicData.Kind.WHISTLE)), "")
	_take(RelicData.Kind.WHISTLE)
	await _targets(8, 2.0, 100000.0)
	var shots: Array = []
	_squad.technique_launched.connect(func(slot: int, move: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void: shots.append([_squad._technique_owner[slot], move]))
	var focus: float = _time.focus
	var newcomer: int = _reserve._reserve[0]
	_time.on_focus_granted(100.0)
	focus = _time.focus
	_reserve.on_swap_requested(_reserve._field[0], newcomer)
	_check("il cambio riesce", _reserve._field[0] == newcomer, "")
	for n: int in 300:
		if not shots.is_empty():
			break
		await _frames(1)
	_check("Fischietto: chi entra lancia subito una sua mossa", shots.size() == 1 and shots[0][0] == newcomer, "%s" % [shots])
	await _frames(5)
	_check("gratis, e la mossa resta pronta", _time.focus >= focus - _reserve.config.swap_focus_cost - 0.01 and _squad._cooldown_left.count(0.0) == _squad._cooldown_left.size(), "%.0f -> %.0f" % [focus, _time.focus])


func _relic_tamer_checks() -> void:
	_relics.owned.clear()
	var staff: RelicData = _take(RelicData.Kind.STAFF)
	await _frames(int(staff.seconds * 60.0) + 10)
	_check("Bastone: da fermo i mostri attaccano il 40% più in fretta", is_equal_approx(_squad._haste, 1.4), "%.2f" % _squad._haste)
	await _walk(Vector2.UP, 30)
	_check("camminando no", _squad._haste == 1.0, "%.2f" % _squad._haste)
	var boots: RelicData = _take(RelicData.Kind.BOOTS)
	_all_out.charge = 0.0
	var from: Vector2 = _at()
	await _walk(Vector2.UP, 90)
	var went: float = from.distance_to(_at())
	_check("Stivali: correre carica l'All-Out", absf(_all_out.charge - went * boots.amount) < ZonesRelics.CHARGE_STEP + 0.3, "%.1f in %.0f unità" % [_all_out.charge, went])
	var charge: float = _all_out.charge
	await _put(_at() + Vector2(40.0, 0.0))
	_check("uno spostamento di colpo non conta", _all_out.charge - charge < ZonesRelics.CHARGE_STEP + 0.1, "%.1f" % (_all_out.charge - charge))
	_take(RelicData.Kind.SADDLE)
	await _put(_config.start)
	await _targets(6, 1.5, 100000.0)
	var before: Array[float] = []
	# Il primo è la lumaca, che attacca lasciando la scia.
	await _mount(KEY_2)
	var rider: int = _squad._ridden
	for n: int in 200:
		before.append(_squad._attack_timer[maxi(rider, 0)])
		await _frames(1)
	var ticks: int = 0
	for n: int in before.size() - 1:
		ticks += 1 if before[n + 1] > before[n] + 0.2 else 0
	_check("Sella: il mostro cavalcato attacca", rider >= 0 and ticks >= 1, "%d attacchi" % ticks)
	await _key(KEY_2)
	await _frames(60)


func _relic_army_checks() -> void:
	_relics.owned.clear()
	var banner: RelicData = _take(RelicData.Kind.BANNER)
	var some: Array[int] = await _targets(10, 2.0, 100000.0)
	_relics._wave_at = _horde._defeated_total + 5
	await _put(_at() + Vector2(0.0, -6.0))
	_relics.on_enemies_defeated(_relics._wave_at - 1)
	var early: int = some.filter(func(i: int) -> bool: return _horde._state[i] == Horde.STATE_DOWNED).size()
	_relics.on_enemies_defeated(_relics._wave_at)
	var fallen: int = 0
	var close: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0 and _horde._pos[i].distance_to(_at()) <= banner.radius:
			close += 1
			fallen += 1 if _horde._state[i] == Horde.STATE_DOWNED else 0
	_check("Stendardo: a cento battuti chi sta attorno va a terra", early == 0 and close >= 8 and fallen == close, "%d su %d" % [fallen, close])
	_check("e si ricomincia a contare", _relics._wave_at == _relics._defeated + banner.count, "")
	_take(RelicData.Kind.HORN)
	_check("Corno: i branchi non si consumano più", _pack._stays, "")
	_war.stronghold_freed.emit(2)
	_gate.on_pack_changed(6)
	_check("il duello sa di roccaforti e branchi", _gate.snapshot().relic_freed >= 1 and _gate.snapshot().relic_pack == 6, "%d" % _gate.snapshot().relic_freed)


# 46 il raduno, 47 la caccia e la roccaforte senza guardiano, 48 la grande carica, 49 la mappa.
func _event_shots() -> void:
	_disarm()
	await _put(_config.start)
	if _part == 46:
		await _start_event(ZonesEventData.Kind.RALLY)
		await _frames(50)
		await _shot("eventi_1_chiamata")
		var at: Vector2 = _events.current().at
		await _put(at + Vector2(0.0, 18.0))
		_look(Vector2.UP)
		await _frames(150)
		await _shot("eventi_2_raduno")
		await _put(at + Vector2(0.0, 7.0))
		_lay_down(20)
		await _until(func() -> bool: return not _pact._bodies.is_empty())
		await _put(_pact._bodies.get(_captive(), at) + Vector2(0.0, 1.0))
		await _frames(30)
		await _shot("eventi_3_patto")
	elif _part == 47:
		await _start_event(ZonesEventData.Kind.HUNT)
		var k: int = _events._target
		await _end_calling()
		_look(_at().direction_to(_config.strongholds[k].center))
		await _frames(200)
		await _shot("eventi_4_caccia")
		_wound_one(_guardian())
		await _frames(5)
		for id: int in _guard._guardians:
			_guard.on_pact_declined(id)
		await _frames(150)
		await _shot("eventi_5_vuota")
	elif _part == 48:
		for k: int in _config.errands.size():
			if _config.errands[k].kind == ZonesErrandData.Kind.PACK:
				_pack.on_pack_freed(k)
		await _start_event(ZonesEventData.Kind.CHARGE)
		var at: Vector2 = _events.current().at
		await _put(at + Vector2(0.0, 47.0))
		_look(Vector2.UP)
		await _frames(100)
		await _shot("eventi_6_campo")
		await _put(at + Vector2(0.0, 34.0))
		Input.action_press(&"move_up")
		await _frames(45)
		await _shot("eventi_7_carica")
		await _frames(110)
		await _shot("eventi_8_carica")
		_events.current().count = 290
		_horde._host_count = 290
		_look(Vector2.DOWN)
		await _frames(200)
		await _shot("eventi_9_carica")
		Input.action_release(&"move_up")
	else:
		await _start_event(ZonesEventData.Kind.CHARGE)
		await _frames(20)
		await _key(KEY_M)
		await _frames(20)
		await _shot("eventi_10_mappa")


# 44: le scelte (tutti e quindici, tre alla volta) e la mappa; 45: il segno per il boss.
func _relic_shots() -> void:
	_disarm()
	await _put(_config.start)
	if _part == 44:
		for page: int in 5:
			var three: Array[RelicData] = []
			for k: int in 3:
				three.append(_config.relics[(page * 3 + k) % _config.relics.size()])
			_relic_screen.on_relics_offered(three, _config.strongholds[0].display_name)
			await _frames(60)
			await _shot("cimeli_%d" % (page + 1))
			_relic_screen._pick(0)
		for one: RelicData in _config.relics.slice(0, 5):
			_relics.take(one)
		await _frames(20)
		await _key(KEY_M)
		await _frames(20)
		await _shot("cimeli_6_mappa")
	else:
		_take(RelicData.Kind.SEED)
		_lair_screen.on_confirm_offered(1.0, 1.0, 0, 0, 0)
		_lair_screen._open_seconds = 1.0
		_lair_screen._pick(0)
		await _frames(60)
		await _shot("cimeli_7_segno")
		_lair_screen._go_back()
		_lair_screen._open_seconds = 1.0
		_lair_screen._go_back()
		_relics.on_enemies_defeated(0)
		await _targets(30, 5.0, 100.0)
		_take(RelicData.Kind.BANNER)
		_look(Vector2.UP)
		_relics.on_enemies_defeated(_relics._wave_at)
		await _frames(12)
		await _shot("cimeli_8_onda")


func _relic_mark_checks() -> void:
	_relics.owned.clear()
	_take(RelicData.Kind.SEED)
	var elements: Array[TypeData] = _relics._field_elements(false)
	var entered: Array = []
	_lair_screen.entered.connect(func() -> void: entered.append(1))
	# Solo la schermata: il gigante qui non si sveglia.
	for link: Dictionary in _lair_screen.entered.get_connections():
		if (link["callable"] as Callable).get_object() == $Main/ZonesThreshold:
			_lair_screen.entered.disconnect(link["callable"])
	_lair_screen.on_confirm_offered(1.0, 1.0, 0, 0, 0)
	_lair_screen._open_seconds = 1.0
	_lair_screen._pick(0)
	_check("Seme: prima di scendere si sceglie il segno", _lair_screen.is_marking() and _lair_screen.choice_count() == elements.size() and entered.is_empty(), "%d" % _lair_screen.choice_count())
	await _key(KEY_ESCAPE)
	_check("Esc torna alla conferma", _lair_screen.is_open() and not _lair_screen.is_marking(), "")
	_lair_screen._open_seconds = 1.0
	_lair_screen._pick(0)
	_lair_screen._open_seconds = 1.0
	_lair_screen._pick(1)
	_check("scelto il segno si scende, e il duello lo sa", entered.size() == 1 and _gate.snapshot().relic_mark == elements[1], elements[1].display_name)


# --- Schermate -------------------------------------------------------------------------------

# --part=0..5: una parte alla volta (con lo schermo finto sono lente: si lanciano insieme).
# Le cose speciali da guardare, un luogo per parte (24-30).
# --- Gli eventi (C6) -------------------------------------------------------------------------

func _event_of(kind: ZonesEventData.Kind) -> ZonesEventData:
	for event: ZonesEventData in _config.events:
		if event.kind == kind:
			return event
	return null


# Parte subito l'evento di questo genere (come con F10).
func _start_event(kind: ZonesEventData.Kind) -> void:
	for k: int in _config.events.size():
		if _config.events[k].kind == kind:
			_events._next = k
	_events._hurried = true
	await _until(func() -> bool: return not _events._hurried)
	await _frames(3)


# La chiamata finisce adesso.
func _end_calling() -> void:
	_events.current().left = 0.01
	await _frames(4)


func _host_alive() -> int:
	return _horde.band_alive(_war._host.band) if _war._host != null else 0


# L'ultimo élite che col patto arriva già cresciuto (-1 = nessuno).
func _captive() -> int:
	return _events._grown.keys().back() if not _events._grown.is_empty() else -1


func _events_checks() -> void:
	_disarm()
	var told: PackedStringArray = PackedStringArray()
	_events.told.connect(func(what: String, _more: String, _color: Color) -> void: told.append(what))
	_event_draw_checks()
	await _event_clock_checks(told)
	await _rally_checks(told)


func _event_draw_checks() -> void:
	var kinds: Array = _config.events.map(func(event: ZonesEventData) -> int: return event.kind)
	var acts: Array = _config.events.map(func(event: ZonesEventData) -> int: return event.act)
	var all: Array = kinds.duplicate()
	all.sort()
	_check("diciotto eventi, tre mazzi: sette, sei e cinque", all == [0, 1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 15, 16, 17, 18, 19] and acts == [0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2], "%s, %s" % [kinds, acts])
	var again: ZonesConfig = _draw.draw(_config.code, _squad.monsters)
	_check("stesso codice, stessi eventi nello stesso ordine", again.events.map(func(event: ZonesEventData) -> int: return event.kind) == kinds and again.events[0].line == _config.events[0].line, "")
	var firsts: Dictionary = {}
	var usual: PackedFloat32Array = _draw.config.event_times
	var far: float = 0.0
	var starts: Dictionary = {}
	for n: int in 60:
		var drawn: ZonesConfig = _draw.draw("MAZZ%02d" % n, _squad.monsters)
		for act: int in usual.size():
			far = maxf(far, absf(drawn.event_times[act] - usual[act]))
		starts[roundi(drawn.event_times[0])] = true
		for k: int in [0, 7, 13]:
			firsts[drawn.events[k].kind] = true
	_check("da una partita all'altra tutti possono uscire per primi, tranne la notte scorsa se non si è perso", firsts.size() == 17 and not firsts.has(ZonesEventData.Kind.LAST_NIGHT), str(firsts.keys()))
	_check("l'orario cambia da una partita all'altra, di un minuto al massimo; stesso codice, stesso orario", usual.size() == 3 and far <= 60.0 and far > 45.0 and starts.size() > 30 and again.event_times == _config.event_times, "%.1f, %d orari" % [far, starts.size()])
	_config.event_times = usual.duplicate()
	# Qui si va avanti col raduno, poi la caccia.
	for kind: ZonesEventData.Kind in [ZonesEventData.Kind.HUNT, ZonesEventData.Kind.RALLY]:
		var first: ZonesEventData = _event_of(kind)
		_config.events.erase(first)
		_config.events.insert(0, first)
	var clash: int = 0
	for n: int in 60:
		var drawn: ZonesConfig = _draw.draw("EVE%03d" % n, _squad.monsters)
		clash += 1 if _squad.monsters.has(drawn.events[0].line.monster) else 0
	_check("il raduno è di una linea che la squadra non ha", clash == 0, str(clash))
	var near: float = INF
	for plain: Vector2 in _config.plains:
		for place: StrongholdData in _config.places:
			near = minf(near, place.depth(plain) - _config.plain_radius)
		for lair: Vector2 in _config.lairs:
			near = minf(near, plain.distance_to(lair) - _config.lair_radius - _config.plain_radius)
	_check("i campi della carica non toccano luoghi né tane", _config.plains.size() >= 6 and near > 0.0, "%d campi, %.1f" % [_config.plains.size(), near])


func _event_clock_checks(told: PackedStringArray) -> void:
	_run_system._elapsed = 299.0
	await _frames(20)
	_check("prima dei cinque minuti non succede niente", _events.phase() == ZonesEvents.Phase.IDLE, "")
	_events.on_guardian_called(0)
	_run_system._elapsed = 300.5
	await _frames(20)
	_check("durante un guardiano l'evento aspetta", _events.phase() == ZonesEvents.Phase.IDLE, "")
	_events.on_guardian_settled(0)
	await _put(_config.strongholds[0].center)
	await _frames(20)
	_check("e aspetta anche dentro una roccaforte", _events.phase() == ZonesEvents.Phase.IDLE and _events._waited > 0.1, "%.1f" % _events._waited)
	_errands._call = _errand(ZonesErrandData.Kind.STONE)
	await _put(_config.start)
	await _frames(20)
	_check("fuori chiama il raduno, venti secondi prima", _events.phase() == ZonesEvents.Phase.CALLING and _events.current().event.kind == ZonesEventData.Kind.RALLY and _events.current().left > 19.0, "")
	_check("dice da che parte e quanti sono", told.size() == 1 and told[0].begins_with("Raduno a "), str(told))
	_check("le attività intanto non chiamano", _errands.calling() == -1, "")
	_check("fatto il suo, quell'atto non ne chiama altri", _events.due() == null and _events._acted.has(0) and not _events._acted.has(1), "")
	_check("si legge cosa fare, il premio e cosa costa", _event_hud.lines() == PackedStringArray(["Dormono: vacci a piedi. La prima mossa fa il doppio", "Premio: il patto con uno di loro, già allo stadio 2", "Se lo lasci: vanno a ingrossare un esercito"]), str(_event_hud.lines()))


func _rally_checks(told: PackedStringArray) -> void:
	var at: Vector2 = _events.current().at
	var line: EnemyData = _events.current().event.line
	await _put(at + Vector2(38.0, 0.0))
	await _frames(20)
	var same: int = 0
	for i: int in _horde._count:
		if _horde._band[i] == _war._host.band and _horde.enemy_types[_horde._type[i]].monster == line.monster:
			same += 1
	_check("sono in 80, tutti della stessa linea", _host_alive() == 80 and same == 80, "%d e %d" % [_host_alive(), same])
	await _put(at + Vector2(9.0, 0.0))
	await _frames(20)
	_check("a piedi non si svegliano: fermi, innocui, e i mostri non li mirano da soli", _war._host != null and not _war._host.attacks and _events.current().resting and not _horde.nearest_enemy_position(at, 20.0).is_finite(), "")
	var asleep: int = -1
	for i: int in _horde._count:
		if _horde._band[i] == _war._host.band and (asleep < 0 or _horde._pos[i].distance_to(at) < _horde._pos[asleep].distance_to(at)):
			asleep = i
	var healthy: float = _horde._hp[asleep]
	var blow: AttackInfo = AttackInfo.new(4.0, null)
	blow.technique = load("res://data/moves/lightning/overclock.tres")
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[asleep], _horde._pos[asleep], 0.05, blow)
	var first: float = healthy - _horde._hp[asleep]
	await _frames(4)
	_check("la prima mossa fa il doppio, e li sveglia tutti", absf(first - 4.0 * _config.rally_surprise) < 0.2 and not _events.current().resting and _war._host.attacks and told.has("Si sono svegliati!"), "%.1f, %s" % [first, told])
	# Stesi, non battuti: uno per uno, e chi è già contato non conta due volte.
	_lay_down(10)
	await _frames(5)
	_check("chi va a terra conta", _events.current().count == 10, str(_events.current().count))
	_lay_down(10, true)
	await _frames(5)
	_check("una volta sola", _events.current().count == 10, str(_events.current().count))
	_lay_down(10)
	await _frames(8)
	_check("a venti il raduno è sciolto", _events.phase() == ZonesEvents.Phase.IDLE and told.has("Raduno sciolto!"), str(told))
	var lying: int = -1
	for i: int in _horde._count:
		if _horde._elite_id[i] == _captive() and _captive() >= 0:
			lying = i
	_check("uno resta a terra, allo stadio 2", lying >= 0 and _horde._elite_id[lying] == _captive() and _horde.enemy_types[_horde._type[lying]].stage == 2 and _horde.enemy_types[_horde._type[lying]].monster == line.monster and _horde._defeat_left[lying] > 10.0, "")
	_check("gli altri scappano", _war._host == null, "")
	await _until(func() -> bool: return not _pact._bodies.is_empty())
	await _put(_pact._bodies.get(_captive(), Vector2.ZERO) + Vector2(1.0, 0.0))
	await _until(func() -> bool: return _pact._prompt_id >= 0)
	_check("il patto si può fare", _pact._prompt_id == _captive() and _captive() >= 0, "%s, %s, %s, %.1f, %s" % [_pact._prompt_id, _captive(), _pact._bodies, _pact._sim_speed, _pact._kinds.keys()])
	await _key(KEY_E)
	await _frames(5)
	_pact.on_offer_picked(0)
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(0)
	var slot: int = _pact._slot
	if _pact._step == PactSystem.Step.MOVES:
		var moves: Array[TechniqueData] = []
		for move: TechniqueData in line.monster.start_move_choices():
			if moves.size() < _pact.move_pick_count(line):
				moves.append(move)
		_pact.on_moves_picked(moves)
	await _frames(20)
	await _until(func() -> bool: return _evolution._current >= 0)
	_check("il mostro nuovo evolve subito allo stadio 2", _evolution._current == slot, "%d" % slot)
	_evolution.on_confirmed()
	await _frames(5)
	await _close_learning()
	_check("ed è allo stadio 2", _squad_stage(slot) == 1, str(_squad_stage(slot)))
	# Lasciato stare: chi resta marcia.
	await _start_event(ZonesEventData.Kind.RALLY)
	await _frames(5)
	await _end_calling()
	_check("finita la chiamata c'è un minuto", _events.phase() == ZonesEvents.Phase.RUNNING and _events.current().left > 59.0, "")
	var before: int = _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.is_column and march.size == 80).size()
	_events.current().left = 0.01
	await _frames(5)
	var after: int = _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.is_column and march.size == 80).size()
	_check("lasciato stare, marcia verso un esercito come una colonna di 80", _events.phase() == ZonesEvents.Phase.IDLE and after == before + 1, "%d e %d" % [before, after])


# Stende count del gruppo dell'evento (again: di nuovo quelli già contati).
func _lay_down(count: int, again: bool = false) -> void:
	for i: int in _horde._count:
		if count <= 0:
			return
		if _horde._band[i] == _war._host.band and _horde._hp[i] > 0.0 and (_horde._counted[i] == 1) == again:
			_horde._state[i] = Horde.STATE_DOWNED
			_horde._down_left[i] = 3.0
			count -= 1


func _events_hunt_checks() -> void:
	_disarm()
	var told: PackedStringArray = PackedStringArray()
	for system: Node in [_events, _guard]:
		system.connect(&"told", func(what: String, _more: String, _color: Color) -> void: told.append(what))
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.HUNT)
	var k: int = _events._target
	var place: StrongholdData = _config.strongholds[k]
	_check("la caccia: è il guardiano più vicino", _events.phase() == ZonesEvents.Phase.CALLING and k == _nearest_place(), "%d" % k)
	_check("si legge chi arriva", _event_hud.lines()[0] == "Arriva il guardiano %s" % place.after("di"), _event_hud.lines()[0])
	await _end_calling()
	var i: int = _guardian()
	_check("nasce fuori dallo schermo e insegue", i >= 0 and _horde._pos[i].distance_to(_at()) > 28.0 and _guard.state_of(k) == ZonesGuard.State.HUNTING, "")
	await _frames(240)
	i = _guardian()
	_check("arriva addosso, dovunque si sia", _horde._pos[i].distance_to(_at()) < 9.0 and _horde._guided[i] == 0, "%.1f" % _horde._pos[i].distance_to(_at()))
	_check("da vicino non corre più del domatore", _horde._speed[i] < 4.0, "%.1f" % _horde._speed[i])
	# I colpi dei luoghi: il triplo a lui che insegue, il solito agli altri.
	var life: float = _horde._hp[i]
	_horde.on_area_struck(_horde._pos[i], _horde._pos[i], 1.0, 10.0, Vector2.ZERO, 0.0, 900001)
	_check("un colpo dei luoghi gli fa il triplo, e si legge", is_equal_approx(life - _horde._hp[i], 30.0) and told.has("Il luogo lo ferisce!"), "%.1f" % (life - _horde._hp[i]))
	var left: float = _events.current().left
	await _put(place.center + Vector2(8.0, 0.0))
	await _frames(60)
	_check("in casa sua il tempo non passa", _events.current().held and left - _events.current().left < 0.3, "%.2f" % (left - _events.current().left))
	await _put(_config.start)
	await _frames(20)
	_events.current().left = 0.01
	await _frames(5)
	_check("finito il tempo torna a casa", _events.phase() == ZonesEvents.Phase.IDLE and told.has("Il guardiano torna a casa"), str(told))
	await _until(func() -> bool: return _guard.state_of(k) == ZonesGuard.State.HOLDING)
	_check("ed è di nuovo in casa sua, non in campo", _guard.state_of(k) == ZonesGuard.State.HOLDING and _guardian() < 0 and _war._guardians == 0, str(_war._guardians))
	# La stessa roccaforte: escono in due.
	await _put(place.center + Vector2(6.0, 0.0))
	_war.debug_set_army(k, 20)
	await _until(func() -> bool: return _guardians_up().size() == 2)
	var pair: Array[int] = _guardians_up()
	var usual: float = _horde._hp[pair[0]]
	_horde.on_area_struck(_horde._pos[pair[0]], _horde._pos[pair[0]], 0.1, 10.0, Vector2.ZERO, 0.0, 900002)
	_check("a un guardiano in casa sua no", usual - _horde._hp[pair[0]] < 10.1, "%.1f" % (usual - _horde._hp[pair[0]]))
	_check("là adesso escono in due, di specie diverse", pair.size() == 2 and _horde._type[pair[0]] != _horde._type[pair[1]] and told.has("Escono in due!"), str(pair.size()))
	_wound_one(pair[0])
	await _frames(5)
	_check("caduto il primo la roccaforte non è libera", not _war.is_free(k) and told.has("Ne resta uno!") and _war._guardians == 1, "")
	pair = _guardians_up()
	_wound_one(pair[0])
	await _frames(5)
	_check("caduto il secondo sì", _war.is_free(k) and _war._guardians == 0, "")
	for id: int in _guard._guardians:
		_guard.on_pact_declined(id)
	await _close_relic()
	# Un'altra caccia, vinta.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.HUNT)
	k = _events._target
	place = _config.strongholds[k]
	var army: int = _war.army(k)
	await _end_calling()
	await _frames(10)
	_wound_one(_guardian())
	await _frames(5)
	_check("battuto fuori: metà del suo esercito si disperde", _war.army(k) == ceili(army * 0.5) and _guard.state_of(k) == ZonesGuard.State.EMPTY and _events.phase() == ZonesEvents.Phase.IDLE, "%d di %d" % [_war.army(k), army])
	_check("il tempo parte solo col patto deciso", _guard._empties.is_empty(), "")
	for id: int in _guard._guardians:
		_guard.on_pact_declined(id)
	await _frames(10)
	_check("poi un minuto senza guardiano", _guard._empties.has(k) and _guard._empties[k] > 59.0 and _event_hud._empties.has(k), str(_guard._empties))
	await _until(func() -> bool: return _altars_of(k) == 1)
	_check("l'altare si alza dove è caduto, fuori casa", _altars.altars()[-1].at.distance_to(_altars._fallen[k]) <= _config.altar_shift and place.depth(_altars.altars()[-1].at) > 0.0, "a %.1f" % _altars.altars()[-1].at.distance_to(_altars._fallen[k]))
	_check("il cimelio arriva subito, il premio no", _has_altar(k), "")
	await _close_relic()
	_war.debug_set_army(k, floori(place.army * 0.2))
	await _frames(5)
	_check("da fuori non basta", not _war.is_free(k), "")
	await _put(place.center + Vector2(6.0, 0.0))
	await _frames(20)
	_check("entrati, con pochi dentro è subito libera", _war.is_free(k) and _guardian() < 0 and _war._guardians == 0, "")
	_check("si accende il premio, e nessun secondo cimelio", _prizes._states[k] == ZonesPrizes.State.LIT and _altars_of(k) == 1 and _relics._offers.is_empty(), "")
	# La terza: il tempo scade.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.HUNT)
	k = _events._target
	await _end_calling()
	await _frames(10)
	_wound_one(_guardian())
	await _frames(5)
	for id: int in _guard._guardians:
		_guard.on_pact_declined(id)
	await _frames(5)
	await _close_relic()
	_guard._left[k] = 0.01
	await _frames(5)
	_check("scaduto il minuto ne torna uno, da solo", _guard.state_of(k) == ZonesGuard.State.HOLDING and _guard._empties.is_empty() and not _guard._doubled.has(k), "")
	await _put(_config.strongholds[k].center + Vector2(6.0, 0.0))
	_war.debug_set_army(k, 10)
	await _until(func() -> bool: return _guardian() >= 0)
	_check("e senza batterlo non è libera", _guardians_up().size() == 1 and not _war.is_free(k), "")
	_wound_one(_guardian())
	await _frames(5)
	for id: int in _guard._guardians:
		_guard.on_pact_declined(id)
	await _frames(60)
	_check("il suo cimelio l'ha già dato", _altars_of(k) == 1 and _altars._due.is_empty() and _relics._offers.is_empty(), "")
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.HUNT)
	_check("con tutte libere la caccia non esce", _events.phase() == ZonesEvents.Phase.IDLE, "%d libere" % _war.freed_count())


func _nearest_place() -> int:
	var best: int = 0
	for k: int in _config.strongholds.size():
		if _at().distance_to(_config.strongholds[k].center) < _at().distance_to(_config.strongholds[best].center):
			best = k
	return best


func _guardians_up() -> Array[int]:
	var found: Array[int] = []
	for i: int in _horde._count:
		if _horde._elite_id[i] >= 0 and _horde._hp[i] > 0.0:
			found.append(i)
	return found


func _wound_one(i: int) -> void:
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(i, 100000.0, 0, false, 1.0, false)


# L'altare di questa roccaforte: alzato, o che sta per alzarsi.
func _has_altar(k: int) -> bool:
	return _altars_of(k) > 0 or _altars._due.any(func(due: Array) -> bool: return due[1] == "Bottino: %s" % _config.strongholds[k].display_name)


func _altars_of(k: int) -> int:
	return _altars.altars().filter(func(altar: ZonesAltars.Altar) -> bool: return altar.from == "Bottino: %s" % _config.strongholds[k].display_name).size()


# Aspetta che l'altare numero index sia pronto, ci va accanto e preme E.
func _use_altar(index: int) -> void:
	await _until(func() -> bool: return _altars.altars().size() > index and _altars.altars()[index].state == ZonesAltars.State.WAITING)
	await _put(_altars.altars()[index].at + Vector2(1.6, 0.0))
	await _until(func() -> bool: return _altars._prompt == index)
	await _key(KEY_E)
	await _frames(40)


# Sceglie il primo all'ultimo altare, e torna dov'era.
func _close_relic() -> void:
	var back: Vector2 = _at()
	await _until(func() -> bool: return _altars._due.is_empty() and not _altars.altars().is_empty())
	await _use_altar(_altars.altars().size() - 1)
	_relics.on_relic_picked(0)
	await _put(back)
	await _frames(10)


# --- Gli altari dei cimeli -----------------------------------------------------------------

func _altars_checks() -> void:
	_disarm()
	_altar_room_checks()
	await _altar_rise_checks()
	await _altar_choice_checks()
	await _altar_loss_checks()
	await _altar_end_checks()


# Il posto: tutti e otto i luoghi come roccaforti, tanti punti in cui può cadere un guardiano.
func _altar_room_checks() -> void:
	var all: ZonesConfig = _config.duplicate()
	all.strongholds = _config.places
	_altars.config = all
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var close: int = 0
	var outside: int = 0
	var shifts: PackedFloat32Array = PackedFloat32Array()
	var tight: int = 0
	var by_place: PackedStringArray = PackedStringArray()
	for place: StrongholdData in all.strongholds:
		var worst: float = 0.0
		for n: int in 40:
			var fell: Vector2 = place.center + place.spread(rng.randf() * TAU, rng.randf())
			var spot: Vector2 = _altars.free_spot(fell)
			close += 1 if _altars._room(spot, _altars._keys(), 1.0) < 0.0 or _altars._room(spot, _altars._solids, _config.altar_near / _config.altar_room) < 0.0 else 0
			tight += 1 if _altars._room(spot, _altars._solids, 1.0) < 0.0 else 0
			outside += 0 if _altars._is_inside(spot) else 1
			shifts.append(spot.distance_to(fell))
			worst = maxf(worst, shifts[-1])
		by_place.append("%s %.0f" % [place.display_name, worst])
	shifts.sort()
	_check("si alza sempre lontano dagli altri tasti E, dalle costruzioni e dentro la mappa", close == 0 and outside == 0 and _altars._solids.size() > 100, "%d troppo vicini su %d, %d con meno di 7 da una costruzione" % [close, shifts.size(), tight])
	_check("e di norma a pochi passi da dov'è caduto", shifts[shifts.size() / 2] <= 6.0 and shifts[shifts.size() * 9 / 10] <= 14.0, "metà entro %.1f, nove su dieci entro %.1f; il più lontano: %s" % [shifts[shifts.size() / 2], shifts[shifts.size() * 9 / 10], ", ".join(by_place)])
	_altars.on_event_shown(null)
	var free: Vector2 = _config.start
	var show: ZonesEvents.Show = ZonesEvents.Show.new()
	show.event = _event_of(ZonesEventData.Kind.TRADER)
	show.at = free
	_altars.on_event_shown(show)
	_check("lontano anche dal viandante, se c'è", _altars.free_spot(free).distance_to(free) >= 7.0, "%.1f" % _altars.free_spot(free).distance_to(free))
	_altars.on_event_shown(null)
	_altars.config = _config


func _altar_rise_checks() -> void:
	# Alla partenza, dove non c'è nessuno: se si perde vita è colpa dell'altare.
	var fell: Vector2 = _config.start + Vector2(-9.0, 6.0)
	var shakes: Array[float] = []
	_altars.shaken.connect(func(amount: float) -> void: shakes.append(amount))
	var sounds: Array[SoundData] = []
	_altars.sound_wanted.connect(func(sound: SoundData) -> void: sounds.append(sound))
	await _put(fell + Vector2(0.0, 14.0))
	var hp: int = _tamer.hp
	var drawn: int = _relics._rng.state
	_guard.guardian_down.emit(0, fell)
	_guard.guardian_settled.emit(0)
	_check("subito dopo il patto non c'è ancora", _altars.altars().is_empty() and not _relic_screen.is_open())
	_altars.on_scene_changed(true)
	await _frames(120)
	_check("finché c'è una scena da guardare aspetta", _altars.altars().is_empty())
	_altars.on_scene_changed(false)
	await _until(func() -> bool: return not _altars.altars().is_empty())
	var altar: ZonesAltars.Altar = _altars.altars()[0]
	_check("poi la terra trema e si alza, dov'è caduto il guardiano", altar.state == ZonesAltars.State.RISING and altar.at.distance_to(fell) <= _config.altar_shift and shakes.size() == 1 and sounds == [_altars.rise_sound], "a %.1f" % altar.at.distance_to(fell))
	_check("e in alto lo si legge", _hud.news() == "Si alza un altare", _hud.news())
	var stone: ZonesAltarView.Stone = _altar_view.stones()[0]
	await _frames(20)
	var low: float = stone.body.position.y
	var age: float = altar.age
	_altars.on_sim_speed_changed(0.0)
	await _frames(20)
	_check("col gioco fermo si ferma anche lui", altar.age == age)
	_altars.on_sim_speed_changed(1.0)
	await _put(altar.at + Vector2(1.5, 0.0))
	_check("mentre sale è sotto terra e non si usa", low < -0.05 and _altars._prompt < 0, "%.2f" % low)
	await _until(func() -> bool: return altar.state == ZonesAltars.State.WAITING)
	await _frames(4)
	_check("finito, è posato sul suo terreno", absf(stone.body.position.y) < 0.001 and absf(stone.root.position.y - _tamer.terrain.height_at(altar.at)) < 0.01)
	_check("guarda verso chi ha vinto", absf(angle_difference(altar.turn, atan2((fell + Vector2(0.0, 14.0) - altar.at).x, (fell + Vector2(0.0, 14.0) - altar.at).y))) < 0.05, "%.2f" % altar.turn)
	_check("nessun danno, e la scelta non si apre da sola", _tamer.hp == hp and not _relic_screen.is_open() and _time.sim_speed > 0.0, "vita %d, era %d; gioco a %.1f; nemici vicini %d" % [_tamer.hp, hp, _time.sim_speed, _horde._count])
	_check("i tre non sono ancora sorteggiati", _relics._rng.state == drawn and _relics.offers().is_empty())
	await _put(altar.at + Vector2(-4.0, 0.0))
	await _walk(Vector2.RIGHT, 80)
	_check("non ferma chi cammina", _at().x > altar.at.x + 2.0, "%.1f" % (_at().x - altar.at.x))


func _altar_choice_checks() -> void:
	var altar: ZonesAltars.Altar = _altars.altars()[0]
	await _put(altar.at + Vector2(3.4, 0.0))
	await _frames(3)
	_check("da più di tre passi niente tasto", _altars._prompt < 0)
	await _put(altar.at + Vector2(2.6, 0.0))
	await _frames(3)
	_check("da vicino sì", _altars._prompt == 0 and _hud._altar_near == 0)
	_altars.on_pact_prompt_changed(7)
	await _frames(2)
	_check("se c'è un patto a portata, vince il patto", _altars._prompt < 0)
	_altars.on_pact_prompt_changed(-1)
	await _frames(2)
	var marks: Array[PackedVector2Array] = [PackedVector2Array()]
	_hud.landmarks_changed.connect(func(spots: PackedVector2Array, _colors: PackedColorArray, _sizes: PackedFloat32Array) -> void: marks[0] = spots)
	_hud._tell_radar()
	_check("finché aspetta è sul radar e nella mappa", marks[0].has(altar.at) and ZonesAltars.left(_map.state().altars) == 1 and ZonesMapFacts.altar_line(1) == "Un altare ti aspetta")
	_check("la tana avverte che resta indietro", _lair._altars == 1 and ZonesLairScreen._left_behind(1, 2, 1) == "Lasci indietro una roccaforte da liberare, 2 premi accesi e un altare col suo cimelio.", ZonesLairScreen._left_behind(1, 2, 1))
	await _frames(1200)
	_check("dopo venti secondi è ancora lì", altar.state == ZonesAltars.State.WAITING and not _relic_screen.is_open())
	await _use_altar(0)
	_check("con E si apre la scelta fra tre, a gioco fermo", _relic_screen.is_open() and _relics.offers().size() == 3 and _time.sim_speed == 0.0)
	await _key(KEY_ESCAPE)
	_check("e si sceglie per forza", _relic_screen.is_open())
	var wanted: RelicData = _relics.offers()[2]
	await _key(KEY_3)
	await _frames(6)
	var stone: ZonesAltarView.Stone = _altar_view.stones()[0]
	_check("il cimelio scelto compare sull'altare, e vale da subito", altar.state == ZonesAltars.State.HOLDING and altar.relic == wanted and stone.worn == wanted and _relics.owned == [wanted], wanted.display_name)
	var turned: float = stone.relic.turned()
	await _frames(60)
	_check("gira piano, nella luce del suo colore", stone.relic.turned() != turned and stone.tint == wanted.color and stone.strength > 0.0)
	_check("non è più sulla mappa, sul radar e nell'avviso della tana", not marks[0].has(altar.at) and ZonesAltars.left(_map.state().altars) == 0 and _lair._altars == 0 and _altars._prompt < 0)
	_guard.guardian_settled.emit(0)
	await _frames(120)
	_check("uno solo per roccaforte", _altars.altars().size() == 1)
	_war.stronghold_retaken.emit(0, 100)
	await _frames(10)
	_check("se il Colosso la riprende resta com'era", altar.state == ZonesAltars.State.HOLDING and stone.worn == wanted)


func _altar_loss_checks() -> void:
	# Un guardiano battuto fuori casa: l'altare dov'è caduto.
	var out: Vector2 = _config.start + Vector2(20.0, 0.0)
	_guard.guardian_down.emit(1, out)
	_guard.hunter_settled.emit(1)
	await _until(func() -> bool: return _altars.altars().size() == 2)
	var second: ZonesAltars.Altar = _altars.altars()[1]
	_check("battuto fuori casa, l'altare è lì", second.at.distance_to(out) <= _config.altar_shift and _config.strongholds[1].depth(second.at) > 0.0, "a %.1f" % second.at.distance_to(out))
	_check("il viandante non ci si mette accanto", _events._by_an_altar(second.at + Vector2(5.0, 0.0)) and not _events._by_an_altar(second.at + Vector2(9.0, 0.0)))
	_relics.on_theft_wanted()
	await _frames(4)
	var first: ZonesAltars.Altar = _altars.altars()[0]
	_check("rubato: sull'altare è grigio, e quello chiuso non si ruba", first.state == ZonesAltars.State.LOST and first.relic != null and second.state in [ZonesAltars.State.RISING, ZonesAltars.State.WAITING])
	_relics.on_loot_won()
	await _frames(4)
	_check("ripreso: torna come prima", first.state == ZonesAltars.State.HOLDING)
	_relics.drop(first.relic)
	await _frames(4)
	_check("dato via: la pietra resta vuota e spenta", first.state == ZonesAltars.State.SPENT and first.relic == null and _altar_view.stones()[0].worn == null)
	await _frames(60)
	_check("e la sua luce si spegne", _altar_view.stones()[0].strength == 0.0 and _altar_view.stones()[0].shine == 0.0)


func _altar_end_checks() -> void:
	var second: ZonesAltars.Altar = _altars.altars()[1]
	await _until(func() -> bool: return second.state == ZonesAltars.State.WAITING)
	await _put(second.at + Vector2(1.5, 0.0))
	await _frames(4)
	var before: int = _altars._prompt
	_altars.on_descended()
	_guard.guardian_settled.emit(2)
	await _frames(120)
	_check("scesi nella tana non si usa più, e non se ne alzano altri", before == 1 and _altars._prompt < 0 and _altars.altars().size() == 2)
	_altars._over = false
	_altars.on_giant_surfaced(Vector2.ZERO)
	await _frames(4)
	_check("né quando sbuca il gigante", _altars._prompt < 0)


# 115: l'altare esce, aspetta, da vicino col tasto, e la mappa; 116: col cimelio, rubato, spento;
# 117: in mezzo all'esercito, di giorno e di notte.
func _altar_shots() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	_hud._hint_left = 0.0
	var place: StrongholdData = _config.strongholds[0]
	var at: Vector2 = _config.start if _part < 117 else place.center + Vector2(9.0, 6.0)
	await _put(at + Vector2(1.0, -4.0))
	_look(Vector2.UP)
	await _frames(30)
	_guard.guardian_down.emit(0, at)
	_guard.guardian_settled.emit(0)
	await _until(func() -> bool: return not _altars.altars().is_empty())
	var altar: ZonesAltars.Altar = _altars.altars()[0]
	await _put(altar.at + Vector2(1.0, -4.0))
	if _part == 115:
		await _frames(18)
		await _still("altare_1_si_alza")
		await _frames(24)
		await _still("altare_2_si_alza")
	await _until(func() -> bool: return altar.state == ZonesAltars.State.WAITING)
	await _frames(150)
	if _part == 115:
		await _still("altare_3_aspetta")
		await _put(altar.at + Vector2(0.5, -2.4))
		await _frames(60)
		await _still("altare_4_tasto")
		await _put(altar.at + Vector2(0.0, 26.0))
		await _frames(60)
		await _still("altare_5_da_lontano")
		await _key(KEY_M)
		await _frames(20)
		await _still("altare_6_mappa")
		return
	if _part == 117:
		await _still("altare_10_nell_orda")
	for name: String in (["bell", "comet", "seed"] if _part == 116 else ["comet"]):
		var relic: RelicData = load("res://data/zones_spike/relic_%s.tres" % name)
		_relics.owned = [relic] as Array[RelicData]
		_altars.on_relics_changed(_relics.owned)
		_altars.on_relic_placed(0, relic)
		await _frames(100)
		await _still("altare_%s_%s" % ["7" if _part == 116 else "11_nell_orda", name])
	if _part == 116:
		await _put(altar.at + Vector2(1.6, -1.6))
		await _frames(60)
		await _still("altare_7_da_vicino")
		await _put(altar.at + Vector2(1.0, -4.0))
		var lost: Array[RelicData] = _relics.owned.duplicate()
		_altars.on_relics_changed([] as Array[RelicData])
		_altars.on_relics_dimmed(lost)
		await _frames(100)
		await _still("altare_8_rubato")
		_altars.on_relics_dimmed([] as Array[RelicData])
		await _frames(100)
		await _still("altare_9_spento")


# --- Gli altri cinque eventi (C9) -----------------------------------------------------------------

func _listen() -> void:
	_heard = []
	_events.told.connect(func(what: String, _more: String, _color: Color) -> void: _heard.append(what))


# Tanti del gruppo dell'evento cadono adesso, e l'orda se ne accorge.
func _slay(count: int) -> void:
	for i: int in _horde._count:
		if count <= 0:
			break
		if _war._host != null and _horde._band[i] == _war._host.band and _horde._hp[i] > 0.0 and _horde._counted[i] == 0:
			_wound_one(i)
			count -= 1
	await _frames(4)


func _events_trader_checks() -> void:
	_disarm()
	_listen()
	await _put(_config.start)
	_take(RelicData.Kind.HOURGLASS)
	_take(RelicData.Kind.SADDLE)
	await _start_event(ZonesEventData.Kind.TRADER)
	var show: ZonesEvents.Show = _events.current()
	var at: Vector2 = show.at
	var clear: float = INF
	for place: StrongholdData in _config.places:
		clear = minf(clear, place.depth(at))
	var road: float = INF
	for path: Vector4 in _config.paths:
		road = minf(road, at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(path.x, path.y), Vector2(path.z, path.w))))
	_check("il viandante è su un sentiero, fuori dai luoghi", road < 0.1 and clear > 5.0 and at.distance_to(_at()) > 40.0, "%.1f, %.0f, %.0f" % [road, clear, at.distance_to(_at())])
	_check("dice da che parte", _heard.size() == 1 and (_heard[0] as String).begins_with("C'è un viandante a "), str(_heard))
	_check("si vede già mentre chiama", _event_view._trader_on and _events.phase() == ZonesEvents.Phase.CALLING, "")
	_check("da lontano niente tasto", not _events._prompt and _event_hud.lines()[0].begins_with("Raggiungilo a "), _event_hud.lines()[0])
	await _put(at + Vector2(2.0, 0.0))
	await _frames(6)
	_check("da vicino si può parlargli", _events._prompt and _event_hud.lines()[0] == "Premi E per parlargli", "")
	await _key(KEY_E)
	await _frames(40)
	_check("o si chiede un segreto: chi c'è nella tana", _relic_screen._ask.visible and _relic_screen._secret == "chi c'è nella tana", _relic_screen._secret)
	_check("si sceglie quale dare, a gioco fermo", _relic_screen.is_giving() and _relic_screen.choice_count() == 2 and _time.sim_speed == 0.0, "%d" % _relic_screen.choice_count())
	await _key(KEY_ESCAPE)
	await _frames(6)
	_check("Esc: ci si ripensa, e lui resta lì", not _relic_screen.is_open() and _relics.owned.size() == 2 and _events.phase() != ZonesEvents.Phase.IDLE and _time.sim_speed > 0.0, "")
	await _key(KEY_E)
	await _frames(40)
	await _key(KEY_1)
	await _frames(5)
	_check("dato quello, se ne offrono altri tre", _relic_screen.is_open() and not _relic_screen.is_giving() and _relics.offers().size() == 3 and not _relics.offers().has(_relic(RelicData.Kind.HOURGLASS)) and not _relics.offers().has(_relic(RelicData.Kind.SADDLE)), "")
	_check("la Clessidra data non vale più", not _time._first_free and _time._regen_share == 1.0 and not _relics.owns(RelicData.Kind.HOURGLASS), "")
	var wanted: RelicData = _relics.offers()[0]
	await _frames(40)
	await _key(KEY_1)
	await _frames(6)
	_check("preso l'altro, il viandante ha finito", _relics.owned.size() == 2 and _relics.owned.has(wanted) and _events.phase() == ZonesEvents.Phase.IDLE and not _event_view._trader_on and _time.sim_speed > 0.0, "%s" % [_relics.owned.map(func(one: RelicData) -> String: return one.display_name)])
	# Un segreto al posto dello scambio: due volte, poi non c'è più niente da dire.
	for n: int in 2:
		await _put(_config.start)
		await _start_event(ZonesEventData.Kind.TRADER)
		await _put(_events.current().at + Vector2(2.0, 0.0))
		await _frames(6)
		await _key(KEY_E)
		await _frames(40)
		var asked: String = _relic_screen._secret
		await _key(KEY_F)
		await _frames(6)
		var sight: ZonesReveal.Sight = (_war.get_node("../ZonesReveal") as ZonesReveal).sight()
		if n == 0:
			_check("il segreto dice chi è, e il cimelio resta", not sight.is_shadow and sight.attacks.is_empty() and _relics.owned.size() == 2 and _events.phase() == ZonesEvents.Phase.IDLE and not _relic_screen.is_open() and _time.sim_speed > 0.0, asked)
		else:
			_check("il secondo dice la regola e gli attacchi; poi non c'è altro", asked == "la sua regola e i suoi attacchi" and not sight.attacks.is_empty() and _relics._secret.is_empty(), asked)
	for one: RelicData in _relics.owned.duplicate():
		_relics.drop(one)
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.TRADER)
	_check("senza cimeli il premio è la cura", _event_hud.lines()[1] == "Premio: non hai cimeli da dare: vi cura, e dice un segreto", _event_hud.lines()[1])
	await _put(_events.current().at + Vector2(2.0, 0.0))
	await _frames(6)
	_tamer.take_damage(20.0)
	var hurt: int = _tamer.hp
	await _key(KEY_E)
	await _frames(6)
	_check("e cura davvero", hurt < _tamer.data.max_hp and _tamer.hp == _tamer.data.max_hp and _heard.has("Tutti sani") and _events.phase() == ZonesEvents.Phase.IDLE, "%d" % hurt)
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.TRADER)
	await _end_calling()
	_check("finita la chiamata resta un altro minuto", _events.phase() == ZonesEvents.Phase.RUNNING and _events.current().left > 59.0, "")
	_events.current().left = 0.01
	await _frames(5)
	_check("poi se ne va, senza togliere niente", _events.phase() == ZonesEvents.Phase.IDLE and _heard.has("Il viandante se ne va"), "")


# Quanti livelli ha in tutto la squadra, con le frazioni.
func _all_levels() -> float:
	var total: float = 0.0
	for monster: int in _levels._level.size():
		total += _levels.level_of(monster) + _levels._xp[monster] / _levels.needed_for(_levels.level_of(monster))
	return total


func _events_gusher_checks() -> void:
	_disarm()
	_listen()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.GUSHER)
	var show: ZonesEvents.Show = _events.current()
	var at: Vector2 = show.at
	_check("il filone vale tre livelli", _event_hud.lines()[1] == "Premio: 3 livelli a tutta la squadra", _event_hud.lines()[1])
	await _put(at + Vector2(38.0, 0.0))
	await _frames(20)
	_check("attorno ce ne sono 60", _host_alive() == 60 and _events.phase() == ZonesEvents.Phase.CALLING, str(_host_alive()))
	await _put(at + Vector2(12.0, 0.0))
	await _frames(20)
	_check("arrivati si apre, e attaccano", _events.phase() == ZonesEvents.Phase.RUNNING and _war._host.attacks and _heard.has("Il filone è aperto!"), "")
	show.left = 20.0
	await _frames(3)
	_check("a metà tempo ne resta metà", absf(_events.gusher_left() - 1.5) < 0.02 and _event_hud.lines()[1] == "Premio: 1,5 livelli a tutta la squadra", _event_hud.lines()[1])
	_check("e la colonna si è abbassata", _event_view._pillar.scale.y < 0.6 and _event_view._pillar.scale.y > 0.5, "%.2f" % _event_view._pillar.scale.y)
	var before: float = _all_levels()
	await _slay(49)
	_check("con 49 non basta", _events.phase() == ZonesEvents.Phase.RUNNING and _events.current().count == 49, str(_events.current().count))
	_check("caduti insieme: risale di tre decimi di livello ogni dieci", absf(_events.gusher_left() - 2.7) < 0.03 and _heard.has("Il filone risale!"), "%.2f" % _events.gusher_left())
	await _frames(100)
	show.left = 20.0
	await _slay(1)
	var gained: float = (_all_levels() - before) / _levels._level.size()
	_check("al cinquantesimo la squadra prende quello che resta", _events.phase() == ZonesEvents.Phase.IDLE and absf(gained - 1.5) < 0.05, "%.2f" % gained)
	await _start_event(ZonesEventData.Kind.GUSHER)
	await _end_calling()
	_check("si apre anche se non ci si va", _events.phase() == ZonesEvents.Phase.RUNNING, "")
	before = _all_levels()
	_events.current().left = 0.01
	await _frames(5)
	_check("e svuotato non dà niente", _events.phase() == ZonesEvents.Phase.IDLE and _all_levels() == before and _heard.has("Il filone si è svuotato"), "")
	_check("dei suoi non resta nessun gruppo", _war._host == null, "")


func _events_thieves_checks() -> void:
	_disarm()
	_listen()
	await _put(_config.start)
	var thieves: ZonesEventData = _event_of(ZonesEventData.Kind.THIEVES)
	_check("senza cimeli i ladri non escono", _events.why_not(thieves) == "Non hai cimeli da rubare", _events.why_not(thieves))
	_take(RelicData.Kind.HOURGLASS)
	await _frames(3)
	_check("con uno sì", _events.why_not(thieves) == "", "")
	await _put(_config.lair + _config.lair.direction_to(_config.start) * 40.0)
	_check("vicino alla tana no", _events.why_not(thieves) == "Sei troppo vicino alla tana", "")
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.THIEVES)
	await _end_calling()
	await _frames(6)
	_check("sono 24, dalla parte della tana", _host_alive() == 24 and _war._host.center.distance_to(_at()) > 25.0, "%d a %.0f" % [_host_alive(), _war._host.center.distance_to(_at())])
	var hp: int = _tamer.hp
	await _until(func() -> bool: return _events.phase() == ZonesEvents.Phase.IDLE or _events.current().robbed)
	await _frames(3)
	_check("raggiungono il domatore e gli prendono il cimelio", _relics.owned.is_empty() and _events._stolen == _relic(RelicData.Kind.HOURGLASS), "")
	_check("che non vale più, e sul ramo ha il filo tagliato", not _time._first_free and _branch._lost.size() == 1 and _branch._owned.is_empty(), "")
	_check("non gli fanno male", _tamer.hp >= hp, "%d e %d" % [hp, _tamer.hp])
	_check("si legge chi fermare", _event_hud.lines()[0] == "Ferma chi ha il cimelio: 0 su 3", _event_hud.lines()[0])
	_check("uno di loro ce l'ha in bocca, e si vede", _horde._bearer >= 0 and _horde._band[_horde._bearer] == _war._host.band and _loot_view.visible and Vector2(_loot_view.shown_at().x, _loot_view.shown_at().z).distance_to(_horde._pos[_horde._bearer]) < 0.5, str(_loot_view.shown_at()))
	var from: Vector2 = _war._host.center
	await _frames(60)
	var ran: float = from.distance_to(_war._host.center)
	_check("corrono alla tana, più di chi va a piedi", ran > _tamer.data.move_speed and ran < 9.0 and _war._host.center.distance_to(_config.lair) < from.distance_to(_config.lair), "%.1f al secondo" % ran)
	var fell: Array[Vector2] = [Vector2.INF]
	_horde.host_felled.connect(func(at: Vector2) -> void: fell[0] = at)
	_check("e la freccia segue chi ha il cimelio", _events.current().at.distance_to(_war._host.center) < 0.5 and _events.current().spot().distance_to(_horde._pos[_horde._bearer]) < 0.5, "")
	await _slay(16)
	_check("battuti 16 il cimelio torna, e vale", _events.phase() == ZonesEvents.Phase.IDLE and _relics.owned.size() == 1 and _time._first_free and _branch._lost.is_empty(), str(_heard))
	await _until(func() -> bool: return not _altars.altars().is_empty())
	_check("dove è caduto l'ultimo si alza un altare", _altars.altars()[0].from == ZonesRelics.THIEVES and _altars.altars()[0].at.distance_to(fell[0]) <= _config.altar_shift, "a %.1f" % _altars.altars()[0].at.distance_to(fell[0]))
	await _use_altar(0)
	_check("e se ne sceglie un altro fra tre", _relics.offers().size() == 3 and not _relics.offers().has(_relic(RelicData.Kind.HOURGLASS)), "")
	await _frames(40)
	await _key(KEY_1)
	await _frames(6)
	_check("ora sono due", _relics.owned.size() == 2, "")
	# Lasciati scappare.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.THIEVES)
	await _end_calling()
	await _until(func() -> bool: return _events.phase() == ZonesEvents.Phase.IDLE or _events.current().robbed)
	var lost: RelicData = _events._stolen
	_war._host.center = _config.lair + Vector2(3.0, 0.0)
	await _until(func() -> bool: return _events.phase() == ZonesEvents.Phase.IDLE)
	_check("arrivati alla tana, resta spento", _relics.owned.size() == 1 and _relics._lost == [lost] and _heard.has("Sono arrivati alla tana"), lost.display_name)
	_check("e non può essere offerto", not _relics.pick().has(lost), "")
	_war._free(0)
	await _frames(5)
	_check("con una roccaforte libera torna", _relics.owned.size() == 2 and _relics.owned.has(lost) and _relics._lost.is_empty() and _events._owed == null, "")
	# Fermato tre volte chi ce l'ha: torna subito, anche se gli altri corrono ancora.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.THIEVES)
	await _end_calling()
	await _until(func() -> bool: return _events.phase() == ZonesEvents.Phase.IDLE or _events.current().robbed)
	await _frames(3)
	var carriers: Dictionary = {}
	for n: int in 2:
		carriers[_horde._pos[_horde._bearer]] = true
		_wound_one(_horde._bearer)
		await _frames(6)
	_check("caduto chi ce l'ha lo prende un altro", carriers.size() == 2 and _horde._bearer >= 0 and _events.current().passes == 2 and _heard.has("È caduto!"), "%d" % _events.current().passes)
	_wound_one(_horde._bearer)
	await _frames(6)
	_check("alla terza il cimelio torna", _events.phase() == ZonesEvents.Phase.IDLE and _relics.owned.size() == 2 and _relics._lost.is_empty() and not _loot_view.visible, "")
	# Lasciati scappare di nuovo: due minuti dopo lo riporta il viandante.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.THIEVES)
	await _end_calling()
	await _until(func() -> bool: return _events.phase() == ZonesEvents.Phase.IDLE or _events.current().robbed)
	lost = _events._stolen
	_war._host.center = _config.lair + Vector2(3.0, 0.0)
	await _until(func() -> bool: return _events.phase() == ZonesEvents.Phase.IDLE)
	var due_in: float = _events._owed_left
	_events._owed_left = 0.01
	await _until(func() -> bool: return _events.phase() != ZonesEvents.Phase.IDLE)
	_check("poi torna il viandante con quel cimelio", absf(due_in - _config.trader_returns) < 2.0 and _events.current().event.kind == ZonesEventData.Kind.TRADER and _events.current().gift == lost and _event_hud.lines()[1] == "Premio: ti ridà %s" % lost.display_name, _event_hud.lines()[1])
	await _put(_events.current().at + Vector2(2.0, 0.0))
	await _frames(6)
	await _key(KEY_E)
	await _frames(6)
	_check("e lo ridà senza chiedere niente", _relics.owned.has(lost) and _relics._lost.is_empty() and not _relic_screen.is_open() and _events.phase() == ZonesEvents.Phase.IDLE, "")


func _events_assault_checks() -> void:
	_disarm()
	_listen()
	await _put(_config.start)
	var before: PackedInt32Array = _war._armies.duplicate()
	await _start_event(ZonesEventData.Kind.ASSAULT)
	var k: int = _events._target
	var half: int = floori(before[k] * 0.5)
	_check("metà dell'esercito più vicino esce", _war.army(k) == before[k] - half and _events.current().size == half, "%d di %d" % [half, before[k]])
	_check("durante la chiamata non c'è ancora nessuno", _host_alive() == 0 and _events.phase() == ZonesEvents.Phase.CALLING and _event_hud.lines()[0] == "Preparati: arrivano da due lati", "")
	await _end_calling()
	await _frames(4)
	var sides: Vector2i = Vector2i.ZERO
	var axis: Vector2 = _at().direction_to(_config.strongholds[k].center)
	var near: float = INF
	for i: int in _horde._count:
		if _horde._band[i] == _war._host.band:
			sides += Vector2i(1, 0) if (_horde._pos[i] - _at()).dot(axis) > 0.0 else Vector2i(0, 1)
			near = minf(near, _horde._pos[i].distance_to(_at()))
	_check("arrivano da due lati opposti", sides == Vector2i(18, 18) and near > 24.0, "%s, %.0f" % [sides, near])
	_check("e attaccano subito", _war._host.attacks and _event_view._ring_on, "")
	var guarded: int = -1
	for i: int in _horde._count:
		if _horde._shield[i] == 1:
			guarded = i
	_check("i primi venti hanno lo scudo, e si vede", _horde._shield.count(1) == _config.assault_shields and _shield_view.multimesh.visible_instance_count == _config.assault_shields, "%d, %d" % [_horde._shield.count(1), _shield_view.multimesh.visible_instance_count])
	var ahead: Vector2 = _horde._pos[guarded].direction_to(_at())
	var took: PackedFloat32Array = PackedFloat32Array()
	for from: Vector2 in [_horde._pos[guarded] + ahead * 1.2, _horde._pos[guarded] - ahead * 1.2]:
		var hp: float = _horde._hp[guarded]
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, from, from, 1.25, AttackInfo.new(2.0, null))
		took.append(hp - _horde._hp[guarded])
	_check("da davanti para, da dietro no", absf(took[0] - 2.0 * _config.shield_keeps) < 0.05 and absf(took[1] - 2.0) < 0.05, str(took))
	_horde._knock[guarded] = -ahead * 4.0
	await _frames(3)
	_check("spinto, lo scudo va in pezzi", _horde._shield.count(1) < _config.assault_shields and _horde._shield[guarded] == 0, "%d" % _horde._shield.count(1))
	await _frames(60 * 14)
	_check("a ondate, mai più di 130 insieme", _host_alive() == 130, str(_host_alive()))
	_check("si legge di restare nel cerchio", _event_hud.lines()[0] == "Resta nel cerchio: 0 su 200" and _event_view._ring_strength > 0.4, _event_hud.lines()[0])
	await _slay(120)
	await _frames(60 * 12)
	_check("con 120 non basta, e ne arrivano altri", _events.phase() == ZonesEvents.Phase.RUNNING and _events.current().count == 120 and _host_alive() > 80, "%d, %d" % [_events.current().count, _host_alive()])
	await _slay(80)
	_check("battuti 200 la roccaforte resta mezza vuota", _events.phase() == ZonesEvents.Phase.IDLE and _heard.has("Assalto respinto!") and _war.army(k) == before[k] - half, str(_war.army(k)))
	_check("gli altri si disperdono", _war._host == null, "")
	# Via di corsa.
	await _put(_config.start)
	before = _war._armies.duplicate()
	await _start_event(ZonesEventData.Kind.ASSAULT)
	k = _events._target
	await _end_calling()
	await _frames(30)
	await _slay(10)
	await _put(_config.start + _config.start.direction_to(Vector2.ZERO) * 74.0)
	await _frames(5)
	_check("chi corre via li fa rientrare, stanchi", _events.phase() == ZonesEvents.Phase.IDLE and _war.army(k) == mini(before[k] - 10, ceili(before[k] * 0.75)), "%d di %d" % [_war.army(k), before[k]])
	# Chi li tiene occupati quasi tutti e poi scappa.
	await _put(_config.start)
	before = _war._armies.duplicate()
	await _start_event(ZonesEventData.Kind.ASSAULT)
	k = _events._target
	_check("se quello di prima è troppo piccolo ne esce un altro", before[k] >= 400, str(before[k]))
	await _end_calling()
	_events.current().left = 0.01
	await _frames(5)
	_check("scaduto il tempo rientrano: un quarto in meno", _war.army(k) == ceili(before[k] * 0.75), "%d di %d" % [_war.army(k), before[k]])
	await _start_event(ZonesEventData.Kind.ASSAULT)
	k = _events._target
	await _end_calling()
	_war._free(k)
	_events.current().left = 0.01
	await _frames(5)
	_check("liberata nel frattempo, resta libera", _war.is_free(k) and _war.army(k) == 0, "")
	for n: int in _war._armies.size():
		_war.debug_set_army(n, 100)
	_check("con gli eserciti piccoli non esce", _events.why_not(_event_of(ZonesEventData.Kind.ASSAULT)) == "Nessun esercito è abbastanza grande", "")


func _events_moon_checks() -> void:
	_disarm()
	_listen()
	var place: StrongholdData = _config.strongholds[0]
	await _put(place.center + place.rim((_config.start - place.center).angle()) * 0.8)
	await _frames(60)
	_check("prima qualcuno è ancora piccolo", _small() > 20, "%d di %d" % [_small(), _living()])
	_check("tre premi: duecento, cinquecento, novecento", _config.moon_goals == PackedInt32Array([200, 500, 900]), str(_config.moon_goals))
	_config.moon_goals = PackedInt32Array([100, 200, 300])  # qui cadono uno alla volta
	await _start_event(ZonesEventData.Kind.MOON)
	await _end_calling()
	await _frames(5)
	_check("con la luna rossa crescono quelli in campo", _small() == 0 and _living() > 30, "%d di %d" % [_small(), _living()])
	await _frames(120)
	_check("e chi arriva è già cresciuto", _small() == 0 and _war._stage_two() == 1.0, str(_small()))
	_check("la luce è rossa", _event_view._veil.visible and _event_view._veil.color.g < 0.7, "")
	# L'esperienza e la carica, coi conti veri.
	var xp: float = _levels._xp[0]
	var level: int = _levels.level_of(0)
	_levels.on_enemies_defeated_by(PackedInt32Array([0]), [null], [null], PackedByteArray([0]), PackedByteArray([0]), PackedVector2Array([Vector2.ZERO]))
	var gained: float = _levels._xp[0] - xp
	_levels.on_xp_scaled(1.0)
	xp = _levels._xp[0]
	_levels.on_enemies_defeated_by(PackedInt32Array([0]), [null], [null], PackedByteArray([0]), PackedByteArray([0]), PackedVector2Array([Vector2.ZERO]))
	var usual: float = _levels._xp[0] - xp
	_levels.on_xp_scaled(2.0)
	_check("esperienza doppia", usual > 0.0 and is_equal_approx(gained, usual * 2.0) and _levels.level_of(0) == level, "%.2f e %.2f" % [gained, usual])
	_check("anche per il domatore, e la carica dell'All-Out", $Main/ProgressionSystem._xp_scale == 2.0 and _all_out._gain_scale == 2.0, "")
	_all_out.charge = 0.0
	_all_out._add_charge(10.0)
	_check("dieci di carica diventano venti", is_equal_approx(_all_out.charge, 20.0), "%.1f" % _all_out.charge)
	_check("il primo premio è a cento", _event_hud.lines()[0].begins_with("Battine 100: ") and _event_hud.lines()[1] == "Premio: domatore e mostri tornano sani", str(_event_hud.lines()))
	var left: float = _events.current().left
	await _until_fallen(99)
	_check("a novantanove niente", _events.current().step == 0 and not _heard.has("Tutti sani"), str(_events.current().count))
	_tamer.hp = 10
	left = _events.current().left
	await _until_fallen(100)
	await _frames(2)  # in mezzo alla folla, appena guarito può già aver preso un colpo
	_check("a cento tutti sani, e la luna dura di più", _tamer.hp > _tamer.data.max_hp * 0.8 and _events.current().left > left + 18.0 and _events.current().step == 1, "%d, %.1f" % [_tamer.hp, _events.current().left - left])
	await _until_fallen(199)
	_check("conta chi cade dappertutto", _events.current().count >= 199, str(_events.current().count))
	await _until_fallen(200)
	_check("a duecento il duello avrà l'All-Out pieno", _gate._all_out_gift and _gate.snapshot().all_out_charge == INF and _events.phase() == ZonesEvents.Phase.RUNNING, "")
	_check("e si legge", _heard.has("All-Out pieno per il duello!") and _event_hud.lines()[0].begins_with("Battine 300: ") and _event_hud.lines()[1] == "Premio: un livello a tutta la squadra", str(_event_hud.lines()))
	var elites: int = _horde._elites_alive
	_events._elite_left = 0.01
	await _frames(3)
	_check("da qui arriva un élite ogni dieci secondi", _horde._elites_alive == elites + 1 and _events._elite_left > 9.0, "%d da %d" % [_horde._elites_alive, elites])
	var levels: float = _all_levels()
	await _until_fallen(300)
	await _frames(3)
	_check("a trecento un livello a tutti, poi basta", (_all_levels() - levels) / _levels._level.size() > 0.9 and _events.current().step == 3 and _event_hud.lines()[0].begins_with("Fatto!"), "%.2f" % ((_all_levels() - levels) / _levels._level.size()))
	_events.current().left = 0.01
	await _frames(120)
	_check("tramontata, torna tutto come prima", _levels._xp_scale == 1.0 and _all_out._gain_scale == 1.0 and not _event_view._veil.visible and _war._stage_two() < 1.0, "")
	_gate._all_out_gift = false
	await _start_event(ZonesEventData.Kind.MOON)
	await _end_calling()
	_events.current().left = 0.01
	await _frames(5)
	_check("ignorata passa, senza premio", not _gate._all_out_gift and _events.phase() == ZonesEvents.Phase.IDLE, "")
	await _start_event(ZonesEventData.Kind.MOON)
	await _end_calling()
	_events.on_boss_requested(0.0)
	await _frames(3)
	_check("se arriva il boss la luna si spegne", _levels._xp_scale == 1.0 and not _war._moon, "")
	_events._started = true
	for n: int in _war._armies.size():
		_war.debug_set_army(n, 0)
	_check("con tutte libere non sorge", _events.why_not(_event_of(ZonesEventData.Kind.MOON)) == "Non ci sono più eserciti", "")


# --- Il temporale (D1) ----------------------------------------------------------------------------

func _storm_checks() -> void:
	_disarm()
	_heard = []
	_storm.told.connect(func(what: String, _more: String, _color: Color) -> void: _heard.append(what))
	# La strada, dal codice.
	var again: ZonesConfig = _draw.draw(_config.code, _squad.monsters)
	_check("stesso codice, stessa strada", again.storm_path == _config.storm_path and _config.storm_path != Vector4.ZERO, str(_config.storm_path))
	var few: int = 0
	var near: int = 0
	var roads: Dictionary = {}
	_draw.only_places = []
	for n: int in 60:
		var drawn: ZonesConfig = _draw.draw("NUBI%02d" % n, _squad.monsters)
		var from: Vector2 = Vector2(drawn.storm_path.x, drawn.storm_path.y)
		var to: Vector2 = Vector2(drawn.storm_path.z, drawn.storm_path.w)
		var met: float = _draw._seconds_under(drawn, drawn.storm_path)
		few += 0 if met >= 60.0 and met <= 260.0 else 1
		near += 0 if from.distance_to(drawn.start) >= to.distance_to(drawn.start) else 1
		roads[drawn.storm_path] = true
	_check("chi gira la mappa lo incontra sempre, da uno a quattro minuti", few == 0, "%d no" % few)
	_check("e comincia dal lato lontano, con una strada sempre diversa", near == 0 and roads.size() == 60, "%d vicine, %d strade" % [near, roads.size()])
	var from: Vector2 = Vector2(_config.storm_path.x, _config.storm_path.y)
	var to: Vector2 = Vector2(_config.storm_path.z, _config.storm_path.w)
	_check("in dieci minuti è dall'altra parte, in venti è tornato", _storm.path_at(0.0) == from and _storm.path_at(600.0).distance_to(to) < 0.1 and _storm.path_at(1200.0).distance_to(from) < 0.1)
	var before: Vector2 = _storm.center()
	await _frames(60)
	_check("e intanto cammina", _storm.center().distance_to(before) > 0.3 and _storm.center().distance_to(before) < 1.6, "%.2f" % _storm.center().distance_to(before))
	# Fuori dalle nuvole.
	var spot: Vector2 = _config.start
	await _put(spot)
	_storm.debug_place(spot + Vector2(200.0, 0.0))
	await _frames(30)
	_check("fuori dalle nuvole niente fulmini, pioggia o esperienza in più", not _storm.is_under() and _storm.bolts().is_empty() and _storm_view.share() == 0.0 and _levels._xp_scale == 1.0)
	# Sotto.
	_storm.debug_place(spot)
	await _frames(3)
	_check("sotto le nuvole l'esperienza vale doppio, per tutti", _storm.is_under() and _levels._xp_scale == 2.0 and $Main/ProgressionSystem._xp_scale == 2.0, "%.1f" % _levels._xp_scale)
	_check("la carica dell'All-Out no", _all_out._gain_scale == 1.0)
	_check("piove, e una scritta lo dice", _storm_view.share() == 1.0 and _storm_view._rain.visible and _heard.has("Sotto il temporale") and _hud._under_storm)
	var turns: Array[bool] = []
	_storm.under_changed.connect(func(active: bool) -> void: turns.append(active))
	_heard.clear()
	_storm.debug_place(spot + Vector2(_config.storm_radius + 4.0, 0.0))
	await _frames(3)
	var edge: bool = _storm.is_under()
	_storm.debug_place(spot + Vector2(_config.storm_radius + 12.0, 0.0))
	await _frames(3)
	_storm.debug_place(spot)
	await _frames(3)
	_check("sul bordo non si entra e si esce di continuo, e la scritta non si ripete", edge and turns == [false, true] and _heard.is_empty(), "%s %s" % [turns, _heard])
	_events.gain_scaled.emit(2.0)
	_check("con la luna rossa resta doppia, non quadrupla", _levels._xp_scale == 2.0)
	_events.gain_scaled.emit(1.0)
	# Un fulmine.
	var hurt: Array[float] = []
	_storm.tamer_struck.connect(func(damage: float) -> void: hurt.append(damage))
	var life: Array = [0]
	_health.monster_damaged.connect(func(_who: int, _amount: float, _matchup: int) -> void: life[0] += 1)
	_storm._next = 0.0
	await _until(func() -> bool: return not _storm.bolts().is_empty())
	var bolt: ZonesStorm.Bolt = _storm.bolts()[0]
	_check("un fulmine è segnato almeno due secondi prima", bolt.left > 2.0 and _tricks._bolts.size() == 1 and _tricks._bolts[0].harms and _trick_view.shown() >= 1, "%.2f" % bolt.left)
	bolt.at = _at()
	_storm._next = 100.0
	_horde.on_band_wanted(71, bolt.at, _crowd(12, 1.6), null, 0.0, 0.0)
	_horde.on_band_wanted(72, bolt.at + Vector2(3.9, 0.0), _crowd(8, 0.3), null, 0.0, 0.0)
	_horde.on_band_wanted(73, bolt.at + Vector2(0.0, 16.0), _crowd(8, 0.5), null, 0.0, 0.0)
	for band: int in [71, 72, 73]:
		_horde.on_band_ordered(band, false)
	bolt.left = 0.02
	await _until(func() -> bool: return _storm.bolts().is_empty())
	_check("al centro cadono", _horde.band_alive(71) == 0, "%d vivi" % _horde.band_alive(71))
	_check("attorno restano in piedi, col segno del Fulmine", _horde.band_alive(72) == 8 and _marked(72) == 8, "%d vivi, %d carichi" % [_horde.band_alive(72), _marked(72)])
	_check("lontano niente", _horde.band_alive(73) == 8 and _marked(73) == 0)
	_check("al domatore fa poco, ai mostri niente", hurt == [_config.bolt_tamer] and life[0] == 0, "%s, %d" % [hurt, life[0]])
	var shone: float = _storm_view._flash
	_check("e lampeggia", shone > 0.0)
	var flashes: float = _storm_view._since
	_storm.flashed.emit(1.0)
	_check("due lampi vicini diventano uno", _storm_view._since == flashes)
	await _frames(40)
	_check("il lampo dura un attimo", _storm_view._flash == 0.0 and _moor._flash == 0.0)
	# Nel Focus anche i fulmini rallentano.
	_storm._next = 0.0
	await _frames(2)
	bolt = _storm.bolts()[0]
	bolt.at = _at() + Vector2(30.0, 0.0)
	_storm.on_sim_speed_changed(0.1)
	var left: float = bolt.left
	await _frames(20)
	_check("nel Focus il fulmine rallenta", left - bolt.left > 0.0 and left - bolt.left < 0.1, "%.3f" % (left - bolt.left))
	_storm.on_sim_speed_changed(1.0)
	_storm.bolts().clear()
	_storm._next = 100.0
	# Il Parafulmine.
	_check("il Parafulmine può uscire", _relics.can_serve(_relic(RelicData.Kind.ROD)))
	_take(RelicData.Kind.ROD)
	var waits: Array[float] = []
	for n: int in 200:
		_storm._rod = null
		_storm.on_relics_changed([_relic(RelicData.Kind.ROD)] as Array[RelicData])
		waits.append(_storm._luck)
	_check("l'attesa è a caso, fra 40 e 120 secondi", waits.min() >= 40.0 and waits.min() < 50.0 and waits.max() > 110.0 and waits.max() <= 120.0, "%.0f-%.0f" % [waits.min(), waits.max()])
	_storm._next = 0.0
	await _until(func() -> bool: return not _storm.bolts().is_empty())
	_check("sotto le nuvole i fulmini colpiscono solo i nemici", not _storm.bolts()[0].harms and not _tricks._bolts[0].harms)
	_storm.bolts()[0].at = _at()
	_storm.bolts()[0].left = 0.02
	_storm._next = 100.0
	await _until(func() -> bool: return _storm.bolts().is_empty())
	_check("e non il domatore", hurt.size() == 1)
	_storm.debug_place(spot + Vector2(200.0, 0.0))
	_clear_field()
	await _frames(20)
	_storm.debug_try_luck()
	await _frames(20)
	_check("senza nemici vicino il Parafulmine aspetta", _storm.bolts().is_empty())
	_horde.on_band_wanted(74, _at() + Vector2(8.0, 0.0), _crowd(14, 1.5), null, 0.0, 0.0)
	_horde.on_band_ordered(74, false)
	await _until(func() -> bool: return not _storm.bolts().is_empty())
	_check("a ciel sereno cade sul gruppo vicino", _storm.bolts()[0].lucky and not _storm.is_under() and _storm.bolts()[0].at.distance_to(_at() + Vector2(8.0, 0.0)) < 4.0)
	await _until(func() -> bool: return _storm.bolts().is_empty())
	_check("li abbatte, lo dice, e ricomincia l'attesa", _horde.band_alive(74) < 5 and _heard.has("Parafulmine!") and _storm._luck > 35.0, "%d vivi" % _horde.band_alive(74))
	# Col gigante le nuvole restano fuori, il Parafulmine no.
	_storm.debug_place(spot)
	await _frames(3)
	_storm.on_arena_entered(0)
	await _frames(130)
	_check("chiusi col gigante non piove più", not _storm.is_under() and _storm_view.share() == 0.0 and _levels._xp_scale == 1.0)
	_storm._blowing = true
	await _frames(3)
	_storm._next = 0.0
	await _frames(2)
	_storm.on_boss_requested(0.0)
	await _frames(3)
	_check("quando si va al duello si spegne tutto", not _storm.is_under() and _storm.bolts().is_empty() and _tricks._bolts.is_empty() and _storm_view.share() == 0.0 and _levels._xp_scale == 1.0)


# Quanti di una banda portano il segno del Fulmine.
func _marked(band: int) -> int:
	var count: int = 0
	var mark: int = _horde._type_index[_storm.element]
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] > 0.0 and _horde._mark[i] == mark:
			count += 1
	return count


# Tutti a terra.
func _clear_field() -> void:
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			_wound_one(i)


func _events_storm_checks() -> void:
	_disarm()
	_listen()
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.STORM)
	_check("il temporale fermo è del primo atto, e ha un posto", event != null and event.act == 0 and event.has_place())
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.STORM)
	var place: int = _events._target
	var near: float = _config.strongholds.map(func(one: StrongholdData) -> float: return one.center.distance_to(_at())).min()
	_check("indica la roccaforte più vicina", is_equal_approx(_config.strongholds[place].center.distance_to(_at()), near) and _heard.has("Il temporale ti segue"), _events.current().home.display_name)
	_check("e dice di portarle lì", _event_hud.lines()[0] == "Porta le nuvole %s" % _config.strongholds[place].after("su"), _event_hud.lines()[0])
	var far: float = _storm.center().distance_to(_at())
	await _frames(120)
	_check("le nuvole corrono dal domatore", _storm.center().distance_to(_at()) < far - 1.0, "%.0f da %.0f" % [_storm.center().distance_to(_at()), far])
	var armies: PackedInt32Array = _war._armies.duplicate()
	# Lontano da tutti: si fermano su di lui, e nessun esercito ci perde.
	await _put(_config.lair + _config.lair.direction_to(Vector2.ZERO) * 32.0)
	_check("qui non c'è nessuna roccaforte vicina", not _events.current().close, "%.0f" % _events.current().home.depth(_at()))
	await _end_calling()
	await _frames(5)
	_check("lontano da tutti si fermano sul domatore, e nessun esercito ci perde", _war._armies == armies and _storm.center().distance_to(_at()) < 1.0 and _storm.is_under() and _event_hud.lines()[0].begins_with("Resta"), _event_hud.lines()[0])
	_events.current().left = 0.01
	await _frames(5)
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.STORM)
	place = _events._target
	var beside: StrongholdData = _config.strongholds[place]
	await _put(beside.center + beside.center.direction_to(_config.start) * (beside.radius + 12.0))
	await _frames(5)
	_check("da vicino dice di restare lì", _events._target == place and _event_hud.lines()[0] == "Resta qui: si fermano %s" % beside.after("su"), _event_hud.lines()[0])
	armies = _war._armies.duplicate()
	await _end_calling()
	await _frames(150)
	_check("si fermano sulla roccaforte, e quell'esercito perde il 30%", absi(_war.army(place) - ceili(armies[place] * 0.7)) <= 2 and _storm.center().distance_to(beside.center) < 0.1, "%d da %d" % [_war.army(place), armies[place]])
	var others: bool = true
	for k: int in armies.size():
		others = others and (k == place or absi(_war.army(k) - armies[k]) <= 2)
	_check("gli altri no", others)
	_check("da fuori non conta", _events.current().count == 0)
	await _put(_config.strongholds[place].center + Vector2(0.0, 6.0))
	await _frames(5)
	_check("chi entra ha l'esperienza doppia e i fulmini", _storm.is_under() and _levels._xp_scale == 2.0 and _events.current().count == 1 and _event_hud.lines()[0].begins_with("Resta"), _event_hud.lines()[0])
	var center: Vector2 = _storm.center()
	await _frames(60)
	_check("e le nuvole restano ferme lì", _storm.center() == center)
	var finished: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: finished.append(won))
	_events.current().left = 0.01
	await _frames(5)
	_check("finito, riparte: chi c'è stato ce l'ha fatta", finished == [true] and _heard.has("Il temporale riparte") and _events.phase() == ZonesEvents.Phase.IDLE)
	await _frames(60)
	_check("le nuvole tornano sulla loro strada", _storm.center().distance_to(center) > 5.0, "%.1f" % _storm.center().distance_to(center))
	await _start_event(ZonesEventData.Kind.STORM)
	await _end_calling()
	_events.on_boss_requested(0.0)
	await _frames(3)
	_check("se arriva il boss le nuvole sono libere", _storm._called == Vector2.INF)
	_events._started = true
	_check("finché c'è un esercito può uscire", _events.why_not(event).is_empty(), _events.why_not(event))
	for n: int in _war._armies.size():
		_war.debug_set_army(n, 0)
	_check("con tutte libere no", _events.why_not(event) == "Non ci sono più eserciti", _events.why_not(event))


# --- La nebbia (D2) -------------------------------------------------------------------------------

# Chi, della banda, sta andando dal domatore.
func _awake(band: int) -> int:
	var count: int = 0
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] > 0.0 and _horde._guided[i] == 0:
			count += 1
	return count


func _events_fog_checks() -> void:
	_disarm()
	_listen()
	_war.told.connect(func(what: String, _more: String, _color: Color) -> void: _heard.append(what))
	var radar: Minimap = $Main/Minimap
	var view: ZonesFogView = $Main/ZonesFogView
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.FOG)
	# Dopo di lei la luna rossa, che può sempre uscire.
	var moon: ZonesEventData = _event_of(ZonesEventData.Kind.MOON)
	_config.events.erase(moon)
	_config.events.insert(_config.events.find(event) + 1, moon)
	var stones: StrongholdData = _config.strongholds[0]
	_check("la nebbia è del secondo atto, e non sta in un punto", event != null and event.act == 1 and not event.has_place())
	await _put(stones.center + Vector2(0.0, 2.0))
	await _frames(90)
	_check("senza nebbia al centro ti attaccano tutti, e il guardiano non esce", _war._attacks[0] == 1 and _awake(0) == _horde.band_alive(0) and _awake(0) > 20 and _guard.state_of(0) == ZonesGuard.State.HOLDING, "%d svegli" % _awake(0))
	await _put(stones.center + Vector2(0.0, stones.radius - 3.0))
	await _start_event(ZonesEventData.Kind.FOG)
	await _frames(60)
	_check("la chiamata dice dove avvicinarsi", _heard.has("Sale la nebbia") and _event_hud.lines()[0] == "Avvicinati %s" % stones.after("a"), _event_hud.lines()[0])
	await _key(KEY_F10)
	await _frames(5)
	var skipped: ZonesEvents.Show = _events.current()
	_check("F10 durante l'avviso passa all'evento dopo", skipped != null and skipped.event.kind != ZonesEventData.Kind.FOG and _events.phase() == ZonesEvents.Phase.CALLING, "")
	_events._halt()
	await _start_event(ZonesEventData.Kind.FOG)
	_events.current().left = 2.0
	await _frames(60)
	_check("e si vede già salire", view.share() > 0.1 and view.share() < 0.5, "%.2f" % view.share())
	var before: int = _awake(0)
	await _end_calling()
	await _frames(30)
	_check("quando scende chi attaccava ti perde", _war._attacks[0] == 0 and _awake(0) < before / 3, "%d svegli, erano %d" % [_awake(0), before])
	_check("il radar è cieco", radar.count_text() == "nebbia" and not radar._dots.visible, radar.count_text())
	_check("sul radar restano tana e roccaforti", radar._landmarks.size() == 1 + _config.strongholds.size(), str(radar._landmarks.size()))
	# Uno lontano, colpito, viene a cercarti; gli altri no.
	var far: int = -1
	for i: int in _horde._count:
		if _horde._band[i] == 0 and _horde._hp[i] > 0.0 and _horde._pos[i].distance_to(_at()) > 18.0 and _horde._guided[i] == 1:
			far = i
	_horde._hp[far] = 1000.0
	_horde._apply_damage(far, 1.0, 0, false, 1.0, false)
	await _frames(3)
	_check("chi è colpito da lontano ti ha visto", far >= 0 and _horde._guided[far] == 0)
	# A piedi fino al centro.
	_disarm()
	var army: int = _war.army(0)
	var most: int = 0
	for n: int in 40:
		if _at().distance_to(stones.center) < _config.fog_heart - 0.5:
			break
		await _walk(Vector2.UP, 10)
		most = maxi(most, _awake(0))
	_check("fino al centro si svegliano in pochi", most < 45, "al massimo %d, su %d in campo" % [most, _war.in_field(0)])
	await _frames(3)
	_check("lì il guardiano esce subito, con l'esercito intero", _guard.state_of(0) == ZonesGuard.State.COMING and _war.army(0) > stones.army * 0.8 and _events.current().count == 1, "%d da %d" % [_war.army(0), army])
	_check("e si legge", _event_hud.lines()[0] == "Batti il guardiano %s" % stones.after("di"), _event_hud.lines()[0])
	await _frames(int(_config.guardian_seconds * 60.0) + 60)
	_check("lui ti attacca, gli altri dormono", _guardian() >= 0 and _horde._guided[_guardian()] == 0 and _war._attacks[0] == 0 and not _heard.has("Imboscata!"))
	_war.debug_set_army(0, 900)
	army = 900
	_wound(5000.0)
	await _frames(5)
	var groups: Array[ZonesWar.March] = _runners()
	var fled: int = 0
	for march: ZonesWar.March in groups:
		fled += march.size
	_check("caduto lui è libera: metà si perde, metà scappa", _war.is_free(0) and groups.size() == 2 and absi(fled - army / 2) <= 2, "%d in fuga da %d" % [fled, army])
	_guard.on_pact_declined(_horde._guardians.keys()[0])
	await _frames(int(_config.escape_delay * 60.0) + 5)
	var other: int = groups[0].place
	var had: int = _war.army(other)
	var bring: int = groups[0].size
	groups[0].center = _config.strongholds[other].center + Vector2(0.0, _config.strongholds[other].radius + 0.1)
	await _frames(5)
	_check("chi arriva li porta tutti", bring > 200 and _war.army(other) == had + bring, "%d, erano %d" % [_war.army(other), had])
	# In campo aperto, un'imboscata.
	_war._ambush_left = 100.0
	await _put(_config.start)
	_war._ambush_left = 0.0
	await _frames(3)
	var ambush: Array[ZonesWar.March] = _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.kind == ZonesWar.Kind.AMBUSH)
	_check("fuori, un'imboscata esce dalla nebbia", ambush.size() == 1 and _heard.has("Imboscata!") and _awake(ambush[0].band) == _config.fog_ambush, "")
	var finished: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: finished.append(won))
	await _put(_config.strongholds[other].center + Vector2(0.0, 14.0))
	await _frames(5)
	var hidden: bool = _war._attacks[other] == 0
	_events.current().left = 0.01
	await _frames(170)
	_check("quando si alza ti vedono, e torna il radar", hidden and _war._attacks[other] == 1 and finished == [true] and radar._dots.visible and view.share() == 0.0, "%s" % [finished])
	await _start_event(ZonesEventData.Kind.FOG)
	await _end_calling()
	await _put(_config.start)
	_events.current().left = 0.01
	await _frames(5)
	_check("ignorata passa", finished == [true, false], "%s" % [finished])
	await _start_event(ZonesEventData.Kind.FOG)
	await _end_calling()
	var on: bool = _war._fog and _horde._fog
	_events.on_boss_requested(0.0)
	await _frames(3)
	_check("se arriva il boss si alza", on and not _war._fog and not _horde._fog and not _guard._fog and not view._on)
	_events._started = true
	_guard._states.fill(ZonesGuard.State.DONE)
	_guard._tell_holding()
	_check("senza guardiani in casa non scende", _events.why_not(event) == "Nessun guardiano aspetta in casa sua", _events.why_not(event))


# Le scene corte: una per evento grosso, quando c'è qualcosa da guardare.
func _events_scenes_checks() -> void:
	_disarm()
	_listen()
	var scene: ZonesEventScene = $Main/ZonesEventScene
	var camera: Camera3D = get_viewport().get_camera_3d()
	# La luna.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.MOON)
	_check("durante la chiamata non si ferma niente", not scene.is_playing() and scene.played == 0 and _time.sim_speed == 1.0, "")
	await _end_calling()
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	await _frames(3)
	var stood: Vector2 = _at()
	var left: float = _events.current().left
	_check("la luna comincia con la sua inquadratura, a gioco fermo", scene.shot() == scene.config.moon and _time.sim_speed == 0.0 and camera.global_position.distance_to(Vector3(stood.x, 1.0, stood.y)) < 14.0 and _entrance_view._name.text == "Luna rossa", "%.1f, %s" % [camera.global_position.distance_to(Vector3(stood.x, 1.0, stood.y)), _entrance_view._name.text])
	var long: float = Time.get_ticks_msec()
	var frames: int = 0
	while scene.is_playing() and frames < 600:
		await _frames(1)
		frames += 1
	_check("dura due o tre secondi", frames > 100 and frames < 215 and long > 0.0, "%.1f s" % (frames / 60.0))
	await _frames(4)
	_check("poi si riparte da dove si era, senza aver perso tempo", _time.sim_speed == 1.0 and _at().distance_to(stood) < 0.3 and left - _events.current().left < 0.6 and _heading() > 20.0, "%.2f, %.0f°" % [left - _events.current().left, _heading()])
	_end_event()
	# La carica: Invio la salta.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHARGE)
	await _put(_events.current().at + Vector2(33.0, 0.0))
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	_check("la carica si vede alle sue spalle", scene.shot() == scene.config.charge and scene.played == 2, "")
	await _key(KEY_ENTER)
	await _frames(24)
	_check("Invio la salta", not scene.is_playing() and _time.sim_speed == 1.0, "")
	_end_event()
	# La guerra: solo da vicino, e solo quando si scontrano.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.WAR)
	await _end_calling()
	await _put(_events.current().at + Vector2(0.0, 80.0 if _events.current().at.y < 0.0 else -80.0))
	await _until(func() -> bool: return _events.current().fighting)
	await _frames(40)
	_check("da lontano la guerra non ferma niente", scene.played == 2 and not scene.is_playing(), "%d, a %.0f" % [scene.played, _at().distance_to(_events.current().at)])
	_focus_held(scene, true)
	await _put(_events.current().at + Vector2(0.0, 36.0))
	await _frames(60)
	_check("col Focus aperto aspetta", scene.played == 2, "")
	_focus_held(scene, false)
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	_check("da vicino si vedono le due schiere", scene.shot() == scene.config.war and scene.played == 3, "")
	await _until(func() -> bool: return not scene.is_playing())
	await _frames(90)
	_check("una volta sola", scene.played == 3, "")
	_end_event()
	# Il Colosso.
	await _put(_config.start)
	_war.debug_set_army(0, 0)
	_war._free(0)
	await _start_event(ZonesEventData.Kind.COLOSSUS)
	await _end_calling()
	var show: ZonesEvents.Show = _events.current()
	await _put(show.at + show.from.direction_to(show.to) * 34.0)
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	await _frames(20)
	var on_screen: Vector2 = camera.unproject_position(TerrainData.ground($Main/ZonesEventView.terrain, show.at, 2.0))
	_check("il Colosso si guarda in faccia", scene.shot() == scene.config.colossus and get_viewport().get_visible_rect().has_point(on_screen), str(on_screen))
	await _until(func() -> bool: return not scene.is_playing())
	_end_event()
	# Lo schieramento: chi corre via, per chi è lì accanto.
	var home: StrongholdData = _config.strongholds[1]
	await _put(home.center + home.center.direction_to(_config.start) * (home.radius + 12.0))
	await _frames(90)
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _end_calling()
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	_check("accanto a una roccaforte si vede chi esce", scene.shot() == scene.config.leavers and scene.played == 5, str(scene.played))
	await _until(func() -> bool: return not scene.is_playing())
	_end_event()
	# E le file davanti alla tana.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _end_calling()
	await _frames(30)
	_check("lontani da casa loro lo schieramento comincia e basta", scene.played == 5, str(scene.played))
	_events.current().left = _events.current().total - _config.muster_seconds - 1.0
	await _put(_config.lair + _config.lair.direction_to(_config.start) * (_config.lair_radius + _config.muster_ring.y + 22.0))
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	_check("arrivati alla tana si vedono le file", scene.shot() == scene.config.ranks and scene.played == 6, "")
	await _until(func() -> bool: return not scene.is_playing())
	_end_event()
	# Dalle opzioni.
	await _put(_config.start)
	($Main/Settings as SettingsSystem).event_scenes_changed.emit(false)
	await _start_event(ZonesEventData.Kind.MOON)
	await _end_calling()
	await _frames(60)
	_check("spente dalle Opzioni, l'evento comincia e basta", scene.played == 6 and _events.phase() == ZonesEvents.Phase.RUNNING, "")


# Il boss si fa vivo, con quello di --boss= (di norma L'ultimo domatore: le mani).
func _events_visit_checks() -> void:
	_disarm()
	_listen()
	var visit: ZonesVisit = $Main/ZonesVisit
	visit.told.connect(func(what: String, _more: String, _color: Color) -> void: _heard.append(what))
	var view: ZonesVisitView = $Main/ZonesVisitView
	var reveal: ZonesReveal = $Main/ZonesReveal
	var body: BossBodyData = _config.boss.body
	var data: BossVisitData = body.visit
	var squad: Array[MonsterData] = _squad.monsters
	# Il sorteggio.
	var wrong: int = 0
	for n: int in 60:
		var drawn: ZonesConfig = _draw.draw("V%d" % n, squad)
		_draw.with_visit = false
		var without: ZonesConfig = _draw.draw("V%d" % n, squad)
		_draw.with_visit = true
		var names: Array = drawn.events.map(func(event: ZonesEventData) -> String: return event.display_name)
		var first: ZonesEventData = drawn.events[0]
		if first.kind != ZonesEventData.Kind.VISIT or first.visit != data or names.slice(1) != without.events.map(func(event: ZonesEventData) -> String: return event.display_name) or drawn.event_times != without.event_times:
			wrong += 1
	_check("si fa vivo a modo suo, e gli altri eventi restano quelli di prima", wrong == 0, str(wrong))
	var event: ZonesEventData = _config.events[0]
	var words: String = " ".join([data.display_name, data.call_line, data.start_line, data.task, data.price, data.won_line, data.lost_line, event.reward])
	_check("nelle sue frasi il nome non c'è mai", not words.containsn(_config.boss.title()) and not words.containsn(_config.boss.title_inside()) and not words.is_empty(), words)
	# Quando.
	var was: Array = [_events._clock, _events._ended_at, _events._acted.duplicate()]
	var early: bool = false
	var inside: bool = true
	_events._acted = {0: true}
	_events._ended_at = -INF
	for second: int in range(0, 1200, 5):
		_events._clock = second
		var close: bool = second > _config.event_times[1] - _config.visit_apart
		var due: bool = _events._is_time(event)
		early = early or (due and (second < 450 or second > 900 or close))
		inside = inside and (due or second < 450 or second > 900 or close)
	_check("fra 7:30 e 15:00, e non a ridosso del prossimo evento", inside and not early, "%s" % [_config.event_times])
	# Chi è rimasto sempre dentro una roccaforte lo vede ancora dopo il secondo evento, fino a un minuto dal terzo.
	_events._acted = {0: true, 1: true}
	var last: float = minf(_config.visit_window.y, _config.event_times[2] - _config.visit_apart)
	_events._clock = last - 1.0
	var late: bool = _events._is_time(event)
	_events._clock = _config.event_times[2] - _config.visit_apart + 1.0
	_check("c'è tempo fino a un minuto dal terzo evento, non oltre", late and not _events._is_time(event), str(last))
	_events._acted = {0: true}
	_events._clock = 500.0
	_events._ended_at = 470.0
	_check("né subito dopo un altro", not _events._is_time(event), "")
	_events._ended_at = 430.0
	_check("passato un minuto sì", _events._is_time(event), "")
	# Un atto da cui non può uscire niente non la tiene ferma.
	var all: Array[ZonesEventData] = _config.events
	_events._acted = {}
	_events._ended_at = -INF
	_events._clock = _config.event_times[0] + 130.0
	var waits: bool = not _events._is_time(event)
	_config.events = [event]
	_check("se tocca a un altro lo aspetta, ma non se non può uscire", waits and _events._is_time(event), "")
	_config.events = all
	_events._clock = was[0]
	_events._ended_at = was[1]
	_events._acted.assign(was[2])
	_events._team_size = 1
	_check("con un mostro solo non viene, e F10 dice perché", not _events.why_not(event).is_empty(), _events.why_not(event))
	_events._team_size = 3
	# Comincia.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.VISIT)
	_check("prima un avviso, e ancora nessuno", _heard.has(data.display_name) and visit.guests().is_empty(), str(_heard))
	await _end_calling()
	_check("poi c'è", visit.is_running() and visit.guests().size() == [1, data.count, data.hands][data.form], str(visit.guests().size()))
	# In una scena girata (carte, mossa, patto, tana) starebbe davanti alla telecamera; quella che lo presenta lo mostra.
	# (Si guarda il collegamento: mandare il segnale senza la scena metterebbe in posa anche tutti gli altri.)
	var told: Array = [$Main/CardScene, $Main/ZonesThreshold, $Main/ZonesEntrance].map(func(scene: Node) -> bool: return scene.is_connected(&"staged_changed", view.on_staged_changed))
	view.on_staged_changed(true)
	var hidden: bool = not view.visible
	view.on_staged_changed(false)
	_check("nelle scene girate si nasconde, tranne in quella che lo presenta", told.min() and hidden and view.visible and not $Main/ZonesEventScene.is_connected(&"staged_changed", view.on_staged_changed), "%s %s" % [told, hidden])
	var before: int = _checks
	match data.form:
		BossVisitData.Form.STALKER:
			await _stalker_checks(visit, view, data)
		BossVisitData.Form.MASKS:
			await _masks_checks(visit, view, data)
		BossVisitData.Form.HANDS:
			await _hands_checks(visit, view, data)
	_visit_wanted = 16 + _checks - before
	# Lasciato perdere: non se ne sa di più. Riuscito: il nome, e due colpi; se lo si sapeva già, tre.
	_check("perso, di lui non si sa niente di più", reveal.sight().is_shadow and _gate._boss_notches == 0, "%s, %d" % [reveal.sight().display_name, _gate._boss_notches])
	await _win_visit(visit, data)
	var sight: ZonesReveal.Sight = reveal.sight()
	_check("riuscito: si sa chi è, e il duello comincia con due colpi", sight.display_name == _config.boss.title() and sight.notches == 2 and _gate._boss_notches == 2 and _heard.has(data.won_line), "%s, %d, %s" % [sight.display_name, sight.notches, _heard.slice(-3)])
	await _until(func() -> bool: return visit.guests().is_empty())
	await _frames(60)
	_check("sparisce tutto, e la luna c'è", view.masks_shown() == 0 and (view.figure() == null or not view.figure().visible) and view.hands().all(func(hand: BossHand) -> bool: return not hand.visible) and visit._blink == INF, "")
	await _win_visit(visit, data)
	_check("se si sapeva già chi è, tre", _gate._boss_notches == 3, str(_gate._boss_notches))
	await _until(func() -> bool: return visit.guests().is_empty() and visit.kept().is_empty())
	# Scesi nella tana a metà.
	await _start_event(ZonesEventData.Kind.VISIT)
	await _end_calling()
	visit._seize(0, _at() + Vector2(2.0, 0.0), 0.0, 30.0)
	await _frames(20)
	_events.on_arena_entered(0)
	await _frames(3)
	_check("scesi nella tana sparisce subito e lascia tutti", visit.guests().is_empty() and visit.kept().is_empty() and _squad._seized.is_empty() and _rig._widen == 1.0, "")


# Finché ci si riesce, come farebbe chi gioca.
func _win_visit(visit: ZonesVisit, data: BossVisitData) -> void:
	_heard.clear()
	await _start_event(ZonesEventData.Kind.VISIT)
	await _end_calling()
	var move: TechniqueData = _hitter(false)
	for n: int in 2400:
		if not visit.is_running():
			break
		var target: ZonesVisit.Guest = visit.best_target()
		if target != null and n % 20 == 0:
			_time.shot_landed.emit(0, move, target.at, target.at, target.at)
		await _frames(1)
	await _frames(3)


# I fuochi fatui: la scia, i bivi falsi, le tre che dormono.
func _events_wisps_checks() -> void:
	_disarm()
	_listen()
	var wisps: ZonesWisps = $Main/ZonesWisps
	var view: ZonesWispsView = $Main/ZonesWispsView
	var board: ZonesWispsHud = $Main/ZonesWispsHud
	wisps.told.connect(func(what: String, _more: String, _color: Color) -> void: _heard.append(what))
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.WISPS)
	# La strada, da tanti posti della mappa.
	var faults: int = 0
	var short: int = 0
	var inside: int = 0
	var slow: int = 0
	for n: int in 60:
		wisps._tamer = Vector2(randf_range(-170.0, 170.0), randf_range(-170.0, 170.0))
		var before: int = Time.get_ticks_usec()
		var made: ZonesWisps.Trail = wisps._trace()
		slow = maxi(slow, Time.get_ticks_usec() - before)
		if made.spots.size() != roundi(_config.wisp_length / _config.wisp_step) + 1 or made.wrong.size() != 3:
			short += 1
		for spot: Vector2 in made.spots:
			if not _config.roam_area().has_point(spot):
				faults += 1
				break
		for spot: Vector2 in made.spots:
			if _config.strongholds.any(func(place: StrongholdData) -> bool: return place.depth(spot) < 0.0):
				inside += 1
				break
	_check("la scia è lunga il giusto, con tre strade false, e resta sulla mappa", short == 0 and faults <= 2, "%d corte, %d fuori" % [short, faults])
	_check("di rado passa in una roccaforte", inside <= 9, "%d su 60, al più %d ms" % [inside, slow / 1000])
	# Quando può uscire.
	var room: int = _events._room
	_events._room = 0
	_check("senza un posto in squadra non esce", _events.why_not(event) == "Non hai un posto libero in squadra", _events.why_not(event))
	_events._room = room
	_events._has_steed = false
	_check("né se nessuno può portarlo", _events.why_not(event) == "Nessuno in campo può portarti", _events.why_not(event))
	_events._has_steed = true
	_check("altrimenti sì", _events.why_not(event).is_empty(), "%s, %d posti" % [_events.why_not(event), room])
	# La chiamata.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.WISPS)
	await _frames(60)
	var show: ZonesEvents.Show = _events.current()
	_check("la prima luce è lì vicino, e si dice di salire in sella", _heard.has("Fuochi fatui") and show.at.distance_to(_at()) < _config.wisp_from + 1.0 and _event_hud.lines()[0] == "Sali in sella e vai alla prima luce" and view.shown() >= 2, "%d luci, %s" % [view.shown(), _event_hud.lines()[0]])
	var guests: Array[ZonesWisps.Guest] = wisps.guests()
	var kinds: Dictionary = {}
	for guest: ZonesWisps.Guest in guests:
		kinds[guest.kind.monster] = true
	_check("in fondo ce ne sono tre, diverse, che la squadra non ha", guests.size() == 3 and kinds.size() == 3 and not kinds.keys().any(func(line: MonsterData) -> bool: return _squad.monsters.has(line)), str(kinds.size()))
	await _put(wisps.trail().spots[0])
	await _frames(40)
	_check("arrivati lì si parte", _events.phase() == ZonesEvents.Phase.RUNNING and wisps.state() == ZonesWisps.State.LIT and _event_hud.lines()[0].begins_with("Segui le luci azzurre"), _event_hud.lines()[0])
	var trail: ZonesWisps.Trail = wisps.trail()
	_check("se ne vedono solo un pezzo avanti", trail.lit < trail.spots.size() * 0.3 and view.shown() < 14, "%.1f, %d" % [trail.lit, view.shown()])
	# Fuori strada.
	await _put(trail.spots[2] + trail.spots[2].direction_to(trail.spots[3]).orthogonal() * 40.0)
	await _frames(5)
	_check("persi: la freccia riporta alle luci", show.close and show.at.distance_to(trail.spots[3]) < 12.0 and _event_hud.lines()[0].begins_with("Ti sei perso"), _event_hud.lines()[0])
	# La strada falsa.
	var branch: ZonesWisps.Branch = trail.wrong[0]
	for k: int in range(3, branch.fork + 1, 2):
		await _put(trail.spots[k])
	await _frames(30)
	var seen: int = view.shown()
	for spot: Vector2 in branch.spots:
		if not branch.is_shut:
			await _put(spot)
	await _frames(40)
	_check("la falsa si vede, e in fondo scatta l'imboscata", seen > 8 and branch.is_shut and _heard.has("Erano occhi!") and _count_near(_at(), 30.0) >= _config.wisp_ambush - 2, "%d luci, %d nemici" % [seen, _count_near(_at(), 30.0)])
	_check("ma la scia va avanti", _events.phase() == ZonesEvents.Phase.RUNNING and wisps.state() == ZonesWisps.State.LIT, "")
	# Fino in fondo.
	await _run_trail(wisps)
	_check("in fondo dormono", wisps.state() == ZonesWisps.State.ARRIVED and _heard.has("Dormono") and _event_hud.lines()[0] == "Scegli chi viene con te: premi E" and show.resting, _event_hud.lines()[0])
	await _until(func() -> bool: return view.figures().all(func(figure: WispGuest) -> bool: return figure.is_built()))
	_check("si vedono tutte e tre", view.figures().size() == 3 and view.figures().all(func(figure: WispGuest) -> bool: return figure.visible), str(view.figures().size()))
	await _clear_field()
	await _put(guests[1].at + Vector2(0.4, 0.4))
	await _until(func() -> bool: return wisps._near != null)
	await _frames(5)
	var apart: bool = true
	for a: int in board.frames().size():
		for b: int in a:
			apart = apart and not board.frames()[a].intersects(board.frames()[b])
	_check("si legge chi sono, e niente si copre", board.frames().size() == 3 and apart, str(board.frames()))
	# La scelta: niente prezzo, solo le mosse.
	var who: ZonesWisps.Guest = wisps._near
	await _key(KEY_E)
	await _frames(20)
	_check("E apre le sue mosse, senza prezzo", _pact_screen.shown_page() == "mosse" and _pact._kinds.has(who.id), _pact_screen.shown_page())
	await _key(KEY_ESCAPE)
	await _frames(10)
	_check("Esc torna al gioco, e dorme ancora", _pact_screen.shown_page() == "" and wisps.state() == ZonesWisps.State.ARRIVED and not _pact._kinds.has(who.id), _pact_screen.shown_page())
	await _until(func() -> bool: return wisps._near == who)
	var size: int = _squad.monsters.size()
	await _key(KEY_E)
	await _frames(20)
	_pact.on_moves_picked(_pact_screen.picked_moves())
	await _frames(20)
	_check("scelte le mosse è in squadra, col livello medio di chi è in campo", _squad.monsters.size() == size + 1 and _squad.monsters[size] == who.kind.monster and $Main/MonsterLevels.level_of(size) == roundi(wisps.mean_level()), "%d, livello %d" % [_squad.monsters.size(), $Main/MonsterLevels.level_of(size)])
	_check("vinto, e le altre due scappano", ended == [true] and _heard.has("Viene con te") and view.figures().size() == 2 and view.figures().all(func(figure: WispGuest) -> bool: return figure._awake >= 0.0), str(ended))
	await _frames(260)
	_check("poi non resta niente", view.figures().is_empty() and view.shown() == 0 and _squad._arriving[size] == 0, "%d, %d" % [view.figures().size(), view.shown()])
	# Lasciate spegnere.
	_events._room = 1
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.WISPS)
	await _put(wisps.trail().spots[0])
	await _frames(5)
	wisps._clock = event.seconds - 0.2
	await _frames(40)
	_check("spente, è finita", ended == [true, false] and _heard.has("Le luci si sono spente") and wisps.state() == ZonesWisps.State.NONE, str(ended))
	# Scesi nella tana a metà.
	_events._room = 1
	await _start_event(ZonesEventData.Kind.WISPS)
	_events.on_arena_entered(0)
	await _frames(60)
	_check("scesi nella tana spariscono", wisps.state() == ZonesWisps.State.NONE and wisps.guests().is_empty() and view.figures().is_empty() and view.shown() == 0, "")


# Di fiammella in fiammella, come in sella.
func _run_trail(wisps: ZonesWisps) -> void:
	while wisps.state() == ZonesWisps.State.LIT:
		await _put(wisps.next_step())
		await _frames(3)


func _count_near(at: Vector2, radius: float) -> int:
	var count: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._pos[i].distance_to(at) < radius:
			count += 1
	return count


# La stella che cade: l'ombra, chi c'è sotto, il cratere.
func _events_star_checks() -> void:
	_disarm()
	_listen()
	var star: ZonesStar = $Main/ZonesStar
	var view: ZonesStarView = $Main/ZonesStarView
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	star.marks_changed.connect(func(marks: Array) -> void: _star_marks = marks.size())
	var gains: Array[float] = []
	star.gain_scaled.connect(func(factor: float) -> void: gains.append(factor))
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.STAR)
	var show: ZonesEvents.Show = _events.current()
	_check("dice da che parte cade, e non lontano", show.at.distance_to(_at()) < _config.star_near.y + 1.0 and show.at.distance_to(_at()) > _config.star_near.x - 1.0 and not _events._in_a_place(show.at) and _event_hud.lines()[0].begins_with("Cadrà "), _event_hud.lines()[0])
	await _put(show.at + Vector2(0.0, 30.0))
	await _frames(20)
	var near: float = INF
	for i: int in _horde._count:
		if _horde._band[i] == _war._host.band:
			near = minf(near, _horde._pos[i].distance_to(show.at))
	_check("i corrotti aspettano attorno, fuori dall'ombra", _host_alive() == show.event.field and near > _config.star_radius, "%d, %.1f" % [_host_alive(), near])
	await _end_calling()
	_check("compare l'ombra", star.is_coming() and _tricks_marks() == 1, str(_tricks_marks()))
	await _put(show.at)
	await _frames(300)
	_check("vengono sotto, e si contano", show.count > 20 and show.count == _under(show.at) and _event_hud.lines()[0] == "Portali nell'ombra, poi esci: %d su %d" % [show.count, show.goal], "%d, %d" % [show.count, _under(show.at)])
	# Un élite sotto, e il conto pieno.
	for i: int in _horde._count:
		if _horde._band[i] == _war._host.band:
			_horde._pos[i] = show.at + Vector2.from_angle(i * 2.4) * sqrt(float(i % 100) / 100.0) * 10.0
	var boss: int = _horde._elite_at(_horde._captives[_config.guardians[0]], show.at + Vector2(3.0, 0.0), 1.0)
	var life: float = _horde._hp[boss]
	var id: int = _horde._elite_id[boss]
	star._left = _config.star_falls + 0.05
	await _frames(20)
	_check("prima di toccare terra si vede arrivare", view.is_falling(), "%.2f" % star.left())
	_time.focus = 10.0
	_tamer.on_heal_requested(1.0)
	var lost: Array[int] = []
	_tamer.damaged.connect(func(amount: int) -> void: lost.append(amount))
	star._left = 0.06
	var under: int = show.count
	await _frames(8)
	_check("chi è sotto muore, tutti insieme", ended.size() == 1 and _under(show.at) <= 3 and under >= 80, "%d prima, %d dopo" % [under, _under(show.at)])
	boss = _horde._elite_index(id)
	_check("un élite perde metà della vita", boss >= 0 and absf(_horde._hp[boss] - life + _horde._kind_max_hp[_horde._type[boss]] * 0.5) < life * 0.06, "%.0f di %.0f" % [_horde._hp[boss], life])
	_check("il domatore un terzo, e non ne muore", lost.has(roundi(_tamer.data.max_hp * _config.star_tamer)), str(lost))
	_check("erano abbastanza: Focus pieno", ended == [true] and _time.focus >= _time.config.focus_max - 0.1, "%.0f" % _time.focus)
	_check("esperienza doppia solo per loro", gains.size() >= 1 and gains[0] == _config.star_gain, str(gains))
	await _frames(60)
	_check("poi torna normale", gains[-1] == 1.0 and not star.is_coming() and _tricks_marks() == 0, str(gains))
	_check("resta il cratere", view.has_crater() and view.slabs() > 10 and not view.is_falling(), "%d lastre" % view.slabs())
	# Con poca vita non uccide.
	_tamer.hp = 5
	_tamer.on_life_taken(_config.star_tamer)
	_check("nemmeno con cinque di vita", _tamer.hp == 1, str(_tamer.hp))
	_tamer.on_heal_requested(1.0)
	# Vuota.
	await _clear_field()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.STAR)
	await _end_calling()
	star._left = 0.05
	await _frames(20)
	_check("se sotto non c'è nessuno cade lo stesso", ended == [true, false] and _heard.has("È caduta"), str(ended))
	await _start_event(ZonesEventData.Kind.STAR)
	await _end_calling()
	_events.on_arena_entered(0)
	await _frames(5)
	_check("scesi nella tana non cade più", not star.is_coming() and _tricks_marks() == 0 and _horde._star_radius == 0.0, "")


func _under(at: Vector2) -> int:
	return _count_near(at, _config.star_radius)


var _star_marks: int = 0


func _tricks_marks() -> int:
	return _star_marks


# La sfida: il cerchio che guarda, uno solo che combatte.
func _events_dare_checks() -> void:
	_disarm()
	_listen()
	var dare: ZonesChallenge = $Main/ZonesChallenge
	var ride: ZonesRide = $Main/ZonesRide
	var levels: MonsterLevels = $Main/MonsterLevels
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.CHALLENGE)
	_events._team_size = 1
	_check("con un mostro solo non esce", not _events.why_not(event).is_empty(), _events.why_not(event))
	_events._team_size = 3
	levels.add_levels(0, 2)
	levels.add_levels(2, 1)
	await _close_learning()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHALLENGE)
	var show: ZonesEvents.Show = _events.current()
	_check("si dice dov'è, e che non attaccano", _heard.any(func(said: String) -> bool: return said.begins_with("Una sfida ")) and _event_hud.lines()[0].begins_with("Entra nel cerchio"), _event_hud.lines()[0])
	await _put(show.at + Vector2(0.0, 18.0))
	await _frames(150)
	var band: int = _war._host.band
	var near: float = INF
	var far: float = 0.0
	for i: int in _horde._count:
		if _horde._band[i] == band:
			near = minf(near, _horde._pos[i].distance_to(show.at))
			far = maxf(far, _horde._pos[i].distance_to(show.at))
	_check("fanno cerchio, in due file", _host_alive() == event.field and near > _config.dare_radius - 1.5 and far < _config.dare_radius + 4.0, "%d, da %.1f a %.1f" % [_host_alive(), near, far])
	_check("in mezzo c'è lo sfidante, che la squadra non mira", _guardian() >= 0 and _horde._pos[_guardian()].distance_to(show.at) < 1.5 and _horde._spared[_guardian()] == 1 and _horde._spared[_of_band(band)] == 1, str(_guardian()))
	var one: int = _of_band(band)
	var was: float = _horde._hp[one]
	_horde._set_hitter(0, null)
	_horde._apply_damage(one, 9999.0, 0, false, 1.0, false)
	_wound(50.0)
	_check("chi guarda non si può ferire, e nemmeno lui finché non si comincia", _horde._hp[one] == was and _horde._hp[_guardian()] == _horde._kind_max_hp[_horde._type[_guardian()]], "")
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	# Dentro.
	await _put(show.at + Vector2(0.0, 5.0))
	await _frames(40)
	_check("vuole quello di livello più basso", _events.phase() == ZonesEvents.Phase.RUNNING and dare.fighter() == 1 and show.who == dare.name_of_fighter() and _heard.has("Vuole %s!" % show.who), "%d %s" % [dare.fighter(), show.who])
	_check("gli altri guardano dal bordo", _squad._seized.keys() == [0, 2] and [0, 2].all(func(m: int) -> bool: return absf(_squad._world_positions[m].distance_to(show.at) - _config.dare_bench) < 1.5), str(_squad._seized.keys()))
	dare.on_field_changed(PackedInt32Array([1, 0]), PackedInt32Array([2]))
	var one_left: bool = dare._benched == PackedInt32Array([0]) and _events.phase() == ZonesEvents.Phase.RUNNING
	dare.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
	_check("se cambia chi guarda la sfida va avanti", one_left and dare._benched == PackedInt32Array([0, 2]), str(dare._benched))
	_check("e nella squadra si legge: guarda", _hud_main()._seized_word == "guarda" and ($Main/TechniqueWheel as TechniqueWheel)._monster_status(0)[0] == "guarda", "")
	await _key(KEY_1)
	await _frames(40)
	_check("niente sella e niente All-Out", ride._mounted < 0 and ($Main/AllOutSystem as AllOutSystem)._barred, str(ride._mounted))
	var attacks: EliteAttacks = $Main/EliteAttacks
	_check("gli élite non mirano chi guarda", attacks._watchers == PackedInt32Array([0, 2]) and not attacks._can_target(0) and attacks._can_target(1), str(attacks._watchers))
	var level: int = levels.level_of(1)
	_check("la sua vita è misurata sul livello dello sfidato", absf(_horde._kind_max_hp[_horde._type[_guardian()]] - dare.life_at(1)) < 1.0, "%.0f" % _horde._kind_max_hp[_horde._type[_guardian()]])
	await _until(func() -> bool: return _squad._world_positions[1].distance_to(show.at) < 7.0)
	await _frames(240)
	_check("gli sta addosso", _horde._pos[_guardian()].distance_to(_squad._world_positions[1]) < 4.0, "%s, %s, centro %s" % [_horde._pos[_guardian()], _squad._world_positions[1], show.at])
	_horde._set_hitter(1, null)
	_wound(dare.life_at(1) * 0.5)
	await _frames(3)
	_check("si legge quanta vita gli resta", _event_hud.lines()[0] == "Combatte solo %s. Vita 50%%" % show.who, _event_hud.lines()[0])
	_wound(5000.0)
	await _frames(8)
	_check("battuto: tre livelli per chi ha combattuto", ended == [true] and levels.level_of(1) == level + 3, "%d da %d" % [levels.level_of(1), level])
	_check("tutti liberi, e gli altri se ne vanno", _squad._seized.is_empty() and not ride._barred and _tamer._fence_radius == INF and _war._host == null and attacks._watchers.is_empty(), "")
	await _close_learning()
	# Persa: lo sfidato va a terra.
	await _clear_field()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHALLENGE)
	show = _events.current()
	await _put(show.at + Vector2(0.0, 18.0))
	await _frames(100)
	await _put(show.at + Vector2(0.0, 5.0))
	await _frames(30)
	band = _war._host.band
	dare.on_monster_knocked_out(dare.fighter())
	dare._down.clear()
	await _frames(60)
	_check("a terra lo sfidato è persa, e il cerchio attacca", ended == [true, false] and _heard.has("La sfida è persa") and _horde._ring == -1 and _horde._attack_damage[_of_band(band)] > 0.0 and _war._host == null, str(ended))
	_check("e lo sfidante se ne va", dare.fighter() == -1 and _horde._champion_fights == false, "")
	await _frames(300)
	_check("davvero", _horde._champion == -1 and _guardian() < 0, "%d" % _guardian())
	# Il tempo.
	await _clear_field()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHALLENGE)
	show = _events.current()
	await _put(show.at + Vector2(0.0, 5.0))
	await _frames(40)
	_check("anche entrando di colpo lo sfidante c'è", _guardian() >= 0 and _horde._champion_fights, "")
	dare.on_field_changed(PackedInt32Array([0, 1, 2].filter(func(m: int) -> bool: return m != dare.fighter())), PackedInt32Array([dare.fighter()]))
	await _frames(2)
	_check("se chi combatte esce dal campo è persa", ended == [true, false, false], str(ended))
	dare.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
	await _clear_field()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHALLENGE)
	show = _events.current()
	await _put(show.at + Vector2(0.0, 5.0))
	await _frames(40)
	show.left = 0.02
	await _frames(20)
	_check("finito il tempo è persa", ended == [true, false, false, false], str(ended))
	# Non accettata, e la tana.
	await _clear_field()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHALLENGE)
	await _end_calling()
	_check("non accettata si scioglie e basta", ended.size() == 5 and _heard.has("Il cerchio si scioglie") and _squad._seized.is_empty(), str(ended))
	await _start_event(ZonesEventData.Kind.CHALLENGE)
	show = _events.current()
	await _put(show.at + Vector2(0.0, 5.0))
	await _frames(40)
	_events.on_arena_entered(0)
	await _frames(30)
	_check("scesi nella tana si liberano tutti", _squad._seized.is_empty() and not ride._barred and _war._host == null and _horde._ring == -1, "")


# L'ultima partita persa, per la prova: il furetto (che qui c'è già), la lumaca e il colibrì; vestiti dello
# Stratega, mescolati. --team=una:0,due:2 ne mette altri.
func _lose_last_night() -> void:
	var look: TamerLook = TamerLook.new()
	look.families[0] = &"raven"
	var team: PackedStringArray = _word("--team=", "furetto_mascherato:0,lumaca_felce:1,colibri_vortice:2").split(",")
	LastNightSandbox.lose(team, "alla Fonte calda", load("res://data/classes/stratega.tres"), look)


func _word(option: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(option):
			return arg.trim_prefix(option)
	return fallback


func _ghosts() -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._count:
		if _horde._ghosts.has(_horde._elite_id[i]) and _horde._hp[i] > 0.0:
			found.append(i)
	return found


func _ghost_sizes() -> PackedFloat32Array:
	var sizes: PackedFloat32Array = PackedFloat32Array()
	for i: int in _ghosts():
		sizes.append(_horde._ghost_kinds[_horde._ghosts[_horde._elite_id[i]]].sprite_size)
	return sizes


func _fell_ghosts(most: int) -> void:
	for k: int in most:
		var left: PackedInt32Array = _ghosts()
		if left.is_empty():
			return
		_horde._set_hitter(0, null)
		_horde._apply_damage(left[0], 99999.0, 0, false, 1.0, false)
		_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
		await _frames(3)


func _events_night_checks() -> void:
	_disarm()
	_listen()
	var haunt: ZonesHaunt = $Main/ZonesHaunt
	var view: ZonesHauntView = $Main/ZonesHauntView
	var levels: MonsterLevels = $Main/MonsterLevels
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.LAST_NIGHT)
	var first: ZonesEventData = _config.events.filter(func(one: ZonesEventData) -> bool: return one.act == event.act)[0]
	_check("chi ha perso l'ultima partita è il primo del secondo atto", event.act == 1 and first == event and _events.why_not(event).is_empty(), _events.why_not(event))
	_check("è già vestito com'era: cappuccio del Corvo, il resto dello Stratega", view.man() != null and not view.man().visible and view.man().worn().any(func(piece: GearPieceData) -> bool: return piece.family == &"raven") and view.man().worn().any(func(piece: GearPieceData) -> bool: return piece.family != &"raven"), "")
	# Non gli si va incontro.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.LAST_NIGHT)
	var show: ZonesEvents.Show = _events.current()
	_check("si dice che qualcuno aspetta, e da che parte", _heard == ["La notte scorsa"] and _event_hud.lines()[0].begins_with("Qualcuno ti aspetta "), _event_hud.lines()[0])
	_check("lontano lui non c'è ancora, i suoi aspettano già", show.at.distance_to(_at()) >= _config.night_near.x - 1.0 and haunt.there() == 0.0, "%.0f" % show.at.distance_to(_at()))
	await _end_calling()
	await _frames(5)
	_check("non andarci non costa niente, e tornerà", ended == [false] and _heard[-1] == "Se ne va" and LastNight.read() != null and _ghosts().is_empty(), str(_heard))
	await _frames(240)
	_check("e i suoi sono corsi via", _horde._ghosts_gone.is_empty() and _guardian() < 0, str(_horde._ghosts_gone))
	# Ci si va.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.LAST_NIGHT)
	show = _events.current()
	await _put(show.at + show.at.direction_to(_at()) * 28.0)
	await _until(func() -> bool: return haunt.there() >= 1.0)
	_check("si forma dalla foschia, coi suoi tre davanti", view.man().visible and _ghosts().size() == 3 and haunt.team_size() == 3, "%d" % _ghosts().size())
	_check("e lo guarda", view.man().gaze_off() < 12.0 and view.man().current_movement() == TamerModel.GUARD, "%.0f gradi, %s" % [view.man().gaze_off(), view.man().current_movement()])
	var still: PackedVector2Array = PackedVector2Array()
	for i: int in _ghosts():
		still.append(_horde._pos[i])
	await _frames(90)
	var moved: float = 0.0
	for k: int in _ghosts().size():
		moved = maxf(moved, _horde._pos[_ghosts()[k]].distance_to(still[k]))
	_check("i suoi aspettano fermi, e la squadra non li mira", moved < 1.0 and Array(_ghosts()).all(func(i: int) -> bool: return _horde._spared[i] == 1), "%.2f" % moved)
	var hp: float = _horde._hp[_ghosts()[0]]
	_horde._set_hitter(0, null)
	_horde._apply_damage(_ghosts()[0], 50.0, 0, false, 1.0, false)
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	_check("finché non comincia non si feriscono", _horde._hp[_ghosts()[0]] == hp, "%.0f" % hp)
	_check("sono grossi quanto il loro stadio", _ghost_sizes() == _config.night_sizes, "")
	# Davanti a lui.
	await _put(show.at + show.at.direction_to(_at()) * 11.0)
	await _frames(20)
	_check("arrivati davanti comincia, e dice dove ti presero", _events.phase() == ZonesEvents.Phase.RUNNING and show.seen and haunt.is_running() and _event_hud.lines()[0] == "Metti a terra i suoi mostri: 0 su 3", _event_hud.lines()[0])
	var orders: Array[int] = [0]
	haunt.ordered.connect(func(_toward: Vector2) -> void: orders[0] += 1)
	await _until(func() -> bool: return orders[0] > 0)
	_check("i suoi attaccano, e l'ordine lo dà lui", orders[0] > 0 and Array(_ghosts()).any(func(i: int) -> bool: return _horde._pos[i].distance_to(show.at) > 2.0), str(orders[0]))
	_horde._set_hitter(0, null)
	_horde._apply_damage(_ghosts()[0], 50.0, 0, false, 1.0, false)
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	_check("adesso si feriscono", _horde._hp[_ghosts()[0]] < hp, "%.0f" % hp)
	await _fell_ghosts(1)
	await _frames(200)
	_check("il primo a terra resta giù: gli altri combattono ancora", haunt.down() == 1 and _ghosts().size() == 2 and _pact._bodies.is_empty() and _event_hud.lines()[0] == "Metti a terra i suoi mostri: 1 su 3", "%d, %d corpi" % [_ghosts().size(), _pact._bodies.size()])
	# Il domatore si allontana e torna: quelli che restano sono gli stessi, con la stessa vita.
	var share: float = haunt._shares[1]
	await _put(show.at + Vector2(0.0, 75.0))
	await _frames(30)
	var gone: bool = _ghosts().is_empty()
	await _put(show.at + Vector2(0.0, 12.0))
	await _frames(10)
	_check("chi si allontana e torna li ritrova, con la vita di prima", _ghosts().size() == 2 and absf(haunt._shares[1] - share) < 0.02 and haunt.down() == 1, "via %s, %d, %.2f e %.2f" % [gone, _ghosts().size(), haunt._shares[1], share])
	await _fell_ghosts(2)
	_check("a terra tutti è vinta, e la notte scorsa si dimentica", ended == [false, true] and LastNight.read() == null and _heard[-1] == "Sono liberi", str(ended))
	_check("il furetto, che si ha già, non aspetta nessuno", haunt.waiting().size() == 2, str(haunt.waiting()))
	await _until(func() -> bool: return _pact._bodies.size() == 2)
	_check("gli altri due tornano piccoli, e il patto si può fare", _pact._bodies.size() == 2, str(_pact._bodies.size()))
	_check("lui intanto tende la mano, e si disfa", view.man()._acting == TamerModel.STOOP and haunt.there() < 1.0, "%.2f" % haunt.there())
	var body: int = haunt.waiting()[0]
	await _put(_pact_place(body))
	await _frames(10)
	var size: int = _squad.monsters.size()
	await _key(KEY_E)
	await _until(func() -> bool: return _pact_screen.is_ready_to_pick())
	_check("E apre il patto di sempre", _pact_screen.shown_page() != "", _pact_screen.shown_page())
	_pact.on_offer_picked(0)
	await _frames(5)
	if _pact_screen.shown_page() == "mosse":
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _frames(120)
	_check("uno è in squadra, e l'altro se ne va", _squad.monsters.size() == size + 1 and haunt.waiting().is_empty(), "%d, %s" % [_squad.monsters.size(), haunt.waiting()])
	await _frames(300)
	_check("poi non resta niente: né lui, né loro", not view.man().visible and _pact._bodies.is_empty() and _no_ghosts(), "%d corpi, %s, %s, lui %.2f %s" % [_pact._bodies.size(), _horde._ghosts_wait, _horde._ghosts_gone, haunt.there(), view.man().visible])
	await _close_learning()
	# Tutti quelli che si hanno già.
	LastNightSandbox.lose(PackedStringArray(["furetto_mascherato:2"]), "nella brughiera")
	_event_of(ZonesEventData.Kind.LAST_NIGHT).is_haunted = true
	await _clear_field()
	await _put(_config.start)
	var level: float = levels.level_of(0)
	await _start_event(ZonesEventData.Kind.LAST_NIGHT)
	show = _events.current()
	await _put(show.at + Vector2(0.0, 11.0))
	await _frames(30)
	await _fell_ghosts(1)
	await _frames(30)
	_check("se si hanno già tutti ci sono due livelli per la squadra", ended == [false, true, true] and haunt.waiting().is_empty() and levels.level_of(0) >= level + _config.night_levels, "%.0f da %.0f" % [levels.level_of(0), level])
	await _close_learning()
	await _frames(240)
	_check("e anche così non resta niente", not view.man().visible and _pact._bodies.is_empty() and _no_ghosts(), "")
	# Il tempo, e la tana.
	LastNightSandbox.lose(PackedStringArray(["lemure:1", "tasso_occhi:1"]), "nella brughiera")
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.LAST_NIGHT)
	show = _events.current()
	await _put(show.at + Vector2(0.0, 11.0))
	await _frames(30)
	await _fell_ghosts(1)
	_events.current().left = 0.02
	await _frames(20)
	_check("finito il tempo se ne va con loro, e tornerà", ended[-1] == false and _heard[-1] == "Se ne va" and LastNight.read() != null, str(ended))
	await _frames(420)
	_check("anche chi era già a terra", _no_ghosts() and _pact._bodies.is_empty() and not view.man().visible, "%d, %d" % [_horde._ghosts.size(), _pact._bodies.size()])
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.LAST_NIGHT)
	await _put(_events.current().at + Vector2(0.0, 11.0))
	await _frames(40)
	_events.on_arena_entered(0)
	await _frames(300)
	_check("scesi nella tana spariscono tutti", _events.phase() == ZonesEvents.Phase.IDLE and _no_ghosts() and not view.man().visible, "%d" % _horde._ghosts.size())
	# In fondo alla partita.
	var keeper: StoryKeeper = $Main/StoryKeeper
	_check("nella brughiera una sconfitta si ricorda", keeper.comes_back, "")


func _no_ghosts() -> bool:
	return _horde._ghosts.is_empty() and _horde._ghosts_wait.is_empty() and _horde._ghosts_gone.is_empty()


func _pact_place(id: int) -> Vector2:
	return _pact._bodies[id]


func _events_awake_checks() -> void:
	_disarm()
	_listen()
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	var hurt: Array[int] = [0]
	_tricks.tamer_struck.connect(func(amount: float) -> void: hurt[0] += roundi(amount))
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.AWAKENING)
	_check("senza una notte scorsa, quella non esce e sta in fondo al suo atto", _events.why_not(_event_of(ZonesEventData.Kind.LAST_NIGHT)).begins_with("L'ultima partita") and ($Main/ZonesHauntView as ZonesHauntView).man() == null, "")
	_check("la brughiera sveglia è del terzo atto", event.act == 2 and _events.why_not(event).is_empty(), _events.why_not(event))
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.AWAKENING)
	var show: ZonesEvents.Show = _events.current()
	_check("la campana suona, e dice dove andare", _heard == ["La campana suona da sola"] and show.home != null and _event_hud.lines()[0] == "Vai %s: lì sono tanti" % show.home.after("a"), _event_hud.lines()[0])
	var stones: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.STONES)
	var place: StrongholdData = stones.place
	await _put(place.center)
	await _frames(60)
	_check("intanto i luoghi sono quelli di prima", not _tricks._awake and _tricks._harm(stones.trick) == stones.trick.enemy_damage, "")
	await _end_calling()
	_check("poi si sveglia", _tricks._awake and _horde._awake and _events.phase() == ZonesEvents.Phase.RUNNING and _event_hud.lines()[0] == "Falli colpire dai luoghi: 0 su %d" % event.goal, _event_hud.lines()[0])
	_check("si è già in un esercito: l'evento è qui", show.home == place and show.at == place.center, "")
	for site: ZonesTricks.Site in _tricks._sites:
		if site.trick.enemy_damage > 0.0:
			_check("%s: colpi tripli, due volte più spesso o due insieme" % site.place.display_name, is_equal_approx(_tricks._harm(site.trick), site.trick.enemy_damage * 3.0) and (is_equal_approx(_tricks._every(site.trick), site.trick.every * 0.5) or _tricks._is_quick(site.trick)), "")
	var on_map: Callable = func(text: String) -> bool: return ZonesMapFacts.all(_map._state)[0].lines.any(func(line: ZonesMapThing.Line) -> bool: return line.text == text + ".")
	_check("la mappa dice che i luoghi sono svegli", on_map.call("È sveglio: colpisce solo i corrotti"), "")
	# Il Cerchio non ha un colpo suo: lì cade un fulmine dove sono di più.
	hurt[0] = 0
	var landed: Array[Vector2] = []
	_tricks.area_struck.connect(func(at: Vector2, _b: Vector2, _size: float, _damage: float, _push: Vector2, _rest: float, _pass: int) -> void: landed.append(at))
	await _until(func() -> bool: return landed.size() >= 2)
	_check("sul Cerchio cadono fulmini", landed.size() >= 2 and landed.all(func(at: Vector2) -> bool: return place.depth(at) < 2.0), str(landed))
	_check("il domatore lì sotto non si fa niente", hurt[0] == 0, str(hurt[0]))
	_check("i battuti dai luoghi si contano", show.count > 0 and _event_hud.lines()[0] == "Falli colpire dai luoghi: %d su %d" % [show.count, event.goal], str(show.count))
	var count: int = show.count
	for k: int in 5:
		if _of_band(0) >= 0:
			_wound_one(_of_band(0))
	await _frames(3)
	_check("quelli della squadra no", show.count - count <= 1, "%d e %d" % [count, show.count])
	# Fino in fondo, chiamandoli lui.
	show.count = event.goal - 1
	_events.on_moor_beaten(event.goal)
	await _frames(3)
	_check("a %d è vinta" % event.goal, ended == [true] and _heard[-1] == "La brughiera è con te", str(_heard[-1]))
	_check("i colpi tornano normali, ma restano dalla sua parte", not _tricks._awake and _tricks._tamed and _tricks._is_mild(stones) and _tricks._harm(stones.trick) == stones.trick.enemy_damage, "")
	_check("e la mappa lo dice", on_map.call("È dalla tua parte: non ti colpisce più"), "")
	var armies: PackedInt32Array = _war._armies.duplicate()
	await _put(_config.start)
	await _frames(roundi(_config.awake_every * 60.0) + 30)
	_check("e gli eserciti calano da soli", range(armies.size()).all(func(k: int) -> bool: return _war._armies[k] < armies[k]), "%s da %s" % [_war._armies, armies])
	_war._armies[1] = ceili(_war._full[1] * _config.awake_keeps) + 3
	await _frames(roundi(_config.awake_every * 60.0) + 30)
	var least: int = ceili(_war._full[1] * _config.awake_keeps)
	await _frames(roundi(_config.awake_every * 60.0) + 30)
	_check("ma mai sotto un quarto", _war._armies[1] == least, "%d, il quarto è %d" % [_war._armies[1], least])
	_check("e nessuno si libera da solo", _war._freed.count(1) == 0, "")
	# Persa.
	await _start_event(ZonesEventData.Kind.AWAKENING)
	await _end_calling()
	_events.current().left = 0.02
	await _frames(5)
	_check("finito il tempo si riaddormenta", ended == [true, false] and not _tricks._awake and not _horde._awake and _heard[-1] == "La brughiera si riaddormenta", str(_heard[-1]))
	await _start_event(ZonesEventData.Kind.AWAKENING)
	await _end_calling()
	_events.on_arena_entered(0)
	await _frames(5)
	_check("e anche scendendo nella tana", not _tricks._awake and not _horde._awake and _events.phase() == ZonesEvents.Phase.IDLE, "")


func _of_band(band: int) -> int:
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] > 0.0:
			return i
	return -1


# Il Padrone: la figura che a ogni buio è più vicina.
func _stalker_checks(visit: ZonesVisit, view: ZonesVisitView, data: BossVisitData) -> void:
	var him: ZonesVisit.Guest = visit.guests()[0]
	_check("sta lontano, in piedi, e si vede", is_equal_approx(him.at.distance_to(_at()), data.steps[0]) and view.figure().visible, "%.1f" % him.at.distance_to(_at()))
	# Il tempo passa in fretta, ma ogni fotogramma si guarda.
	var far: PackedFloat32Array = [him.at.distance_to(_at())]
	var seen_moving: int = 0
	var at: Vector2 = him.at
	var dark: Array[float] = [0.0]
	visit.darkened.connect(func(amount: float) -> void: dark[0] = amount)
	visit._clock = data.every - 0.5
	# Col Focus aperto aspetta.
	visit.on_scene_changed(true)
	await _frames(90)
	_check("mentre si mira non si muove", him.at == at and dark[0] == 0.0 and visit._clock > data.every, "%.1f" % visit._clock)
	visit.on_scene_changed(false)
	for n: int in 2400:
		await _frames(1)
		if him.at != at:
			seen_moving += int(dark[0] < 0.99)
			at = him.at
			far.append(at.distance_to(_at()))
			if visit._step < data.steps.size():
				visit._clock = data.every * (visit._step + 1) - 0.6
		if visit._touching >= 0.0:
			break
	_check("cambia posto solo a luna spenta", seen_moving == 0 and far.size() == data.steps.size() + 1, "%d, %s" % [seen_moving, far])
	var nearer: bool = true
	for k: int in range(1, data.steps.size()):
		nearer = nearer and far[k] < far[k - 1]
	_check("e ogni volta è più vicino", nearer, str(far))
	var who: int = him.holds
	await _frames(30)
	var tips: float = Vector2(view.figure().palm("FR").x, view.figure().palm("FR").z).distance_to(_squad._world_positions[maxi(who, 0)])
	_check("arrivato posa la mano su un mostro, che resta lì", who >= 0 and visit.kept().has(who) and _squad._seized.has(who) and tips < 1.2, "%d, mano a %.2f" % [who, tips])
	var spot: Vector2 = _squad._world_positions[who]
	await _until(func() -> bool: return not visit.is_running())
	_check("poi se ne va, e l'evento è perso", _heard.has(data.lost_line), str(_heard))
	await _until(func() -> bool: return visit.guests().is_empty())
	await _seized_checks(visit, who, spot)


func _hud_main() -> Hud:
	return $Main/Hud


# Chi è tenuto fermo: vale per il Padrone e per le mani.
func _seized_checks(visit: ZonesVisit, who: int, spot: Vector2) -> void:
	await _put(_at() + Vector2(14.0, 0.0))
	await _frames(60)
	_check("il domatore se ne va, lui resta", _squad._world_positions[who].distance_to(spot) < 0.1 and visit.kept().has(who), "%.2f" % _squad._world_positions[who].distance_to(spot))
	var wheel: TechniqueWheel = $Main/TechniqueWheel
	_check("nella squadra e nella lista del Focus è preso, e non si cavalca", _hud_main()._seized.has(who) and wheel._seized.has(who) and not _ride._can_carry(who), "")
	visit._kept[who] = 0.05
	await _frames(240)
	_check("lasciato, torna dal domatore", not _squad._seized.has(who) and not wheel._seized.has(who) and _ride._can_carry(who) and _squad._world_positions[who].distance_to(_at()) < 11.0, "%.1f" % _squad._world_positions[who].distance_to(_at()))
	var slot: int = _squad._technique_owner.find(who)
	_squad.on_technique_confirmed(slot, _at() + Vector2(3.0, 0.0), _at() + Vector2(3.0, 0.0))
	var queued: bool = _squad._queue_slots.has(slot)
	visit._seize(who, _squad._world_positions[who], 0.0, 30.0)
	_squad.on_technique_confirmed(slot, _at() + Vector2(3.0, 0.0), _at() + Vector2(3.0, 0.0))
	_check("preso, la sua mossa in coda si toglie, e non ne mette altre", queued and not _squad._queue_slots.has(slot), "%s" % [_squad._queue_slots])
	_health.monster_knocked_out.emit(who)
	await _frames(2)
	_check("se va a terra è libero", visit.kept().is_empty() and not _squad._seized.has(who), "")
	_health.monster_revived.emit(who, true)
	await _frames(30)


# Le maschere: una si gira in ritardo.
func _masks_checks(visit: ZonesVisit, view: ZonesVisitView, data: BossVisitData) -> void:
	await _until(func() -> bool: return visit._is_open())
	var masks: Array[ZonesVisit.Guest] = visit.guests()
	_check("sette maschere in cerchio, una sola è quella giusta", view.masks_shown() == 7 and masks.filter(func(mask: ZonesVisit.Guest) -> bool: return mask.is_late).size() == 1 and masks.all(func(mask: ZonesVisit.Guest) -> bool: return absf(mask.at.distance_to(_at()) - data.ring) < 0.1), "")
	await _frames(80)
	var at: Vector2 = _at() + Vector2(0.0, 5.0)
	await _put(at)
	var turned: Dictionary[int, int] = {}
	for n: int in 90:
		await _frames(1)
		for k: int in masks.size():
			if not turned.has(k) and absf(masks[k].way.angle_to(masks[k].at.direction_to(at))) < 0.01:
				turned[k] = n
	var late: int = masks.find_custom(func(mask: ZonesVisit.Guest) -> bool: return mask.is_late)
	var others: Array = range(7).filter(func(k: int) -> bool: return k != late).map(func(k: int) -> int: return turned.get(k, 999))
	_check("ci si sposta e si girano tutte insieme", others.max() - others.min() <= 8 and others.max() < 20, str(turned))
	_check("e quella dopo", turned.get(late, 999) - others.max() >= 25 and turned.has(late), "%d contro %d" % [turned.get(late, 999), others.max()])
	# Una sbagliata.
	var other: ZonesVisit.Guest = masks[(late + 1) % 7]
	var alive: int = _living()
	_time.shot_landed.emit(0, _hitter(false), other.at, other.at, other.at)
	await _frames(20)
	_check("sbagliata: urlano e arrivano in venti", visit.is_running() and _living() - alive == data.crowd and _heard.has("Urlano!"), "%d" % (_living() - alive))
	await _until(func() -> bool: return visit.guests() != masks and visit._is_open())
	_check("poi rispuntano attorno a dove sei", visit.guests().size() == 7 and visit.guests().all(func(mask: ZonesVisit.Guest) -> bool: return absf(mask.at.distance_to(_at()) - data.ring) < 0.5), "")
	# Due insieme: vale la più vicina al centro del colpo.
	var wide: TechniqueData = _hitter(false).duplicate()
	wide.radius = 30.0
	late = visit.guests().find_custom(func(mask: ZonesVisit.Guest) -> bool: return mask.is_late)
	_check("un colpo che ne prende di più vale per quella in mezzo", visit._touched(wide, _at(), visit.guests()[late].at, visit.guests()[late].at).is_late, "")
	visit._clock = data.seconds
	await _frames(3)
	_check("passato il tempo spariscono, e l'evento è perso", not visit.is_running() and _heard.has(data.lost_line), str(_heard))
	await _until(func() -> bool: return visit.guests().is_empty())


# Le mani: tre, una dopo l'altra.
func _hands_checks(visit: ZonesVisit, view: ZonesVisitView, data: BossVisitData) -> void:
	var hands: Array[ZonesVisit.Guest] = visit.guests()
	await _until(func() -> bool: return hands[0].state == ZonesVisit.State.WARNING)
	var marked: int = 0
	while hands[0].state == ZonesVisit.State.WARNING:
		marked += int(not _tricks._guests.is_empty())
		await _frames(1)
	_check("il cerchio si vede due secondi e mezzo prima", marked >= 145 and data.warning >= 2.0, "%.2f s" % (marked / 60.0))
	await _frames(20)
	_check("esce dove stava il domatore", hands[0].state == ZonesVisit.State.OUT and hands[0].at.distance_to(_at()) < data.radius + data.shove + 1.0 and view.hands()[0].visible, "")
	# Chi c'è sopra è preso.
	await _until(func() -> bool: return hands[1].state == ZonesVisit.State.OUT)
	await _frames(20)
	var held: PackedInt32Array = PackedInt32Array(visit.kept().keys())
	_check("chi c'era sopra è preso, e sta in alto", not held.is_empty() and absf(_squad._leap_lift[held[0]] - data.lift) < 0.05 and _squad._world_positions[held[0]].distance_to(visit._guests.filter(func(hand: ZonesVisit.Guest) -> bool: return hand.holds == held[0])[0].at) < 0.1, "%s" % [held])
	await _until(func() -> bool: return hands[2].state == ZonesVisit.State.OUT)
	_check("ne resta sempre libero almeno uno", visit.kept().size() <= 2, str(visit.kept().size()))
	# Una spezzata: due mosse.
	var broken: ZonesVisit.Guest = hands[2]
	var move: TechniqueData = _hitter(false)
	_time.shot_landed.emit(0, move, broken.at, broken.at, broken.at)
	var first: bool = broken.state == ZonesVisit.State.OUT and _events.current().count == 0
	_time.shot_landed.emit(0, move, broken.at, broken.at, broken.at)
	await _frames(2)
	_check("due mosse la spezzano, molla chi teneva, e il Focus torna", first and _time.focus >= minf(data.focus_back * 2.0, _time.config.focus_max) and broken.broken and broken.holds < 0 and _events.current().count == 1, "")
	await _until(func() -> bool: return not visit.is_running())
	await _frames(3)
	_check("una sola non basta: tornano sotto, e l'evento è perso", _heard.has(data.lost_line) and visit.kept().is_empty(), str(_heard))
	await _until(func() -> bool: return visit.guests().is_empty())
	visit._seize(1, _squad._world_positions[1], 0.0, 30.0)
	await _seized_checks(visit, 1, _squad._world_positions[1])


# 118-123: le scene corte, tre foto l'una. 124-127: il raduno che dorme, il cimelio in bocca, gli scudi, le impronte.
func _scene_shots() -> void:
	_disarm()
	var scene: ZonesEventScene = $Main/ZonesEventScene
	await _put(_config.start)
	if _part >= 131:
		await _trial_shots()
		return
	if _part >= 128:
		await _visit_shots()
		return
	match _part:
		118, 119:
			await _start_event(ZonesEventData.Kind.MOON if _part == 118 else ZonesEventData.Kind.CHARGE)
			if _part == 118:
				await _end_calling()
			else:
				await _put(_events.current().at + Vector2(48.0, 0.0))
				await _frames(40)
				await _put(_events.current().at + Vector2(33.0, 0.0))
		120:
			await _start_event(ZonesEventData.Kind.WAR)
			await _put(_events.current().at + Vector2(0.0, 36.0))
			await _end_calling()
		121:
			_war._free(0)
			await _start_event(ZonesEventData.Kind.COLOSSUS)
			await _end_calling()
			var show: ZonesEvents.Show = _events.current()
			await _put(show.at + show.from.direction_to(show.to) * 34.0)
		122:
			var home: StrongholdData = _config.strongholds[1]
			await _put(home.center + home.center.direction_to(_config.start) * (home.radius + 12.0))
			await _frames(120)
			await _start_event(ZonesEventData.Kind.MUSTER)
			await _end_calling()
		123:
			await _start_event(ZonesEventData.Kind.MUSTER)
			await _end_calling()
			_events.current().left = _events.current().total - _config.muster_seconds - 1.0
			await _put(_config.lair + _config.lair.direction_to(_config.start) * (_config.lair_radius + _config.muster_ring.y + 22.0))
		124:
			await _start_event(ZonesEventData.Kind.RALLY)
			await _put(_events.current().at + Vector2(0.0, 7.0))
			_look(Vector2.UP)
			await _frames(120)
			await _still("v2_raduno")
			return
		125:
			_take(RelicData.Kind.HOURGLASS)
			await _start_event(ZonesEventData.Kind.THIEVES)
			await _end_calling()
			await _until(func() -> bool: return _events.current().robbed)
			await _frames(50)
			await _put(_horde._pos[_horde._bearer] + _config.lair.direction_to(_horde._pos[_horde._bearer]) * -5.0)
			_look(_at().direction_to(_horde._pos[_horde._bearer]))
			await _frames(8)
			await _still("v2_ladri")
			return
		126:
			await _start_event(ZonesEventData.Kind.ASSAULT)
			await _end_calling()
			_look(_at().direction_to(_config.strongholds[_events._target].center))
			await _until(func() -> bool: return _shield_view.multimesh.visible_instance_count > 0 and _horde._shield.find(1) >= 0 and _horde._pos[_horde._shield.find(1)].distance_to(_at()) < 9.0)
			_look(_at().direction_to(_horde._pos[_horde._shield.find(1)]))
			await _frames(20)
			await _still("v2_scudi")
			return
		127:
			await _start_event(ZonesEventData.Kind.RARE)
			await _end_calling()
			var rare: ZonesEvents.Show = _events.current()
			var way: Vector2 = rare.from.direction_to(rare.to)
			await _put(_events._cross + way.orthogonal() * 9.0)
			_look(way)
			await _until(func() -> bool: return rare.seen)
			await _until(func() -> bool: return rare.at.distance_to(_at()) < 11.0 or not rare.seen)
			_look(_at().direction_to(rare.at))
			await _frames(5)
			await _still("v2_rara")
			await _until(func() -> bool: return not rare.seen)
			await _put(_events._cross - way * 4.0)
			await _frames(20)
			await _still("v2_impronte")
			return
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
	for k: int in 3:
		var when: float = scene.shot().seconds * (0.12 + 0.36 * k)
		await _until(func() -> bool: return scene._clock >= when or not scene.is_playing())
		await _still("scena_%d_%d" % [_part, k])


# 128: la scena corta del boss che si fa vivo. 129: cosa fa. 130: da 20 e da 70 gradi. Con --boss=.
func _visit_shots() -> void:
	var visit: ZonesVisit = $Main/ZonesVisit
	var boss: String = _draw.only_boss.resource_path.get_file().get_basename()
	await _start_event(ZonesEventData.Kind.VISIT)
	await _end_calling()
	if _part == 128:
		var scene: ZonesEventScene = $Main/ZonesEventScene
		await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN)
		for k: int in 3:
			var when: float = scene.shot().seconds * (0.12 + 0.36 * k)
			await _until(func() -> bool: return scene._clock >= when or not scene.is_playing())
			await _still("visita_%s_scena_%d" % [boss, k])
		return
	var data: BossVisitData = visit._visit
	match data.form:
		BossVisitData.Form.STALKER:
			await _frames(150)
			for k: int in data.steps.size():
				await _until(func() -> bool: return visit._step == k and visit._blink == INF)
				await _frames(40)
				if _part == 129:
					await _still("visita_%s_129_%d" % [boss, k])
				visit._clock = data.every * (k + 1)
			await _until(func() -> bool: return visit._touching >= 0.0 and visit._blink == INF)
			await _frames(40)
			_close_up(visit.guests()[0].at, 12.0)
			await _still("visita_%s_%d_mano" % [boss, _part])
		BossVisitData.Form.MASKS:
			_rig.on_widened_changed(0.6 if _part == 130 else data.camera)
			await _frames(110)
			await _still("visita_%s_%d_cerchio" % [boss, _part])
			await _put(_at() + Vector2(4.0, 1.0))
			await _frames(18)
			await _still("visita_%s_%d_girate" % [boss, _part])
			await _frames(80)
			var wrong: ZonesVisit.Guest = visit.guests()[0] if not visit.guests()[0].is_late else visit.guests()[1]
			_time.shot_landed.emit(0, _hitter(false), wrong.at, wrong.at, wrong.at)
			await _frames(6)
			await _still("visita_%s_%d_urlo" % [boss, _part])
		BossVisitData.Form.HANDS:
			await _frames(100)
			if _part == 129:
				await _still("visita_%s_%d_avviso" % [boss, _part])
			await _put(_at() + Vector2(1.0, 3.5))
			await _until(func() -> bool: return visit.guests()[0].state == ZonesVisit.State.OUT)
			await _frames(30)
			_close_up(visit.guests()[0].at, 13.0)
			await _still("visita_%s_%d_prima" % [boss, _part])
			_rig._directed = false
			await _put(_at() + Vector2(-6.0, 1.0))
			await _until(func() -> bool: return visit.guests()[1].state == ZonesVisit.State.OUT)
			await _put(visit.guests()[1].at + Vector2(1.5, 3.5))
			await _frames(60)
			_close_up(visit.guests()[1].at, 13.0)
			await _still("visita_%s_%d_presa" % [boss, _part])
			visit.guests()[1].hits = 1
			_time.shot_landed.emit(0, _hitter(false), visit.guests()[1].at, visit.guests()[1].at, visit.guests()[1].at)
			await _frames(4)
			await _still("visita_%s_%d_spezzata" % [boss, _part])


# 135: la notte scorsa (--team=, --hour=). 136: la brughiera sveglia.
func _night_shots(end: String) -> void:
	var haunt: ZonesHaunt = $Main/ZonesHaunt
	var scene: ZonesEventScene = $Main/ZonesEventScene
	await _start_event(ZonesEventData.Kind.LAST_NIGHT)
	var at: Vector2 = _events.current().at
	var way: Vector2 = at.direction_to(_at())
	await _put(at + way * 24.0)
	_look(-way)
	await _until(func() -> bool: return haunt.there() > 0.42)
	await _still("notte_1_si_forma" + end)
	await _frames(150)
	await _put(at + way * 15.5)
	_look(-way)
	await _frames(70)
	await _still("notte_2_aspetta" + end)
	await _put(at + way * 14.0)
	for k: int in 3:
		await _until(func() -> bool: return scene.step == ZonesEventScene.Step.SEEN and scene._clock > 0.3 + k * 1.1)
		await _still("notte_3_scena_%d%s" % [k, end])
	await _until(func() -> bool: return scene.step == ZonesEventScene.Step.AWAY)
	await _frames(40)
	await _until(func() -> bool: return ($Main/ZonesHauntView as ZonesHauntView).man().current_movement() == TamerModel.ORDER)
	await _frames(14)
	await _still("notte_4_ordine" + end)
	await _put(at + way * 7.0)
	await _fell_ghosts(4)
	await _frames(75)
	await _still("notte_5_la_mano" + end)
	await _frames(60)
	await _still("notte_6_si_disfa" + end)
	await _frames(70)
	await _still("notte_7_piccoli" + end)


func _awake_shots(end: String) -> void:
	await _start_event(ZonesEventData.Kind.AWAKENING)
	for mark: StrongholdData.Landmark in [StrongholdData.Landmark.STONES, StrongholdData.Landmark.SPRINGS]:
		var site: ZonesTricks.Site = _tricks.site_of(mark)
		if site == null:
			continue
		await _put(site.place.center + Vector2(0.0, 9.0))
		await _frames(90)
		if _events.phase() == ZonesEvents.Phase.CALLING:
			await _still("sveglia_1_campana" + end)
			await _end_calling()
		var ready: Callable = func() -> bool: return site.bolt_left < 0.7 and site.bolt_left > 0.0
		if mark == StrongholdData.Landmark.STONES:
			await _until(ready)
		else:
			await _frames(150)
		if mark == StrongholdData.Landmark.STONES:
			await _put(site.bolt_at + Vector2(0.0, 4.0))
		await _still("sveglia_2_%s_segno%s" % [site.place.display_name.to_lower().replace(" ", "_"), end])
		await _frames(46)
		await _still("sveglia_3_%s_colpo%s" % [site.place.display_name.to_lower().replace(" ", "_"), end])


# 131 e 134: i fuochi fatui (la scia; le tre che dormono). 132: la stella. 133: la sfida. Con --tilt=20|70.
func _trial_shots() -> void:
	_disarm()
	var tilt: float = _option("--tilt=", 0.0)
	if tilt > 0.0:
		_rig._look_tilt = tilt
		_rig.on_looked(Vector2.ZERO)
	var end: String = "" if tilt == 0.0 else "_%d" % roundi(tilt)
	match _part:
		135:
			await _night_shots(end)
		136:
			await _awake_shots(end)
		131, 134:
			var wisps: ZonesWisps = $Main/ZonesWisps
			await _start_event(ZonesEventData.Kind.WISPS)
			var trail: ZonesWisps.Trail = wisps.trail()
			_look(trail.spots[0].direction_to(trail.spots[4]))
			await _frames(70)
			if _part == 131:
				await _still("fuochi_1_chiamata" + end)
			var branch: ZonesWisps.Branch = trail.wrong[0]
			var k: int = 0
			while k < branch.fork - 2:
				await _put(trail.spots[k])
				await _frames(3)
				k += 1
				if k == 7 and _part == 131:
					_look(trail.spots[k].direction_to(trail.spots[k + 4]))
					await _frames(50)
					await _still("fuochi_2_scia" + end)
			if _part == 131:
				_look(trail.spots[k].direction_to(trail.spots[branch.fork + 2]))
				await _frames(60)
				await _still("fuochi_3_bivio" + end)
				await _put(branch.spots[2])
				_look(branch.spots[2].direction_to(branch.spots[4]))
				await _frames(20)
				await _still("fuochi_4_occhi" + end)
				return
			await _run_trail(wisps)
			await _put(wisps.guests()[1].at - trail.spots[-2].direction_to(trail.spots[-1]) * 4.0)
			_look(trail.spots[-2].direction_to(trail.spots[-1]))
			await _frames(90)
			await _still("fuochi_5_dormono" + end)
			var who: ZonesWisps.Guest = wisps.guests()[1]
			await _put(who.at + Vector2(0.4, 0.8))
			await _frames(40)
			await _still("fuochi_6_scelta" + end)
			wisps.on_pact_accepted(who.id, who.kind, null, 0)
			await _frames(50)
			await _still("fuochi_7_scappano" + end)
		132:
			var star: ZonesStar = $Main/ZonesStar
			await _start_event(ZonesEventData.Kind.STAR)
			var at: Vector2 = _events.current().at
			await _put(at + Vector2(0.0, 6.0))
			await _frames(40)
			await _end_calling()
			await _put(at + Vector2(0.0, 2.0))
			await _frames(240)
			star._left = 8.0
			await _frames(3)
			await _still("stella_1_ombra" + end)
			star._left = config_falls() * 0.55
			await _put(at + Vector2(0.0, 11.0))
			await _still("stella_2_cade" + end)
			star._left = config_falls() * 0.2
			await _still("stella_3_arriva" + end)
			await _until(func() -> bool: return not star.is_coming())
			await _still("stella_4_impatto" + end)
			await _frames(150)
			await _still("stella_5_cratere" + end)
			await _clear_field()
			await _put(at + Vector2(0.0, 6.0))
			await _frames(1500)
			await _still("stella_6_freddo" + end)
		133:
			await _start_event(ZonesEventData.Kind.CHALLENGE)
			var at: Vector2 = _events.current().at
			await _put(at + Vector2(0.0, 15.0))
			await _frames(150)
			await _still("sfida_1_cerchio" + end)
			await _put(at + Vector2(0.0, 4.0))
			await _frames(150)
			await _still("sfida_2_combatte" + end)
			await _frames(100)
			await _still("sfida_3_combatte" + end)


func config_falls() -> float:
	return _config.star_falls


# Nella foto 130: da vicino.
func _close_up(at: Vector2, far: float) -> void:
	if _part == 130:
		_rig.on_directed(TerrainData.ground(_tamer.terrain, at, 2.2), 20.0, _rig._turn, far, 34.0)


# Quanto si guarda in giù adesso.
func _heading() -> float:
	return -get_viewport().get_camera_3d().global_rotation_degrees.x


func _focus_held(scene: ZonesEventScene, active: bool) -> void:
	scene.on_focus_changed(active)


func _end_event() -> void:
	_events._halt()


func _events_rare_checks() -> void:
	_disarm()
	_listen()
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.RARE)
	var show: ZonesEvents.Show = _events.current()
	var line: MonsterData = show.event.line.monster
	_check("la chiamata dice chi è e da che parte passa", _heard.has("Una creatura rara!") and _event_hud.lines()[0] == "Passa %s: tagliale la strada" % show.side and not _squad.monsters.has(line), _event_hud.lines()[0])
	# La strada, da tanti posti della mappa.
	var short: int = 0
	var blocked: int = 0
	var wrong: int = 0
	for n: int in 200:
		_events._tamer = Vector2(randf_range(-200.0, 200.0), randf_range(-200.0, 200.0))
		_events._draw_road()
		var near: float = _events._tamer.distance_to(show.at)
		var off: float = Geometry2D.get_closest_point_to_segment(show.at, show.from, show.to).distance_to(show.at)
		if near < _config.rare_near.x - 0.1 or near > _config.rare_near.y + 0.1 or off > 0.1 or maxf(absf(show.from.x), absf(show.from.y)) < _config.rare_edge - 0.1:
			wrong += 1
		if show.from.distance_to(show.to) < _config.rare_road.x * 0.9:
			short += 1
		for k: int in 101:
			if _events._in_the_way(show.from.lerp(show.to, k / 100.0)):
				blocked += 1
				break
	_check("da ogni posto passa vicino, da un bordo all'altro", wrong == 0, str(wrong))
	_check("la strada è lunga il giusto, e di rado passa in una roccaforte", short <= 10 and blocked <= 10, "%d corte, %d in un luogo, su 200" % [short, blocked])
	_events._tamer = _config.start
	_events._draw_road()
	await _end_calling()
	_check("finché non passa i segni portano dove passerà", not show.passed and not show.seen and show.spot().distance_to(_events._cross) < 0.1 and _event_hud.lines()[0] == "Passerà di lì: aspettala" and _events._cross.distance_to(_at()) < _config.rare_near.y + 1.0, _event_hud.lines()[0])
	_check("parte dal bordo, e si sa quando esce", _events.phase() == ZonesEvents.Phase.RUNNING and show.at.distance_to(show.from) < 2.0 and show.left > 30.0 and show.left < 46.0 and _guardian() < 0, "%.1f s" % show.left)
	# Vista: compare nell'orda, corre, non attacca, si ferma se la si ferma.
	var way: Vector2 = show.from.direction_to(show.to)
	await _put(show.at + way * 60.0 + way.orthogonal() * 12.0)
	await _until(func() -> bool: return _guardian() >= 0)
	var i: int = _guardian()
	var kind: EnemyData = _horde.enemy_types[_horde._type[i]]
	_check("da vicino è nell'orda: piccola, della sua linea, senza attacchi", kind.monster == line and kind.stage == 1 and kind.elite_techniques.is_empty() and _horde._attack_damage[i] == 0.0 and absf(_horde._hp[i] - 300.0 * _config.rare_life) < 0.1, "%.0f" % _horde._hp[i])
	_check("tutte le specie hanno il loro disegno, comprese quelle degli eventi", not _horde._kind_is_sprite.has(0), str(_horde._kind_is_sprite.count(0)))
	var from: Vector2 = _horde._pos[i]
	await _frames(60)
	_check("corre per la sua strada", absf(from.distance_to(_horde._pos[i]) - _config.rare_speed) < 1.0 and from.direction_to(_horde._pos[i]).dot(way) > 0.99 and _events.current().at.distance_to(_horde._pos[i]) < 1.0, "%.1f" % from.distance_to(_horde._pos[i]))
	_wound(kind.max_hp * _config.rare_life * 0.5)
	await _put(show.at + way * 22.0 + way.orthogonal() * 10.0)
	await _frames(3)
	_check("si legge quanta vita ha", _event_hud.lines()[0] == "Mettila a terra! Vita 50%", _event_hud.lines()[0])
	var left: float = show.left
	_horde._status[i] |= Horde.STATUS_STUN
	_horde._stun_left[i] = 1.5
	await _frames(60)
	_check("fermarla dà tempo", left - show.left < 0.2, "%.2f" % (left - show.left))
	# Persa di vista: continua, con la vita che aveva.
	var at: Vector2 = show.at
	await _put(at - way * 90.0)
	await _frames(60)
	_check("persa di vista restano le sue impronte", not show.seen and _trail_view.multimesh.visible_instance_count > 4 and _trail_view.visible, "%d impronte, %s" % [_trail_view.multimesh.visible_instance_count, _event_hud.lines()[0]])
	_check("lontana sparisce dall'orda ma corre ancora", _guardian() < 0 and at.distance_to(show.at) > 4.0 and show.at.distance_to(show.to) < at.distance_to(show.to) and not _pact._kinds.has(_horde._elite_serial - 1), "%.1f" % at.distance_to(show.at))
	await _put(show.at + way * 20.0 + way.orthogonal() * 12.0)
	await _until(func() -> bool: return _guardian() >= 0)
	i = _guardian()
	_check("ritrovata ha la vita di prima", absf(_horde._hp[i] / (300.0 * _config.rare_life) - 0.5) < 0.05, "%.2f" % (_horde._hp[i] / (300.0 * _config.rare_life)))
	# Già passata: freccia e colonna portano alle impronte più vicine, poi bastano loro.
	_horde._pos[i] = show.to - way * 30.0
	await _put(at + way.orthogonal() * 20.0)
	await _frames(20)
	var signed: float = show.spot().distance_to(at)
	var far_line: String = _event_hud.lines()[0]
	await _put(at)
	await _frames(5)
	_check("passata, si seguono le impronte", show.passed and not show.seen and signed < 8.0 and far_line == "È passata di lì: cerca le impronte" and show.guided and _event_hud.lines()[0] == "Segui le sue impronte", "%.1f, %s, %s" % [signed, far_line, _event_hud.lines()[0]])
	await _put(show.at - way * 10.0)
	await _until(func() -> bool: return _guardian() >= 0)
	i = _guardian()
	# Esce dalla mappa.
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	_horde._pos[i] = show.to - way * 4.0
	await _put(show.to - way * 12.0)
	await _until(func() -> bool: return not ended.is_empty())
	await _frames(3)
	_check("uscita dalla mappa se n'è andata", ended == [false] and _heard.has("La creatura rara se ne va") and _guardian() < 0 and _pact._prompt_id == -1, str(ended))
	# Presa.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.RARE)
	await _end_calling()
	show = _events.current()
	line = show.event.line.monster
	await _put(show.at + show.from.direction_to(show.to) * 30.0)
	await _until(func() -> bool: return _guardian() >= 0)
	_wound(5000.0)
	await _frames(5)
	_check("messa a terra è presa", ended == [false, true] and _heard.has("%s è a terra!" % line.name_at(0)) and _events.phase() == ZonesEvents.Phase.IDLE, str(ended))
	await _until(func() -> bool: return not _pact._bodies.is_empty())
	await _put(_pact._bodies.values()[0] + Vector2(1.0, 0.0))
	await _until(func() -> bool: return _pact._prompt_id >= 0)
	await _key(KEY_E)
	await _frames(25)
	_pact_screen._pick(0)
	await _frames(3)
	_check("dopo il prezzo si sceglie la passiva, fra tre: le due normali e la nascosta", _pact_screen.shown_page() == "passive" and _pact_screen.choice_count() == 3 and _pact_screen.shown_texts().contains(line.passives[0].display_name) and _pact_screen.shown_texts().contains(line.passives[1].display_name) and _pact_screen.shown_texts().contains(line.hidden_passive.display_name) and _pact_screen.shown_texts().contains(PactScreen.KEEP_TEXT), _pact_screen.shown_page())
	# Finché la scena non ha finito un tasto la fa solo finire.
	await _until(_pact_screen.is_ready_to_pick)
	await _key(KEY_ESCAPE)
	var back: bool = _pact_screen.shown_page() == "offerte"
	_pact_screen._pick(0)
	await _until(_pact_screen.is_ready_to_pick)
	var hidden: PassiveData = line.hidden_passive
	await _key(KEY_3)
	_check("Esc torna al prezzo, il 3 sceglie la nascosta", back and hidden != null and _pact._passive == hidden and _pact_screen.shown_page() in ["mostri", "mosse"], _pact_screen.shown_page())
	await _until(_pact_screen.is_ready_to_pick)
	await _key(KEY_ESCAPE)
	var again: bool = _pact_screen.shown_page() == "passive"
	await _until(_pact_screen.is_ready_to_pick)
	await _key(KEY_3)
	_check("e da lì si torna alla passiva", again and _pact._passive == hidden, "")
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(0)
	var slot: int = _pact._slot
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _frames(5)
	_check("arriva allo stadio 1 con quella passiva", _squad.monsters[slot] == line and _squad._passives[slot] == hidden and _squad_stage(slot) == 0, "%d" % slot)
	# Le evoluzioni: la tiene fino all'ultimo stadio, senza che nessuno la chieda.
	for stage: int in [1, 2]:
		await _until(func() -> bool: return _time.sim_speed == 1.0)
		_evolution._pending.append([slot, "prova", true])
		await _until(func() -> bool: return _evolution._current == slot)
		await _frames(3)
		var texts: PackedStringArray = _evolution_screen.shown_cards()
		_check("evolvendo si sceglie solo la strada", _evolution_screen.shown_page() == "strada" and texts.size() == 4 and not "".join(texts).contains(hidden.display_name), str(texts))
		await _finish_evolution()
		_check("la sua passiva resta anche allo stadio %d" % (stage + 1), _squad_stage(slot) == stage and _squad._passives[slot] == hidden, "%d" % _squad_stage(slot))
	# Gli altri mostri evolvono allo stesso modo.
	var other: int = 1 if slot == 0 else 0
	var own: PassiveData = _squad._passives[other]
	_evolution.on_stage_gifted(other)
	await _until(func() -> bool: return _evolution._current == other)
	await _frames(3)
	_check("gli altri scelgono la strada fra tre", _evolution_screen.shown_page() == "strada" and _evolution_screen.shown_cards().size() == 4, str(_evolution_screen.shown_cards()))
	await _finish_evolution()
	_check("e tengono la loro passiva", own != null and _squad._passives[other] == own, "")
	# Il boss.
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.RARE)
	await _end_calling()
	show = _events.current()
	await _put(show.at + show.from.direction_to(show.to) * 30.0)
	await _until(func() -> bool: return _guardian() >= 0)
	_events.on_boss_requested(0.0)
	await _frames(5)
	_check("se arriva il boss sparisce", _guardian() < 0 and _horde._walker == -1, "")


# Se la firma nuova chiede un posto, lo si dà; poi le mosse da imparare.
# La pagina della strada, se c'è: si prende la prima.
func _pick_path() -> void:
	if _evolution_screen.shown_page() == "strada":
		_evolution_screen._page_seconds = 1.0
		_evolution_screen._pick(0)
		await _frames(2)


func _finish_evolution() -> void:
	for n: int in 6:
		if _evolution._current < 0:
			break
		_evolution_screen._page_seconds = 1.0
		if _evolution_screen.shown_page() == "strada":
			await _pick_path()
			_evolution_screen._page_seconds = 1.0
		var free: PackedInt32Array = _evolution_screen.signature_choices()
		if free.is_empty():
			break
		_evolution_screen._pick(free[0])
		await _frames(2)
	await _close_learning()


# --- Il Colosso (D4) -----------------------------------------------------------------------------

func _colossus() -> EnemyData:
	return _horde.enemy_types[_horde._type[_guardian()]] if _guardian() >= 0 else null


# Il Colosso in marcia verso la roccaforte 0, appena libera; il domatore gli sta davanti.
func _march_on(place: int) -> ZonesEvents.Show:
	await _put(_config.strongholds[place].center)
	if not _war.is_free(place):
		_war._free(place)
		_guard._states[place] = ZonesGuard.State.DONE
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.COLOSSUS)
	return _events.current()


# Quelli che si vedono correre via da una roccaforte.
func _leavers(k: int) -> Array[ZonesWar.March]:
	return _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.kind == ZonesWar.Kind.LEAVERS and march.place == k)


# Quanto è lontano dal centro il posto più lontano di una banda.
func _widest(band: int, center: Vector2) -> float:
	var wide: float = 0.0
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] > 0.0:
			wide = maxf(wide, _horde._guides[i].distance_to(center))
	return wide


func _events_muster_checks() -> void:
	_disarm()
	_listen()
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.MUSTER)
	var finished: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: finished.append(won))
	var home: StrongholdData = _config.strongholds[0]
	_check("è del terzo atto, dura due minuti, non sta in un punto", event != null and event.act == 2 and event.seconds == 120.0 and not event.has_place())
	await _put(home.center + Vector2(0.0, 4.0))
	await _frames(90)
	var crowd: int = _war.in_field(0)
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _frames(30)
	_check("la chiamata dice dove avvicinarsi, e nessuno si è mosso", _heard.has("L'ultimo schieramento") and _event_hud.lines()[0] == "Avvicinati %s" % home.after("a") and _war._away.count(1) == 0 and crowd > 40, _event_hud.lines()[0])
	var army: int = _war.army(0)
	await _end_calling()
	await _frames(10)
	var gone: Array[ZonesWar.March] = _leavers(0)
	_check("escono tutti: ogni esercito è fuori casa, col suo numero", _war._away.count(1) == 3 and _war.army(0) == army and _war.in_field(0) == 0 and _heard.has("Escono tutti!"), "%d da %d" % [_war.army(0), army])
	var hurt: float = 0.0
	var fighting: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0:
			hurt = maxf(hurt, _horde._attack_damage[i])
			fighting += 1 if _horde._guided[i] == 0 else 0
	_check("chi si vede corre via e non fa più male", not gone.is_empty() and _horde.band_alive(gone[0].band) > 30 and fighting == 0 and hurt == 0.0, "%d, %.1f" % [fighting, hurt])
	_check("il guardiano esce subito, da solo", _guard.state_of(0) == ZonesGuard.State.COMING)
	await _frames(3)
	_check("e si legge", _hud.army_text(0) == "vuota" and _event_hud.lines()[0] == "Batti il guardiano %s" % home.after("di"), "%s, %s" % [_hud.army_text(0), _event_hud.lines()[0]])
	# Abbattuti mentre escono: contano.
	army = _war.army(0)
	var slain: int = 0
	for i: int in _horde._count:
		if slain < 5 and _horde._band[i] == gone[0].band and _horde._hp[i] > 0.0:
			_wound_one(i)
			slain += 1
	await _frames(3)
	_check("chi cade mentre esce conta", _war.army(0) == army - 5, "%d da %d" % [_war.army(0), army])
	var there: Vector2 = Vector2.ZERO
	var many: int = 0
	for i: int in _horde._count:
		if _horde._band[i] == gone[0].band and _horde._hp[i] > 0.0:
			there += _horde._pos[i]
			many += 1
	there /= maxf(many, 1.0)
	await _frames(240)
	var after: Vector2 = Vector2.ZERO
	many = 0
	for i: int in _horde._count:
		if _horde._band[i] == gone[0].band and _horde._hp[i] > 0.0:
			after += _horde._pos[i]
			many += 1
	after /= maxf(many, 1.0)
	_check("vanno dalla parte della tana", there.direction_to(after).dot(there.direction_to(_config.lair)) > 0.9 and there.distance_to(after) > 15.0, "%.1f" % there.distance_to(after))
	await _frames(420)
	var near: int = 0
	for i: int in _horde._count:
		near += 1 if _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0 and home.depth(_horde._pos[i]) < 5.0 else 0
	_check("dentro resta solo lui, e ti attacca", near == 0 and _guardian() >= 0 and _horde._guided[_guardian()] == 0, "%d attorno" % near)
	await _frames(300)
	var ranks: Array[ZonesWar.March] = _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.kind == ZonesWar.Kind.RANKS)
	var placed: int = 0
	for march: ZonesWar.March in ranks:
		var far: float = march.center.distance_to(_config.lair)
		placed += 1 if far > _config.lair_radius and far < _config.lair_radius + _config.muster_ring.y else 0
	_check("i tre eserciti sono attorno alla tana, uno per parte, e si vedono sulla mappa", ranks.size() == 3 and placed == 3 and ranks[0].center.distance_to(ranks[1].center) > 30.0 and _map.state().marcher_kinds.count(ZonesWar.Kind.RANKS) == 3 and _map.state().marcher_kinds.count(ZonesWar.Kind.PATROL) == 0, "%d" % placed)
	# Caduto lui, l'esercito che è alla tana: metà si perde, metà scappa da lì.
	army = _war.army(0)
	_wound(50000.0)
	await _frames(5)
	var fled: int = 0
	var close: int = 0
	for march: ZonesWar.March in _runners():
		fled += march.size
		close += 1 if march.center.distance_to(_config.lair) < 60.0 else 0
	_check("caduto lui è libera: metà si perde, metà scappa, e parte dalla tana", _war.is_free(0) and _runners().size() == 2 and close == 2 and absi(fled - army / 2) <= 2, "%d da %d" % [fled, army])
	_check("davanti alla tana ne restano due, e l'evento conta", _war._away.count(1) == 2 and _war._ranks_of(0) == null and _events.current() != null and _events.current().count == 1)
	_check("e manda alla prossima", _events._target != 0 and _event_hud.lines()[0] == "Entra %s: è vuot%s" % [_config.strongholds[_events._target].after("a"), _config.strongholds[_events._target].ending()], _event_hud.lines()[0])
	_guard.on_pact_declined(_horde._guardians.keys()[0])
	# La tana: le file.
	for march: ZonesWar.March in _runners():
		_war._marches.erase(march)
	var way: Vector2 = _config.lair.direction_to(_config.start)
	await _put(_config.lair + way * 80.0)
	await _frames(90)
	var standing: int = 0
	var inside: int = 0
	fighting = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			var far: float = _horde._pos[i].distance_to(_config.lair)
			standing += 1
			inside += 1 if far > _config.lair_radius + _config.muster_ring.x - 2.5 and far < _config.lair_radius + _config.muster_ring.y + 2.5 else 0
			fighting += 1 if _horde._guided[i] == 0 else 0
	_check("da lontano si vedono già schierati, a file, fermi", standing > 110 and inside > standing * 0.95 and fighting == 0, "%d, %d nelle file, %d svegli" % [standing, inside, fighting])
	await _put(_config.lair + way * (_config.lair_radius + _config.muster_ring.y + 5.0))
	await _frames(60)
	var band: int = _war._ranks_of(1).band
	_check("da vicino attaccano tutti insieme, e non sono mai troppi", _war._ranks_fight and _awake(band) == _horde.band_alive(band) and _awake(band) > 40 and _war._alive() <= _config.max_alive, "%d svegli, %d vivi" % [_awake(band), _war._alive()])
	army = _war.army(1)
	slain = 0
	for i: int in _horde._count:
		if slain < 20 and _horde._band[i] == band and _horde._hp[i] > 0.0:
			_wound_one(i)
			slain += 1
	await _frames(3)
	_check("chi cade qui conta per il suo esercito", _war.army(1) == army - 20, "%d da %d" % [_war.army(1), army])
	await _frames(120)
	_check("e i rincalzi arrivano", _horde.band_alive(band) == floori(_config.muster_field / 3.0), "%d" % _horde.band_alive(band))
	# Il tempo finisce: tornano.
	_events.current().left = 0.01
	await _frames(20)
	_check("finito il tempo rientrano, e chi si vede corre a casa", finished == [true] and _heard.has("Gli eserciti rientrano") and _war._ranks_of(1).home_bound and _awake(band) == 0 and _leavers(1).size() == 1 and _war._away.count(1) == 2, "%s" % [finished])
	await _put(_config.start)
	await _frames(int(_config.muster_seconds * 60.0) + 5)
	_check("dopo un quarto di minuto sono a casa", _war._away.count(1) == 0 and _war._ranks_of(1) == null and _hud.army_text(1) == str(_war.army(1)), _hud.army_text(1))
	await _put(_config.strongholds[1].center + Vector2(0.0, 4.0))
	await _frames(90)
	_check("e la roccaforte ti attacca come prima", _war.in_field(1) > 40 and _awake(1) == _horde.band_alive(1) and _guard.state_of(1) == ZonesGuard.State.HOLDING, "%d" % _awake(1))
	# Lasciato stare, con quelli di casa ancora in vista: escono dalla loro banda e ci rientrano.
	# Si guarda da fuori, dalla parte della tana: entrando uscirebbe il guardiano.
	var oak: StrongholdData = _config.strongholds[1]
	var lead: Vector2 = oak.center.direction_to(_config.lair)
	var outside: Vector2 = oak.center + lead * (oak.radius + 18.0)
	await _put(outside)
	await _frames(90)
	var seen: int = _horde.band_alive(1)
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _end_calling()
	_events.current().left = 0.01
	await _frames(5)
	_check("ignorato passa, anche se erano ancora in viaggio", finished == [true, false] and _war._ranks_of(1).home_bound, "%s" % [finished])
	await _frames(int(_config.muster_seconds * 60.0) + 30)
	# Dopo il rientro arrivano anche i rincalzi di sempre: in casa sono almeno quanti erano usciti.
	_check("chi era uscito rientra nella banda di casa, e resta fermo", seen > 40 and _horde.band_alive(1) >= seen and _war.in_field(1) == _horde.band_alive(1) and _leavers(1).is_empty() and _awake(1) == 0, "%d usciti, %d in casa, %d svegli" % [seen, _horde.band_alive(1), _awake(1)])
	# Seguiti fino alla tana: si mettono con le file, anche se lì non si è ancora visto nessuno.
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _end_calling()
	await _frames(5)
	var files: ZonesWar.March = _war._ranks_of(1)
	var walkers: ZonesWar.March = _leavers(1)[0]
	var wide: float = _widest(walkers.band, walkers.center)
	var walking: int = 0
	var bands: PackedInt32Array = [files.band]
	for march: ZonesWar.March in _leavers(1):
		walking += march.field
		bands.append(march.band)
	# Passando accanto al domatore qualcuno cade, e chi resta troppo indietro sparisce: non arrivano.
	var fallen: Array[int] = [0]
	var count_out: Callable = func(band: int, amount: int) -> void:
		if band in bands:
			fallen[0] += amount
	_horde.band_lost.connect(count_out)
	_horde.band_returned.connect(count_out)
	for n: int in 1500:
		if _leavers(1).is_empty():
			break
		var behind: Vector2 = walkers.center - lead * 30.0
		await _put(behind if oak.depth(behind) > 2.0 else outside)
	await _frames(30)
	# Se ne arrivano meno della loro parte le file si riempiono coi loro rincalzi, ai posti delle file.
	for post: Vector2 in files.posts:
		wide = maxf(wide, post.length())
	var apart: float = _widest(files.band, files.center)
	_check("seguiti fino alla tana si mettono con le file, attorno al loro centro", walking > 40 and _leavers(1).is_empty() and files.field >= walking - fallen[0] and _horde.band_alive(files.band) == files.field and files.field > 40 and apart <= wide + 0.5, "%d in cammino, %d persi, %d nelle file, larghi %.1f su %.1f" % [walking, fallen[0], files.field, apart, wide])
	_events.current().left = 0.01
	await _frames(5)
	# E se arriva il boss.
	await _put(_config.start)
	await _frames(int(_config.muster_seconds * 60.0) + 30)
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _end_calling()
	await _frames(int(_config.muster_seconds * 60.0) + 10)
	await _put(_config.lair + way * 60.0)
	await _frames(40)
	_war.on_arena_entered(-1)
	var scared: bool = _war.marches().all(func(march: ZonesWar.March) -> bool: return march.kind != ZonesWar.Kind.RANKS)
	_check("quando si sveglia il gigante lo schieramento scappa", scared and _living() > 40, "")
	_events.on_boss_requested(0.0)
	_check("e l'evento si chiude", _events.phase() == ZonesEvents.Phase.IDLE)
	_guard._states.fill(ZonesGuard.State.DONE)
	_guard._tell_holding()
	_check("senza guardiani in casa non esce", _events.why_not(event) == "Nessun guardiano resterebbe in casa sua", _events.why_not(event))


# Quanti di una banda sono in una condizione.
func _count_band(band: int, is_so: Callable) -> int:
	var found: int = 0
	for i: int in _horde._count:
		found += 1 if _horde._band[i] == band and _horde._hp[i] > 0.0 and is_so.call(i) else 0
	return found


# L'élite guardiano di questa roccaforte (il suo posto nell'orda, -1 = non c'è).
func _guardian_of(k: int) -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] >= 0 and _horde._hp[i] > 0.0 and _horde._guardians.get(_horde._elite_id[i], -1) == k:
			return i
	return -1


func _life_of(i: int) -> float:
	return _horde._hp[i] / _horde._kind_max_hp[_horde._type[i]] if i >= 0 else 0.0


func _events_war_checks() -> void:
	_disarm()
	_listen()
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.WAR)
	var finished: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: finished.append(won))
	_check("è del terzo atto, si combattono un minuto, sta in un punto", event != null and event.act == 2 and event.seconds == 60.0 and event.has_place())
	await _put(_config.strongholds[0].center.move_toward(_config.start, 40.0))
	await _start_event(ZonesEventData.Kind.WAR)
	var show: ZonesEvents.Show = _events.current()
	var one: int = show.rivals.x
	var other: int = show.rivals.y
	var before: PackedInt32Array = PackedInt32Array([_war.army(one), _war.army(other)])
	var clear: bool = _config.places.all(func(place: StrongholdData) -> bool: return place.depth(show.at) > 20.0)
	_check("due roccaforti diverse, e un campo fuori dai luoghi", one != other and one >= 0 and other >= 0 and clear, "%d e %d, %s" % [one, other, show.at])
	_check("la chiamata dice chi e dove", _heard.has("Guerra fra corrotti") and _event_hud.lines()[0] == "Si scontrano %s: avvicinati" % show.side, _event_hud.lines()[0])
	var out: Array[ZonesWar.March] = _war._rivals.duplicate()
	_check("esce il 75% di ognuno, e i numeri non cambiano", out[0].size == floori(before[0] * 0.75) and out[1].size == floori(before[1] * 0.75) and _war.army(one) == before[0] and show.fielded == Vector2i(out[0].size, out[1].size), "%s" % show.fielded)
	_check("i guardiani non sono più in casa", _guard.state_of(one) == ZonesGuard.State.WARRING and _guard.state_of(other) == ZonesGuard.State.WARRING and not _events._holding.has(one))
	await _frames(900)
	_check("e in marcia si vedono sulla mappa", _map.state().marcher_kinds.count(ZonesWar.Kind.WARRIORS) == 2, "%d" % _map.state().marcher_kinds.count(ZonesWar.Kind.WARRIORS))
	# Di lato, per guardare.
	var beside: Vector2 = show.at + out[0].front.orthogonal() * 24.0
	await _put(beside)
	await _frames(int(show.left * 60.0) + 8)
	_check("arrivano insieme, alla fine della chiamata", show.fighting and out[0].center.distance_to(show.at) < 4.0 and out[1].center.distance_to(show.at) < 4.0 and _heard.has("Si scontrano!"), "%.1f e %.1f" % [out[0].center.distance_to(show.at), out[1].center.distance_to(show.at)])
	await _frames(120)
	var seen: PackedInt32Array = PackedInt32Array([_horde.band_alive(out[0].band), _horde.band_alive(out[1].band)])
	var hunting: int = _count_band(out[0].band, func(i: int) -> bool: return _horde._guided[i] == 0 or _horde._attack_damage[i] > 0.0) + _count_band(out[1].band, func(i: int) -> bool: return _horde._guided[i] == 0)
	_check("due schiere piene, e nessuno guarda il domatore", seen[0] > 90 and seen[1] > 90 and hunting == 0, "%s, %d" % [seen, hunting])
	var sides: int = _count_band(out[0].band, func(i: int) -> bool: return (_horde._pos[i] - show.at).dot(out[0].front) < 3.0) + _count_band(out[1].band, func(i: int) -> bool: return (_horde._pos[i] - show.at).dot(out[1].front) < 3.0)
	_check("ognuna dalla sua parte", sides > (seen[0] + seen[1]) * 0.9, "%d su %d" % [sides, seen[0] + seen[1]])
	var first: int = _guardian_of(one)
	var second: int = _guardian_of(other)
	_check("i due guardiani si battono in mezzo", first >= 0 and second >= 0 and _horde._pos[first].distance_to(show.at) < 7.0 and _horde._pos[second].distance_to(show.at) < 7.0 and _horde._guided[first] == 1, "%.1f e %.1f" % [_horde._pos[first].distance_to(show.at), _horde._pos[second].distance_to(show.at)])
	var near: Vector2 = _horde.nearest_enemy_position(show.at, 25.0)
	_check("i tuoi mostri non li mirano da soli", not near.is_finite(), "%s" % near)
	var defeated: int = _horde._defeated_total
	await _frames(900)
	var share: float = 1.0 - show.left / show.total
	var wanted: int = before[0] - floori(before[0] * 0.5 * share)
	_check("i numeri scendono da soli, e nessuno conta come battuto", absi(_war.army(one) - wanted) <= 8 and _horde._defeated_total == defeated, "%d, attesi %d" % [_war.army(one), wanted])
	_check("in campo se ne vedono sempre meno", _horde.band_alive(out[0].band) < seen[0] - 8 and _horde.band_alive(out[0].band) > 40, "%d da %d" % [_horde.band_alive(out[0].band), seen[0]])
	_check("e i guardiani perdono vita insieme", absf(_life_of(_guardian_of(one)) - lerpf(1.0, 0.5, share)) < 0.04 and absf(_life_of(_guardian_of(other)) - lerpf(1.0, 0.5, share)) < 0.04, "%.2f e %.2f" % [_life_of(_guardian_of(one)), _life_of(_guardian_of(other))])
	_check("si legge quanti ne restano", _event_hud.lines()[0] == "Aiuta una parte, o aspetta: %d contro %d" % [out[0].size, out[1].size], _event_hud.lines()[0])
	await _put(show.at + out[0].front.orthogonal() * 9.0)
	await _frames(30)
	_check("andargli vicino non li disturba più", show.fighting and show.picked == -1 and not out[0].attacks and not out[1].attacks)
	await _put(beside)
	# Fino alla fine, senza toccarli.
	show.left = 0.01
	await _frames(4)
	_check("alla fine gli eserciti sono a metà", absi(_war.army(one) - ceili(before[0] * 0.5)) <= 1 and absi(_war.army(other) - ceili(before[1] * 0.5)) <= 1 and not show.fighting and _heard.has("Sono allo stremo"), "%d e %d" % [_war.army(one), _war.army(other)])
	_check("e ci sono 45 secondi per colpire chi resta", show.goal == 80 and show.left > 44.0 and _event_hud.lines()[0] == "Colpisci chi resta: 0 su 80", _event_hud.lines()[0])
	await _until(func() -> bool: return _guardian_of(one) < 0 and _guardian_of(other) < 0)
	await _frames(2)
	_check("i guardiani tornano a casa, con metà vita", _guard.state_of(one) == ZonesGuard.State.HOLDING and _guard.state_of(other) == ZonesGuard.State.HOLDING and _guardian_of(one) < 0 and _guard._wounds[one] == 0.5, "%s, %s, %d e %d" % [_guard._wounds, _guard._states, _guardian_of(one), _guardian_of(other)])
	await _put(show.at + out[0].front.orthogonal() * 12.0)
	await _frames(40)
	_check("da vicino ti attaccano tutti e due gli eserciti", out[0].attacks and out[1].attacks and _awake(out[0].band) == _horde.band_alive(out[0].band) and _awake(out[1].band) > 40, "%d e %d" % [_awake(out[0].band), _awake(out[1].band)])
	var left: int = _war.army(one) + _war.army(other)
	var slain: int = 0
	for n: int in 6:
		for i: int in _horde._count:
			if slain < 80 and (_horde._band[i] == out[0].band or _horde._band[i] == out[1].band) and _horde._hp[i] > 0.0:
				_wound_one(i)
				slain += 1
		await _frames(20)
	await _frames(5)
	_check("battuti ottanta è vinta, e contano per i loro eserciti", finished == [true] and _heard.has("Hanno perso tutti e due!") and _war.army(one) + _war.army(other) == left - 80, "%s, %d da %d" % [finished, _war.army(one) + _war.army(other), left])
	_check("chi resta corre a casa, senza combattere", _war._rivals.is_empty() and _leavers(one).size() + _leavers(other).size() >= 1 and _awake(_leavers(one)[0].band if not _leavers(one).is_empty() else _leavers(other)[0].band) == 0)
	# Quando il guardiano esce davvero, è ferito.
	await _put(_config.strongholds[one].center + Vector2(0.0, 4.0))
	await _frames(30)
	_war.debug_set_army(one, 60)
	await _frames(int(_config.guardian_seconds * 60.0) + 20)
	_check("in casa sua esce con metà vita", _guardian_of(one) >= 0 and absf(_life_of(_guardian_of(one)) - 0.5) < 0.03, "%.2f" % _life_of(_guardian_of(one)))
	for k: int in 3:
		_war.debug_set_army(k, mini(_war.army(k), 199 if k != one else 60))
	_check("e per la guerra servono due eserciti grandi col guardiano in casa", not _events.why_not(event).is_empty(), _events.why_not(event))
	# Si aiuta una parte.
	_ready_for_war(one)
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.WAR)
	show = _events.current()
	one = show.rivals.x
	other = show.rivals.y
	out = _war._rivals.duplicate()
	await _put(show.at + out[0].front.orthogonal() * 24.0)
	await _frames(int(show.left * 60.0) + 8 + 300)
	var late: float = show.left
	await _fell_of(out[1].band, 8)
	_check("battuti otto di una parte sola, si sta con l'altra", show.fighting and show.picked == 1 and _heard.has("Aiuti %s" % _config.strongholds[one].after("")) and _event_hud.lines()[0].begins_with("Battili! %s" % _config.strongholds[other].display_name), _event_hud.lines()[0])
	_check("sopra ogni schiera si legge da che parte sta", $Main/ZonesWarSigns.texts() == PackedStringArray(["%s: con te" % _config.strongholds[one].display_name, "%s: da battere" % _config.strongholds[other].display_name]), str($Main/ZonesWarSigns.texts()))
	near = _horde.nearest_enemy_position(show.at, 25.0)
	var theirs: int = -1
	for i: int in _horde._count:
		if near.is_finite() and _horde._pos[i].distance_to(near) < 0.01:
			theirs = _horde._band[i]
	_check("adesso i tuoi mostri mirano quelli, e solo loro", theirs == out[1].band, "%d" % theirs)
	await _frames(30)  # l'ultimo colpo fra loro
	var kept: int = _war.army(one)
	var standing: int = _horde.band_alive(out[0].band)
	await _fell_of(out[0].band, 30)
	_check("agli altri la squadra non fa più male", _war.army(one) == kept and _horde.band_alive(out[0].band) >= standing - 2 and show.fighting, "%d da %d" % [_war.army(one), kept])
	await _frames(600)
	_check("solo i tuoi nemici perdono ancora", _war.army(one) == kept and _war.army(other) < 500 and show.left < late, "%d e %d" % [_war.army(one), _war.army(other)])
	show.left = 0.01
	await _frames(6)
	_check("alla fine uno è a un quarto, l'altro come prima", finished == [true, true] and absi(_war.army(other) - 150) <= 2 and _war.army(one) == kept and kept > 520, "%d e %d, %s" % [_war.army(one), _war.army(other), finished])
	await _until(func() -> bool: return not _guard._states.has(ZonesGuard.State.WARRING))
	_check("il guardiano battuto ha metà vita, quello aiutato è sano", absf(_guard._wounds.get(other, 1.0) - 0.5) < 0.01 and not _guard._wounds.has(one), "%s" % _guard._wounds)
	_check("e nessuno resta protetto", _horde._helped == -1 and _war._rivals.is_empty())
	# Battendoli in fretta finisce prima.
	_ready_for_war(-1)
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.WAR)
	show = _events.current()
	await _end_calling()
	await _frames(30)
	_events.on_warriors_beaten(Vector2i(8, 1))
	await _frames(2)
	_war.debug_set_army(show.rivals.x, 140)
	await _frames(3)
	_check("arrivati a un quarto è già vinta", finished == [true, true, true] and _events.phase() == ZonesEvents.Phase.IDLE, str(finished))
	# Colpirli tutti e due.
	await _until(func() -> bool: return not _guard._states.has(ZonesGuard.State.WARRING))
	_ready_for_war(-1)
	await _start_event(ZonesEventData.Kind.WAR)
	show = _events.current()
	one = show.rivals.x
	other = show.rivals.y
	await _put(show.at + _war._rivals[0].front.orthogonal() * 24.0)
	await _frames(int(show.left * 60.0) + 8 + 300)
	_events.on_warriors_beaten(Vector2i(8, 5))
	await _frames(2)
	_check("presi da tutte e due le parti, ancora non si sceglie", show.fighting and show.picked == -1)
	_events.on_warriors_beaten(Vector2i(8, 8))
	await _put(show.at + _war._rivals[0].front.orthogonal() * 15.0)
	await _frames(10)
	_check("otto di tutte e due: smettono e ce l'hanno con te", not show.fighting and _heard.has("Ce l'hanno con te!") and _war.army(one) > 520 and _guard._wounds[one] > 0.85 and _war._rivals[0].attacks and _war._rivals[1].attacks, "%d, %.2f" % [_war.army(one), _guard._wounds[one]])
	# Lasciati stare.
	await _put(_config.start)
	await _frames(20)
	var pair: Vector2i = Vector2i(_war.army(one), _war.army(other))
	var fielded: Vector2i = show.fielded
	show.left = 0.01
	await _frames(6)
	var winner: int = one if fielded.x >= fielded.y else other
	var loser: int = other if winner == one else one
	var taken: int = mini(fielded.x, fielded.y)
	_check("lasciati stare: chi vince prende i superstiti dell'altro", finished == [true, true, true, false] and _war.army(winner) == (pair.x if winner == one else pair.y) + taken and _war.army(loser) == (pair.y if winner == one else pair.x) - taken, "%d e %d da %s" % [_war.army(winner), _war.army(loser), pair])
	_check("e il suo guardiano è guarito, l'altro no", not _guard._wounds.has(winner) and _guard._wounds.has(loser), "%s" % _guard._wounds)
	# Se arriva il boss in mezzo alla guerra.
	for k: int in 3:
		_war.debug_set_army(k, 600)
	await _until(func() -> bool: return _events._find_rivals().x >= 0)
	await _start_event(ZonesEventData.Kind.WAR)
	_events.on_warriors_beaten(Vector2i(20, 20))  # battuti in marcia
	await _end_calling()
	await _frames(60)
	var still_on: bool = _events.current().fighting
	var none: bool = _events.current().picked == -1
	_events.on_warriors_beaten(Vector2i(28, 20))
	await _frames(2)
	_check("chi cade in marcia non conta, otto in battaglia sì", still_on and none and _events.current().picked == 0)
	_events.on_boss_requested(0.0)
	await _until(func() -> bool: return not _guard._states.has(ZonesGuard.State.WARRING))
	var warring: int = _guard._states.count(ZonesGuard.State.WARRING)
	_check("col boss la guerra si chiude, e nessuno resta a metà", _events.phase() == ZonesEvents.Phase.IDLE and _war._rivals.is_empty() and not _war._war and warring == 0 and _horde._helped == -1, "%d" % warring)


# Tutti gli eserciti grandi e i guardiani sani in casa (out: quello ancora in campo, se c'è).
func _ready_for_war(out: int) -> void:
	_guard._states.fill(ZonesGuard.State.HOLDING)
	_guard._wounds.clear()
	_events._guarded.clear()
	for k: int in 3:
		_war.debug_set_army(k, 600)
	_guard._tell_holding()
	if out >= 0 and _guardian_of(out) >= 0:
		_horde._hp[_guardian_of(out)] = 0.0


# Cadono tanti di questa banda, per mano della squadra.
func _fell_of(band: int, count: int) -> void:
	for i: int in _horde._count:
		if count > 0 and _horde._band[i] == band and _horde._hp[i] > 0.0:
			_wound_one(i)
			count -= 1
	await _frames(4)


func _events_colossus_checks() -> void:
	_disarm()
	_listen()
	await _put(_config.start)
	var event: ZonesEventData = _event_of(ZonesEventData.Kind.COLOSSUS)
	_check("senza roccaforti libere non esce", _events.why_not(event) == "Non hai ancora roccaforti libere", _events.why_not(event))
	_war._free(1)
	await _frames(3)
	_check("con una libera sì", _events.why_not(event) == "", _events.why_not(event))
	var freed: int = _gate._freed
	var show: ZonesEvents.Show = await _march_on(0)
	var place: StrongholdData = _config.strongholds[0]
	var target: int = _events._target
	var near: int = 0 if _config.start.distance_to(place.center) < _config.start.distance_to(_config.strongholds[1].center) else 1
	_check("va alla roccaforte libera più vicina, e lo dice", target == near and _heard.has("Arriva il Colosso!") and _hud._news_more.contains(_config.strongholds[near].display_name) and _event_hud.lines()[0] == "Va %s: raggiungilo %s" % [show.home.after("a"), show.side], _event_hud.lines()[0])
	# La strada, verso ogni roccaforte.
	var wrong: int = 0
	for n: int in _config.places.size():
		for lair: Vector2 in _config.lairs:
			var kept: Vector2 = _config.lair
			_config.lair = lair
			_events._armies = _war._armies.duplicate()
			for one: int in _config.strongholds.size():
				if _config.strongholds[one].center == _config.places[n].center:
					_events._armies[one] = 0
			_events._draw_march(_config.places[n].center)
			var road: float = show.from.distance_to(show.to)
			var blocked: bool = false
			for k: int in 60:
				blocked = blocked or _events._in_the_way(show.from.lerp(show.to, k / 60.0))
			if absf(road - _config.colossus_speed * event.seconds) > 25.0 or blocked or maxf(absf(show.from.x), absf(show.from.y)) > _config.rare_edge + 0.1:
				wrong += 1
			_config.lair = kept
	_events._armies = _war._armies.duplicate()
	_check("la strada dura il giusto, dentro la mappa e fuori dalle altre roccaforti", wrong <= 1, "%d sbagliate su %d" % [wrong, _config.places.size() * _config.lairs.size()])
	_events._draw_march(_config.strongholds[target].center)
	await _end_calling()
	_check("parte: si sa quando arriva, con cento nemici", _events.phase() == ZonesEvents.Phase.RUNNING and absf(show.left - event.seconds) < 16.0 and _war._host != null and _war._host.size == 100 and _guardian() < 0, "%.0f s" % show.left)
	# Vicino: è nell'orda, enorme, e cammina senza curarsi del domatore.
	var way: Vector2 = show.from.direction_to(show.to)
	await _put(show.at + way.orthogonal() * 22.0)
	await _until(func() -> bool: return _guardian() >= 0 and _host_alive() > 0)
	var i: int = _guardian()
	var kind: EnemyData = _colossus()
	_check("da vicino è nell'orda: enorme, allo stadio 3, pesta e basta", kind.stage == 3 and kind.monster == event.line.monster and kind.sprite_size >= 6.0 and kind.elite_techniques.size() == 1 and kind.elite_techniques[0] == _config.colossus_stomp and absf(_horde._hp[i] - 300.0 * _config.colossus_life) < 0.1, "%.0f" % _horde._hp[i])
	_check("tutte le specie hanno il loro disegno", not _horde._kind_is_sprite.has(0), str(_horde._kind_is_sprite.count(0)))
	var from: Vector2 = _horde._pos[i]
	await _frames(180)
	_check("va per la sua strada, piano", from.direction_to(_horde._pos[i]).dot(way) > 0.99 and absf(from.distance_to(_horde._pos[i]) - _config.colossus_speed * 3.0) < 1.0, "%.1f" % from.distance_to(_horde._pos[i]))
	_check("la scorta gli sta attorno", _war._host.center.distance_to(_horde._pos[i]) < 1.0 and _host_alive() >= 60, "%d" % _host_alive())
	await _put(_horde._pos[i] + way.orthogonal() * 12.0)
	await _frames(30)
	_check("da vicino la camera si allontana per vederlo intero", _rig._widen == _config.colossus_camera, "%.2f" % _rig._widen)
	_check("la scorta attacca, lui no", _war._host.attacks and from.direction_to(_horde._pos[i]).dot(way) > 0.99, "")
	# La pestata: segnata prima attorno a lui; chi esce in tempo non la prende.
	var marked: Array[float] = []
	var landed: Array[bool] = []
	var attacks: EliteAttacks = $Main/EliteAttacks
	attacks.attack_telegraphed.connect(func(_attack: int, _elite: int, move: TechniqueData, _shape: TechniqueData.Shape, at: PackedVector2Array, _b: PackedVector2Array, size: float, seconds: float) -> void:
		if move == _config.colossus_stomp and at[0].distance_to(_horde._pos[_guardian()]) < 1.0 and is_equal_approx(seconds, _config.colossus_warning):
			marked.append(size))
	attacks.attack_landed.connect(func(_attack: int, _elite: int, _move: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, hit: bool) -> void: landed.append(hit))
	for n: int in 600:
		if not marked.is_empty():
			break
		await _put(_horde._pos[_guardian()] + way.orthogonal() * 4.0)
	await _put(_horde._pos[_guardian()] + way.orthogonal() * 14.0)
	await _until(func() -> bool: return not landed.is_empty())
	_check("pesta attorno a sé: si vede prima, e chi esce non la prende", marked == [_config.colossus_stomp.radius] and landed == [false], "%s, %s" % [marked, landed])
	# Il pestone non guarda chi ha sotto.
	i = _guardian()
	var beaten: int = _horde._defeated_total
	var around: Array[int] = []
	for n: int in _horde._count:
		if around.size() < 10 and _horde._hp[n] > 0.0 and _horde._elite_id[n] < 0:
			_horde._pos[n] = _horde._pos[i] + Vector2.from_angle(around.size()) * 4.0
			_horde._lift_left[n] = 0.0
			around.append(n)
	var hurt: float = _horde._hp[i]
	var spot: PackedVector2Array = PackedVector2Array([_horde._pos[i]])
	var out: int = 0
	for n: int in _horde._count:
		out += 1 if _horde._hp[n] > 0.0 and _horde._elite_id[n] < 0 and _horde._pos[n].distance_to(spot[0]) > _config.colossus_stomp.radius else 0
	_horde.on_elite_attack_landed(0, _horde._elite_id[i], _config.colossus_stomp, TechniqueData.Shape.CIRCLE, spot, spot, _config.colossus_stomp.radius, Color.WHITE, false)
	var crushed: int = around.filter(func(n: int) -> bool: return _horde._hp[n] <= 0.0 or _horde._lift_left[n] > 0.0).size()
	_check("schiaccia i nemici che ha attorno, non sé stesso, e si legge", crushed == 10 and _horde._hp[i] == hurt and _heard.has("Ha schiacciato i suoi!"), "%d, %.0f" % [crushed, hurt - _horde._hp[i]])
	await _frames(3)
	_check("e chi cade conta come battuto", _horde._defeated_total > beaten, "%d" % (_horde._defeated_total - beaten))
	# In Squilibrio si ferma.
	i = _guardian()
	_horde._stagger[i] = _config.colossus_stagger - 1
	_horde._apply_damage(i, 1.0, _horde._kind_weak_bits[_horde._type[i]], true, 1.0, true)
	from = _horde._pos[i]
	var left: float = show.left
	await _frames(60)
	_check("al quarto colpo a segno va in Squilibrio e si ferma", _horde._state[i] == Horde.STATE_DOWNED and from.distance_to(_horde._pos[i]) < 0.2 and left - show.left < 0.2, "%.2f" % from.distance_to(_horde._pos[i]))
	_wound(kind.max_hp * _config.colossus_life * 0.4)
	await _frames(3)
	var life: float = show.life
	_check("si legge quanta vita ha", life > 0.4 and life < 0.65 and _event_hud.lines()[0] == "Mettilo a terra! Vita %d%%" % ceili(life * 100.0), _event_hud.lines()[0])
	_check("e cosa si rischia", _event_hud.lines()[-1] == "Se lo lasci: %s ricade, con 300 nemici" % show.home.after(""), _event_hud.lines()[-1])
	# Lontano continua; arriva.
	await _put(_config.start)
	await _frames(60)
	_check("lontano marcia ancora, con la vita che aveva", _guardian() < 0 and absf(show.life - life) < 0.02 and show.at != show.from, "%.2f" % show.life)
	_prizes._states[target] = ZonesPrizes.State.TAKEN
	var ended: Array[bool] = []
	_events.event_finished.connect(func(_event: ZonesEventData, won: bool) -> void: ended.append(won))
	show.at = show.to - way * 5.0
	await _until(func() -> bool: return not ended.is_empty())
	await _frames(3)
	place = _config.strongholds[target]
	_check("arrivato, la roccaforte ricade con 300 nemici", ended == [false] and not _war.is_free(target) and _war.army(target) == 300 and _heard.has("Il Colosso è in marcia") and _hud.news() == "%s è ricaduta!" % place.display_name, _hud.news())
	_check("tutti lo sanno: tana, duello, luoghi, eventi, mappa", _gate._freed == freed and _lair._freed == 1 and _events._freed.size() == 1 and _hud._freed[target] == 0 and _map.state().freed[target] == 0 and _errands._freed == 1 and _moor._freeing[target] == 2 and not _tricks._sites.any(func(site: ZonesTricks.Site) -> bool: return site.index == target and site.freed), "%d, %d" % [_gate._freed, _lair._freed])
	_check("lui non esce a caccia", not _events._holding.has(target) and _guard._states[target] == ZonesGuard.State.HOLDING, "")
	# Riprenderla: i trecento, poi lui con la vita che gli era rimasta.
	await _put(place.center)
	await _frames(20)
	_war.debug_set_army(target, 100)
	await _frames(5)
	var early: bool = _guard._states[target] == ZonesGuard.State.HOLDING
	_war.debug_set_army(target, 60)
	await _frames(int(_config.guardian_seconds * 60.0) + 40)
	i = _guardian()
	kind = _colossus()
	_check("battuti i suoi esce lui, con la vita che gli restava", early and i >= 0 and kind.sprite_size >= 6.0 and absf(_horde._hp[i] / (300.0 * _config.colossus_life) - life) < 0.05 and kind.elite_techniques.size() > 1, "%.2f" % (_horde._hp[i] / (300.0 * _config.colossus_life) if i >= 0 else -1.0))
	_wound(50000.0)
	await _frames(20)
	_check("battuto, è di nuovo libera e il premio resta preso", _war.is_free(target) and _gate._freed == freed + 1 and _lair._freed == 2, "")
	# Il patto: direttamente allo stadio 3.
	await _until(func() -> bool: return not _pact._bodies.is_empty())
	await _put(_pact._bodies.values()[0] + Vector2(1.0, 0.0))
	await _until(func() -> bool: return _pact._prompt_id >= 0)
	await _key(KEY_E)
	await _frames(25)
	_pact_screen._pick(0)
	await _frames(3)
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(0)
	var slot: int = _pact._slot
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _until(func() -> bool: return _evolution._current == slot)
	await _frames(3)
	var line: MonsterData = _squad.monsters[slot]
	var passive: PassiveData = _squad._passives[slot]
	var texts: PackedStringArray = _evolution_screen.shown_cards()
	_check("col patto evolve subito, dallo stadio 1 al 3", line == event.line.monster and _evolution._current_to == 2 and _evolution_screen.shown_page() == "strada" and texts.size() == 4, str(texts))
	_check("la schermata conta tutte e due le evoluzioni", str(_evolution_screen.info_rows()).contains(_evolution_screen.stats_config.evolution_text(2)) and _evolution_screen._new_signatures().size() == line.stage_signature_moves(1).size() + line.stage_signature_moves(2).size(), str(_evolution_screen.info_rows()))
	await _frames(30)
	await _key(KEY_1)
	await _frames(3)
	await _finish_evolution()
	var missing: int = 0
	for stage: int in 3:
		for move: TechniqueData in line.stage_signature_moves(stage):
			missing += 0 if (_moves._moves[slot] as Array).has(move) else 1
	_check("è allo stadio 3, con la passiva con cui è entrato e le sue firme", _squad_stage(slot) == 2 and line.passives.has(passive) and _squad._passives[slot] == passive and missing == 0, "%d, mancano %d firme" % [_squad_stage(slot), missing])
	_check("il premio non si è riacceso", _prizes.state_of(target) == ZonesPrizes.State.TAKEN, "")
	# Battuto per strada.
	await _until(func() -> bool: return _time.sim_speed == 1.0)
	ended.clear()
	show = await _march_on(target)
	await _end_calling()
	await _put(show.at + show.from.direction_to(show.to) * 20.0)
	await _until(func() -> bool: return _guardian() >= 0)
	_wound(50000.0)
	await _frames(5)
	_check("a terra per strada: la roccaforte è salva e la scorta scappa", ended == [true] and _war.is_free(target) and _war._host == null and _heard.has("Il Colosso è a terra!") and _events._grown.values().has(2), str(ended))


# 77: la marcia e la mappa; 78: la battaglia, di lato; 79: chi resta attacca.
func _war_shots() -> void:
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.WAR)
	var show: ZonesEvents.Show = _events.current()
	var beside: Vector2 = _war._rivals[0].front.orthogonal()
	if beside.dot(_config.start - show.at) < 0.0:
		beside = -beside
	if _part == 77:
		await _frames(240)
		await _still("guerra_1_annuncio")
		await _key(KEY_M)
		await _frames(20)
		await _still("guerra_2_mappa")
		return
	await _put(show.at + beside * 40.0)
	await _frames(int(show.left * 60.0) + 10)
	await _put(show.at + beside * 23.0)
	_look(-beside)
	if _part == 78:
		await _frames(200)
		await _still("guerra_3_battaglia")
		await _frames(25)
		await _still("guerra_4_battaglia")
		await _fell_of(_war._rivals[1].band, 8)
		await _put(show.at - _war._rivals[1].front * 15.0 + beside * 4.0)
		_look(_war._rivals[1].front)
		await _frames(90)
		await _still("guerra_4_aiuti")
		await _put(show.at + beside * 14.0)
		_look(-beside)
		await _frames(60)
		await _still("guerra_4_da_lato")
		await _frames(1500)
		await _still("guerra_5_dopo")
		return
	show.left = 0.01
	await _frames(20)
	await _still("guerra_6_allo_stremo")
	await _put(show.at + beside * 12.0)
	await _frames(70)
	await _still("guerra_7_attaccano")


# 74: gli eserciti escono, e il guardiano da solo; 75: la mappa; 76: le file davanti alla tana.
func _muster_shots() -> void:
	var place: StrongholdData = _config.strongholds[0]
	if _part == 74:
		await _put(place.center + Vector2(0.0, 6.0))
		_look(place.center.direction_to(_config.lair))
		await _frames(120)
		await _start_event(ZonesEventData.Kind.MUSTER)
		await _frames(150)
		await _still("schieramento_1_annuncio")
		await _end_calling()
		await _frames(40)
		await _still("schieramento_2_escono")
		await _frames(int(_config.guardian_seconds * 60.0) + 260)
		await _still("schieramento_3_da_solo")
		return
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.MUSTER)
	await _end_calling()
	await _frames(int(_config.muster_seconds * 60.0) + 60)
	if _part == 75:
		await _key(KEY_M)
		await _frames(20)
		await _still("schieramento_4_mappa")
		return
	var way: Vector2 = _config.lair.direction_to(_config.start)
	await _put(_config.lair + way * 85.0)
	await _frames(60)
	await _put(_config.lair + way * (_config.lair_radius + _config.muster_ring.y + 11.0))
	_look(-way)
	await _frames(40)
	await _still("schieramento_5_file")
	await _put(_config.lair + way * (_config.lair_radius + _config.muster_ring.y + 6.0))
	await _frames(100)
	await _still("schieramento_6_attacco")


# 71: il Colosso annunciato, sulla mappa, in marcia e quando pesta; 72: la roccaforte ricaduta; 73: il
# salto allo stadio 3.
func _colossus_shots() -> void:
	var show: ZonesEvents.Show = await _march_on(0)
	_look(_at().direction_to(show.at))
	if _part == 71:
		await _frames(170)
		await _still("colosso_1_annuncio")
		await _key(KEY_M)
		await _frames(20)
		await _still("colosso_2_mappa")
		await _key(KEY_M)
	await _end_calling()
	var way: Vector2 = show.from.direction_to(show.to)
	await _put(show.at + way * 14.0)
	_look(-way)
	await _until(func() -> bool: return _guardian() >= 0)
	if _part == 71:
		_wound(600.0)
		await _frames(60)
		await _still("colosso_3_marcia")
		var marked: Array = []
		($Main/EliteAttacks as EliteAttacks).attack_telegraphed.connect(func(_attack: int, _elite: int, _move: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _seconds: float) -> void: marked.append(1))
		for n: int in 600:
			if not marked.is_empty():
				break
			await _put(_horde._pos[_guardian()] + way * 5.0)
		await _frames(40)
		await _still("colosso_4_pesta")
	elif _part == 72:
		await _put(_config.strongholds[0].center + Vector2(0.0, 30.0))
		_look(Vector2.UP)
		show.at = show.to - way * 0.5
		await _frames(100)
		await _still("colosso_5_ricaduta")
		await _put(_config.strongholds[0].center)
		_war.debug_set_army(0, 60)
		await _frames(int(_config.guardian_seconds * 60.0) + 90)
		await _still("colosso_6_padrone")
	else:
		_wound(50000.0)
		await _frames(20)
		await _until(func() -> bool: return not _pact._bodies.is_empty())
		await _put(_pact._bodies.values()[0] + Vector2(1.0, 0.0))
		await _until(func() -> bool: return _pact._prompt_id >= 0)
		await _still("colosso_7_a_terra")
		await _key(KEY_E)
		await _frames(30)
		_pact_screen._pick(0)
		await _frames(5)
		if _pact._step == PactSystem.Step.MOVES:
			_pact.on_moves_picked(_pact_screen.picked_moves())
		await _until(func() -> bool: return _evolution._current >= 0)
		await _frames(60)
		await _still("colosso_8_stadio_3")


# 68: la creatura rara annunciata, sulla mappa e mentre corre; 69: le tre passive; 70: la
# sua evoluzione.
func _rare_shots() -> void:
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.RARE)
	var show: ZonesEvents.Show = _events.current()
	_look(_at().direction_to(show.at))
	if _part == 68:
		await _frames(170)
		await _still("rara_1_annuncio")
		await _key(KEY_M)
		await _frames(20)
		await _still("rara_2_mappa")
		await _key(KEY_M)
	await _end_calling()
	var way: Vector2 = show.from.direction_to(show.to)
	await _put(show.at + way * 40.0 + way.orthogonal() * 5.0)
	_look(-way)
	await _until(func() -> bool: return _guardian() >= 0 and _horde._pos[_guardian()].distance_to(_at()) < 9.0)
	if _part == 68:
		_wound(80.0)
		await _frames(45)
		await _still("rara_3_corre")
		return
	_wound(5000.0)
	await _frames(20)
	await _until(func() -> bool: return not _pact._bodies.is_empty())
	await _put(_pact._bodies.values()[0] + Vector2(1.0, 0.0))
	await _until(func() -> bool: return _pact._prompt_id >= 0)
	await _key(KEY_E)
	await _frames(30)
	_pact_screen._pick(0)
	await _frames(60)
	if _part == 69:
		await _still("rara_4_passive")
	await _key(KEY_3)
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(0)
	var slot: int = _pact._slot
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _until(func() -> bool: return _time.sim_speed == 1.0)
	_evolution._pending.append([slot, "prova", true])
	await _until(func() -> bool: return _evolution._current == slot)
	await _frames(70)
	if _part == 70:
		await _still("rara_5_strada")


# 65: la nebbia che sale, e scesa davanti a una roccaforte; 66: dentro, col guardiano; 67:
# un'imboscata, il Focus e la mappa.
func _fog_shots() -> void:
	var place: StrongholdData = _config.strongholds[0]
	var way: Vector2 = place.center.direction_to(_config.start)
	if _part < 67:
		await _put(place.center + place.rim(way.angle()) + way * (8.0 if _part == 65 else -6.0))
		_look(-way)
	else:
		await _put(_config.start)
	await _start_event(ZonesEventData.Kind.FOG)
	if _part == 65:
		_events.current().left = 4.0
		await _frames(100)
		await _still("nebbia_1_sale")
	await _end_calling()
	await _frames(170)
	if _part == 65:
		await _still("nebbia_2_scesa")
	elif _part == 66:
		await _frames(200)
		await _still("nebbia_3_dentro")
		await _put(place.center + way * 4.0)
		await _frames(int(_config.guardian_seconds * 60.0) + 40)
		await _still("nebbia_4_guardiano")
	else:
		_war._ambush_left = 0.0
		await _frames(45)
		await _still("nebbia_5_imboscata")
		await _key(KEY_SPACE)
		await _frames(50)
		await _still("nebbia_6_focus")


# 61: il temporale che arriva, da fuori e da dentro; 62: un fulmine; 63: Parafulmine; 64: mappa e
# evento.
func _storm_shots() -> void:
	var place: StrongholdData = _config.strongholds[0]
	await _put(place.center + place.rim((_config.start - place.center).angle()) * 0.7)
	_look(_at().direction_to(place.center))
	if _part == 61:
		_storm.debug_place(_at() + _at().direction_to(place.center) * 67.0)
		await _frames(120)
		await _still("temporale_1_arriva")
		_storm.debug_place(place.center)
		_storm._next = 100.0
		await _frames(200)
		await _still("temporale_2_sotto")
	elif _part == 62:
		_storm.debug_place(place.center)
		await _frames(100)
		_storm._next = 0.0
		await _until(func() -> bool: return not _storm.bolts().is_empty())
		_storm._next = 100.0
		_storm.bolts()[0].at = _at() + _at().direction_to(place.center) * -1.5
		_horde.on_band_wanted(75, _storm.bolts()[0].at, _crowd(24, 6.0), null, 0.0, 0.0)
		_horde.on_band_ordered(75, false)
		await _frames(70)
		await _still("temporale_3_segno")
		await _until(func() -> bool: return _storm.bolts().is_empty())
		for n: int in 4:
			await _frames(3)
			await _still("temporale_4_fulmine_%d" % n)
		await _frames(30)
		await _still("temporale_5_dopo")
	elif _part == 63:
		_take(RelicData.Kind.ROD) if _relics.config != null and not _config.relics.is_empty() else _storm.on_relics_changed([load("res://data/zones_spike/relic_rod.tres")] as Array[RelicData])
		_storm.debug_place(_at() + Vector2(220.0, 0.0))
		await _frames(150)
		_storm.debug_try_luck()
		await _until(func() -> bool: return not _storm.bolts().is_empty())
		await _frames(40)
		await _still("temporale_6_parafulmine_segno")
		await _until(func() -> bool: return _storm.bolts().is_empty())
		await _frames(6)
		await _still("temporale_7_parafulmine")
	else:
		await _put(_config.start)
		await _start_event(ZonesEventData.Kind.STORM)
		_look(_at().direction_to(_events.current().at))
		await _frames(120)
		await _still("temporale_8_evento")
		await _key(KEY_M)
		await _frames(20)
		await _still("temporale_9_mappa")


# Quanti nemici comuni in campo sono ancora allo stadio 1.
func _small() -> int:
	var count: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0 and _horde._state[i] == Horde.STATE_NORMAL and _horde.enemy_types[_horde._type[i]].stage < 2:
			count += 1
	return count


# Ne cadono, uno alla volta, finché l'evento ne conta tanti.
func _until_fallen(wanted: int) -> void:
	for n: int in 600:
		if _events.current() == null or _events.current().count >= wanted:
			return
		for i: int in _horde._count:
			if _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0:
				_wound_one(i)
				break
		await _frames(2)


# Foto 56-60: una per evento.
func _more_event_shots() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	await _put(_config.start)
	if _part == 56:
		_take(RelicData.Kind.HOURGLASS)
		_take(RelicData.Kind.SADDLE)
		await _start_event(ZonesEventData.Kind.TRADER)
		var at: Vector2 = _events.current().at
		await _put(at + Vector2(1.0, 3.0))
		_look(Vector2.UP)
		await _frames(60)
		await _still("eventi2_1_viandante")
		await _key(KEY_E)
		await _frames(60)
		await _still("eventi2_2_quale_dai")
		for one: RelicData in _config.relics.slice(5, 9):
			_relics.owned.append(one)
		_relic_screen.on_trade_offered(_relics.owned)
		await _frames(60)
		await _still("eventi2_3_tanti")
	elif _part == 57:
		await _start_event(ZonesEventData.Kind.GUSHER)
		var at: Vector2 = _events.current().at
		await _put(at + Vector2(0.0, 22.0))
		_look(Vector2.UP)
		await _frames(60)
		await _still("eventi2_4_filone")
		await _put(at + Vector2(0.0, 12.0))
		await _frames(10)
		_events.current().left = 16.0
		await _frames(30)
		await _still("eventi2_5_filone_basso")
	elif _part == 58:
		_take(RelicData.Kind.HOURGLASS)
		_take(RelicData.Kind.SADDLE)
		await _start_event(ZonesEventData.Kind.THIEVES)
		_look(_at().direction_to(_config.lair))
		await _end_calling()
		await _frames(80)
		await _still("eventi2_6_ladri")
		await _until(func() -> bool: return _events.current().robbed)
		await _frames(70)
		await _still("eventi2_7_scappano")
		await _key(KEY_M)
		await _frames(20)
		await _still("eventi2_8_mappa")
	elif _part == 59:
		await _start_event(ZonesEventData.Kind.ASSAULT)
		_look(_at().direction_to(_events.current().at))
		await _frames(20)
		await _still("eventi2_9_assalto_chiama")
		await _end_calling()
		await _frames(260)
		await _still("eventi2_10_assalto")
		await _put(_events.current().at + _at().direction_to(_config.strongholds[_events._target].center) * 58.0)
		await _frames(30)
		await _still("eventi2_11_cerchio")
	else:
		var place: StrongholdData = _config.strongholds[0]
		await _put(place.center + place.rim((_config.start - place.center).angle()) * 0.6)
		_look(_at().direction_to(place.center))
		await _start_event(ZonesEventData.Kind.MOON)
		await _end_calling()
		await _frames(140)
		await _still("eventi2_12_luna")


func _events_charge_checks() -> void:
	_disarm()
	var told: PackedStringArray = PackedStringArray()
	_events.told.connect(func(what: String, _more: String, _color: Color) -> void: told.append(what))
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHARGE)
	_check("senza branchi sono 300, e ne bastano 180", _events.current().size == 300 and _events.current().goal == 180 and _events.current().left > 74.0, "")
	_check("il campo è il più vicino, ma non addosso", _events.current().at.distance_to(_at()) > _config.plain_radius, "%.0f" % _events.current().at.distance_to(_at()))
	var armies: PackedInt32Array = _war._armies.duplicate()
	_events.current().left = 0.01
	await _frames(5)
	var grown: int = 0
	for k: int in armies.size():
		grown += _war.army(k) - armies[k]
	_check("ignorata, un esercito cresce di 150", grown == 150 and _war._host == null, str(grown))
	# Col branco.
	for k: int in _config.errands.size():
		if _config.errands[k].kind == ZonesErrandData.Kind.PACK:
			_pack.on_pack_freed(k)
	await _frames(20)
	await _start_event(ZonesEventData.Kind.CHARGE)
	_check("coi branchi salvi sono 500, e ne servono 300", _pack.fighting() == 18 and _events.current().size == 500 and _events.current().goal == 300, str(_pack.fighting()))
	_check("si legge dove andare e cosa dà", _event_hud.lines()[0].begins_with("Raggiungi il campo a ") and _event_hud.lines()[1] == "Premio: gli eserciti rimasti si dimezzano", str(_event_hud.lines()))
	var at: Vector2 = _events.current().at
	await _put(at + Vector2(48.0, 0.0))
	await _frames(20)
	_check("aspettano schierati nel campo", _host_alive() == 150 and _events.phase() == ZonesEvents.Phase.CALLING, str(_host_alive()))
	armies = _war._armies.duplicate()
	await _put(at + Vector2(33.0, 0.0))
	await _frames(5)
	_check("entrati parte la carica, in sella e a slancio pieno", _events.phase() == ZonesEvents.Phase.RUNNING and _ride.mounted() >= 0 and _ride.momentum() == 1.0 and told.has("CARICA!"), "")
	await _frames(60)
	_check("la camera si allontana", _rig._pull > 1.6, "%.2f" % _rig._pull)
	_check("fuori dal campo non c'è nessun altro", _living() - _host_alive() == 0, "%d" % (_living() - _host_alive()))
	var ridden: int = _ride.mounted()
	await _key([KEY_1, KEY_2, KEY_3, KEY_4][ridden])
	_check("non si scende", _ride.mounted() == ridden, "")
	Input.action_press(&"move_up")
	_look(Vector2.LEFT)
	await _frames(20)
	_look(Vector2.RIGHT)
	await _frames(6)
	_check("girarsi non toglie lo slancio", _ride.momentum() == 1.0, "")
	await _frames(200)
	_check("dal campo non si esce", _at().distance_to(at) <= _config.plain_radius + 0.1, "%.1f" % _at().distance_to(at))
	_check("ne sono già caduti tanti", _events.current().count > 20, str(_events.current().count))
	var wedge: Array = Array(_pack._pos).map(func(spot: Vector2) -> float: return spot.distance_to(_at()))
	_check("il branco corre attorno al domatore", wedge.max() < 26.0, "%.0f" % wedge.max())
	_check("il danno dei corrotti è un quarto", _hurts_less(), "")
	_time._show_left = 0.0
	_check("le schermate aspettano", _time._scene, "")
	# Avanti e indietro come farebbe chi gioca, fino alla fine.
	var ran: Vector2i = await _gallop(at)
	var fallen: int = ran.x
	var most: int = ran.y
	_check("mai più di 300 vivi insieme", most <= 300 and most >= 100, str(most))
	_check("in un minuto 300 si fanno", told.has("Sfondati!") and told.has("Fronte sfondato!"), "%d, %s" % [fallen, str(told)])
	var halved: bool = true
	for k: int in armies.size():
		halved = halved and _war.army(k) == ceili(armies[k] * 0.5)
	_check("gli eserciti rimasti si dimezzano", halved, "%s e %s" % [armies, _war._armies])
	await _frames(30)
	_check("finita: si esce dal campo, si scende, lo slancio è quello di sempre", _tamer._fence_radius == INF and not _ride._charging and not _war._charging and not _horde._charging, "")
	await _frames(90)
	_check("e le schermate possono aprirsi", not _time._scene, "")
	await _key([KEY_1, KEY_2, KEY_3, KEY_4][ridden])
	# Tutte libere: il premio è il gigante ferito.
	for k: int in armies.size():
		_war._freed[k] = 1
		_war.debug_set_army(k, 0)
	await _put(_config.start)
	await _start_event(ZonesEventData.Kind.CHARGE)
	_check("con tutte libere il premio cambia", _event_hud.lines()[1] == "Premio: il gigante parte ferito: 3 tacche su 10" and _event_hud.lines()[2] == "Se lo lasci: niente", str(_event_hud.lines()))
	await _put(_events.current().at + Vector2(33.0, 0.0))
	await _frames(5)
	_events.current().count = _events.current().goal
	_events.current().left = 0.01
	await _frames(5)
	_check("riuscita, il gigante parte con tre tacche", _giant.hits == 3, str(_giant.hits))
	_giant.on_wounded(20)
	_check("ma cade solo combattendo", _giant.hits == 9, str(_giant.hits))
	_giant.hits = 3
	await _start_event(ZonesEventData.Kind.CHARGE)
	await _put(_events.current().at + Vector2(33.0, 0.0))
	await _frames(5)
	_events.on_arena_entered(-1)
	await _frames(5)
	_check("scesi nella tana la carica si ferma, senza premi", _giant.hits == 3 and _events.phase() == ZonesEvents.Phase.IDLE and not _ride._charging and not _time._scene_held, "")


# Fino alla fine della carica verso i più fitti: quanti ne cadono, e quanti vivi al massimo.
func _gallop(at: Vector2) -> Vector2i:
	var most: int = 0
	var fallen: int = 0
	var frames: int = 0
	var goal: Vector2 = at
	Input.action_press(&"move_up")
	while _events.phase() == ZonesEvents.Phase.RUNNING and frames < 4000:
		if frames % 60 == 0 or _at().distance_to(goal) < 2.0:
			goal = _thickest(at)
		_look(_at().direction_to(goal))
		await _frames(6)
		frames += 6
		most = maxi(most, _living())
		if _events.current() != null:
			fallen = _events.current().count
			if frames % 600 == 0:
				print("     %.0f s: %d caduti, %d in campo" % [_events.current().left, fallen, _host_alive()])
	Input.action_release(&"move_up")
	return Vector2i(fallen, most)


# Una misura, non un controllo: quanti ne cadono in un minuto. --packs=N quanti branchi
# salvi; --me= e --pack= quanto è largo il travolgimento del domatore e del branco.
func _rush_checks() -> void:
	_disarm()
	var packs: int = roundi(_option("--packs=", 3.0))
	_config.charge_trample = _option("--me=", _config.charge_trample)
	_config.charge_pack_trample = _option("--pack=", _config.charge_pack_trample)
	for k: int in _config.errands.size():
		if _config.errands[k].kind == ZonesErrandData.Kind.PACK and packs > 0:
			_pack.on_pack_freed(k)
			packs -= 1
	await _put(_config.start)
	await _frames(20)
	await _start_event(ZonesEventData.Kind.CHARGE)
	var at: Vector2 = _events.current().at
	await _put(at + Vector2(48.0, 0.0))
	await _frames(20)
	await _put(at + Vector2(33.0, 0.0))
	await _frames(5)
	var ran: Vector2i = await _gallop(at)
	print("     CARICA: %d caduti, %d vivi al massimo" % [ran.x, ran.y])


func _option(named: String, usual: float) -> float:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(named):
			return argument.trim_prefix(named).to_float()
	return usual


# Dove ce ne sono di più: il punto più affollato fra alcuni a caso nel campo.
func _thickest(at: Vector2) -> Vector2:
	var best: Vector2 = at
	var most: int = -1
	for n: int in 12:
		var spot: Vector2 = at + Vector2.from_angle(TAU * n / 12.0) * (14.0 if n % 2 == 0 else 28.0)
		var near: int = 0
		for i: int in _horde._count:
			near += 1 if _horde._hp[i] > 0.0 and _horde._pos[i].distance_to(spot) < 9.0 else 0
		if spot.distance_to(_at()) > 8.0 and near > most:
			most = near
			best = spot
	return best


func _hurts_less() -> bool:
	for i: int in _horde._count:
		if _horde._band[i] == _war._host.band and _horde._hp[i] > 0.0 and absf(_horde._attack_damage[i] - _horde.enemy_types[_horde._type[i]].attack_damage * _config.charge_hurt) > 0.01:
			return false
	return true


# --- Gli ostacoli -----------------------------------------------------------------------

func _obstacles_checks() -> void:
	_disarm()
	_obstacle_draw_checks()
	await _obstacle_rule_checks()
	await _obstacle_ground_checks()
	await _obstacle_reserve_checks()


func _obstacle_draw_checks() -> void:
	var near: float = INF
	var steep: float = 0.0
	for place: StrongholdData in _config.places:
		for spot: Vector2 in place.obstacle_spots:
			near = minf(near, spot.distance_to(place.prize_spot))
			near = minf(near, -place.depth(place.center + spot) + 1.0)
			for gate: Vector2 in place.gates:
				near = minf(near, spot.distance_to(gate))
			for part: Vector2 in place.trick.spots:
				near = minf(near, spot.distance_to(part))
			steep = maxf(steep, absf(_tamer.terrain.height_at(place.center + spot) - _tamer.terrain.height_at(place.center + spot + Vector2(2.0, 0.0))))
	_check("ogni luogo ha un posto per tipo, dentro, lontano da premio, cosa speciale e arrivi", _config.places.all(func(place: StrongholdData) -> bool: return place.obstacle_spots.size() == 2) and near >= 2.4, "%.1f" % near)
	var all: PackedInt32Array = _draw.only_places
	_draw.only_places = PackedInt32Array()
	var wrong: int = 0
	var fair: int = 0
	var uneven: int = 0
	var easy: int = 0
	for n: int in 80:
		var code: String = "OST%03d" % n
		var squad: Array[MonsterData] = []
		for k: int in 3:
			squad.append(($Main/SquadSelect as SquadSelect).roster.monsters[(n * 3 + k * (1 + n % 2)) % 8])
		var drawn: ZonesConfig = _draw.draw(code, squad)
		var kinds: Array = drawn.strongholds.map(func(place: StrongholdData) -> int: return place.obstacle.kind)
		var amounts: Array = range(4).map(func(kind: int) -> int: return kinds.count(kind))
		uneven += 0 if amounts.min() == 1 and amounts.max() == 2 else 1
		var opens: Callable = func(place: StrongholdData) -> bool: return squad.any(place.obstacle.opens_to)
		if drawn.strongholds.any(opens) and not drawn.strongholds.slice(0, 2).any(opens):
			fair += 1
		easy += 1 if drawn.strongholds.all(opens) else 0
		# Quanti per tipo non dipendono dalla squadra.
		if _draw._obstacles(code, 5, []).count(_config.obstacle_kinds[0]) != kinds.count(0):
			wrong += 1
	_draw.only_places = all
	_check("cinque ostacoli: tutti e quattro i tipi, e uno doppio", uneven == 0, str(uneven))
	_check("con tre mostri ce n'è sempre almeno uno che non si sa rompere", easy == 0, str(easy))
	_check("se la squadra ne sa rompere uno, è fra le due roccaforti più vicine", fair == 0, str(fair))
	_check("quanti per tipo lo dice solo il codice", wrong == 0, str(wrong))
	var kinds_now: Array = _config.strongholds.map(func(place: StrongholdData) -> int: return place.obstacle.kind)
	var again: Array = _draw.draw(_config.code, _squad.monsters).strongholds.map(func(place: StrongholdData) -> int: return place.obstacle.kind)
	_check("stesso codice e stessa squadra, stessi ostacoli", kinds_now == again, str(kinds_now))


# Un mostro con quell'elemento (0 o 1) dell'ostacolo.
func _opener(obstacle: ZonesObstacleData, element: int) -> MonsterData:
	for monster: MonsterData in ($Main/SquadSelect as SquadSelect).roster.monsters:
		if monster.primary_type == obstacle.elements[element]:
			return monster
	return null


# Come se la squadra fosse fatta di questi, ognuno con una mossa tonda.
func _pretend(team: Array[MonsterData]) -> TechniqueData:
	var move: TechniqueData = _hitter(true)
	var moves: Array[TechniqueData] = []
	for k: int in team.size():
		moves.append(move.duplicate())
	_obstacles.on_techniques_changed(moves, team, PackedInt32Array(range(team.size())))
	return moves[0]


func _obstacle_rule_checks() -> void:
	var told: PackedStringArray = PackedStringArray()
	_obstacles.told.connect(func(what: String, _more: String, _color: Color) -> void: told.append(what))
	var place: StrongholdData = _config.strongholds[0]
	var obstacle: ZonesObstacleData = place.obstacle
	var at: Vector2 = place.obstacle_at()
	await _put(place.center + (at - place.center) * 0.4)
	await _frames(60)
	var other: MonsterData = ($Main/SquadSelect as SquadSelect).roster.monsters.filter(func(monster: MonsterData) -> bool: return not obstacle.opens_to(monster))[0]
	var right: MonsterData = _opener(obstacle, 0)
	var pair: MonsterData = _opener(obstacle, 1)
	_pretend([right, pair, other])
	var moves: Array[TechniqueData] = _obstacles._techniques
	_check("la squadra ha tutti e due gli elementi: si vedono accesi", _obstacles.keys_of(0) == 3 and _obstacle_hud._keys[0] == 3)
	_time.shot_landed.emit(2, moves[2], at, at, at)
	_check("un mostro di un altro elemento non lo rompe", _obstacles.state_of(0) == ZonesObstacles.State.STANDING)
	_obstacle_hud.on_focus_changed(true)
	$Main/AimPreview.aim_moved.emit(2, at, at)
	_check("mirando, si legge chi ci vuole", obstacle.elements[0].display_name in _obstacle_hud.aim_line() and not _obstacle_hud._aim_good, _obstacle_hud.aim_line())
	$Main/AimPreview.aim_moved.emit(0, at, at)
	_check("col mostro giusto, cosa succede", _obstacle_hud._aim_good and obstacle.named in _obstacle_hud.aim_line(), _obstacle_hud.aim_line())
	$Main/AimPreview.aim_moved.emit(0, at + Vector2(30.0, 0.0), at)
	_check("mirando altrove non si legge niente", _obstacle_hud.aim_line() == "")
	_obstacle_hud.on_focus_changed(false)
	_time.shot_landed.emit(0, moves[0], at + Vector2(30.0, 0.0), at + Vector2(30.0, 0.0), at)
	_check("una mossa che non lo tocca non lo rompe", _obstacles.state_of(0) == ZonesObstacles.State.STANDING)
	var before: Dictionary[int, float] = _lives(0)
	var army: int = _war.army(0)
	_time.shot_landed.emit(0, moves[0], at, at, at)
	var weaker: bool = before.size() > 5
	for i: int in before:
		weaker = weaker and absf(_horde._hp[i] - before[i] * 0.75) < 0.01
	_check("il mostro giusto lo rompe", _obstacles.state_of(0) == ZonesObstacles.State.BROKEN and told.has(obstacle.fallen[0]), str(told))
	_check("chi è in campo perde il 25% della vita, subito", weaker, "%d nemici" % before.size())
	_check("l'esercito resta dello stesso numero", _war.army(0) == army, str(_war.army(0)))
	_horde.on_band_wanted(0, place.center, PackedVector2Array([Vector2(4.0, 4.0)]), place.element, 1.0, 0.0)
	var born: int = _horde._count - 1
	var kind: EnemyData = _horde.enemy_types[_horde._type[born]]
	_check("chi arriva dopo nasce senza quel 25%", absf(_horde._hp[born] - kind.max_hp * 0.75) < 0.6, "%.1f su %.1f" % [_horde._hp[born], kind.max_hp])
	# La coppia.
	var woken: Array = []
	_obstacles.pair_struck.connect(func(where: Vector2, radius: float, element: TypeData, attack: AttackInfo) -> void: woken.append([where, radius, element, attack.attack_type]))
	_time.shot_landed.emit(0, moves[0], at, at, at)
	_check("lo stesso elemento non fa altro", woken.is_empty())
	_time.shot_landed.emit(1, moves[1], at, at, at)
	_check("l'altro elemento, subito dopo, fa scattare la reazione della coppia", woken.size() == 1 and woken[0][2] == obstacle.elements[0] and woken[0][3] == obstacle.elements[1] and "%s!" % _obstacles._pair_of(obstacle).display_name in told, str(told))
	_time.shot_landed.emit(1, moves[1], at, at, at)
	_check("una volta sola", woken.size() == 1)
	await _frames(200)
	_check("l'onda è arrivata in tutta l'arena", _moor.changed_reach(0) > place.radius + at.distance_to(place.center) and _obstacle_view.look_of(0).x == 1.0, "%.0f, crollato %.2f" % [_moor.changed_reach(0), _obstacle_view.look_of(0).x])
	_check("si legge com'è cambiata", obstacle.grounds[0].display_name in _hud.tag_line(0), _hud.tag_line(0))
	await _frames(400)
	_obstacles._sites[1].state = ZonesObstacles.State.BROKEN
	_obstacles._sites[1].by = 0
	_obstacles._sites[1].pair_left = 0.0
	_time.shot_landed.emit(1, moves[1], _config.strongholds[1].obstacle_at(), _config.strongholds[1].obstacle_at(), at)
	_check("passato il tempo, la reazione non scatta più", woken.size() == 1)
	_obstacles._sites[1].state = ZonesObstacles.State.STANDING
	_obstacles._sites[1].by = -1


# La vita dei nemici normali di una banda.
func _lives(band: int) -> Dictionary[int, float]:
	var found: Dictionary[int, float] = {}
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0:
			found[i] = _horde._hp[i]
	return found


# Gli otto terreni, uno alla volta, su un gruppo fermo nella terza roccaforte.
func _obstacle_ground_checks() -> void:
	var place: StrongholdData = _config.strongholds[2]
	await _put(place.center + Vector2(-60.0, 40.0))
	for obstacle: ZonesObstacleData in _config.obstacle_kinds:
		for ground: ZonesGroundData in obstacle.grounds:
			_horde._grounds.clear()
			for i: int in _lives(2):
				_horde._hp[i] = 0.01
				_horde._pos[i] = place.center + Vector2(60.0, 0.0)
				_horde._band[i] = -1
			_horde.on_band_wanted(2, place.center, _crowd(12, 5.0), place.element, 1.0, 0.0)
			await _frames(2)
			var mine: Dictionary[int, float] = _lives(2)
			for i: int in mine:
				_horde._pos[i] = place.center + Vector2.from_angle(i) * 4.0
			_horde._grounds[2] = ground
			_horde._gazes[2] = _config.strongholds[2].obstacle_at().angle_to_point(place.center) + 0.3  # di lato: ne prende solo una parte
			_horde._tread_left = 0.0
			await _frames(3)
			var burning: int = 0
			var slowed: int = 0
			var hurt: int = 0
			var unbalanced: int = 0
			var weak: int = 0
			var seen: int = 0
			for i: int in mine:
				burning += 1 if _horde._status[i] & Horde.STATUS_BURN != 0 else 0
				slowed += 1 if _horde._slow_left[i] > 0.0 else 0
				unbalanced += 1 if _horde._status[i] & Horde.STATUS_UNBALANCED != 0 else 0
				weak += 1 if _horde._status[i] & Horde.STATUS_WEAKENED != 0 and is_equal_approx(_horde._weaken_factor[i], 1.0 - ground.weaken) else 0
				seen += 1 if absf(angle_difference(_config.strongholds[2].obstacle_at().angle_to_point(_horde._pos[i]), _horde._gazes[2])) < ground.gaze_width else 0
			if ground.shock_every > 0.0:
				var far: float = _config.strongholds[2].obstacle_at().distance_to(place.center)
				_horde.on_shock_moved(2, far - 1.5, far + 1.5)
				for i: int in mine:
					var gap: float = absf(_horde._pos[i].distance_to(_config.strongholds[2].obstacle_at()) - far)
					seen += 1 if gap < 1.5 and _horde._stun_left[i] > 0.0 else 0
					seen -= 100 if gap > 1.6 and _horde._stun_left[i] > 0.0 else 0
			await _frames(120)
			for i: int in _horde._count:
				hurt += 1 if _horde._band[i] == 2 and _horde._hp[i] < _horde.enemy_types[_horde._type[i]].max_hp else 0
			var good: bool = mine.size() >= 10
			match ground.pattern:
				ZonesGroundData.Pattern.EMBERS: good = good and burning == mine.size() and hurt > 0
				ZonesGroundData.Pattern.THORNS: good = good and slowed == mine.size() and hurt > 0
				ZonesGroundData.Pattern.RUBBLE: good = good and slowed == mine.size() and unbalanced == mine.size() and hurt == 0
				ZonesGroundData.Pattern.SHARDS: good = good and slowed == 0 and burning == 0
				ZonesGroundData.Pattern.WATER: good = good and slowed == 0 and weak == 0 and hurt > 0
				ZonesGroundData.Pattern.WIND: good = good and weak == mine.size() and slowed == 0 and hurt == 0
				ZonesGroundData.Pattern.CHARGED: good = good and seen > 0 and hurt > 0 and slowed == 0
				ZonesGroundData.Pattern.GAZE: good = good and seen > 0 and seen < mine.size() and absi(weak - seen) <= 1 and weak == slowed  # uno può essere sull'orlo
			_check("%s: %s" % [ground.display_name, ground.sentence.to_lower()], good, "%d: scottati %d, lenti %d, sbilanciati %d, deboli %d, presi %d, feriti %d" % [mine.size(), burning, slowed, unbalanced, weak, seen, hurt])
	_horde._grounds.clear()
	var hp: int = _tamer.hp
	var life: PackedFloat32Array = _health._life.duplicate()
	_horde._grounds[2] = _config.obstacle_kinds[1].grounds[1]
	await _put(place.center)
	hp = _tamer.hp
	for n: int in 60:
		_horde._attack_damage.fill(0.0)  # solo il terreno
		await _frames(1)
	_check("al domatore e ai mostri il terreno non fa niente", _tamer.hp == hp and _health._life == life)
	_horde._grounds.clear()
	await _moving_ground_checks()


# La scossa che riparte ogni tanto, lo sguardo che spazia, e la telecamera nell'aria pulita.
func _moving_ground_checks() -> void:
	var place: StrongholdData = _config.strongholds[2]
	var kept: ZonesObstacleData = place.obstacle
	var site: ZonesObstacles.Site = _obstacles._sites[2]
	var shocks: Array[Vector2] = []
	var gazes: Array[float] = []
	var views: Array[float] = []
	_obstacles.shock_moved.connect(func(_index: int, from: float, to: float) -> void: shocks.append(Vector2(from, to)))
	_obstacles.gaze_moved.connect(func(_index: int, angle: float) -> void: gazes.append(angle))
	_obstacles.view_opened.connect(func(multiplier: float) -> void: views.append(multiplier))
	place.obstacle = _config.obstacle_kinds[3]
	_obstacles.debug_break(2, 0)
	var starts: int = 0
	var gap: float = 0.0
	for n: int in 620:
		shocks.clear()
		await _frames(1)
		for step: Vector2 in shocks:
			starts += 1 if step.x == 0.0 else 0
			gap = maxf(gap, step.y - step.x)
	_check("la scossa parte ogni 5 secondi e non salta nessuno", starts == 2 and gap < 0.5 and gazes.is_empty(), "%d in 10 secondi, passo %.2f" % [starts, gap])
	site.state = ZonesObstacles.State.STANDING
	site.age = 0.0
	site.shock = 0.0
	_obstacles.debug_break(2, 1)
	await _frames(560)
	var mid: float = place.obstacle_at().angle_to_point(place.center)
	var sides: Array = gazes.map(func(angle: float) -> float: return angle_difference(mid, angle))
	_check("lo sguardo va e viene su tutta l'arena", sides.min() < -1.25 and sides.max() > 1.25, "da %.2f a %.2f" % [sides.min(), sides.max()])
	place.obstacle = _config.obstacle_kinds[2]
	site.state = ZonesObstacles.State.STANDING
	site.age = 0.0
	views.clear()
	_obstacles.debug_break(2, 1)
	await _put(place.center)
	await _frames(20)
	await _put(place.center + Vector2(60.0, 0.0))
	await _frames(20)
	_check("nell'aria pulita si guarda da più lontano, fuori come sempre", views == [_config.obstacle_kinds[2].grounds[1].view, 1.0] and _rig._opened == 1.0, str(views))
	_horde._grounds.clear()
	_horde._gazes.clear()
	place.obstacle = kept
	site.state = ZonesObstacles.State.STANDING
	site.by = -1
	site.pair_left = 0.0


# Chi sta in riserva: esce, rompe, torna. Chi è a terra no.
func _obstacle_reserve_checks() -> void:
	var place: StrongholdData = _config.strongholds[1]
	var obstacle: ZonesObstacleData = place.obstacle
	var at: Vector2 = place.obstacle_at()
	var other: MonsterData = ($Main/SquadSelect as SquadSelect).roster.monsters.filter(func(monster: MonsterData) -> bool: return not obstacle.opens_to(monster))[0]
	_pretend([other, other, other, _opener(obstacle, 1)])
	_obstacles.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
	await _put(at + Vector2(0.0, 4.0))
	await _frames(15)
	_check("senza nessuno in riserva E non compare", _obstacles.prompt() == "")
	_obstacles.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array([3]))
	_obstacles.on_monster_knocked_out(3)
	await _frames(15)
	_check("chi è a terra non può", _obstacles.prompt() == "" and _obstacles.keys_of(1) == 0)
	_obstacles.on_monster_revived(3, false)
	await _frames(15)
	_check("col mostro giusto in riserva si legge chi va", obstacle.named in _obstacles.prompt() and _obstacle_hud._prompt == _obstacles.prompt(), _obstacles.prompt())
	await _put(at + Vector2(0.0, 14.0))
	await _frames(15)
	_check("da lontano no", _obstacles.prompt() == "")
	await _put(at + Vector2(0.0, 4.0))
	await _frames(15)
	await _key(KEY_E)
	_check("E: esce dalla riserva e ci va", _obstacles.state_of(1) == ZonesObstacles.State.CALLED and _obstacle_view._helper.visible)
	await _frames(50)
	_check("arriva e lo rompe", _obstacles.state_of(1) == ZonesObstacles.State.BROKEN and _horde._grounds.get(1) == obstacle.grounds[1])
	await _frames(60)
	_check("poi torna, e la riserva è come prima", not _obstacle_view._helper.visible and _obstacles._reserve == PackedInt32Array([3]))
	# Il patto dice quanti ne restano.
	var said: Dictionary = {}
	_obstacles.keys_changed.connect(func(notes: Dictionary[TypeData, String]) -> void: said.merge(notes, true), CONNECT_ONE_SHOT)
	_obstacles._tell_states()
	var left: int = _config.strongholds.filter(func(one: StrongholdData) -> bool: return one.obstacle == _config.strongholds[2].obstacle and _obstacles.state_of(_config.strongholds.find(one)) == ZonesObstacles.State.STANDING).size()
	_check("il patto sa quanti ne restano", said.size() == 2 and ("%d sulla mappa" % left) in String(said.values()[0]) and ($Main/PactScreen as PactScreen)._keys.size() == 2, str(said.values()))
	_war.stronghold_freed.emit(1)
	await _frames(5)
	_check("libera la roccaforte, la terra torna sana", _obstacles.state_of(1) == ZonesObstacles.State.GONE and not _horde._grounds.has(1) and _hud.tag_line(1) == "")
	await _put(_config.strongholds[2].center + Vector2(0.0, 5.0))
	_war.stronghold_freed.emit(2)
	await _frames(120)
	_check("libera senza romperlo, l'ostacolo sparisce", _obstacles.state_of(2) == ZonesObstacles.State.GONE and _obstacle_view.look_of(2).z == 0.0)


# 50-52: rovi alla Fonte o dove capita coi luoghi di prima; 53-55 coi nuovi. Prima, dopo coi due elementi.
# 50-55 Rovi e Rupe (C8), 84-89 Palude e Occhio (D8).
func _shot_kind() -> int:
	return (_part - 50) % 2 if _part < 84 else 2 + ((_part - 84) / 2 if _part < 88 else _part - 88)


func _obstacle_shots() -> void:
	_disarm()
	var k: int = 2
	var place: StrongholdData = _config.strongholds[k]
	var at: Vector2 = place.obstacle_at()
	var way: Vector2 = place.center.direction_to(at)
	RenderingServer.render_loop_enabled = false
	await _put(at - way * 8.5)
	_look(way)
	await _frames(150)
	if _part in [54, 55, 88, 89]:
		# La schermata del Focus e la mappa grande.
		await _key(KEY_M)
		await _frames(20)
		await _still("ostacolo_%d_mappa" % _part)
		await _key(KEY_M)
		await _put(at - way * 5.0)
		_obstacles.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array([0]))
		_pretend([_opener(place.obstacle, 0), _opener(place.obstacle, 1)])
		await _frames(20)
		await _still("ostacolo_%d_tasto" % _part)
		await _key(KEY_E)
		await _frames(25)
		await _still("ostacolo_%d_aiuto" % _part)
		return
	await _still("ostacolo_%d_1_prima" % _part)
	if _part >= 84:
		await _put(at + way * 3.6)
		await _frames(90)
		await _still("ostacolo_%d_vicino" % _part)
		_obstacles.debug_break(k, _part % 2)
		await _frames(150)
		await _still("ostacolo_%d_vicino_rotto" % _part)
		await _put(at - way * 8.5)
		await _frames(60)
	else:
		_obstacles.debug_break(k, 0 if _part < 52 else 1)
		await _frames(25)
		await _still("ostacolo_%d_2_onda" % _part)
	await _frames(150)
	await _still("ostacolo_%d_3_dopo" % _part)
	if _part == 86:
		while _obstacles._sites[k].shock < 9.0:
			await _frames(1)
		await _still("ostacolo_%d_scossa" % _part)
	await _put(place.center)
	_look(Vector2.UP)
	await _frames(60)
	await _still("ostacolo_%d_4_arena" % _part)


# Una foto col disegno spento nel resto del tempo: lo schermo finto è lento.
func _still(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await _shot(called)
	RenderingServer.render_loop_enabled = false


# --- La strada (D12) ----------------------------------------------------------------------------

# Sale su un mostro di questa linea, già a slancio pieno.
func _ride_as(line: String, full: bool = true, way: Vector2 = Vector2.LEFT) -> void:
	if _ride.mounted() >= 0:
		_ride.dismount()
	_ride._squad = _ride._squad.duplicate()
	_ride._squad[0] = load("res://data/monsters/%s.tres" % line)
	await _mount(KEY_1)
	if full:
		await _full(way)


# Da fermi lo slancio torna a zero: prima qualche passo.
func _full(way: Vector2) -> void:
	await _walk(way, 4)
	_ride._set_momentum(1.0)


# Un gruppo in campo aperto, da quella parte; e tutti via, prima del prossimo.
func _bunch(way: Vector2, posts: PackedVector2Array) -> void:
	_sweep()
	_horde.on_band_wanted(70, _at() + way, posts, null, 0.0, 0.0)


func _sweep() -> void:
	for i: int in _horde._count:
		if _horde._elite_id[i] < 0:
			_horde._hp[i] = 0.0


func _signed(element: TypeData) -> int:
	var found: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._mark[i] == _horde._type_index[element]:
			found += 1
	return found


func _gaits_checks() -> void:
	_disarm()
	_check("ogni elemento ha la sua andatura", _config.gaits.size() == 8 and _config.guardians.all(func(kind: EnemyData) -> bool: return _config.gait_of(kind.monster.primary_type) != null))
	var hit: Array[int] = [0]
	_horde.trampled.connect(func(count: int, _center: Vector2) -> void: hit[0] += count)
	var trails: Array = []
	_ride.trail_dropped.connect(func(a: Vector2, b: Vector2, _w: float, _i: AttackInfo, _e: float, _s: float) -> void: trails.append(a.distance_to(b)))
	await _put(Vector2(60.0, 60.0))
	# Il furetto: la scia dietro, che scotta chi ci passa.
	await _ride_as("furetto_mascherato", false)
	_check("appena in sella si legge cosa fa", _hud.gait_line() == "Scia di fiamme: a slancio pieno lascia fuoco dietro di sé", _hud.gait_line())
	await _walk(Vector2.LEFT, 60)
	_check("prima dello slancio pieno niente fiamme", trails.is_empty())
	await _full(Vector2.LEFT)
	await _walk(Vector2.LEFT, 60)
	_check("al galoppo una scia intera", trails.size() >= 2 and trails.all(func(far: float) -> bool: return far < 6.0), "%d pezzi" % trails.size())
	var behind: Vector2 = _at() + Vector2(8.0, 0.0)
	_sweep()
	_horde.on_band_wanted(70, behind, _crowd(6, 0.8), null, 0.0, 0.0)
	await _frames(2)
	var life: float = _life_in(70)
	await _walk(Vector2.LEFT, 50)
	_check("e chi ci passa sopra si scotta", _life_in(70) < life, "%.0f -> %.0f" % [life, _life_in(70)])
	# La medusa: bagnati, ma solo con lei.
	var wet: TypeData = load("res://data/types/water.tres")
	for line: String in ["medusa_ciclope", "colibri_vortice"]:
		await _put(Vector2(60.0, 60.0))
		await _ride_as(line)
		_bunch(Vector2(-7.0, 0.0), _crowd(8, 1.0))
		_toughen()
		await _walk(Vector2.LEFT, 50)
		_check("con la medusa chi è travolto resta bagnato" if line == "medusa_ciclope" else "con gli altri no", _signed(wet) >= 6 if line == "medusa_ciclope" else _signed(wet) == 0, "%d" % _signed(wet))
	# La talpa: una fila più larga. Due file ai lati, fuori dalla portata degli altri.
	var rows: PackedVector2Array = PackedVector2Array()
	for n: int in 6:
		rows.append(Vector2(n * 0.9, 2.6 if n % 2 == 0 else -2.6))
	var taken: Array[int] = []
	for line: String in ["talpa_geode", "medusa_ciclope"]:
		await _put(Vector2(60.0, 60.0))
		await _ride_as(line)
		_bunch(Vector2(-9.0, 0.0), rows)
		for i: int in _horde._count:
			_horde._speed[i] = 0.0
		hit[0] = 0
		await _walk(Vector2.LEFT, 40)
		taken.append(hit[0])
	_check("la talpa travolge largo il doppio", taken[0] >= 4 and taken[1] <= 1, "%d contro %d" % [taken[0], taken[1]])
	# Quanto conta in un gruppo vero, attraversato una volta sola.
	var swept: Array[int] = []
	for line: String in ["talpa_geode", "medusa_ciclope"]:
		await _put(Vector2(60.0, 60.0))
		await _ride_as(line)
		_bunch(Vector2(-13.0, 0.0), _crowd(70, 8.0))
		hit[0] = 0
		await _walk(Vector2.LEFT, 110)
		swept.append(hit[0])
	_check("in un gruppo di 70 ne prende di più, ma non tutti", swept[0] > swept[1] * 1.3 and swept[0] < 60, "%d contro %d" % swept)
	# La lumaca: i fiori danno il doppio, solo al galoppo.
	var focus: Array[float] = [0.0]
	_ride.focus_doubled.connect(func(amount: float) -> void: focus[0] += amount)
	await _put(Vector2(60.0, 60.0))
	await _ride_as("lumaca_felce", false)
	_ride.on_flower_collected(4.0)
	var slow: float = focus[0]
	await _full(Vector2.LEFT)
	_time.focus = 0.0
	($Main/Pickups as Pickups).on_flower_wanted(_at() + Vector2(-4.0, 0.0), 4.0, 10.0, Color.WHITE, Color.WHITE)
	await _walk(Vector2.LEFT, 40)
	_check("con la lumaca un fiore vale doppio, al galoppo", slow == 0.0 and focus[0] == 4.0 and _time.focus >= 8.0, "+%.0f, Focus %.1f" % [focus[0], _time.focus])
	# Il colibrì.
	await _put(Vector2(60.0, 60.0))
	await _ride_as("colibri_vortice", false)
	await _walk(Vector2.LEFT, 63)
	var quick: float = _ride.momentum()
	await _ride_as("tasso_occhi", false)
	await _walk(Vector2.LEFT, 63)
	_check("il colibrì dopo un secondo è a slancio pieno, gli altri a un terzo", quick >= 1.0 and _ride.momentum() < 0.45, "%.2f e %.2f" % [quick, _ride.momentum()])
	# Il lemure: le scosse ai lati.
	var links: Array[int] = [0]
	_horde.sparked.connect(func(pairs: PackedVector2Array, _element: TypeData) -> void: links[0] += pairs.size() / 2)
	await _put(Vector2(60.0, 60.0))
	await _ride_as("lemure")
	var sides: PackedVector2Array = PackedVector2Array()
	for n: int in 12:
		sides.append(Vector2(n * -1.2, 4.2 if n % 2 == 0 else -4.2))
	_bunch(Vector2(-6.0, 0.0), sides)
	_toughen()
	hit[0] = 0
	await _walk(Vector2.LEFT, 60)
	_check("il lemure prende chi passa ai lati, senza toccarlo", links[0] >= 4 and _signed(load("res://data/types/lightning.tres")) >= 3, "%d scosse, %d travolti" % [links[0], hit[0]])
	await _ram_checks()
	await _mask_checks()


func _life_in(band: int) -> float:
	var total: float = 0.0
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] > 0.0:
			total += _horde._hp[i]
	return total


# Vita da vendere: qui si guarda cosa resta addosso, non chi cade.
func _toughen() -> void:
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			_horde._hp[i] = 1000.0


# La tartaruga butta giù un élite e passa; gli altri ci sbattono e perdono lo slancio.
func _ram_checks() -> void:
	var downs: Array[int] = [0]
	_horde.elite_knocked_down.connect(func(_id: int, _at: Vector2) -> void: downs[0] += 1)
	_sweep()
	for line: String in ["tartaruga_cyborg", "medusa_ciclope"]:
		await _put(Vector2(60.0, 60.0))
		await _ride_as(line)
		var one: int = _horde._elite_at(_config.guardians[0], _at() + Vector2(-8.0, 0.0), 1.0)
		var id: int = _horde._elite_id[one]
		downs[0] = 0
		var lowest: float = 1.0
		for k: int in 50:
			await _walk(Vector2.LEFT, 1)
			lowest = minf(lowest, _ride.momentum())
		if line == "tartaruga_cyborg":
			_check("la tartaruga butta a terra un élite e non rallenta", downs[0] == 1 and lowest >= 1.0, "%d a terra, slancio %.2f" % [downs[0], lowest])
			var i: int = _horde._elite_index(id)
			_check("ma non lo batte, e non lo ributta giù subito", i >= 0 and _horde._hp[i] > 0.0 and _horde._rammed.get(id, 0.0) > _horde._ride_time)
		else:
			_check("gli altri ci sbattono: lo slancio riparte da zero", downs[0] == 0 and lowest < 0.1, "%d a terra, slancio %.2f" % [downs[0], lowest])
		_horde._apply_damage(_horde._elite_index(id), 1000000.0, 0, false, 1.0, false)
		await _frames(5)


# Il tasso: una pattuglia lo lascia passare finché non ne travolge.
func _mask_checks() -> void:
	_sweep()
	await _frames(5)
	for line: String in ["tasso_occhi", "medusa_ciclope"]:
		# A 12 passi da dove gira la pattuglia della prima roccaforte.
		await _put(_config.strongholds[0].center + Vector2.LEFT * (_config.patrol_orbit + 12.0))
		await _ride_as(line, false)
		var march: ZonesWar.March = _patrol_here(Vector2(12.0, 0.0))
		await _frames(20)
		_check("una pattuglia non attacca chi è in sella al tasso" if line == "tasso_occhi" else "gli altri sì", march.attacks == (line != "tasso_occhi"), "%.0f di distanza" % march.center.distance_to(_at()))
		if line == "tasso_occhi":
			_ride.on_trampled(1, _at())
			await _frames(3)
			_check("travolto uno, lo riconoscono", march.attacks)
			march.attacks = false
			await _frames(int(_ride.gait().seconds * 60.0) + 5)
			march.attacks = false
			await _frames(5)
			_check("e dopo dieci secondi se ne scordano", not march.attacks)
			march.stung = true
			await _frames(3)
			_check("ma chi è già stato colpito no", march.attacks)
		_war._marches.erase(march)
		_sweep()
		await _frames(3)


# Una pattuglia ferma da quella parte del domatore.
func _patrol_here(way: Vector2) -> ZonesWar.March:
	var march: ZonesWar.March = ZonesWar.March.new()
	march.kind = ZonesWar.Kind.PATROL
	march.place = 0
	march.band = 90
	march.size = 10
	march.field = 10
	march.angle = (_at() + way - _config.strongholds[0].center).angle()
	march.center = _at() + way
	_war._marches.append(march)
	return march


func _road_checks() -> void:
	_disarm()
	var roads: ZonesRoads = $Main/ZonesRoads
	var trail: ZonesTrail = $Main/ZonesTrail
	_check("all'inizio nessuna strada è libera", roads.roads().is_empty())
	_war._free(0)
	await _frames(3)
	_check("con un posto solo nemmeno", roads.roads().is_empty())
	_war._free(1)
	await _frames(3)
	var links: Array[Vector4] = roads.roads()
	_check("fra due posti liberi sì", not links.is_empty() and _joined(links, _config.strongholds[0].center, _config.strongholds[1].center), "%d tratti" % links.size())
	var clear: bool = links.all(func(road: Vector4) -> bool:
		for n: int in 41:
			if _config.strongholds[2].depth(Vector2(road.x, road.y).lerp(Vector2(road.z, road.w), n / 40.0)) < 0.0:
				return false
		return true)
	_check("senza passare da quello nemico", clear)
	_check("sulla mappa grande si vede", _map.state().free_roads == links)
	await _frames(int(_config.road_seconds * 60.0) + 10)
	_check("l'erba torna verde, piano piano", _moor.green_of(links[0]) == _config.road_half and _moor.ground_material.get_shader_parameter(&"green_count") == links.size())
	# In sella: pieno da subito, e le creature accanto.
	var road: Vector4 = links[0]
	var from: Vector2 = Vector2(road.x, road.y)
	var to: Vector2 = Vector2(road.z, road.w)
	# Si parte dal terzo del tratto più lontano dalle roccaforti: lì non si è in casa di nessuno.
	await _put(from.lerp(to, 0.35))
	await _ride_as("medusa_ciclope", false)
	var way: Vector2 = from.direction_to(to)
	await _walk(way, 4)
	_check("in sella lo slancio è pieno da subito", _ride.momentum() >= 1.0, "%.2f" % _ride.momentum())
	var near: Array[int] = [0]
	var closest: float = INF
	for k: int in 55:
		await _walk(way, 3)
		var beside: int = 0
		for spot: Vector2 in _pack.runner_spots():
			closest = minf(closest, spot.distance_to(_at()))
			if spot.distance_to(_at()) < 10.0:
				beside += 1
		near[0] = maxi(near[0], beside)
	_check("creature sane corrono accanto, senza stare addosso", near[0] == _config.runner_count and closest > 1.5, "%d, la più vicina a %.1f" % [near[0], closest])
	_check("sono di un posto liberato, e non combattono", _config.strongholds[0].guardian.monster.primary_type != null and _pack.fighting() == 0 if _pack.has_method("fighting") else _pack._calm.has(_pack._runners))
	Input.action_release(&"move_up")
	await _frames(int(6.0 * 60.0))
	_check("fermandosi se ne vanno", _pack.runner_spots().is_empty() and _pack._runners == null)
	# Le pattuglie ci girano alla larga.
	var middle: Vector2 = from.lerp(to, 0.5)
	await _put(_config.start)
	var march: ZonesWar.March = ZonesWar.March.new()
	march.kind = ZonesWar.Kind.PATROL
	march.place = 2
	march.band = 91
	march.size = 10
	_war._marches.append(march)
	var worst: float = INF
	var home: Vector2 = _config.strongholds[2].center
	_war._free_roads = [Vector4(home.x + 30.0, home.y, home.x + 90.0, home.y)]
	march.angle = 1.2
	march.turn = -1.0
	for k: int in 1200:
		await _frames(1)
		worst = minf(worst, ZonesRoads.far_from(march.center, _war._free_roads[0]))
	_check("una pattuglia davanti alla strada torna indietro", worst > _config.road_keep - 3.0, "mai sotto %.1f" % worst)
	_war._marches.erase(march)
	_war.stronghold_retaken.emit(1, 100)
	await _frames(3)
	_check("se il nemico riprende un posto la strada non c'è più", roads.roads().is_empty() and _moor.ground_material.get_shader_parameter(&"green_count") == 0, str(middle))
	await _trail_checks(trail)


# I tratti uniscono i due posti?
func _joined(links: Array[Vector4], a: Vector2, b: Vector2) -> bool:
	var reached: Array[Vector2] = [a.round()]
	for again: int in links.size():
		for road: Vector4 in links:
			var one: Vector2 = Vector2(road.x, road.y).round()
			var two: Vector2 = Vector2(road.z, road.w).round()
			if reached.has(one) != reached.has(two):
				reached.append(two if reached.has(one) else one)
	return reached.has(b.round())


func _trail_checks(trail: ZonesTrail) -> void:
	var spots: PackedVector2Array = PackedVector2Array()
	trail.flower_wanted.connect(func(spot: Vector2, _focus: float, _seconds: float, _p: Color, _h: Color) -> void: spots.append(spot))
	# Un posto da cui un'attività è davanti, alla distanza giusta.
	var goal: int = -1
	var stand: Vector2 = Vector2.ZERO
	var way: Vector2 = Vector2.ZERO
	for k: int in trail._spots.size():
		if trail._done[k] == 1 or _config.errands[k].passage != null:
			continue
		for n: int in 16:
			var side: Vector2 = Vector2.from_angle(n * TAU / 16.0)
			var at: Vector2 = trail._spots[k] - side * 55.0
			if goal < 0 and maxf(absf(at.x), absf(at.y)) < 220.0 and not trail.flowers(at, side, trail._spots[k]).is_empty():
				goal = k
				stand = at
				way = side
	await _put(stand)
	await _ride_as("medusa_ciclope", true, way)
	trail._wait = 0.0
	trail._busy = true
	await _walk(way, 60)
	_check("durante un evento la scia di fiori non spunta", spots.is_empty())
	await _put(stand)
	await _full(way)
	trail._way = way
	trail._busy = false
	await _walk(way, 70)
	_check("al galoppo spunta una fila di fiori", spots.size() >= 3 and spots.size() <= _config.trail_most, "%d fiori" % spots.size())
	if spots.is_empty():
		return
	var ends: float = INF
	for spot: Vector2 in trail._spots:
		ends = minf(ends, spots[-1].distance_to(spot))
	_check("che comincia davanti e finisce a un'attività", spots[0].distance_to(_at()) < 30.0 and absf(ends - _config.trail_stop) < 1.5, "a %.1f" % ends)
	var gap: float = 0.0
	for n: int in range(1, spots.size()):
		gap = maxf(gap, spots[n].distance_to(spots[n - 1]))
	_check("un fiore dopo l'altro, senza buchi", gap < 14.0, "%.1f" % gap)
	_check("la prossima non arriva subito", trail._wait > 30.0, "%.0f" % trail._wait)
	Input.action_release(&"move_up")


# --- Il giorno che passa (D11) ------------------------------------------------------------------

# Porta l'orologio lì e aspetta che la luce lo segua.
func _clock_to(seconds: float) -> void:
	_run_system._elapsed = seconds
	_run_system._last_whole_second = -1
	await _frames(3)


func _day_checks() -> void:
	_disarm()
	var iron: ZonesHourData = _config.hours[0]
	var rust: ZonesHourData = _config.hours[1]
	var night: ZonesHourData = _config.hours[2]
	var grass: Callable = func() -> Color: return _moor.ground_material.get_shader_parameter(&"grass_high")
	var rim: Callable = func() -> float: return _horde._material.get_shader_parameter(&"rim_width")
	var usual: float = _horde.corruption.styles[_horde.corruption.chosen_style].rim_width
	_check("si parte col Ferro, e pioviggina", _day.shown() == iron and grass.call() == iron.grass_high and _storm_view._rain.visible and rim.call() == usual)
	_check("tre ore: 0:00, 10:00 e 15:00", _config.hours.map(func(hour: ZonesHourData) -> float: return hour.from) == [0.0, 600.0, 900.0])
	await _clock_to(598.0)
	_check("a 9:58 è ancora Ferro", _day.shown() == iron)
	await _clock_to(615.0)
	_check("a 10:15 è a metà strada", grass.call().is_equal_approx(iron.grass_high.lerp(rust.grass_high, 0.5)) or absf(grass.call().r - iron.grass_high.lerp(rust.grass_high, 0.5).r) < 0.02, str(grass.call()))
	# Piano piano: da un decimo di secondo all'altro nessuno se ne accorge.
	var jump: float = 0.0
	for k: int in 300:
		var a: ZonesHourData = _day.look_at(600.0 + k * 0.1)
		var b: ZonesHourData = _day.look_at(600.1 + k * 0.1)
		jump = maxf(jump, maxf(absf(a.leaf_high.r - b.leaf_high.r), maxf(absf(a.grass_high.g - b.grass_high.g), absf(a.fog.b - b.fog.b))))
	_check("il cambio non fa scatti", jump * 255.0 < 1.0, "%.2f su 255" % (jump * 255.0))
	await _clock_to(700.0)
	_check("poi è Ruggine: terra, piante, rocce, cielo e foschia", _day.shown() == rust and grass.call() == rust.grass_high and _moor.plant_material.get_shader_parameter(&"leaf_high") == rust.leaf_high
			and _moor.stone_material.get_shader_parameter(&"day_tint") == rust.tint_light() and _moor.sky.background_color == rust.fog
			and ($Main/ZonesErrandView as ZonesErrandView).body_material.get_shader_parameter(&"fog_color") == rust.fog and _obstacle_view.body_material.get_shader_parameter(&"fog_color") == rust.fog)
	_check("non pioviggina più", not _storm_view._rain.visible)
	await _clock_to(950.0)
	_check("dalle 15:30 è Notte, e l'orda ha il bordo più largo", _day.shown() == night and rim.call() > usual * 1.2)
	_run_system.on_clock_held(true)
	var stopped: float = _run_system._elapsed
	await _frames(150)
	_check("se l'orologio è fermo (il gigante) la luce non va avanti", _day._time <= stopped + 1.0, "%.1f, orologio a %.1f" % [_day._time, stopped])
	_run_system.on_clock_held(false)
	# La Luna rossa.
	await _clock_to(950.0)
	_day.on_moon_changed(true)
	await _frames(100)
	_check("con la Luna rossa la terra ha la sua luce", _day.shown() == _config.moon_look and grass.call().r > night.grass_high.r * 1.5)
	_day.on_moon_changed(false)
	await _frames(100)
	_check("e poi torna la notte", _day.shown() == night)
	# Il tasto per provare: l'ora dopo, senza toccare l'orologio e senza chiamare eventi.
	await _clock_to(5.0)
	_check("all'inizio di un'altra partita si torna al Ferro", _day.shown() == iron and grass.call() == iron.grass_high)
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_F10
	press.shift_pressed = true
	press.pressed = true
	# Il cambio qui dura un secondo: quello vero è controllato sopra.
	var seconds: float = _day.config.hour_seconds
	_day.config.hour_seconds = 1.0
	Input.parse_input_event(press)
	await _frames(130)
	_check("Maiusc+F10: arriva l'ora dopo, e l'orologio resta suo", _day.shown() == rust and _run_system._elapsed < 60.0 and not _events._hurried, "%.0f" % _run_system._elapsed)
	_day.config.hour_seconds = seconds


# --- I passaggi "Vai tu!" (D9) ------------------------------------------------------------------

# Il passaggio numero n della partita, con dentro quel premio e senza guardie addosso.
func _passage(n: int, gift: ZonesErrandData.Gift) -> int:
	var found: int = -1
	for k: int in _config.errands.size():
		if _config.errands[k].passage != null:
			found += 1
			if found == n:
				_config.errands[k].hidden = gift
				return k
	return -1


func _passages_checks() -> void:
	_disarm()
	_passage_draw_checks()
	var told: PackedStringArray = PackedStringArray()
	_passages.told.connect(func(what: String, _more: String, _color: Color) -> void: told.append(what))
	var rooms: Array[int] = [0]
	_reserve.room_changed.connect(func(room: int, _count: int) -> void: rooms[0] = room)
	_reserve._announce()
	var room: int = rooms[0]
	# Il secondo diventa un cunicolo: ci passano tutti e tre (stadio 1).
	var hole: int = _passage(1, ZonesErrandData.Gift.CARD)
	_config.errands[hole].passage = _config.passage_kinds[ZonesPassageData.Kind.TUNNEL]
	_config.errands[hole].display_name = "Cunicolo"
	var rock: int = _passage(0, ZonesErrandData.Gift.CURE)
	await _put(_config.errands[hole].at + Vector2(0.0, 3.0))
	await _frames(20)
	_check("vicino si legge chi va e quanto costa", _passage_hud.prompt_line() == "Vai tu, %s! (15 secondi fuori dal campo)" % _passages._name_of(0) and _passage_hud.more_line() == "Cunicolo: una carta a scelta", _passage_hud.more_line())
	_config.errands[hole].is_double = true
	# Una copia: qui si finge che uno sia cresciuto, senza farlo crescere davvero.
	_passages._stages = _passages._stages.duplicate()
	await _key(KEY_E)
	_check("con E parte: in campo restano in due", _passages.away() == 0 and _reserve._field == PackedInt32Array([1, 2]), str(_reserve._field))
	await _frames(5)
	_check("lui non si vede più nella squadra, si vede correre", not _squad._views[0].visible and _squad._views[1].visible and _passage_view._hero.visible, "")
	_check("il suo posto non è libero per un patto", rooms[0] == room, "%d e %d" % [rooms[0], room])
	_check("se si va dal boss c'è anche lui", _gate.snapshot().fighters.size() == 3, "%d" % _gate.snapshot().fighters.size())
	await _frames(80)
	_check("arrivato, sparisce; si legge fra quanto torna", not _passage_view._hero.visible and _passage_hud.back_line().contains("torna fra"), _passage_hud.back_line())
	_check("lì intanto non c'è altro da fare", _passage_hud.prompt_line().is_empty(), _passage_hud.prompt_line())
	await _key(KEY_E)
	_check("un altro intanto non ci va", _passages.away() == 0 and not _passages.can_send(hole), "")
	var progression: ProgressionSystem = $Main/ProgressionSystem
	var level: int = progression.level
	var grown: Array[int] = [0]
	_errands.levels_shared.connect(func(amount: int) -> void: grown[0] += amount)
	await _until(func() -> bool: return _passages.away() < 0)
	_check("dopo 15 secondi torna al suo posto", _reserve._field == PackedInt32Array([0, 1, 2]) and _squad._views[0].visible, str(_reserve._field))
	_check("il passaggio è finito, e nel quarto infestato dà anche un livello", _errands.is_done(hole) and grown[0] == _config.infested_levels, "%d" % grown[0])
	await _until(func() -> bool: return progression._choosing)
	_check("si sceglie una carta senza salire di livello", progression._choosing and progression.level == level, "livello %d" % progression.level)
	await _frames(60)
	await _key(KEY_1)
	await _frames(60)
	_check("scelta una, si torna a giocare", not progression._choosing and progression._pending_levels == 0 and progression._gifted == 0, "")
	# Il masso: qui nessuno è grosso.
	await _put(_config.errands[rock].at + Vector2(0.0, 3.0))
	await _frames(20)
	_check("se nessuno ci riesce lo dice", _passage_hud.prompt_line() == "Nessuno dei tuoi ci riesce" and not _passages.can_send(rock), _passage_hud.prompt_line())
	await _key(KEY_E)
	_check("e E non fa niente", _passages.away() < 0, "")
	_passages._stages[1] = 2
	await _frames(20)
	told.clear()
	_tamer.on_heal_requested(1.0)
	await _key(KEY_E)
	_check("tutti sani: la cura si tiene per dopo", _passages.away() < 0 and told.has("State già tutti bene"), str(told))
	await _comes_back_checks(rock, told)
	await _boulder_checks(rock)
	await _reserve_goes_checks(hole)
	await _forgotten_checks()
	# Il boss chiama mentre uno è via.
	_errands._tasks[hole].is_done = false
	_passages._done[hole] = 0
	await _put(_config.errands[hole].at + Vector2(0.0, 3.0))
	await _frames(20)
	await _key(KEY_E)
	var gone: int = _passages.away()
	_passages.on_boss_requested(0.0)
	_check("chiamato il boss, chi è via torna subito", gone >= 0 and _passages.away() < 0 and (_reserve._field.has(gone) or _reserve._reserve.has(gone)), "partito %d, sceglie %s, a %.1f" % [gone, _passages._choosing, _at().distance_to(_config.errands[hole].at)])


func _passage_draw_checks() -> void:
	var wrong: int = 0
	var shut: int = 0
	var bad_ways: int = 0
	var seen: Dictionary[int, int] = {}
	_draw.only_passage = -1
	for n: int in 100:
		var drawn: ZonesConfig = _draw.draw("PAS%03d" % n, _squad.monsters)
		var two: Array = drawn.errands.filter(func(errand: ZonesErrandData) -> bool: return errand.passage != null)
		wrong += 0 if two.size() == 2 and two[0].passage != two[1].passage and two[0].hidden != two[1].hidden else 1
		shut += 0 if two.any(func(errand: ZonesErrandData) -> bool: return _squad.monsters.any(func(one: MonsterData) -> bool: return errand.passage.fits(one, 0))) else 1
		for errand: ZonesErrandData in two:
			seen[errand.passage.kind] = seen.get(errand.passage.kind, 0) + 1
			if errand.passage.kind == ZonesPassageData.Kind.BOULDER:
				var end: Vector2 = errand.at + _passages._downhill(errand.at) * _config.boulder_far
				bad_ways += 0 if maxf(absf(end.x), absf(end.y)) < 240.0 and _passages._is_clear(errand.at, end) else 1
	_check("in cento partite sempre due passaggi, diversi, con dentro cose diverse", wrong == 0 and seen.size() == 3, str(seen))
	_check("e uno la squadra di partenza lo sa fare", shut == 0, "%d no" % shut)
	_check("il masso non finisce mai in un luogo, nella tana o fuori", bad_ways == 0, "%d" % bad_ways)
	var roster: RosterData = load("res://data/config/roster.tres")
	var able: Array = []
	for passage: ZonesPassageData in _config.passage_kinds:
		var who: PackedStringArray = PackedStringArray()
		for one: MonsterData in roster.monsters:
			for stage: int in 3:
				if passage.fits(one, stage):
					who.append("%s%d" % [one.resource_path.get_file().left(4), stage + 1])
		able.append(who)
	_check("cunicolo: stadio 1, e la talpa sempre", able[0].size() == roster.monsters.size() + 2 and able[0].has("talp3") and not able[0].has("tart2"), str(able[0]))
	_check("masso: stadio 3, e la tartaruga sempre", able[1].size() == roster.monsters.size() + 2 and able[1].has("tart1") and not able[1].has("talp2"), str(able[1]))
	_check("sporgenza: chi vola, chi galleggia e chi ha le ali", able[2] == PackedStringArray(["medu2", "medu3", "coli1", "coli2", "coli3", "fale3", "scar3", "barr1", "barr2", "barr3", "sfin2", "sfin3", "squa1", "squa2", "squa3", "pipi2", "pipi3", "axol2", "axol3", "cava2", "cava3", "scoi2", "scoi3", "elef3", "pesc1", "pesc2", "pesc3", "upup3", "cucu2", "cucu3", "mart2", "mart3", "lucc2", "lucc3", "rana3", "gipe2", "gipe3", "bruc3", "gril3", "cala2", "cala3", "vesp1", "vesp2", "vesp3", "freg1", "freg2", "freg3", "mega1", "mega2", "mega3", "serp3"]), str(able[2]))


# Gli altri cadono tutti mentre uno del campo è via: torna di corsa, e non si perde.
func _comes_back_checks(rock: int, told: PackedStringArray) -> void:
	var ends: Array[int] = [0]
	_health.all_knocked_out.connect(func() -> void: ends[0] += 1)
	_tamer.take_damage(5.0)
	await _frames(3)
	await _key(KEY_E)
	_check("col domatore ferito parte", _passages.away() == 1, "%d" % _passages.away())
	for monster: int in [0, 2]:
		_health.on_monster_struck(monster, 100000.0, null, true)
	await _frames(3)
	_check("caduti gli altri torna di corsa, e la partita va avanti", _passages.away() < 0 and _reserve._field == PackedInt32Array([0, 1, 2]) and ends[0] == 0 and Array(told).any(func(line: String) -> bool: return line.contains("torna di corsa")), str(told))
	_check("il premio resta lì", not _errands.is_done(rock) and _tamer.hp < _tamer.data.max_hp, "")
	await _frames(20)
	_check("e l'ultimo in piedi non si può mandare", _passage_hud.prompt_line().contains("è l'ultimo in campo") and not _passages.can_send(rock), _passage_hud.prompt_line())
	_health.on_squad_healed()
	await _frames(5)


func _boulder_checks(rock: int) -> void:
	var errand: ZonesErrandData = _config.errands[rock]
	var way: Vector2 = _passages.way_of(rock)
	await _put(errand.at - way * 3.0)
	_tamer.take_damage(5.0)
	await _frames(30)
	var march: ZonesWar.March = _war.guard_of(rock)
	_check("sotto al masso c'è un gruppo di nemici", _guards(rock) == errand.field and march.center.distance_to(errand.at + way * _config.boulder_guards_at) < 0.1, "%d" % _guards(rock))
	var hit: Array[int] = [0]
	_horde.place_hit.connect(func(count: int) -> void: hit[0] += count)
	var healed: Array[int] = [0]
	_passages.tamer_healed.connect(func(_share: float) -> void: healed[0] += 1)
	var spots: PackedVector2Array = PackedVector2Array()
	_passages.boulder_moved.connect(func(_errand_index: int, at: Vector2, _rolling: bool) -> void: spots.append(at))
	await _key(KEY_E)
	_check("lo spinge il più grosso", _passages.away() == 1, "")
	await _until(func() -> bool: return _passages._fallen.has(rock) and _passages._rolling < 0)
	_check("il masso rotola a valle e li travolge", hit[0] > errand.field / 3 and not spots.is_empty() and spots[-1].distance_to(errand.at + way * _config.boulder_far) < 0.1, "%d colpiti" % hit[0])
	await _until(func() -> bool: return _passages.away() < 0)
	await _frames(5)
	_check("poi torna, e cura tutti", healed[0] == 1 and _tamer.hp == _tamer.data.max_hp and _errands.is_done(rock), "")


# Con qualcuno adatto in riserva va lui, e in campo non cambia niente.
func _reserve_goes_checks(hole: int) -> void:
	_passages._stages[1] = 0
	await _key(KEY_F8)
	await _frames(30)
	var spare: int = _reserve._reserve[0]
	_passages._stages[spare] = 0
	_errands._tasks[hole].is_done = false
	_passages._done[hole] = 0
	_config.errands[hole].is_double = false
	await _put(_config.errands[hole].at + Vector2(0.0, 3.0))
	await _frames(20)
	_check("chi è in riserva va per primo", _passage_hud.prompt_line().contains("(dalla riserva)") and _passages.helper_for(hole) == spare, _passage_hud.prompt_line())
	await _key(KEY_E)
	_check("in campo restano in tre", _passages.away() == spare and _reserve._field == PackedInt32Array([0, 1, 2]) and not _reserve._reserve.has(spare), "")
	_reserve.on_swap_requested(0, spare)
	await _frames(3)
	_check("chi è via non si può scambiare", _reserve._field == PackedInt32Array([0, 1, 2]), str(_reserve._field))
	for monster: int in 3:
		if monster < 2:
			_health._knock_out(monster)
	_check("dalla riserva non torna di corsa", _passages.away() == spare, "")
	_health.on_squad_healed()
	await _until(func() -> bool: return _passages.away() < 0)
	_check("e torna in riserva", _reserve._reserve.has(spare), str(_reserve._reserve))
	await _until(func() -> bool: return ($Main/ProgressionSystem as ProgressionSystem)._choosing)
	await _frames(60)
	await _key(KEY_1)
	await _frames(60)


func _forgotten_checks() -> void:
	var cards: Array[int] = [0]
	_passages.card_gifted.connect(func() -> void: cards[0] += 1)
	for monster: int in _moves._refused.size():
		_moves._refused[monster].clear()
		_moves._left_behind[monster].clear()
	_passages._give_move()
	_check("se nessuno ha scordato mosse, c'è una carta", cards[0] == 1 and _screen.page() == ZonesPrizeScreen.Page.CLOSED, "%d" % cards[0])
	await _frames(60)
	await _key(KEY_1)
	await _frames(60)
	var move: TechniqueData = _squad.monsters[0].level_move_entries()[-1].move
	_moves._refused[0].append(move)
	_passages._give_move()
	await _frames(40)
	_check("se no si apre la scelta di chi la riprende", _screen.page() == ZonesPrizeScreen.Page.WHO and _screen.can_pick(0) and not _screen.can_pick(1), "")
	var learned: Array = []
	_moves.move_learned.connect(func(monster: int, one: TechniqueData, _old: TechniqueData) -> void: learned.append([monster, one]))
	await _key(KEY_1)
	await _frames(40)
	await _key(KEY_1)
	await _frames(10)
	_check("e quella mossa si impara, o si chiede quale lascia", learned.has([0, move]) or not _moves._current.is_empty(), "%s" % [learned])
	if not _moves._current.is_empty():
		_moves.on_refuse_chosen()
		await _frames(10)
	_moves._refused[0].append(move)
	_moves._moves[0].erase(move)
	cards[0] = 0
	_passages._give_move()
	await _frames(40)
	await _key(KEY_ESCAPE)
	await _frames(20)
	_check("con Esc si prende una carta al suo posto", cards[0] == 1 and _screen.page() == ZonesPrizeScreen.Page.CLOSED, "%d" % cards[0])
	await _frames(60)
	# La carta è a caso, e qualcuna chiede ancora qualcosa: si sceglie finché non è chiuso tutto.
	for k: int in 6:
		if _passages._choosing:
			await _key(KEY_1)
			await _frames(60)


# Foto 90-92: un tipo per una (cunicolo, masso, sporgenza): da vicino, e mentre succede.
func _passage_shots() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	var k: int = _passage(0, ZonesErrandData.Gift.CARD)
	var errand: ZonesErrandData = _config.errands[k]
	var called: String = ["cunicolo", "masso", "sporgenza"][_part - 90]
	var way: Vector2 = _passages.way_of(k) if _part == 91 else Vector2.UP
	await _put(errand.at - way * 4.6)
	_look(way.rotated(1.0) if _part != 91 else way.rotated(0.75))
	_passages._stages = _passages._stages.duplicate()
	_passages._stages[1] = 2 if _part == 91 else 1
	_config.errands[k].notice = 1.0
	await _frames(50)
	await _still("passaggio_%s_1" % called)
	await _key(KEY_E)
	await _frames(18)
	await _still("passaggio_%s_2" % called)
	if _part == 91:
		await _until(func() -> bool: return _passages._rolled > 14.0)
		await _still("passaggio_masso_3")
		await _until(func() -> bool: return _passages._rolling < 0)
		await _still("passaggio_masso_4")
	else:
		await _frames(60)
		await _still("passaggio_%s_3" % called)
	if _part == 90:
		await _key(KEY_M)
		await _frames(20)
		await _still("passaggio_mappa")


# --- Il quarto che cambia (D7) ------------------------------------------------------------------

func _quarter_bloom_checks() -> void:
	_disarm()
	_heard = []
	_quarter.told.connect(func(what: String, _more: String, _color: Color) -> void: _heard.append(what))
	var quarter: ZonesQuarterData = _config.quarter
	# I quattro pezzi.
	var wrong: int = 0
	for z: int in range(-238, 240, 7):
		for x: int in range(-238, 240, 7):
			var at: Vector2 = Vector2(x, z)
			var holds: int = _config.quarter_areas.filter(func(area: Rect2) -> bool: return area.has_point(at)).size()
			wrong += 0 if holds == 1 or at.distance_to(_config.places[3].center) < 60.0 else 1
	_check("i quattro pezzi coprono la mappa senza sovrapporsi, tranne attorno alla Torre", wrong == 0, "%d punti" % wrong)
	var cut: PackedStringArray = PackedStringArray()
	for place: StrongholdData in _config.places:
		for area: Rect2 in _config.quarter_areas:
			var one: ZonesQuarterData = quarter.duplicate()
			one.area = area
			var inside: int = 0
			for n: int in 24:
				inside += 1 if one.has(place.rim(n * TAU / 24.0) + place.center) else 0
			if inside > 0 and inside < 24:
				cut.append(place.display_name)
	_check("solo la Torre, che sta in mezzo, è a cavallo di due pezzi", Array(cut).all(func(called: String) -> bool: return called == "Torre caduta"), ", ".join(cut))
	# Il sorteggio.
	var again: ZonesConfig = _draw.draw(_config.code, _squad.monsters)
	_check("stesso codice, stesso quarto", again.quarter.area == quarter.area and again.quarter.kind == quarter.kind and again.quarter.wind == quarter.wind and again.quarter.chance == quarter.chance)
	_draw.only_quarter = -1
	_draw.only_area = -1
	_draw.only_places = []
	var kinds: Dictionary = {}
	var areas: Dictionary = {}
	var empty: int = 0
	var moved: int = 0
	var floods: int = 0
	var team: Array[MonsterData] = _squad.monsters.filter(func(one: MonsterData) -> bool: return one != null and one.primary_type != _storm.element)
	var sparky: Array[MonsterData] = team.duplicate()
	sparky.append(_of_element(_storm.element))
	for n: int in 160:
		var drawn: ZonesConfig = _draw.draw("QUA%03d" % n, sparky)
		kinds[drawn.quarter.kind] = int(kinds.get(drawn.quarter.kind, 0)) + 1
		areas[drawn.quarter.area] = true
		empty += 0 if drawn.strongholds.any(func(place: StrongholdData) -> bool: return drawn.quarter.has(place.center)) else 1
		_draw.with_quarter = false
		var plain: ZonesConfig = _draw.draw("QUA%03d" % n, sparky)
		_draw.with_quarter = true
		moved += 0 if plain.start == drawn.start and plain.lair == drawn.lair and plain.storm_path == drawn.storm_path and plain.quarter == null else 1
		floods += 1 if _draw.draw("QUA%03d" % n, team).quarter.kind == ZonesQuarterData.Kind.FLOOD else 0
	_check("escono tutte e quattro le regole, in tutti e quattro i pezzi", kinds.size() == 4 and areas.size() == 4 and kinds.values().min() > 20, "%s, %d pezzi" % [kinds, areas.size()])
	_check("sempre con almeno una roccaforte, e il resto della partita non si sposta", empty == 0 and moved == 0, "%d e %d" % [empty, moved])
	_check("senza un mostro di Fulmine non è mai allagato", floods == 0, str(floods))
	# In fiore.
	var armies: Array = range(3).map(func(k: int) -> int: return _war.army(k))
	_check("solo la roccaforte lì dentro ha 200 nemici in più", quarter.has(_config.strongholds[0].center) and armies == [800, 700, 800], str(armies))
	await _until(func() -> bool: return not _heard.is_empty())
	_check("si annuncia da solo, con da che parte è", _heard.has("Ginestra in fiore a nord-ovest"), str(_heard))
	var spot: Vector2 = Vector2(-60.0, -70.0)
	await _put(spot)
	await _frames(5)
	_check("dentro c'è la scritta (e non si annuncia due volte), e la terra ha i colori suoi", _hud._quarter == quarter and _quarter.is_inside() and _heard.size() == 1 and int(_moor.ground_material.get_shader_parameter(&"quarter_kind")) == 0, str(_heard))
	var pickups: Pickups = $Main/Pickups
	_horde.on_band_wanted(75, spot + Vector2(14.0, 0.0), _crowd(12, 2.0), null, 0.0, 0.0)
	_horde.on_band_ordered(75, false)
	await _frames(3)
	for i: int in _horde._count:
		if _horde._band[i] == 75:
			_wound_one(i)
	await _frames(3)
	_check("ogni cinque che cadono spunta un fiore, dove sono caduti", pickups.flower_positions().size() == 2 and pickups.flower_positions()[0].distance_to(spot + Vector2(14.0, 0.0)) < 4.0, str(pickups.flower_positions()))
	var gifts: Array[float] = []
	pickups.focus_flower_collected.connect(func(amount: float) -> void: gifts.append(amount))
	var flower: Vector2 = pickups.flower_positions()[0]
	await _put(flower)
	await _frames(3)
	_check("passandoci sopra dà Focus", not gifts.is_empty() and gifts[0] == _config.bloom_focus, str(gifts))
	await _put(Vector2(60.0, 60.0))
	await _frames(int(_config.bloom_seconds * 60.0) + 10)
	_check("e dopo un po' appassisce", pickups.flower_positions().is_empty())
	_clear_field()
	await _frames(3)
	_horde.on_band_wanted(76, _at() + Vector2(10.0, 0.0), _crowd(12, 2.0), null, 0.0, 0.0)
	_horde.on_band_ordered(76, false)
	await _frames(3)
	for i: int in _horde._count:
		_wound_one(i)
	await _frames(3)
	_check("fuori dal quarto niente fiori, e niente scritta", pickups.flower_positions().is_empty() and _hud._quarter == null)


func _of_element(element: TypeData) -> MonsterData:
	for one: MonsterData in ($Main/ZonesOffers as ZonesOffers).roster.monsters:
		if one.primary_type == element:
			return one
	return null


# Un punto del quarto in mezzo a una riga di fuoco (deep avanti o dietro al fronte), lontano dai bordi.
func _in_fire(fire: ZonesFire, deep: float) -> Vector2:
	for k: int in ZonesFire.LINES:
		for s: int in range(-200, 200, 5):
			var at: Vector2 = fire.point(fire.front(s, k) + deep, s)
			if fire.quarter.depth(at) > 25.0 and fire.has_fuel(s, k) and fire.has_fuel(s - 6.0, k) and fire.has_fuel(s + 6.0, k):
				return at
	return Vector2.INF


func _quarter_fire_checks() -> void:
	_disarm()
	var fire: ZonesFire = _quarter.fire()
	var quarter: ZonesQuarterData = _config.quarter
	var before: Vector3 = fire.lines
	await _frames(60)
	_check("il fuoco cammina col vento, a passo d'uomo", absf(fposmod(fire.lines.x - before.x, fire.length) - _config.fire_speed) < 0.1, "%.2f" % fposmod(fire.lines.x - before.x, fire.length))
	var fuel: int = 0
	for n: int in 1000:
		fuel += 1 if fire.has_fuel(n * 0.7 - 300.0, n % 3) else 0
	_check("con dei varchi in mezzo", fuel > 450 and fuel < 800, "%d%% brucia" % (fuel / 10))
	var hurt: Array[float] = []
	_quarter.tamer_struck.connect(func(damage: float) -> void: hurt.append(damage))
	var scorched: Dictionary[int, int] = {}
	_quarter.monster_struck.connect(func(monster: int, _damage: float, _type: TypeData, _physical: bool) -> void: scorched[monster] = int(scorched.get(monster, 0)) + 1)
	var alarms: Array[bool] = []
	_quarter.danger_changed.connect(func(active: bool) -> void: alarms.append(active))
	# Un punto davanti al fronte.
	while _in_fire(fire, 7.5) == Vector2.INF:
		fire.go(5.0)
	var spot: Vector2 = _in_fire(fire, 7.5)
	await _put(spot)
	var waited: int = 0
	while hurt.is_empty() and waited < 900:
		await _frames(1)
		waited += 1
	_check("la scritta avvisa più di due secondi prima", alarms == [true] and _hud._danger and waited > 120, "%d fotogrammi" % waited)
	_check("poi scotta il domatore, poco per volta", hurt[0] == _config.fire_tamer)
	await _frames(240)
	_check("e passa oltre", hurt.size() >= 4 and hurt.size() <= 8, "%d colpi" % hurt.size())
	# I mostri: le posizioni le dà la prova.
	_squad.monster_positions_changed.disconnect(_quarter.on_monster_positions_changed)
	while _in_fire(fire, -2.0) == Vector2.INF:
		fire.go(5.0)
	var hot: Vector2 = _in_fire(fire, -2.0)
	await _put(Vector2(120.0, 120.0))
	scorched.clear()
	var life: float = _health._life[0]
	_quarter.on_monster_positions_changed(PackedVector2Array([hot, Vector2(120.0, 120.0), hot]))
	_quarter.on_burrow_changed(2, true, hot)
	await _frames(35)
	_check("brucia anche i mostri, non chi è fuori o sottoterra", scorched.has(0) and scorched.size() == 1 and _health._life[0] < life, "%s, %.0f da %.0f" % [scorched, _health._life[0], life])
	_quarter.on_burrow_changed(2, false, hot)
	_health._life[0] = 0.5
	while _in_fire(fire, -2.0) == Vector2.INF:
		fire.go(5.0)
	_quarter.on_monster_positions_changed(PackedVector2Array([_in_fire(fire, -2.0), Vector2(120.0, 120.0), Vector2(120.0, 120.0)]))
	await _frames(35)
	_check("e li può mandare a terra", _health._life[0] <= 0.0)
	_quarter.on_monster_positions_changed(PackedVector2Array())
	# L'orda.
	while _in_fire(fire, -0.9) == Vector2.INF:
		fire.go(5.0)
	hot = _in_fire(fire, -0.9)
	await _put(hot + fire.way.orthogonal() * 24.0 + fire.way * 22.0)
	var beaten: Array[int] = [0]
	_horde.enemies_defeated.connect(func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null) -> void: beaten[0] += 1)
	_horde.on_band_wanted(75, hot, _crowd(8, 0.8), null, 0.0, 0.0)
	_horde.on_band_wanted(76, hot + fire.way * 14.0, _crowd(8, 0.8), null, 0.0, 0.0)
	_horde.on_band_ordered(75, false)
	_horde.on_band_ordered(76, false)
	await _frames(150)
	_check("chi ci sta dentro cade, chi è lontano no", _horde.band_alive(75) == 0 and _horde.band_alive(76) == 8, "%d e %d vivi" % [_horde.band_alive(75), _horde.band_alive(76)])
	_check("e conta come battuto da te", beaten[0] > 0)
	# Nel Focus.
	before = fire.lines
	_quarter.on_sim_speed_changed(0.1)
	await _frames(60)
	_check("nel Focus rallenta anche lui", fposmod(fire.lines.x - before.x, fire.length) < _config.fire_speed * 0.15)
	_quarter.on_sim_speed_changed(1.0)
	# Il bordo del quarto.
	var out: int = 0
	for n: int in 60:
		fire.go(4.0)
		for m: int in 60:
			var at: Vector2 = Vector2(quarter.area.end.x + 0.5 + m * 3.0, -230.0 + m * 7.0)
			out += 1 if fire.burns(at) else 0
	_check("fuori dal quarto non arriva mai", out == 0)
	_check("il disegno sa dov'è", (_moor.ground_material.get_shader_parameter(&"fire_lines") as Vector3).x > -900.0)
	_quarter.on_arena_entered(0)
	_check("chiusi col gigante si spegne", _quarter.fire() == null and (_moor.plant_material.get_shader_parameter(&"fire_lines") as Vector3).x < -900.0 and not _hud._danger)
	var count: int = hurt.size() + scorched.size()
	await _frames(40)
	_check("e non scotta più nessuno", hurt.size() + scorched.size() == count)


func _bolt_blow(damage: float, element: TypeData, is_move: bool) -> AttackInfo:
	var blow: AttackInfo = AttackInfo.new(damage, element, true)
	blow.technique = load("res://data/moves/lightning/overclock.tres") if is_move else null
	return blow


# Quanti di quella banda hanno perso vita.
func _worn(band: int) -> int:
	var count: int = 0
	for i: int in _horde._count:
		if _horde._band[i] == band and _horde._hp[i] < _horde._kind_max_hp[_horde._type[i]]:
			count += 1
	return count


func _quarter_flood_checks() -> void:
	_disarm()
	var spot: Vector2 = Vector2(-60.0, -70.0)
	await _put(spot + Vector2(0.0, 20.0))
	var links: Array[int] = [0]
	_horde.chain_struck.connect(func(points: PackedVector2Array, _type: TypeData) -> void: links[0] += points.size() / 2)
	var line: PackedVector2Array = PackedVector2Array(range(12).map(func(n: int) -> Vector2: return Vector2(n * 2.0, 0.0)))
	_horde.on_band_wanted(75, spot, line, null, 0.0, 0.0)
	_horde.on_band_ordered(75, false)
	await _frames(2)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.4, _bolt_blow(1.0, _storm.element, true))
	_check("una mossa di Fulmine salta a sei nemici vicini", _worn(75) == 7 and links[0] == 6, "%d presi, %d salti" % [_worn(75), links[0]])
	var first: float = 0.0
	var next: float = INF
	for i: int in _horde._count:
		var lost: float = _horde._kind_max_hp[_horde._type[i]] - _horde._hp[i]
		first = maxf(first, lost)
		if lost > 0.0:
			next = minf(next, lost)
	_check("più debole del colpo", next < first and next > 0.0, "%.2f contro %.2f" % [next, first])
	_clear_field()
	await _frames(3)
	links[0] = 0
	_horde.on_band_wanted(76, spot, line, null, 0.0, 0.0)
	_horde.on_band_ordered(76, false)
	await _frames(2)
	_horde.hit_first_enemy(spot, 0.4, _bolt_blow(1.0, _storm.element, false))
	_check("un attacco base solo a due", links[0] == 2 and _worn(76) == 3, "%d salti, %d presi" % [links[0], _worn(76)])
	links[0] = 0
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.4, _bolt_blow(1.0, load("res://data/types/fire.tres"), true))
	_check("gli altri elementi no", links[0] == 0)
	var life: float = _health._life[0]
	var body: int = _tamer.hp
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _at(), _at(), 3.0, _bolt_blow(1.0, _storm.element, true))
	_check("e a noi non fa niente", _health._life[0] == life and _tamer.hp == body)
	_clear_field()
	await _put(Vector2(80.0, 60.0))
	_horde.on_band_wanted(77, Vector2(80.0, 40.0), line, null, 0.0, 0.0)
	_horde.on_band_ordered(77, false)
	await _frames(2)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, Vector2(80.0, 40.0), Vector2(80.0, 40.0), 0.4, _bolt_blow(1.0, _storm.element, true))
	_check("all'asciutto non salta", links[0] == 0 and _worn(77) == 1, "%d salti" % links[0])
	_check("la terra è allagata", int(_moor.plant_material.get_shader_parameter(&"quarter_kind")) == 2)


func _quarter_infested_checks() -> void:
	_disarm()
	var quarter: ZonesQuarterData = _config.quarter
	var rounds: Array = range(3).map(func(k: int) -> int: return _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.kind == ZonesWar.Kind.PATROL and march.place == k).size())
	_check("attorno alla roccaforte lì dentro gira il doppio delle pattuglie", rounds == [4, 2, 2] and _war.army(0) == 600, str(rounds))
	var wrong: int = 0
	var doubled: int = 0
	for k: int in _config.errands.size():
		var errand: ZonesErrandData = _config.errands[k]
		doubled += 1 if errand.is_double else 0
		wrong += 0 if errand.is_double == quarter.has(errand.at) else 1
		var usual: int = _config.errand_kinds[errand.kind].guards if errand.passage == null else errand.passage.guards
		wrong += 0 if errand.guards == usual * (2 if errand.is_double else 1) else 1
	_check("le attività lì dentro valgono doppio, con il doppio delle guardie", wrong == 0 and doubled > 0, "%d doppie" % doubled)
	# In cento partite ce n'è sempre almeno una.
	_draw.only_area = -1
	_draw.only_places = []
	var least: int = 99
	for n: int in 100:
		var drawn: ZonesConfig = _draw.draw("INF%03d" % n, _squad.monsters)
		least = mini(least, drawn.errands.filter(func(one: ZonesErrandData) -> bool: return one.is_double).size())
	_check("e ce ne sono sempre almeno tre", least >= 3, str(least))
	var pack: int = _errand(ZonesErrandData.Kind.PACK)
	var vein: int = _errand(ZonesErrandData.Kind.VEIN)
	var stone: int = _errand(ZonesErrandData.Kind.STONE)
	var elite: int = _errand(ZonesErrandData.Kind.ELITE)
	for k: int in [pack, vein, stone, elite]:
		_config.errands[k].is_double = true
	print("     ", [pack, vein, stone, elite].map(func(k: int) -> String: return _config.errands[k].gift()))
	_pack.on_pack_wanted(pack, _config.errands[pack].monster, _config.errands[pack].at)
	_check("il branco è di dodici", _pack.calm_spots(pack).size() == 12, str(_pack.calm_spots(pack).size()))
	_pack.on_pack_freed(pack)
	await _frames(3)
	_check("e salvato combatte tutto", _pack.fighting() == 12, str(_pack.fighting()))
	var hearts: Array[float] = []
	_errands.heart_broken.connect(func(life: float) -> void: hearts.append(life))
	_config.errands[vein].vein = ZonesErrandData.Vein.HEART
	for n: int in _config.vein_hits:
		_errands._strike_vein(vein)
	_check("la vena del cuore toglie due volte la vita", hearts.size() == 1 and is_equal_approx(hearts[0], _config.vein_life * _config.vein_life), str(hearts))
	hearts.clear()
	var other: int = _errand(ZonesErrandData.Kind.VEIN)
	_config.errands[other].is_double = true
	_config.errands[other].vein = ZonesErrandData.Vein.EYES
	for n: int in _config.vein_hits:
		_errands._strike_vein(other)
	_check("un'altra vena dà il suo effetto e un po' di vita in meno al boss", hearts == [_config.infested_vein] and is_equal_approx(_lair._heart, _config.vein_life * _config.vein_life * _config.infested_vein), "%s, %.3f" % [hearts, _lair._heart])
	var bursts: Array[int] = []
	_errands.stone_woken.connect(func(_at: Vector2, _radius: float, _element: TypeData, _attack: AttackInfo) -> void: bursts.append(Engine.get_process_frames()))
	var spark: TechniqueData = load("res://data/moves/fire/flare.tres")
	if _config.errands[stone].element == spark.type:
		spark = load("res://data/moves/lightning/overclock.tres")
	_errands._wake_stone(stone, spark)
	await _frames(60)
	_check("la pietra scoppia due volte, una dopo l'altra", bursts.size() == 2 and bursts[1] - bursts[0] > 30, str(bursts))
	var levels: Array = range(3).map(func(m: int) -> int: return _levels.level_of(m))
	_errands._tasks[elite].is_out = true
	_errands.on_roamer_gone(elite)
	await _frames(3)
	var after: Array = range(3).map(func(m: int) -> int: return _levels.level_of(m))
	_check("l'élite dà anche un livello a tutti", range(3).all(func(m: int) -> bool: return after[m] == levels[m] + 1), "%s poi %s" % [levels, after])
	_check("la terra è infestata", int(_moor.ground_material.get_shader_parameter(&"quarter_kind")) == 3)


# 80 in fiore, 81 il fuoco, 82 l'acqua, 83 l'infestato: in aperta campagna, sul bordo, la mappa.
func _quarter_shots() -> void:
	var called: String = ["fiore", "fuoco", "acqua", "infestato"][_part - 80]
	var quarter: ZonesQuarterData = _config.quarter
	var place: StrongholdData = _config.strongholds.filter(func(one: StrongholdData) -> bool: return quarter.has(one.center))[0]
	var spot: Vector2 = place.center + Vector2(48.0, -30.0)
	_quarter._news_left = 0.5
	await _frames(50)
	await _still("quarto_%s_0_annuncio" % called)
	await _put(spot)
	_look(Vector2.UP)
	if _part == 81:
		# Davanti alla prima riga, che arriva.
		_look(-quarter.wind)
		for n: int in 4000:
			var far: float = _quarter.fire().distance_to(_at())
			if far > 3.0 and far < 9.0:
				break
			_quarter.fire().go(1.0)
	_horde.on_band_wanted(75, _at() + Vector2(0.0, -9.0), _crowd(40, 7.0), null, 0.0, 0.0)
	_horde.on_band_ordered(75, false)
	await _frames(70)
	await _still("quarto_%s_1_campagna" % called)
	if _part == 80:
		for i: int in _horde._count:
			if _horde._band[i] == 75 and i % 2 == 0:
				_horde._apply_damage(i, 999.0, 0, false, 1.0, false)
		await _frames(80)
		await _still("quarto_fiore_2_fiori")
	elif _part == 81:
		for n: int in 3:
			await _frames(100)
			await _still("quarto_fuoco_2_passa_%d" % n)
	elif _part == 82:
		var bolt: AttackInfo = AttackInfo.new(6.0, _storm.element, true)
		bolt.technique = load("res://data/moves/lightning/overclock.tres")
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _at() + Vector2(0.0, -9.0), _at() + Vector2(0.0, -9.0), 1.6, bolt)
		await _frames(2)
		await _still("quarto_acqua_2_salta")
	# Sul bordo, guardando dentro.
	await _put(Vector2(quarter.area.end.x + 5.0, -120.0))
	_look(Vector2.LEFT)
	await _frames(60)
	await _still("quarto_%s_3_bordo" % called)
	await _key(KEY_M)
	await _frames(20)
	await _still("quarto_%s_4_mappa" % called)


func _trick_shots() -> void:
	var marks: Array[StrongholdData.Landmark] = [StrongholdData.Landmark.STONES, StrongholdData.Landmark.OAK, StrongholdData.Landmark.SPRINGS, StrongholdData.Landmark.MILL, StrongholdData.Landmark.NEST, StrongholdData.Landmark.TOWER, StrongholdData.Landmark.BOG]
	var site: ZonesTricks.Site = _tricks.site_of(marks[_part - 24])
	var spot: Vector2 = [Vector2(-1.0, -3.0), Vector2(0.0, 13.0), Vector2(0.0, 3.0), Vector2(6.0, 9.0), Vector2(0.0, 4.0), Vector2(9.0, 6.6), Vector2(-8.0, -8.0)][_part - 24]
	await _put(site.place.center + spot)
	_look(Vector2.UP)
	await _frames(90)
	match _part:
		24:
			var blow: AttackInfo = AttackInfo.new(20.0, (load("res://data/moves/fire/flare.tres") as TechniqueData).type, true)
			blow.technique = load("res://data/moves/fire/flare.tres")
			blow.can_react = true
			_tricks.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, site.spot(2), site.spot(2), 3.5, blow.attack_type)
			await _frames(3)
			await _still("cosa_cerchio_1")
			_tricks.on_aim_area_changed(false, TechniqueData.Shape.CIRCLE, Vector2.ZERO, Vector2.ZERO, 0.0, null)
			_tricks.on_area_damage_requested(TechniqueData.Shape.CIRCLE, site.spot(2), site.spot(2), 3.5, blow)
			await _frames(9)
			await _still("cosa_cerchio_2")
		25, 26:
			site.left = site.trick.warning
			await _frames(roundi(site.trick.warning * 52.0))
			await _still("cosa_%d_1" % _part)
			await _until(func() -> bool: return site.left > site.trick.every * 0.9)
			await _frames(5 if _part == 25 else 16)
			await _still("cosa_%d_2" % _part)
		27:
			site.angle = 0.3
			await _frames(40)
			await _still("cosa_27_1")
			_look(Vector2.LEFT)
			await _frames(60)
			await _still("cosa_27_2")
		28:
			site.left = 1.6
			await _frames(60)
			await _still("cosa_28_1")
			await _until(func() -> bool: return site.flown > site.from.distance_to(site.to) * 0.45)
			await _still("cosa_28_2")
		29:
			_look(Vector2(1.0, -0.35).normalized())
			await _frames(60)
			await _still("cosa_29_1")
			await _key(KEY_E)
			await _frames(40)
			await _still("cosa_29_2")
		30:
			await _still("cosa_30_1")
			_tricks._dry(site, 2)
			await _frames(20)
			await _still("cosa_30_2")


func _shots_checks() -> void:
	await _frames(10)
	if _part >= 118:
		await _scene_shots()
		return
	if _part >= 115:
		await _altar_shots()
		return
	if _part >= 112:
		await _sight_shots()
		return
	if _part >= 109:
		await _boss_shots()
		return
	if _part >= 100:
		await _road_shots()
		return
	if _part >= 97:
		await _hour_shots()
		return
	if _part >= 93:
		await _blow_shots()
		return
	if _part >= 90:
		await _passage_shots()
		return
	if _part >= 84:
		await _obstacle_shots()
		return
	if _part >= 80:
		await _quarter_shots()
		return
	if _part >= 77:
		await _war_shots()
		return
	if _part >= 74:
		await _muster_shots()
		return
	if _part >= 71:
		await _colossus_shots()
		return
	if _part >= 68:
		await _rare_shots()
		return
	if _part >= 65:
		await _fog_shots()
		return
	if _part >= 61:
		await _storm_shots()
		return
	if _part >= 56:
		await _more_event_shots()
		return
	if _part >= 50:
		await _obstacle_shots()
		return
	if _part >= 46:
		await _event_shots()
		return
	if _part >= 44:
		await _relic_shots()
	elif _part >= 37:
		await _errand_shots()
		return
	if _part >= 31:
		if _part == 35:
			_giant.on_sleep_broken()
		await _giant_shots()
		return
	if _part >= 24:
		await _trick_shots()
		return
	if _part < 3:
		var place: StrongholdData = _config.strongholds[_part]
		var way: Vector2 = -place.center.normalized()
		await _put(place.center + way * (place.radius + 6.0))
		_look(-way)
		await _frames(40)
		await _shot("luogo_%d_arrivo" % _part)
		await _put(place.center + way * 8.0)
		_look(-way)
		await _frames(50)
		await _shot("luogo_%d_dentro" % _part)
	elif _part >= 13 and _part < 18:
		var place: StrongholdData = _place_of([StrongholdData.Landmark.TOWER, StrongholdData.Landmark.RIDGE, StrongholdData.Landmark.MILL, StrongholdData.Landmark.BOG, StrongholdData.Landmark.NEST][_part - 13])
		await _put(place.center + Vector2(0.0, place.rim(PI * 0.5).y + 5.0))
		_look(Vector2.UP)
		await _frames(40)
		await _shot("nuovo_%d_arrivo" % _part)
		await _put(place.center + Vector2(0.0, 5.0))
		await _frames(50)
		await _shot("nuovo_%d_dentro" % _part)
		_look(Vector2.from_angle(deg_to_rad(place.turn)) if place.half_width > 0.0 else Vector2.LEFT)
		await _frames(30)
		await _shot("nuovo_%d_lato" % _part)
	elif _part >= 19:
		# Da vicino e senza scritte, con lo sguardo più basso: la costruzione.
		var place: StrongholdData = _place_of([StrongholdData.Landmark.TOWER, StrongholdData.Landmark.RIDGE, StrongholdData.Landmark.MILL, StrongholdData.Landmark.BOG, StrongholdData.Landmark.NEST][_part - 19])
		for layer: Node in _game.find_children("*", "CanvasLayer", true, false):
			if not layer.scene_file_path.contains("hd2d"):
				(layer as CanvasLayer).visible = false
		_rig._look_tilt = 35.0
		_look(Vector2.UP)
		await _put(place.center + (Vector2(0.0, 3.0) if place.half_width <= 0.0 else Vector2(-14.0, 12.0)))
		await _frames(30)
		await _shot("vista_%d" % _part)
	elif _part == 18:
		await _frames(20)
		await _shot("partenza")
		await _key(KEY_M)
		await _frames(20)
		await _shot("mappa_cinque")
	elif _part == 3:
		await _put(_config.lair + Vector2(0.0, 13.0))
		_look(Vector2.UP)
		await _frames(10)
		await _shot("tana")
		await _put(Vector2(0.0, 233.0))
		_look(Vector2.DOWN)
		await _frames(10)
		await _shot("bordo")
	elif _part == 4:
		await _put(Vector2(30.0, 60.0))
		await _mount(KEY_1)
		_ride._momentum = 0.9
		_horde.on_band_wanted(50, _at() + Vector2(0.0, -10.0), _crowd(40, 3.5), null, 0.0, 0.0)
		await _walk(Vector2.UP, 42, true)
		await _shot("sella")
		await _key(KEY_M)
		await _frames(20)
		await _shot("mappa")
	elif _part == 6:
		var stones: StrongholdData = _config.strongholds[0]
		_war.debug_set_army(0, 118)
		await _put(stones.center + Vector2(10.0, 4.0))
		_look(Vector2.LEFT)
		await _frames(45)
		await _shot("guardiano_annuncio")
		_guard._left[0] = 0.0
		await _frames(35)
		await _shot("guardiano")
		_wound(5000.0)
		await _frames(50)
		await _shot("guardiano_caduto")
	elif _part == 7:
		var stones: StrongholdData = _config.strongholds[0]
		_war.debug_set_army(0, 80)
		await _put(stones.center + Vector2(8.0, 0.0))
		_look(Vector2.RIGHT)
		await _frames(int(_config.guardian_seconds * 60.0) + 40)
		_wound(5000.0)
		await _frames(10)
		_guard.on_pact_declined(_horde._guardians.keys()[0])
		await _mount(KEY_1)
		await _frames(int(_config.escape_delay * 60.0) - 20)
		await _shot("fuggiaschi_partono")
		var group: ZonesWar.March = _runners()[0]
		var way: Vector2 = group.center.direction_to(_config.strongholds[group.place].center)
		await _put(group.center - way * 11.0)
		_ride._momentum = 0.9
		await _walk(way, 60, true)
		await _shot("fuggiaschi_presi")
		await _key(KEY_M)
		await _frames(20)
		await _shot("fuggiaschi_mappa")
	elif _part == 8:
		await _put(_config.strongholds[0].center + Vector2(9.0, 8.0))
		_look(Vector2(-0.6, -0.8))
		_disarm()
		_war.debug_set_army(0, 60)
		await _frames(int(_config.guardian_seconds * 60.0) + 40)
		await _key(KEY_M)
		await _frames(20)
		await _shot("premi_mappa")
		await _key(KEY_M)
		_wound(5000.0)
		await _frames(10)
		_guard.on_pact_declined(_horde._guardians.keys()[0])
		await _frames(70)
		await _shot("premio_acceso")
		_prizes.on_pact_prompt_changed(-1)
		await _put(_prizes.spot(0) + Vector2(1.6, 1.4))
		_hud._news_left = 0.0
		await _frames(10)
		await _shot("premio_vicino")
	elif _part == 9:
		_config.strongholds[1].prize = _prize_of(ZonesPrizeData.Kind.EVOLUTION)
		await _key(KEY_F8)
		await _light_up(1)
		await _key(KEY_E)
		await _frames(50)
		await _shot("premio_evoluzione")
	elif _part == 10:
		_config.strongholds[1].prize = _prize_of(ZonesPrizeData.Kind.MOVES)
		await _light_up(1)
		await _key(KEY_E)
		await _frames(50)
		await _shot("premio_mosse_chi")
		await _key(KEY_2)
		await _frames(50)
		await _shot("premio_mosse_quale")
	elif _part == 11:
		await _put(_config.lair + Vector2(0.0, 19.0))
		_look(Vector2.UP)
		await _frames(15)
		await _shot("tana_chiusa")
		_war.stronghold_freed.emit(0)
		_war.stronghold_freed.emit(1)
		await _frames(45)
		await _shot("tana_si_apre")
		await _frames(100)
		await _put(_config.lair + Vector2(0.0, 5.0))
		_hud._news_left = 0.0
		await _frames(10)
		await _shot("tana_aperta")
		await _key(KEY_M)
		await _frames(20)
		await _shot("tana_mappa")
	elif _part == 12:
		_war.stronghold_freed.emit(0)
		_war.stronghold_freed.emit(1)
		_lair.on_run_clock_changed(700.0, 1200.0)
		await _put(_config.lair)
		await _frames(5)
		await _key(KEY_E)
		await _frames(50)
		await _shot("tana_conferma")
	else:
		_war.debug_set_army(2, 60)
		var spring: StrongholdData = _config.strongholds[2]
		await _put(spring.center + Vector2(14.0, 0.0))
		_look(Vector2.LEFT)
		await _frames(int(_config.guardian_seconds * 60.0) + 30)
		_wound(5000.0)
		await _frames(25)
		await _shot("liberata_onda")
		await _frames(110)
		await _shot("liberata")


# 37 il branco, 38 salvo, 39 la vena, 40 la pietra, 41 la zuffa, 42 mappa e chiamata, 43 mirare nel Focus.
func _errand_shots() -> void:
	if _part != 38 and _part != 40:
		_disarm()
	var kind: ZonesErrandData.Kind = [0, 0, 2, 3, 1, 0, 2][_part - 37] as ZonesErrandData.Kind
	var k: int = _errand(kind)
	var at: Vector2 = _config.errands[k].at
	_errands._next_call = 1000.0
	if _part == 37:
		_config.errands[k].notice = 1.0
		await _put(at + Vector2(0.0, 6.0))
		_look(Vector2.UP)
		await _frames(100)
		await _shot("branco_1_inseguito")
		await _frames(50)
		await _shot("branco_2_inseguito")
	elif _part == 38:
		await _put(at)
		await _frames(20)
		_horde.on_trample_requested(_at(), Vector2.UP, 5.0, 100000.0, 0)
		_errands.on_guards_changed(k, 0)
		await _frames(50)
		await _shot("branco_3_salvo")
		await _put(_config.strongholds[0].center)
		await _frames(150)
		await _shot("branco_4_combatte")
	elif _part == 39:
		_config.errands[k].vein = ZonesErrandData.Vein.SHELL
		await _put(at + Vector2(0.0, 7.0))
		_look(Vector2.UP)
		await _frames(60)
		await _shot("vena_1")
		for n: int in 3:
			_errands._strike_vein(k)
		await _frames(4)
		await _shot("vena_2_colpita")
		for n: int in 3:
			_errands._strike_vein(k)
		await _frames(25)
		await _shot("vena_3_spezzata")
	elif _part == 40:
		_config.errands[k].notice = 1.0
		await _put(at + Vector2(0.0, 7.0))
		_look(Vector2.UP)
		await _frames(50)
		await _shot("pietra_1_dorme")
		var other: TechniqueData = _hitter(false).duplicate()
		for one: EnemyData in _config.guardians:
			if one.types[0] != _config.errands[k].element:
				other.type = one.types[0]
				break
		_errands._wake_stone(k, other)
		await _frames(8)
		await _shot("pietra_2_reazione")
		await _frames(60)
		await _shot("pietra_3_dopo")
	elif _part == 41:
		var other: int = -1
		for n: int in _config.errands.size():
			if n != k and _config.errands[n].kind == kind:
				other = n
		_config.errands[k].notice = 1.0
		_config.errands[other].notice = 1.0
		await _put(at + Vector2(0.0, 8.0))
		_look(Vector2.UP)
		await _frames(50)
		await _shot("elite_1_vaga")
		_errands._tasks[other].center = _errands._tasks[k].center + Vector2(9.0, 0.0)
		await _put(_errands._tasks[k].center + Vector2(4.0, 9.0))
		await _frames(200)
		await _shot("elite_2_zuffa")
	elif _part == 42:
		_errands._next_call = 0.05
		await _frames(50)
		await _shot("chiamata")
		await _key(KEY_M)
		await _frames(20)
		await _shot("chiamata_mappa")
	else:
		await _put(at + Vector2(0.0, 6.0))
		_look(Vector2.UP)
		await _frames(45)
		_time.on_focus_granted(100.0)
		await _key(KEY_SPACE)
		await _frames(50)
		await _key(KEY_1)
		await _frames(10)
		await _key(KEY_ENTER)
		for n: int in 3:
			var over: InputEventMouseMotion = InputEventMouseMotion.new()
			over.position = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_moor.terrain, at))
			Input.parse_input_event(over)
			await _frames(20)
		await _shot("vena_4_mira")


# 31 la tana vuota e lui appena uscito, 35 intontito (sonno), 32 la zampata e l'apertura, 33 la caduta, 34 mirare nel Focus, 36 la zampa colpita.
func _giant_shots() -> void:
	_disarm()
	await _key(KEY_F7)
	_look(_at().direction_to(_config.lair))
	if _part == 31:
		await _frames(40)
		await _shot("gigante_1_tana_vuota")
	_lair.on_entered()
	await _put(_config.lair + _config.lair.direction_to(Vector2.ZERO) * 13.0)
	await _frames(30)
	if _part == 31:
		await _shot("gigante_3_uscito")
		return
	if _part == 35:
		_time.shot_landed.emit(0, _hitter(false), _giant._paw, _giant._paw, _giant._paw)
		await _frames(12)
		await _shot("gigante_2_intontito")
		return
	_giant._begin(ZonesGiant.Phase.CALM, 0.02)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
	if _part == 32:
		await _frames(int(_config.giant_warning * 48.0))
		await _shot("gigante_4_avviso")
	else:
		await _frames(20)
		_giant._left = 0.05
	await _put(_giant._paw + _config.lair.direction_to(Vector2.ZERO).rotated(0.9) * (_config.giant_radius + 2.0))
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.STUCK)
	if _part == 32:
		await _frames(8)
		await _shot("gigante_5_colpo")
	elif _part == 36:
		_time.shot_landed.emit(0, _hitter(true), _giant._paw, _giant._paw, _giant._paw)
		await _frames(25)
		await _shot("gigante_6_apertura")
		_look(Vector2.RIGHT)
		await _frames(40)
		await _shot("gigante_7_di_lato")
	elif _part == 34:
		await _frames(45)
		_time.debug_fill_focus() if _time.has_method("debug_fill_focus") else null
		await _key(KEY_SPACE)
		await _frames(50)
		await _key(KEY_1)
		await _frames(10)
		await _key(KEY_ENTER)
		for k: int in 3:
			var over: InputEventMouseMotion = InputEventMouseMotion.new()
			over.position = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_config.terrain if "terrain" in _config else null, _giant.open_paw()))
			Input.parse_input_event(over)
			await _frames(20)
		await _shot("gigante_8_focus")
	else:
		_giant.hits = _config.giant_stagger - 1
		var move: TechniqueData = _hitter(true)
		_time.shot_landed.emit(0, move, _giant._paw, _giant._paw, _giant._paw)
		await _frames(10)
		await _shot("gigante_9_cade")
		await _frames(100)
		await _shot("gigante_10_caduto")


# Le tre ore del giorno: un gruppo di nemici in campo aperto, la roccaforte nemica, e liberata.
# 100 la strada verde e chi corre accanto, 101 la stessa sulla mappa grande, 102 la scia di fiori,
# 103-108 le andature che si vedono.
func _road_shots() -> void:
	_disarm()
	if _part == 102:
		await _flower_shots()
		return
	if _part >= 103:
		await _gait_shots(["furetto_mascherato", "medusa_ciclope", "talpa_geode", "lemure", "tartaruga_cyborg", "tasso_occhi"][_part - 103])
		return
	_war._free(0)
	_war._free(1)
	await _frames(3)
	var road: Vector4 = ($Main/ZonesRoads as ZonesRoads).roads()[0]
	var from: Vector2 = Vector2(road.x, road.y)
	var way: Vector2 = from.direction_to(Vector2(road.z, road.w))
	await _put(from.lerp(Vector2(road.z, road.w), 0.3))
	await _frames(90)
	_look(way)
	await _still("strada_1_verde_a_meta")
	await _frames(200)
	if _part == 101:
		await _key(KEY_M)
		await _frames(20)
		await _still("strada_4_mappa")
		return
	await _mount(KEY_1)
	await _walk(way, 100)
	await _walk(way, 1)
	await _still("strada_2_creature")
	await _walk(way, 45)
	await _still("strada_3_creature")


func _flower_shots() -> void:
	var trail: ZonesTrail = $Main/ZonesTrail
	for k: int in trail._spots.size():
		for n: int in 16:
			var side: Vector2 = Vector2.from_angle(n * TAU / 16.0)
			var at: Vector2 = trail._spots[k] - side * 55.0
			if _config.errands[k].passage == null and maxf(absf(at.x), absf(at.y)) < 220.0 and not trail.flowers(at, side, trail._spots[k]).is_empty():
				await _put(at)
				await _mount(KEY_1)
				trail._wait = 0.0
				await _full(side.rotated(0.5))
				await _walk(side.rotated(0.5), 62)
				_look(side)
				await _still("fiori_1")
				await _walk(side, 40)
				await _still("fiori_2")
				return


func _gait_shots(line: String) -> void:
	await _put(Vector2(60.0, 60.0))
	await _ride_as(line, false)
	await _still("andatura_%s_1" % line)
	await _full(Vector2.LEFT)
	_horde.on_band_wanted(70, _at() + Vector2(-13.0, 0.0), _crowd(70, 8.0), null, 0.0, 0.0)
	if line == "tartaruga_cyborg":
		_horde._elite_at(_config.guardians[0], _at() + Vector2(-9.0, 0.0), 1.0)
	for n: int in 3:
		await _walk(Vector2.LEFT, 24)
		await _still("andatura_%s_%d" % [line, n + 2])


func _hour_shots() -> void:
	_disarm()
	var hour: int = _part - 97
	_day._ahead = _config.hours[hour].from + _config.hour_seconds if hour > 0 else 0.0
	var spot: Vector2 = _config.start.lerp(_config.strongholds[0].center, 0.45)
	await _put(spot)
	_look(Vector2.UP)
	_horde.on_band_wanted(75, spot + Vector2(0.0, -9.0), _crowd(40, 7.0), null, 0.0, 0.0)
	_horde.on_band_ordered(75, false)
	await _frames(60)
	await _still("ora_%d_campo" % hour)
	var place: StrongholdData = _config.strongholds[0]
	await _put(place.center + place.rim((spot - place.center).angle()) * 0.8)
	_look(_at().direction_to(place.center))
	await _frames(80)
	await _still("ora_%d_nemica" % hour)
	_moor._freeing[0] = 1
	_moor._reach[0] = ZonesMoor.WAVE_END - 1.0
	_horde.on_band_ordered(0, false)
	await _put(place.center + Vector2(0.0, 6.0))
	await _frames(80)
	await _still("ora_%d_libera" % hour)


# --- Chi c'è nella tana -----------------------------------------------------------------------

func _boss_checks() -> void:
	_disarm()
	var rampasso: BossData = _draw.only_boss
	var squad: Array[MonsterData] = _squad.monsters.duplicate()
	var before: ZonesConfig = _draw.draw("PROVA2", squad)
	_draw.only_boss = null
	var free: ZonesConfig = _draw.draw("PROVA2", squad)
	_check("il boss non cambia i luoghi di un codice", _told(before) == _told(free) and _spots(before) == _spots(free))
	_draw.only_places = PackedInt32Array()
	var counts: Dictionary[BossData, int] = {}
	var changed: int = 0
	var hopeless: int = 0
	var odd: int = 0
	for n: int in 400:
		var first: MonsterData = _roster()[n % _roster().size()]
		var drawn: ZonesConfig = _draw.draw("B%d" % n, [first])
		counts[drawn.boss] = counts.get(drawn.boss, 0) + 1
		changed += 1 if n % 10 == 0 and _draw.draw("B%d" % n, [first]).boss != drawn.boss else 0
		hopeless += 0 if _has_answer(drawn, first, drawn.boss) else 1
		for errand: ZonesErrandData in drawn.errands:
			if errand.kind == ZonesErrandData.Kind.VEIN and (errand.element != drawn.boss.types[0] or not _draw.chart.shell_of(drawn.boss.types).has(errand.shell)):
				odd += 1
	var told: String = ", ".join(counts.keys().map(func(boss: BossData) -> String: return "%s %d" % [boss.display_name, counts[boss]]))
	_check("escono tutti e quattro, nessuno di rado", counts.size() == 4 and counts.values().min() >= 50, told)
	_check("stesso codice e stesso primo mostro, stesso boss", changed == 0)
	_check("c'è sempre chi gli è superefficace: il primo mostro o un guardiano", hopeless == 0, "%d su 400" % hopeless)
	_check("le vene sono del boss uscito", odd == 0, "%d sbagliate" % odd)
	_draw.code = ""
	var last: BossData = null
	var again: int = 0
	for n: int in 80:
		var drawn: ZonesConfig = _draw.pick(squad)
		var others: bool = _draw.config.bosses.any(func(boss: BossData) -> bool: return boss != last and _has_answer(drawn, squad[0], boss))
		again += 1 if drawn.boss == last and others else 0
		last = drawn.boss
	_check("mai lo stesso boss due volte di fila, se un altro ha rimedio", again == 0, "%d su 80" % again)
	_draw.only_boss = rampasso
	_draw.only_places = OLD_PLACES
	# Le roccaforti lo svelano.
	var reveal: ZonesReveal = $Main/ZonesReveal
	_check("all'inizio non se ne sa niente, tranne cosa svela la prima", _map.state().sight.display_name == "???" and _map.state().sight.is_shadow and _map.state().sight.elements.is_empty() and _map.state().sight.next == "il suo primo elemento", _map.state().sight.next)
	_check("ma il duello sa già contro chi si combatte", _gate.snapshot().boss == _config.boss and _gate.snapshot().boss_notches == 0)
	_war.stronghold_freed.emit(0)
	_check("la prima dice un elemento, sotto l'annuncio", _hud.hint() == "Chi c'è nella tana? Un suo elemento è %s" % _config.boss.types[0].display_name and _map.state().sight.elements.size() == 1 and _map.state().sight.display_name == "???", _hud.hint())
	_war.stronghold_freed.emit(1)
	_check("la seconda dice chi è e a cosa è debole", _hud.hint().begins_with("Nella tana c'è %s: %s, debole a" % [_config.boss.title_inside(), _map.state().sight.element_names()]) and _map.state().sight.portrait != null and not _map.state().sight.is_shadow and not _map.state().sight.weak_to.is_empty() and _hud._news_more.begins_with("La tana"), _hud.hint())
	_war.stronghold_retaken.emit(1, 200)
	var line: String = _hud.hint()
	_war.stronghold_freed.emit(1)
	_check("se una ricade non si dimentica, e ripresa non lo ripete", line.is_empty() and _hud.hint().is_empty() and _map.state().sight.display_name == _config.boss.title(), line)
	_war.stronghold_freed.emit(2)
	_check("la terza dice i suoi attacchi", _map.state().sight.attacks.size() == _config.boss.attack_list().size() and _map.state().sight.special == _config.boss.special.display_name and _map.state().sight.notches == 0, ", ".join(_map.state().sight.attacks))
	_check("e la sua regola, se ne ha una", _map.state().sight.rule == (_config.boss.rule.display_name if _config.boss.rule != null else "") and (_config.boss.rule == null or _hud.hint().contains(_map.state().sight.rule)), _hud.hint())
	reveal.on_stronghold_freed(3)
	var one: int = _gate.snapshot().boss_notches
	reveal.on_stronghold_freed(4)
	_check("quarta e quinta: comincia con un colpo di Squilibrio, poi due", one == 1 and _gate.snapshot().boss_notches == 2 and _hud.hint() == "%s avrà già preso 2 colpi di Squilibrio" % _config.boss.title(), _hud.hint())
	_lair_screen.on_confirm_offered(1.125, 0.85, 0, 0, 0)
	var rows: String = str(_lair_screen.facts()[0].rows)
	_lair_screen._pick(1)
	_check("la conferma della tana dice debolezze e Squilibrio", rows.contains(_map.state().sight.weak_names()) and rows.contains("già preso 2"), rows)


# Se il primo mostro o uno dei guardiani gli è superefficace.
func _has_answer(drawn: ZonesConfig, first: MonsterData, boss: BossData) -> bool:
	return first.elements().any(func(element: TypeData) -> bool: return _draw.chart.hits_weakness(element, boss.types)) or drawn.strongholds.any(func(place: StrongholdData) -> bool: return _draw.chart.hits_weakness(place.guardian.types[0], boss.types))


func _spots(drawn: ZonesConfig) -> Array:
	return drawn.errands.map(func(errand: ZonesErrandData) -> Vector2: return errand.at)


# 112-114: la mappa grande con zero, due e cinque roccaforti libere; con l'ultima anche la conferma.
func _sight_shots() -> void:
	RenderingServer.render_loop_enabled = false
	_disarm()
	var count: int = [0, 2, 5][_part - 112]
	for k: int in count:
		_war.stronghold_freed.emit(k)
	await _frames(10)
	if count > 0:
		await _still("boss_annuncio_%d" % count)
	await _key(KEY_M)
	_map.board().opening().hurry()
	await _frames(20)
	await _still("boss_mappa_%d" % count)
	await _key(KEY_M)
	if count > 0:
		for vein: String in ["cuore", "guscio (Metallo)"]:
			_lair_screen.on_vein_broken(vein)
		_lair.confirm_offered.emit(1.125, 0.85, 5 - count, 0, 0)
		await _frames(60)
		await _still("boss_conferma_%d" % count)


func _boss_shots() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	_lair._open_up()
	_lair.on_entered()
	await _put(_config.lair + Vector2(0.0, 11.0))
	_look(Vector2.UP)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	await _frames(60)
	var called: String = "tana_%s_%d" % [_config.boss.resource_path.get_file().get_basename(), _part - 109]
	await _next_blow([ZonesGiant.Blow.STOMP, ZonesGiant.Blow.SWEEP, ZonesGiant.Blow.LINE][_part - 109])
	for share: float in [0.25, 0.5, 0.78, 0.94]:
		await _until(func() -> bool: return _giant.phase != ZonesGiant.Phase.WARNING or 1.0 - _giant._left / _giant._length >= share)
		await _still("%s_%d" % [called, roundi(share * 100.0)])
		if share == 0.5:
			for n: int in 16:
				var at: Vector2 = _giant.spot() + Vector2.from_angle(PI * 0.5 + TAU * n / 16.0) * 13.0
				if not _giant.threatens(at):
					await _put(at)
					break
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.STUCK)
	await _frames(8)
	await _still(called + "_w")
	await _frames(37)
	await _still(called + "_x")
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.LIFTING and _giant._left < _giant._length * 0.5)
	await _still(called + "_y")


# 93 la spazzata, 94 la mossa della linea, 95 la rabbia, 96 la terra trema alle 20:00 (poi: film, parte 9).
func _blow_shots() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	if _part == 96:
		await _put(Vector2(60.0, 60.0))
		_look(Vector2.UP)
		_run_system._elapsed = 1199.95
		await _frames(70)
		await _still("gigante_20_trema")
		return
	_lair._open_up()
	_lair.on_entered()
	await _put(_config.lair + Vector2(0.0, 11.0))
	_look(Vector2.UP)
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.CALM)
	await _frames(60)
	if _part == 95:
		_giant._begin(ZonesGiant.Phase.STUCK, 0.05)
		_giant.hits = ceili(_config.giant_stagger * _config.giant_rage_at)
		_giant.stagger_changed.emit(_giant.hits, _config.giant_stagger)
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.RAGING)
		await _frames(55)
		await _still("gigante_17_rabbia")
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
		await _dodge_giant()
		await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.WARNING)
		await _frames(40)
		await _still("gigante_18_secondo")
		return
	var called: String = "gigante_11_spazzata" if _part == 93 else "gigante_14_linea"
	await _next_blow(ZonesGiant.Blow.SWEEP if _part == 93 else ZonesGiant.Blow.LINE)
	await _until(func() -> bool: return _giant._left < _giant._length * 0.4)
	await _still(called + "_avviso")
	var spot: Vector2 = _giant.spot()
	await _put(spot + Vector2(0.0, 3.0) if _part == 93 else spot + Vector2(-6.0, 8.0))
	await _until(func() -> bool: return _giant._left < _giant._length * 0.06)
	await _still(called + "_passa")
	await _until(func() -> bool: return _giant.phase == ZonesGiant.Phase.STUCK)
	await _frames(5)
	await _still(called + "_colpo")
	await _frames(50)
	await _still(called + "_aperta")


func _crowd(count: int, wide: float) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for n: int in count:
		spots.append(Vector2.from_angle(n * 2.4) * wide * sqrt(float(n) / count))
	return spots


# --- Attrezzi ----------------------------------------------------------------------------------

func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# I mostri smettono di colpire: qui si contano solo i battuti della prova.
func _disarm() -> void:
	_squad.base_attack_fired.get_connections().map(func(link: Dictionary) -> void: _squad.base_attack_fired.disconnect(link["callable"]))
	_squad.base_area_attack_fired.get_connections().map(func(link: Dictionary) -> void: _squad.base_area_attack_fired.disconnect(link["callable"]))


func _living() -> int:
	var alive: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			alive += 1
	return alive


func _patrols(place: int) -> int:
	return _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.place == place and not march.is_column).size()


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


# Gira la camera perché guardi da quella parte.
func _look(way: Vector2) -> void:
	_rig._look_turn = rad_to_deg(-Vector2.UP.angle_to(way))
	_rig._turn = _rig._look_turn
	_rig.on_looked(Vector2.ZERO)


# Cammina per tanti fotogrammi verso un punto cardinale del mondo.
func _walk(way: Vector2, frames: int, keep: bool = false) -> void:
	_look(way)
	Input.action_press(&"move_up")
	await _frames(frames)
	if not keep:
		Input.action_release(&"move_up")
	else:
		Input.action_release.call_deferred(&"move_up")


func _speed(way: Vector2, frames: int) -> float:
	var from: Vector2 = _at()
	await _walk(way, frames)
	return from.distance_to(_at()) / (frames / 60.0)


func _mount(place: Key) -> void:
	await _key(place)
	await _frames(int(_config.mount_seconds * 60.0) + 5)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, called], 0.85)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("%s %s%s" % ["ok  " if good else "NO  ", what, "" if detail.is_empty() else " (%s)" % detail])
