class_name LinksTest
extends Node
## La partita vera coi colpi legati accesi (scenes/tests/test_links.tscn): si
## gioca come sempre, dalla scelta della squadra. I controlli del passo L4 (la
## raffica coi caratteri) partono solo con l'opzione, dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)

const GAME: PackedScene = preload("res://scenes/main.tscn")
const CONFIG: LinksConfig = preload("res://data/config/links.tres")
const HUNTER: ClassData = preload("res://data/classes/cacciatore.tres")
const TIME_SCENE: PackedScene = preload("res://scenes/time_system.tscn")

const DOWNPOUR: TechniqueData = preload("res://data/moves/water/downpour.tres")  # Apripista, cerchio
const SIROCCO: TechniqueData = preload("res://data/moves/air/sirocco.tres")  # Apripista, cono
const FLASH_STEP: TechniqueData = preload("res://data/moves/lightning/flash_step.tres")  # Apripista, scatto in linea
const CAN_OPENER: TechniqueData = preload("res://data/moves/metal/can_opener.tres")  # Spalla
const SECOND_WIND: TechniqueData = preload("res://data/moves/air/second_wind.tres")  # Spalla, non colpisce
const SKYBOLT: TechniqueData = preload("res://data/moves/lightning/skybolt.tres")
const BALL: TechniqueData = preload("res://data/moves/lightning/ball_lightning.tres")  # Valanga
const FLARE: TechniqueData = preload("res://data/moves/fire/flare.tres")
const POWDER_KEG: TechniqueData = preload("res://data/moves/fire/powder_keg.tres")
const GROUND_POUND: TechniqueData = preload("res://data/moves/earth/ground_pound.tres")
const UNDERMINE: TechniqueData = preload("res://data/moves/signatures/undermine.tres")
const PUFFBALL: TechniqueData = preload("res://data/moves/nature/puffball.tres")
const NEEDLESTORM: TechniqueData = preload("res://data/moves/air/needlestorm.tres")
const FAIRY_RING: TechniqueData = preload("res://data/moves/nature/fairy_ring.tres")
const BRAMBLE_PATCH: TechniqueData = preload("res://data/moves/nature/bramble_patch.tres")
const TRIPWIRE: TechniqueData = preload("res://data/moves/metal/tripwire.tres")
const THIRD_EYE: TechniqueData = preload("res://data/moves/signatures/third_eye.tres")
const HUMMINGBIRD: MonsterData = preload("res://data/monsters/colibri_vortice.tres")
const RIPOSTE: TechniqueData = preload("res://data/moves/signatures/riposte.tres")

## Specialista (Z), tre mostri.
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const HP: float = 1000000.0
const WAIT_LIMIT: float = 8.0
## Quanti controlli deve fare: se uno script si rompe a metà gruppo, ne mancano.
const EXPECTED_CHECKS: int = 93

var _game: Node
var _time: TimeSystem
var _squad: Squad
var _horde: HordeLinks
var _combat: CombatSystem
var _all_out: AllOutSystem
var _tamer: Tamer

var _checks: int = 0
var _failed: int = 0
var _clock: float = 0.0  # secondi di gioco
# Di quanto può ritardare una partenza: due fotogrammi (il più lungo visto).
var _slack: float = 0.05
var _order: int = 0
var _launches: Array[Dictionary] = []
var _shots: Array[LinkShot] = []
var _hits: Array[Dictionary] = []
var _waits: PackedFloat32Array = PackedFloat32Array()
var _windups: Array[Dictionary] = []


## Accende i colpi legati (o li spegne, con links vuoto) in chi ne ha bisogno.
## Nella partita vera (scenes/main.tscn) sono già accesi: un nodo nuovo che ha
## links_config va aggiunto lì e qui (lo controlla test_link_data).
static func turn_on(game: Node, links: LinksConfig) -> void:
	for system: String in ["Horde", "Squad", "TimeSystem", "AllOutSystem", "TechniqueWheel", "FocusCutIn", "AimPreview", "LinkView", "ProgressionSystem", "SquadSelect", "LearnMoveScreen", "EvolutionScreen", "PactScreen"]:
		game.get_node(system).set(&"links_config", links)


## Per le prove che non parlano dei colpi legati e contano numeri che loro
## cambierebbero. Va chiamata prima che la partita si prepari (_enter_tree).
static func turn_off(game: Node) -> void:
	turn_on(game, null)


func _ready() -> void:
	process_priority = 200
	_game = GAME.instantiate()
	turn_on(_game, CONFIG)
	add_child(_game)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		_run.call_deferred()


func _process(delta: float) -> void:
	if _time != null:
		_clock += delta * _time.sim_speed
		_slack = maxf(_slack, minf(delta, 0.1) * 2.0)


# Collega la prova alla partita e sceglie classe e squadra coi tasti.
func _prepare(keys: Array[Key]) -> void:
	_time = _game.get_node("TimeSystem")
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_all_out = _game.get_node("AllOutSystem")
	_tamer = _game.get_node("Tamer")
	# Niente nemici e niente livelli che arrivano da soli.
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for system: String in ["ProgressionSystem", "MonsterLevels"]:
		for link: Dictionary in _game.get_node(system).get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	_squad.technique_launched.connect(_on_launched)
	_squad.link_shot_started.connect(func(shot: LinkShot) -> void: _shots.append(shot))
	_squad.landing_awaited.connect(func(seconds: float) -> void: _waits.append(seconds))
	_combat.area_damage_requested.connect(_on_area)
	_time.windup_changed.connect(func(active: bool) -> void:
		if active:
			_windups.append({clock = _clock, order = _next()}))
	await _frames(5)
	for code: Key in keys:
		await _key(code)
	await _frames(20)


# Il verdetto: tutto giusto, e nessun gruppo fermo a metà. Poi si chiude.
func _finish(title: String, expected: int) -> void:
	var all_done: bool = _checks == expected
	if not all_done:
		print("[NO] controlli fatti: %d, attesi: %d (un gruppo si è fermato a metà?)" % [_checks, expected])
	var fine: bool = _failed == 0 and all_done
	print("%s: %s (%d controlli%s)" % [title, "tutto come previsto" if fine else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	get_tree().quit(0 if fine else 1)


func _run() -> void:
	await _prepare(START_KEYS)
	print("Colpi legati, la raffica vera")
	_check_landing()
	_check_time_alone()
	await _check_rhythm()
	await _check_waits()
	_hurry()
	await _check_places()
	await _check_lost_moves()
	await _check_long_shapes()
	await _check_cap()
	await _check_snowball()
	await _check_late_sizes()
	await _check_shots()
	await _check_levels()
	await _check_chain()
	await _check_tally()
	await _check_interruptions()
	await _check_falls()
	_check_cap_shown()
	await _check_meters()
	await _check_off()
	_finish("Colpi legati, la raffica", EXPECTED_CHECKS)


# --- Ascoltare --------------------------------------------------------------------

func _next() -> int:
	_order += 1
	return _order


func _on_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_launches.append({
		slot = slot, move = _squad._technique_sources[slot], live = technique, origin = origin, a = a, b = b,
		radius = technique.radius, width = technique.width, angle = technique.angle_degrees,
		range = technique.attack_range, shape = technique.shape, clock = _clock, order = _next(), linked = _horde._linked().size(),
	})


func _on_area(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.technique != null:
		_hits.append({live = attack.technique, shape = shape, a = a, size = size, clock = _clock, order = _next()})


func _forget() -> void:
	_launches.clear()
	_shots.clear()
	_hits.clear()
	_waits.clear()
	_windups.clear()


# Il primo colpo della mossa (vuoto = nessuno).
func _first_hit(live: TechniqueData) -> Dictionary:
	for hit: Dictionary in _hits:
		if hit.live == live:
			return hit
	return {}


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print(("[ok] " if ok else "[NO] ") + what + ("" if str(detail) == "" else "  (%s)" % [detail]))


func _near(x: float, y: float, slack: float = 0.001) -> bool:
	return absf(x - y) <= slack


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# Aspetta tanti secondi di gioco.
func _game_seconds(seconds: float) -> void:
	var until: float = _clock + seconds
	while _clock < until:
		await get_tree().process_frame


# Aspetta che succeda, al massimo WAIT_LIMIT secondi veri.
func _until(what: Callable, limit: float = WAIT_LIMIT) -> bool:
	var from: int = Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - from > limit * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# --- Preparare --------------------------------------------------------------------

# Colpo fermo, carica e pausa corti: per i controlli che non guardano il ritmo.
func _hurry() -> void:
	_time.config.hit_stop_seconds = 0.04
	_time.config.finale_hit_stop_seconds = 0.04
	_time.config.windup_seconds = 0.03
	_time.config.focus_reopen_delay = 0.03


# Le mosse di catalogo (o firme) del mostro, al posto di quelle che ha.
func _give(monster: int, moves: Array[TechniqueData]) -> void:
	_squad.set_start_moves(monster, moves)


func _slot(move: TechniqueData) -> int:
	return _squad._technique_sources.find(move)


func _live(move: TechniqueData) -> TechniqueData:
	return _squad._techniques[_slot(move)]


# Nemici fermi e fortissimi, uno per punto, al posto di quelli che ci sono.
func _enemies(points: PackedVector2Array) -> void:
	_horde._hp.fill(0.0)
	_horde._defeat_left.fill(0.0)
	_horde._dead_pending = _horde._count
	_horde._remove_dead()
	_horde._shots.clear()
	_horde._end_threads()
	_horde._report_count()
	_horde.spawn(points.size(), 0)
	for i: int in points.size():
		_horde._pos[i] = points[i]
		_horde._hp[i] = HP
		_horde._speed[i] = 0.0
		_horde._attack_damage[i] = 0.0


func _ring(center: Vector2, count: int, radius: float = 0.5) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in count:
		points.append(center + Vector2.from_angle(TAU * k / count) * radius)
	return points


# Apre il Focus, mette in coda le mosse ([mossa, punto]) e lo chiude, senza
# aspettare. Le linee e i coni guardano verso il punto, lunghi quanto la gittata.
func _queue(aims: Array) -> void:
	await _until(func() -> bool: return not _time._burst_lock and _squad._queue_slots.is_empty())
	_forget()
	_squad._cooldown_left.fill(0.0)
	_squad._held.fill(0)
	_squad._dashing.fill(0)
	_time.focus = _time.config.focus_max
	_time._set_focus_active(true)
	for aim: Array in aims:
		var slot: int = _slot(aim[0])
		var live: TechniqueData = _squad._techniques[slot]
		var a: Vector2 = aim[1]
		var b: Vector2 = aim[1]
		if live.shape == TechniqueData.Shape.LINE or live.shape == TechniqueData.Shape.CONE:
			a = _squad._world_positions[_squad._technique_owner[slot]]
			b = a + (b - a).normalized() * live.attack_range
		_squad.on_technique_confirmed(slot, a, b)
	if _squad._queue_slots.size() != aims.size():
		_check(false, "la coda è piena come chiesto", "%d di %d" % [_squad._queue_slots.size(), aims.size()])
	_time._set_focus_active(false)
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()


# La raffica intera, fino a dopo l'ultima mossa.
func _burst(aims: Array, after: float = 0.1) -> void:
	await _queue(aims)
	await _until(func() -> bool: return _launches.size() >= aims.size())
	await _game_seconds(after)


func _at(x: float, y: float = 0.0) -> Vector2:
	return _squad._tamer_pos + Vector2(x, y)


# Quanto è stata più grande del solito la mossa partita al posto k.
func _grown(k: int, number: String = "radius") -> float:
	var property: String = {radius = "radius", width = "width", angle = "angle_degrees", range = "attack_range"}[number]
	return _launches[k][number] / _launches[k].live.get(property) if k < _launches.size() else -1.0


# --- I controlli --------------------------------------------------------------------

# Quando arriva il colpo, mossa per mossa.
func _check_landing() -> void:
	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2(8.0, 0.0)
	_check(_near(GROUND_POUND.landing_seconds(from, to), 0.5) and _near(UNDERMINE.landing_seconds(from, to), 0.5), "salto e scavo arrivano dopo la strada alla loro velocità")
	_check(_near(POWDER_KEG.landing_seconds(from, to), 1.0), "Powder Keg quando finisce la miccia")
	_check(SKYBOLT.landing_seconds(from, to) == 0.0 and FLASH_STEP.landing_seconds(from, to) == 0.0 and TRIPWIRE.landing_seconds(from, to) == 0.0 and RIPOSTE.landing_seconds(from, to) == 0.0, "colpi, scatti e trappole subito")
	_check(GROUND_POUND.landing_seconds(to, to) == 0.0, "un salto sul posto subito")
	# La miccia ritarda solo i cerchi, come nel combattimento.
	var line: TechniqueData = POWDER_KEG.duplicate()
	line.shape = TechniqueData.Shape.LINE
	var pulse: TechniqueData = POWDER_KEG.duplicate()
	pulse.shape = TechniqueData.Shape.NO_AIM
	_check(line.landing_seconds(from, to) == 0.0 and _near(pulse.landing_seconds(from, to), 1.0), "la miccia vale per i cerchi, anche attorno al mostro")


# Il Tempo da solo: l'attesa non lo lascia mai fermo.
func _check_time_alone() -> void:
	var time: TimeSystem = TIME_SCENE.instantiate()
	time.links_config = CONFIG
	time.cut_in = null
	add_child(time)
	time.set_process(false)
	var ups: Array[float] = []
	var clock: Array[float] = [0.0]
	time.windup_changed.connect(func(active: bool) -> void:
		if active:
			ups.append(clock[0]))
	var step: Callable = func(seconds: float) -> void:
		for n: int in roundi(seconds * 60.0):
			clock[0] += time.sim_speed / 60.0
			time._process(1.0 / 60.0)
	var start: Callable = func(queue: PackedInt32Array) -> void:
		time._set_focus_active(true)
		time.on_technique_queue_changed(queue)
		time._set_focus_active(false)
		(step.call(0.5))
		ups.clear()
		clock[0] = 0.0
		time.on_technique_queue_changed(queue.slice(1))
	start.call(PackedInt32Array([0, 1]))
	time.on_landing_awaited(1.0)
	time.on_technique_launched(0, SKYBOLT, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	step.call(3.0)
	_check(ups.size() == 1 and ups[0] >= 1.0 and ups[0] <= 1.0 + _slack, "la carica dopo un colpo lento comincia quando è arrivato, una volta", ups)
	_check(time.sim_speed == 1.0, "poi il tempo riparte")
	# La coda si svuota mentre si aspetta (KO).
	start.call(PackedInt32Array([0, 1]))
	time.on_landing_awaited(1.0)
	time.on_technique_launched(0, SKYBOLT, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	step.call(0.7)
	time.on_technique_queue_changed(PackedInt32Array())
	step.call(3.0)
	_check(ups.is_empty() and time.sim_speed == 1.0 and not time._burst_lock, "coda vuota durante l'attesa: niente carica, e il Focus si riapre", [ups, time.sim_speed, time._burst_lock])
	# Un'attesa rimasta non tocca la raffica dopo.
	time._landing_left = 5.0
	time._windup_due = true
	time._set_focus_active(true)
	time.on_technique_queue_changed(PackedInt32Array([0]))
	ups.clear()
	clock[0] = 0.0
	time._set_focus_active(false)
	_check(ups.size() == 1, "una raffica nuova non aspetta il colpo di quella prima", ups)
	step.call(1.0)
	# Il level-up ferma l'attesa.
	start.call(PackedInt32Array([0, 1]))
	time.on_landing_awaited(1.0)
	time.on_technique_launched(0, SKYBOLT, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	step.call(0.8)
	time.on_level_up_changed(true)
	step.call(5.0)
	var during: int = ups.size()
	time.on_level_up_changed(false)
	step.call(2.0)
	_check(during == 0 and ups.size() == 1 and ups[0] >= 1.0, "col level-up aperto l'attesa si ferma, poi riprende", [during, ups])
	# Fine della partita e duello.
	for end: Callable in [time.on_duel_announced.bind(1.0), time.on_run_ended.bind(true, 1.0)]:
		time._duel = false
		start.call(PackedInt32Array([0, 1]))
		time.on_landing_awaited(0.2)
		time.on_technique_launched(0, SKYBOLT, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		step.call(0.1)
		end.call()
		step.call(3.0)
		_check(ups.is_empty() and time.sim_speed == 0.0, "se la partita finisce durante l'attesa non parte nessuna carica", ups)
	time.queue_free()


# Due mosse che colpiscono subito partono col ritmo di sempre.
func _check_rhythm() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	_enemies(_ring(_at(6.0), 4))
	var gaps: Array[float] = []
	for links: LinksConfig in [null, CONFIG]:
		turn_on(_game, links)
		await _burst([[FLARE, _at(6.0)], [SKYBOLT, _at(6.0)], [BALL, _at(6.0)]])
		gaps.append(_launches[1].clock - _launches[0].clock)
		gaps.append(_launches[2].clock - _launches[1].clock)
	_check(gaps.all(func(gap: float) -> bool: return gap > 0.169 and gap <= 0.18 + _slack), "due mosse normali partono a 0,18 s, coi colpi legati spenti e accesi", gaps)
	_check(_waits.is_empty(), "e nessuna aspetta")


# I colpi lenti: la mossa dopo parte quando sono arrivati, al massimo dopo 1 s.
func _check_waits() -> void:
	_give(0, [POWDER_KEG])
	_give(1, [SKYBOLT])
	_give(2, [GROUND_POUND])
	_enemies(_ring(_at(6.0), 4))
	await _burst([[POWDER_KEG, _at(6.0)], [SKYBOLT, _at(6.0)]])
	var keg: Dictionary = _first_hit(_live(POWDER_KEG))
	var bolt: Dictionary = _first_hit(_live(SKYBOLT))
	var gap: float = _launches[1].clock - _launches[0].clock
	_check(not keg.is_empty() and not bolt.is_empty() and keg.order < bolt.order, "Powder Keg e poi Skybolt: prima lo scoppio, poi il fulmine")
	# Dal 2026-12-23 il ralenti è sullo scoppio, non sul lancio: si aggiunge dopo.
	var slow: float = _time.config.hit_stop_seconds * _time.config.hit_stop_speed
	_check(gap >= 0.99 and gap <= 1.0 + slow + _slack, "dopo un secondo e il ralenti dello scoppio", gap)
	_check(_waits.size() == 1 and _near(_waits[0], 1.0), "la squadra dice quanto si aspetta", _waits)
	_check(_windups.size() == 2 and not keg.is_empty() and _windups[1].order > keg.order, "la carica del secondo colpo comincia dopo lo scoppio")
	# Tante distanze: il colpo prima è sempre arrivato, anche per un fotogramma.
	_hurry()
	var wrong: PackedStringArray = PackedStringArray()
	for n: int in 12:
		var target: Vector2 = _squad._world_positions[2] + Vector2.from_angle(n * 1.1) * (0.4 + 1.2 * n)
		await _burst([[GROUND_POUND, target], [SKYBOLT, _at(6.0)]])
		var landing: float = _launches[0].origin.distance_to(target) / _live(GROUND_POUND).dash_speed
		var landed: Dictionary = _first_hit(_live(GROUND_POUND))
		var wait: float = _launches[1].clock - _launches[0].clock
		if landed.is_empty() or _windups.size() < 2 or landed.order > _windups[1].order or landed.order > _launches[1].order or wait > maxf(landing, 0.18) + _slack:
			wrong.append("%.2f s: %.2f" % [landing, wait])
	_check(wrong.is_empty(), "un salto di ogni lunghezza arriva prima della carica e della mossa dopo", wrong)
	# Lunghissimo: dopo 1 s la mossa dopo parte lo stesso.
	await _burst([[GROUND_POUND, _squad._world_positions[2] + Vector2(40.0, 0.0)], [SKYBOLT, _at(6.0)]], 2.5)
	gap = _launches[1].clock - _launches[0].clock
	_check(gap >= 0.99 and gap <= 1.0 + _slack and _shots[0].landing > 2.0, "l'attesa non supera 1 s, ma il colpo dice quando arriva davvero", [gap, _shots[0].landing])
	# L'ultima non fa aspettare nessuno.
	await _burst([[SKYBOLT, _at(6.0)], [POWDER_KEG, _at(6.0)]], 1.2)
	_check(_waits.is_empty() and _near(_shots[1].landing, 1.0), "un colpo lento in fondo non fa aspettare", _waits)


# Il posto in coda decide il carattere, e la misura vale solo per il lancio.
func _check_places() -> void:
	_give(0, [DOWNPOUR])
	_give(1, [CAN_OPENER])
	_give(2, [SKYBOLT, FLARE])
	_enemies(_ring(_at(6.0), 4))
	var plain: float = _live(DOWNPOUR).radius
	await _burst([[DOWNPOUR, _at(6.0)], [FLARE, _at(6.0)]])
	_check(_near(_grown(0), 1.6), "Apripista al primo posto: raggio x1,6", _grown(0))
	var hit: Dictionary = _first_hit(_live(DOWNPOUR))
	_check(not hit.is_empty() and _near(hit.size, plain * 1.6), "e il colpo è davvero così grande", hit)
	_check(_live(DOWNPOUR).radius == plain, "subito dopo ha il numero di prima")
	_check(_near(_grown(1), 1.0), "la seconda è normale", _grown(1))
	await _burst([[FLARE, _at(6.0)], [DOWNPOUR, _at(6.0)]])
	_check(_near(_grown(1), 1.0), "Apripista al secondo posto: niente", _grown(1))
	await _burst([[CAN_OPENER, _at(6.0)], [SKYBOLT, _at(6.0)], [FLARE, _at(6.0)]])
	_check(_near(_grown(0), 1.0) and _near(_grown(1), 1.6) and _near(_grown(2), 1.0), "Spalla allarga solo quella dopo", [_grown(0), _grown(1), _grown(2)])
	# Tre mosse dello stesso mostro.
	_give(2, [DOWNPOUR, CAN_OPENER, SKYBOLT])
	_give(0, [FLARE])
	_give(1, [BALL])
	await _burst([[CAN_OPENER, _at(6.0)], [SKYBOLT, _at(6.0)], [DOWNPOUR, _at(6.0)]])
	_check(_near(_grown(1), 1.6) and _near(_grown(2), 1.0), "anche con un mostro solo", [_grown(1), _grown(2)])


# Le mosse perse (KO) non contano: i posti sono quelli veri.
func _check_lost_moves() -> void:
	_give(0, [FLARE])
	_give(1, [DOWNPOUR])
	_give(2, [SKYBOLT])
	await _queue([[FLARE, _at(6.0)], [DOWNPOUR, _at(6.0)], [SKYBOLT, _at(6.0)]])
	_squad.on_monster_knocked_out(0)
	await _until(func() -> bool: return _launches.size() == 2)
	_check(_launches[0].move == DOWNPOUR and _near(_grown(0), 1.6), "persa la prima, la seconda è la prima", _grown(0))
	_squad.on_monster_revived(0, true)
	# Una Spalla persa a metà raffica non allarga quella dopo; Downpour, seconda, no.
	_give(1, [CAN_OPENER])
	await _queue([[FLARE, _at(6.0)], [CAN_OPENER, _at(6.0)], [SKYBOLT, _at(6.0)]])
	await _until(func() -> bool: return _launches.size() == 1)
	_squad.on_monster_knocked_out(1)
	await _until(func() -> bool: return _launches.size() == 2)
	_check(_launches[1].move == SKYBOLT and _near(_grown(1), 1.0) and _shots[1].last, "una Spalla persa non allarga quella dopo", _grown(1))
	_squad.on_monster_revived(1, true)
	# Persa l'ultima, quella prima diventa l'ultima: la Spalla non vale più.
	await _queue([[FLARE, _at(6.0)], [CAN_OPENER, _at(6.0)], [SKYBOLT, _at(6.0)]])
	await _until(func() -> bool: return _launches.size() == 1)
	_squad.on_monster_knocked_out(2)
	await _until(func() -> bool: return _launches.size() == 2)
	_check(_shots[1].last and _shots[1].active.is_empty(), "persa l'ultima, la Spalla in fondo non vale", _shots[1].active)
	_squad.on_monster_revived(2, true)
	# Le mosse cambiano posto nell'elenco a metà raffica.
	_give(0, [FLARE, SIROCCO])
	_give(1, [CAN_OPENER])
	await _queue([[CAN_OPENER, _at(6.0)], [SKYBOLT, _at(6.0)]])
	await _until(func() -> bool: return _launches.size() == 1)
	_give(0, [FLARE])
	await _until(func() -> bool: return _launches.size() == 2)
	_check(_launches[1].move == SKYBOLT and _near(_grown(1), 1.6), "anche se l'elenco delle mosse cambia a metà", _grown(1))


# Coni e linee: larghezza per intero, lunghezza metà.
func _check_long_shapes() -> void:
	_give(0, [SIROCCO])
	_give(1, [FLASH_STEP])
	_give(2, [FLARE])
	for move: TechniqueData in [SIROCCO, FLASH_STEP]:
		await _burst([[move, _at(6.0)], [FLARE, _at(6.0)]])
		var name: String = move.display_name
		var wide: String = "angle" if move == SIROCCO else "width"
		_check(_near(_grown(0, wide), 1.6) and _near(_grown(0, "range"), 1.3), "%s al primo posto: x1,6 di larghezza, x1,3 di lunghezza" % name, [_grown(0, wide), _grown(0, "range")])
		var reach: float = (_launches[0].b - _launches[0].a).length()
		_check(_near(reach, _live(move).attack_range * 1.3, 0.01), "%s arriva davvero più lontano, una volta sola" % name, reach / _live(move).attack_range)


# Mai più di 2,2 volte la misura fuori dalla raffica, potenziamenti compresi.
func _check_cap() -> void:
	_give(0, [SKYBOLT])
	_give(1, [CAN_OPENER])
	_give(2, [BALL])
	_squad._technique_upgrades[_slot(SKYBOLT)] = {&"point_strike_burst": 1}
	var plain: float = _live(SKYBOLT).radius
	await _burst([[SKYBOLT, _at(6.0)], [BALL, _at(6.0)]])
	_check(_near(_grown(0), 2.0), "il potenziamento Raffica da solo: x2", _grown(0))
	await _burst([[CAN_OPENER, _at(6.0)], [SKYBOLT, _at(6.0)], [BALL, _at(6.0)]])
	_check(_near(_grown(1), 2.2), "con una Spalla prima: x2,2 e non x3,2", _grown(1))
	_check(_live(SKYBOLT).radius == plain, "poi torna com'era")
	# Un cono già allungato dal suo potenziamento (x2) non si allunga ancora.
	_give(0, [SIROCCO])
	_squad._technique_upgrades[_slot(SIROCCO)] = {&"cone_burst": 1}
	await _burst([[SIROCCO, _at(6.0)], [BALL, _at(6.0)]])
	var reach: float = (_launches[0].b - _launches[0].a).length() / _live(SIROCCO).attack_range
	_check(_near(_grown(0, "range"), 2.0) and _near(reach, 2.0, 0.01), "un cono col suo potenziamento: lungo x2, contato una volta", [_grown(0, "range"), reach])
	# Occhi sulle strisce: Third Eye diventa un cerchio.
	var eyes: PassiveData = PassiveData.new()
	eyes.effect = PassiveData.Effect.STRIPE_EYES
	var before: PassiveData = _squad._passives[0]
	_squad.set_passive(0, eyes)
	_give(0, [THIRD_EYE])
	var circle: float = _live(THIRD_EYE).attack_range
	await _burst([[CAN_OPENER, _at(6.0)], [THIRD_EYE, _at(6.0)], [BALL, _at(6.0)]])
	_check(_launches[1].shape == TechniqueData.Shape.NO_AIM and _near(_launches[1].radius, circle * 1.3), "Third Eye tutto attorno cresce come il suo cono", _launches[1].radius / circle)
	_check(_shots[1].point.is_equal_approx(_launches[1].origin), "e il suo centro è il mostro")
	var huge: LinksConfig = CONFIG.duplicate()
	huge.helper_scale = 5.0
	turn_on(_game, huge)
	await _burst([[CAN_OPENER, _at(6.0)], [THIRD_EYE, _at(6.0)], [BALL, _at(6.0)]])
	turn_on(_game, CONFIG)
	_check(_near(_launches[1].radius, circle * 1.6), "e mai oltre il tetto dei coni, x1,6", _launches[1].radius / circle)
	_check(_live(THIRD_EYE).shape == TechniqueData.Shape.CONE and _live(THIRD_EYE).attack_range == circle, "poi torna un cono")
	_squad.set_passive(0, before)


# Valanga conta i legati che ci sono quando parte, dopo che la mossa prima si è
# chiusa (e magari ha spezzato la catena).
func _check_snowball() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	var near: PackedVector2Array = _ring(_at(6.0), 5)
	_enemies(near)
	await _burst([[FLARE, _at(6.0)], [BALL, _at(6.0)]])
	_check(_near(_grown(1), 1.35), "Valanga con 5 legati: x1,35", _grown(1))
	await _game_seconds(2.5)
	await _burst([[BALL, _at(6.0)], [FLARE, _at(6.0)]])
	_check(_near(_grown(0), 1.0), "per prima niente", _grown(0))
	# La seconda spezza la catena e si chiude solo quando parte la Valanga.
	var slow: LinksConfig = CONFIG.duplicate()
	slow.settle_seconds = 10.0
	turn_on(_game, slow)
	near.append_array(_ring(_at(-6.0), 2))
	_enemies(near)
	await _burst([[FLARE, _at(6.0)], [SKYBOLT, _at(-6.0)], [BALL, _at(6.0)]])
	_check(_near(_grown(2), 1.14), "se la mossa prima spezza la catena contano i 2 nuovi, non i 5 di prima", _grown(2))
	turn_on(_game, CONFIG)


# Quello che scoppia dopo il lancio tiene la misura del lancio.
func _check_late_sizes() -> void:
	_give(0, [CAN_OPENER])
	_give(1, [PUFFBALL])
	_give(2, [FLARE])
	_enemies(_ring(_at(-9.0), 1))
	var target: Vector2 = _at(8.0)
	await _burst([[CAN_OPENER, _at(-9.0)], [PUFFBALL, target], [FLARE, _at(-9.0)]])
	_enemies([CombatSystem.trap_spots(_live(PUFFBALL), _launches[1].origin, target)[0]])
	await _game_seconds(0.2)
	var burst: Dictionary = _first_hit(_live(PUFFBALL))
	_check(not burst.is_empty() and _near(burst.size, _live(PUFFBALL).burst_radius * 1.6), "i funghi di Puffball dopo una Spalla scoppiano più grandi", burst)
	# Senza Spalla, e se intanto la mossa cambia (una carta), come sempre.
	_combat._traps.clear()
	await _burst([[PUFFBALL, target]])
	_squad._techniques[_slot(PUFFBALL)].burst_radius *= 1.5
	_hits.clear()
	_enemies([CombatSystem.trap_spots(_live(PUFFBALL), _launches[0].origin, target)[1]])
	await _game_seconds(0.2)
	burst = _first_hit(_live(PUFFBALL))
	_check(not burst.is_empty() and burst.size == _live(PUFFBALL).burst_radius, "senza, quanto dice la mossa in quel momento", burst)
	_combat._traps.clear()
	# Fairy Ring col suo Finale: le vesce che lascia.
	_give(1, [FAIRY_RING])
	var ring: TechniqueData = _live(FAIRY_RING)
	ring.finale_traps = 3
	ring.hit_radius = 0.7
	ring.burst_radius = 1.5
	ring.duration = 1.0
	_squad._technique_bases[_slot(FAIRY_RING)].hit_radius = 0.7
	_squad._technique_bases[_slot(FAIRY_RING)].burst_radius = 1.5
	_enemies(_ring(_at(-9.0), 1))
	await _burst([[CAN_OPENER, _at(-9.0)], [FAIRY_RING, target], [FLARE, _at(-9.0)]], 1.2)
	# Con un legato (Valanga) e la Spalla.
	var grown: float = _grown(1)
	_check(grown > 1.6 and _combat._traps.size() == 3 and _near(_combat._traps[0][1], ring.hit_radius * grown), "le vesce di Fairy Ring nascono più grandi", grown)
	_hits.clear()
	if not _combat._traps.is_empty():
		_enemies([_combat._traps[0][0]])
	await _game_seconds(0.2)
	burst = _first_hit(ring)
	_check(not burst.is_empty() and _near(burst.size, ring.burst_radius * grown), "e scoppiano più grandi", burst)
	_combat._traps.clear()
	# Needlestorm: gli aghi cercano nel raggio del lancio.
	_give(1, [NEEDLESTORM])
	var needles: Array[int] = [0]
	var count: Callable = func(_o: Vector2, _d: Vector2, attack: AttackInfo, _b: bool, _r: float, _n: int, _p: float) -> void:
		if attack.technique != null and attack.technique == _live(NEEDLESTORM):
			needles[0] += 1
	_squad.base_attack_fired.connect(count)
	var reach: float = _live(NEEDLESTORM).radius
	_enemies(PackedVector2Array([target + Vector2(reach * 1.4, 0.0)]))
	await _burst([[NEEDLESTORM, target]], 0.8)
	var alone: int = needles[0]
	await _game_seconds(4.5)
	needles[0] = 0
	await _burst([[CAN_OPENER, _at(-9.0)], [NEEDLESTORM, target], [FLARE, _at(-9.0)]], 0.8)
	_check(alone == 0 and needles[0] >= 3, "gli aghi di Needlestorm dopo una Spalla arrivano più in là, per tutta la tempesta", [alone, needles[0]])
	_squad.base_attack_fired.disconnect(count)
	await _game_seconds(4.5)


# L'annuncio: uno per mossa, anche per chi non colpisce, coi suoi dati.
func _check_shots() -> void:
	_give(0, [SECOND_WIND])
	_give(1, [TRIPWIRE])
	_give(2, [BRAMBLE_PATCH])
	_enemies(_ring(_at(6.0), 4))
	var starts: Array[int] = []
	var listen: Callable = func(_shot: LinkShot) -> void: starts.append(_next())
	_squad.link_shot_started.connect(listen)
	await _burst([[SECOND_WIND, _at(6.0)], [TRIPWIRE, _at(6.0)], [BRAMBLE_PATCH, _at(6.0)]])
	_squad.link_shot_started.disconnect(listen)
	_check(_shots.size() == 3 and range(3).all(func(k: int) -> bool: return _shots[k].technique == _launches[k].live and starts[k] < _launches[k].order), "un annuncio per mossa, prima del lancio, con la stessa tecnica")
	_check(not _shots[0].strikes and not _shots[1].strikes and _shots[2].strikes, "dice chi colpisce al lancio")
	_check(not _shots[0].last and not _shots[1].last and _shots[2].last, "e chi è l'ultima")
	_check(_shots[0].active == [MoveCharacterData.Id.HELPER] and _shots[1].active.is_empty() and _shots[2].active.is_empty(), "e i caratteri che valgono in quel posto", [_shots[0].active, _shots[1].active, _shots[2].active])
	_check(_shots.all(func(shot: LinkShot) -> bool: return shot.gem == null and not shot.double_hit and shot.landing == 0.0), "ancora niente gemme")
	_check(_shots[0].point.is_equal_approx(_launches[0].origin) and _shots[2].point.is_equal_approx(_launches[2].origin), "il centro di una senza mira è il mostro")
	var wire: Vector2 = (_at(6.0) - _launches[1].a).normalized() * _live(TRIPWIRE).attack_range
	_check(_shots[1].point.is_equal_approx(_launches[1].a + wire * 0.5), "quello di una linea è a metà di dove si è mirato, come per chi colpisce", _shots[1].point)
	# Dove atterra lo scatto verso il domatore, e il primo del lampo.
	_give(0, [RIPOSTE])
	_give(1, [load("res://data/moves/lightning/forked_lightning.tres")])
	_give(2, [POWDER_KEG])
	await _burst([[RIPOSTE, _at(6.0)], [_squad._technique_sources[_slot(load("res://data/moves/lightning/forked_lightning.tres"))], _at(6.0)], [POWDER_KEG, _at(6.0)]], 1.2)
	_check(range(3).all(func(k: int) -> bool: return _shots[k].point.is_equal_approx(_launches[k].a)), "scatto al domatore, lampo e cerchio: dove colpiscono", _shots.map(func(shot: LinkShot) -> Vector2: return shot.point))


# Una mossa ingrandita può prenderne più di quanti si legano: la scritta no.
func _check_cap_shown() -> void:
	var view: LinkView = _game.get_node("LinkView")
	var shot: LinkShot = LinkShot.new()
	shot.ran = true
	view.clear()
	view.on_link_shot_started(shot)
	view.on_links_hit(113, _at(0.0))
	_check(view.pop_text() == "%d LEGATI" % CONFIG.max_links, "la scritta non dice più legati del massimo", view.pop_text())
	view.clear()


# Con Chiusura un attacco base corre lungo i fili, ma resta un colpo solo per
# Ardore (furetto) e Battito (colibrì).
func _check_meters() -> void:
	_give(1, [GROUND_POUND])
	_enemies(_ring(_at(6.0), 6))
	await _burst([[GROUND_POUND, _at(6.0)]], 1.2)
	_check_meter(0, _squad.ardor_of, _squad._set_ardor, _squad.monsters[0].ardor_per_thrust, "una stoccata del furetto accende l'Ardore una volta sola", func(attack: AttackInfo) -> void:
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[0], _horde._pos[0], 0.05, attack))
	var before: MonsterData = _squad.monsters[2]
	_squad.monsters[2] = HUMMINGBIRD
	_check_meter(2, _squad.heartbeat_of, _squad._set_heartbeat, HUMMINGBIRD.heartbeat_per_needle, "un ago del colibrì alza il Battito una volta sola", func(attack: AttackInfo) -> void:
		_horde.hit_first_enemy(_horde._pos[0], 0.05, attack))
	_squad.monsters[2] = before


func _check_meter(monster: int, meter: Callable, reset: Callable, step: float, what: String, strike: Callable) -> void:
	reset.call(monster, 0.0)
	var from: float = meter.call(monster)
	var life: float = _horde._hp[3]
	strike.call(_squad._base_attack(monster, _squad.monsters[monster]))
	_check(_horde._closer_on and _horde._linked().size() == 6 and _horde._hp[3] < life and _near(meter.call(monster) - from, step), "Chiusura: " + what, [from, meter.call(monster), step])


# Un livello che arriva proprio col colpo non si perde.
func _check_levels() -> void:
	_give(0, [DOWNPOUR])
	_give(1, [FLARE])
	var before: float = _live(DOWNPOUR).radius
	var grow: Callable = func(_slot_now: int, technique: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void:
		if technique == _live(DOWNPOUR):
			_squad._technique_bases[_slot(DOWNPOUR)].radius *= 1.1
			_squad._refresh_monster(0)
	_squad.technique_launched.connect(grow)
	await _burst([[DOWNPOUR, _at(6.0)], [FLARE, _at(6.0)]])
	_squad.technique_launched.disconnect(grow)
	_check(_near(_live(DOWNPOUR).radius, before * 1.1), "una misura che cresce durante il lancio resta", _live(DOWNPOUR).radius / before)


# La catena vera, con mosse vere: il secondo colpo ne tocca uno e arriva a tutti.
func _check_chain() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_give(2, [GROUND_POUND])
	var points: PackedVector2Array = _ring(_at(6.0), 6, 1.8)
	_enemies(points)
	var ran: Array[int] = []
	var listen: Callable = func(count: int, _point: Vector2) -> void: ran.append(count)
	_horde.links_hit.connect(listen)
	var aside: Vector2 = _at(6.0) + Vector2(1.8, 0.0) + Vector2(_live(FLARE).radius, 0.0)
	await _burst([[SKYBOLT, _at(6.0)], [FLARE, aside]])
	_check(_squad._linked == 6 and _horde._linked().size() == 6, "la squadra sa quanti sono i legati", _squad._linked)
	_check(ran == [6], "il secondo colpo ne tocca uno e arriva a tutti", ran)
	# Nel Focus i fili aspettano.
	await _until(func() -> bool: return not _time._burst_lock)
	_time._set_focus_active(true)
	await _until(func() -> bool: return false, 2.5)
	_check(_horde._linked().size() == 6, "a Focus aperto i fili aspettano", [_horde._linked().size(), _horde._links_left, _horde._focus_open])
	_time._set_focus_active(false)
	await _game_seconds(2.2)
	_check(_squad._linked == 0, "poi finiscono, e la squadra lo sa", _squad._linked)
	# Un colpo lento lega quando arriva, e la mossa dopo corre.
	ran.clear()
	await _burst([[GROUND_POUND, _at(6.0)], [FLARE, aside]])
	_check(ran == [6], "anche dopo un colpo che arriva tardi", ran)
	_horde.links_hit.disconnect(listen)


# Il conto che la partita automatica scrive nel registro.
func _check_tally() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	var points: PackedVector2Array = _ring(_at(6.0), 6, 1.8)
	points.append_array(_ring(_at(-14.0), 2))
	_enemies(points)
	await _until(func() -> bool: return _horde._linked().is_empty(), 5.0)
	var tally: LinkTally = LinkTally.new(_squad, _horde, _time, _game.get_node("ProgressionSystem"))
	await _burst([[SKYBOLT, _at(6.0)], [FLARE, _at(6.0) + Vector2(1.8 + _live(FLARE).radius, 0.0)]])
	_check(tally.bursts == {2: 1} and tally.reached == PackedInt32Array([6]) and tally.most_linked == 6 and tally.broken == 0, "il conto: una raffica di due mosse, il secondo colpo ne prende 6", [tally.bursts, tally.reached, tally.most_linked, tally.broken])
	_check(tally.characters == {"Raccolto": 1}, "i caratteri che sono valsi", tally.characters)
	await _burst([[SKYBOLT, _at(-14.0)]])
	await _game_seconds(0.5)
	_check(tally.bursts == {2: 1, 1: 1} and tally.broken == 1 and tally.reached.size() == 1, "una mossa lontana dai legati: catena spezzata", [tally.bursts, tally.broken, tally.reached])
	_time.focus = 10.0
	_time.on_focus_granted(0.0)
	_horde.linked_knocked_down.emit(2)
	_horde.link_focus_requested.emit(12.0)
	_check(tally.fall_focus == 10.0 and tally.harvest_focus == 12.0, "il Focus tornato dalle cadute e da Raccolto", [tally.fall_focus, tally.harvest_focus])
	_time.focus = _time.config.focus_max - 4.0
	_time.on_focus_granted(0.0)
	_horde.linked_knocked_down.emit(1)
	_check(tally.fall_focus == 14.0, "conta solo quello che entra nella barra", tally.fall_focus)
	var card: CardData = (load("res://data/cards/gemma.tres") as CardData).make_offer(0, "Scintillo", null, 1)
	card.display_name = "Gemma Prestito su Flare"
	(_game.get_node("ProgressionSystem") as ProgressionSystem).card_applied.emit(card)
	_check(tally.gems == PackedStringArray(["Gemma Prestito su Flare (Scintillo)"]), "e le gemme prese", tally.gems)


# KO e pause mentre si aspetta un colpo lento, nella partita vera.
func _check_interruptions() -> void:
	_give(0, [POWDER_KEG])
	_give(1, [SKYBOLT])
	await _queue([[POWDER_KEG, _at(6.0)], [SKYBOLT, _at(6.0)]])
	await _until(func() -> bool: return _launches.size() == 1)
	await _game_seconds(0.3)
	_squad.on_monster_knocked_out(1)
	var free: bool = await _until(func() -> bool: return not _time._burst_lock and _time.sim_speed == 1.0, 3.0)
	_check(free and _launches.size() == 1, "il mostro dopo va KO durante l'attesa: il gioco riparte e il Focus si riapre")
	_squad.on_monster_revived(1, true)
	await _queue([[POWDER_KEG, _at(6.0)], [SKYBOLT, _at(6.0)]])
	await _until(func() -> bool: return _launches.size() == 1)
	await _game_seconds(0.3)
	_time.on_level_up_changed(true)
	await _until(func() -> bool: return false, 1.5)
	var during: int = _launches.size()
	_time.on_level_up_changed(false)
	await _until(func() -> bool: return _launches.size() == 2)
	var keg: Dictionary = _first_hit(_live(POWDER_KEG))
	_check(during == 1 and _launches.size() == 2 and not keg.is_empty() and keg.order < _launches[1].order, "un level-up durante l'attesa: tutto si ferma, poi l'ordine è giusto")


# Le cadute lungo i fili: 25 Focus e 20 di carica per raffica.
func _check_falls() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_enemies(_ring(_at(40.0), 1))
	await _until(func() -> bool: return not _time._burst_lock)
	_all_out.on_class_chosen(HUNTER)
	var fall: Callable = func(count: int) -> Array[float]:
		_time.focus = 10.0
		_all_out.charge = 5.0
		_horde.linked_knocked_down.emit(count)
		return [_time.focus - 10.0, _all_out.charge - 5.0]
	await _burst([[FLARE, _at(6.0)]])
	_check(fall.call(2) == [10.0, 8.0], "due cadute lungo i fili: come sempre")
	_check(fall.call(20) == [15.0, 12.0], "altre venti: fino a 25 Focus e 20 di carica in tutto")
	_check(fall.call(20) == [0.0, 0.0], "poi basta")
	_time._set_focus_active(true)
	await _frames(3)
	_time._set_focus_active(false)
	_check(fall.call(20) == [0.0, 0.0], "aprire e chiudere il Focus a vuoto non ricomincia il conto")
	await _burst([[SKYBOLT, _at(6.0)]])
	_check(fall.call(20) == [25.0, 20.0], "la raffica dopo può darne altri", )
	_time.focus = 10.0
	_all_out.charge = 5.0
	_horde.enemies_knocked_down.emit(10)
	_check(_time.focus == 60.0 and _all_out.charge == 45.0, "le cadute di sempre non hanno il tetto", [_time.focus, _all_out.charge])
	await _burst([[FLARE, _at(6.0)]])
	_all_out._class = null
	_check(fall.call(5)[1] == 0.0, "senza il Cacciatore le cadute non caricano l'All-Out")
	for listener: String in ["Sounds", "CameraRig", "FocusCinema"]:
		_check(_horde.linked_knocked_down.is_connected(Callable(_game.get_node(listener), "on_enemies_knocked_down")), "%s sente anche le cadute lungo i fili" % listener)
	# Linfa e Raccolto.
	_tamer.hp = 10
	_horde.link_heal_requested.emit(0.1)
	_check(_tamer.hp == 10 + ceili(_tamer.data.max_hp * 0.1), "Linfa cura il domatore", _tamer.hp)
	_time.focus = 10.0
	_horde.link_focus_requested.emit(12.0)
	_check(_time.focus == 22.0, "Raccolto ridà Focus", _time.focus)


# Spenti: nessun annuncio, nessuna attesa, nessuna misura.
func _check_off() -> void:
	turn_on(_game, null)
	_give(0, [CAN_OPENER])
	_give(1, [POWDER_KEG])
	_give(2, [DOWNPOUR])
	_enemies(_ring(_at(6.0), 4))
	await _burst([[POWDER_KEG, _at(6.0)], [CAN_OPENER, _at(6.0)], [DOWNPOUR, _at(6.0)]], 1.2)
	_check(_shots.is_empty() and _waits.is_empty(), "spenti: nessun annuncio e nessuna attesa")
	_check(range(3).all(func(k: int) -> bool: return _grown(k) == 1.0), "nessuna misura cambia")
	# Anche senza legami la raffica guarda lo scoppio prima di passare oltre (2026-12-23).
	var gap: float = _launches[1].clock - _launches[0].clock
	_check(gap >= 0.99 and gap <= 1.0 + 0.18 + _slack, "la mossa dopo Powder Keg aspetta solo che si sia visto lo scoppio", gap)
	_check(_horde._linked().is_empty(), "nessun legato")
