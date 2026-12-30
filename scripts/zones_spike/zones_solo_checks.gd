extends Node
## I controlli della prova "partire da soli" (docs/superpowers/plans/2026-12-27-collezione-q1-partire-da-soli.md):
## la creatura vicino alla partenza, dal sorteggio al patto. Gira in scenes/moor_solo.tscn.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_zones_solo.tscn -- --quit-at-end
## A pezzi, da lanciare insieme: --only=draw|choice|prints|signs|lair|meet|leave. Con --shots=<cartella> [--hour=1|2 --code=XXXXXX] e lo schermo finto fotografa i momenti e basta.

const EXPECTED: int = 109
const CODES: int = 30

@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: ZonesHorde = $Main/Horde
@onready var _first: ZonesFirst = $Main/ZonesFirst
@onready var _hud: ZonesFirstHud = $Main/ZonesFirstHud
@onready var _lair_screen: ZonesLairScreen = $Main/ZonesLairScreen
@onready var _errands: ZonesErrands = $Main/ZonesErrands
@onready var _view: ZonesTracksView = $Main/ZonesTracksView
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _squad: Squad = $Main/Squad
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _pact_screen: PactScreen = $Main/PactScreen
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _notices: HudNotices = ($Main/Hud as Hud).piece(HudMessage.Zone.NOTICE)

var _config: ZonesConfig
# La traccia che la prova segue.
var _k: int = 0
var _field: PackedInt32Array = PackedInt32Array()
var _radar: PackedVector2Array = PackedVector2Array()
var _shots: String = ""
var _only: String = ""
var _hour: int = 0
## Una partita in cui due delle tre creature nascono abbastanza vicine da vedersi tutte e due stando
## in mezzo. Cambia se il roster si allunga: lo dice il primo controllo della scelta.
var _code: String = "PROVA1"
var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	CollectionSandbox.enter()
	# Le domande hanno la loro prova (test_questions.tscn).
	($Main/SquadSelect as ZonesSquadSelect).questions_first = false
	var draw: ZonesDraw = $Main/ZonesDraw
	draw.with_events = false
	draw.with_storm = false
	draw.with_quarter = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--hour="):
			_hour = int(arg.trim_prefix("--hour="))
		if arg.begins_with("--code="):
			_code = arg.trim_prefix("--code=")
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ZonesHud as ZonesHud).landmarks_changed.connect(func(spots: PackedVector2Array, _colors: PackedColorArray, _sizes: PackedFloat32Array) -> void: _radar = spots)
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)
	($Main/MonsterLevels as MonsterLevels).on_xp_scaled(0.0)
	_reserve.field_changed.connect(func(field: PackedInt32Array, _out: PackedInt32Array) -> void: _field = field)
	_draw.code = _code
	await _frames(5)
	for code: Key in [KEY_1, KEY_Z, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	_config = ($Main/ZonesWar as ZonesWar).config
	if not _shots.is_empty():
		await _photograph()
		get_tree().quit()
		return
	# I colpi veri della squadra la batterebbero prima del tempo.
	for wire: Signal in [_squad.base_attack_fired, _squad.base_area_attack_fired]:
		for link: Dictionary in wire.get_connections():
			wire.disconnect(link["callable"])
	var groups: Dictionary[String, Callable] = {"draw": _draw_checks, "choice": _choice_checks, "prints": _print_checks, "signs": _sign_checks, "lair": _lair_checks, "meet": _meet_and_pact, "leave": _decline_and_leave}
	for group: String in groups:
		if _only.is_empty() or _only == group:
			await groups[group].call()
	OS.remove_logger(_errors)
	CollectionSandbox.leave()
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	if _only.is_empty() and _checks != EXPECTED:
		_check("i controlli sono tutti", false, "%d su %d" % [_checks, EXPECTED])
	print("DA SOLI, LA PRIMA CREATURA: %d controlli, %d sbagliati" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- Davanti alla tana --------------------------------------------------------------------------

const ALONE: String = "Hai un mostro solo: nel duello, se va a terra è finita."


# Quello che c'è scritto sotto una delle due strade.
func _lair_words(way: int = 0) -> String:
	return " ".join(_lair_screen.board()._ways[way].lines.map(func(line: Array) -> String: return line[0]))


func _lair_checks() -> void:
	_lair_screen.on_confirm_offered(1.0, 1.0, 4, 2, 2)
	await _seconds(1.0)
	_check("da solo la conferma della tana avvisa", _lair_words().contains(ALONE) and not _lair_words(1).contains(ALONE), _lair_words())
	_check("e dice ancora quello che si lascia indietro", (_lair_screen.facts()[0] as ChoiceFacts).sentence.begins_with("Lasci indietro 4 roccaforti"))
	_lair_screen._pick(1)
	await _frames(3)


func _meet_and_pact() -> void:
	await _meet_checks()
	await _pact_checks()


func _decline_and_leave() -> void:
	await _decline_checks()
	await _leave_checks()


# --- Il sorteggio -------------------------------------------------------------------------

func _draw_checks() -> void:
	var lines: Array[MonsterData] = []
	for kind: EnemyData in _draw.config.guardians:
		if not lines.has(kind.monster):
			lines.append(kind.monster)
	var solo: ZonesSoloConfig = _draw.solo
	var wrong: Dictionary[String, int] = {}
	for told: String in ["number", "own", "hard", "cover", "new", "apart", "far", "tight", "road", "same", "changed", "plain"]:
		wrong[told] = 0
	var seen: Dictionary[MonsterData, bool] = {}
	var new_first: int = 0
	var tried: int = 0
	for first: int in lines.size():
		var one: MonsterData = lines[first]
		var fair: Array[MonsterData] = lines.filter(func(line: MonsterData) -> bool: return line != one and not _draw.chart.is_resisted(one.primary_type, line.elements(0)))
		for n: int in CODES:
			var code: String = "SOLO%02d" % n
			var tamer_class: ClassData = ($Main/SquadSelect as SquadSelect).roster.classes[n % 3]
			_draw.solo = null
			var plain: ZonesConfig = _drawn(code, [one], tamer_class)
			_draw.solo = solo
			wrong["plain"] += 0 if plain.first_kinds.is_empty() and plain.first_spots.is_empty() else 1
			for count: int in [0, 1, 4, lines.size() - 1, lines.size()]:
				var kept: Array[MonsterData] = []
				for k: int in count:
					kept.append(lines[(first + k * (1 + 2 * (n % 2))) % lines.size()])
				_draw.on_collection_told(kept, null, null)
				var drawn: ZonesConfig = _drawn(code, [one], tamer_class)
				tried += 1
				var three: Array[MonsterData] = []
				for kind: EnemyData in drawn.first_kinds:
					three.append(kind.monster)
					seen[kind.monster] = true
				if three.size() != solo.tracks or drawn.first_spots.size() != solo.tracks or three.any(func(line: MonsterData) -> bool: return three.count(line) > 1):
					wrong["number"] += 1
					continue
				wrong["own"] += 1 if three.has(one) else 0
				wrong["hard"] += 1 if three.any(func(line: MonsterData) -> bool: return not fair.has(line)) else 0
				var covers: Callable = func(line: MonsterData) -> bool: return ZonesOffers.covers(_draw.chart, one, line)
				wrong["cover"] += 1 if fair.any(covers) and not three.any(covers) else 0
				var lacks: Callable = func(line: MonsterData) -> bool: return not kept.has(line)
				wrong["new"] += 1 if fair.any(lacks) and not three.any(lacks) else 0
				new_first += 1 if count == lines.size() - 1 and lacks.call(three[0]) else 0
				for k: int in three.size():
					var spot: Vector2 = drawn.first_spots[k]
					for other: int in k:
						var turn: float = (spot - drawn.start).angle_to(drawn.first_spots[other] - drawn.start)
						wrong["apart"] += 1 if absf(rad_to_deg(turn)) < solo.tracks_apart - 0.1 else 0
					var away: float = spot.distance_to(drawn.start)
					wrong["far"] += 1 if away < solo.creature_far.x - 0.1 or away > solo.creature_far.y + 0.1 else 0
					wrong["tight"] += 1 if _room(drawn, spot) < solo.creature_clear - 0.1 or maxf(absf(spot.x), absf(spot.y)) > 225.0 else 0
					for errand: ZonesErrandData in drawn.errands:
						wrong["road"] += 1 if Geometry2D.get_closest_point_to_segment(errand.at, drawn.start, spot).distance_to(errand.at) < solo.tracks_clear - 0.1 else 0
				if n % 5 == 0:
					var again: ZonesConfig = _drawn(code, [one], tamer_class)
					wrong["same"] += 0 if again.first_kinds == drawn.first_kinds and again.first_spots == drawn.first_spots else 1
				wrong["changed"] += 1 if _told(plain) != _told(drawn) else 0
	_draw.on_collection_told([], null, null)
	print("%d partite sorteggiate" % tried)
	_check("ogni volta tre creature di linee diverse", wrong["number"] == 0, str(wrong["number"]))
	_check("mai la linea che si ha già in squadra", wrong["own"] == 0, str(wrong["own"]))
	_check("nessuna resiste ai suoi colpi", wrong["hard"] == 0, str(wrong["hard"]))
	_check("almeno una copre una debolezza del primo", wrong["cover"] == 0, str(wrong["cover"]))
	_check("almeno una manca alla collezione, finché ce n'è una adatta", wrong["new"] == 0, str(wrong["new"]))
	_check("e non sta sempre nella stessa direzione", new_first > 0 and new_first < lines.size() * CODES * 0.7, str(new_first))
	_check("escono tutte le linee", seen.size() == lines.size(), str(seen.size()))
	_check("in tre direzioni ben diverse", wrong["apart"] == 0, str(wrong["apart"]))
	_check("a poca strada dalla partenza", wrong["far"] == 0, str(wrong["far"]))
	_check("fuori da luoghi, tana e attività, e dentro la mappa", wrong["tight"] == 0, str(wrong["tight"]))
	_check("la strada non passa in mezzo a un'attività coi suoi nemici", wrong["road"] == 0, str(wrong["road"]))
	_check("con lo stesso codice sono le stesse, negli stessi posti", wrong["same"] == 0, str(wrong["same"]))
	_check("il resto della partita è quello di sempre", wrong["changed"] == 0, str(wrong["changed"]))
	_check("e nella partita di sempre non ci sono", wrong["plain"] == 0, str(wrong["plain"]))


func _drawn(code: String, team: Array[MonsterData], tamer_class: ClassData) -> ZonesConfig:
	_draw.on_class_chosen(tamer_class)
	return _draw.draw(code, team)


# Tutto quello che il sorteggio decide, a parole.
func _told(drawn: ZonesConfig) -> String:
	var parts: Array = [drawn.start, drawn.lair, drawn.boss.resource_path if drawn.boss != null else ""]
	for place: StrongholdData in drawn.strongholds:
		parts.append([place.display_name, place.center, place.army, place.element.display_name if place.element != null else "", place.guardian.resource_path if place.guardian != null else "", place.prize.resource_path if place.prize != null else ""])
	for errand: ZonesErrandData in drawn.errands:
		parts.append([errand.kind, errand.at, errand.stops])
	for relic: RelicData in drawn.relics:
		parts.append(relic.resource_path)
	return str(parts)


func _room(drawn: ZonesConfig, spot: Vector2) -> float:
	var room: float = spot.distance_to(drawn.lair) - drawn.lair_radius
	for place: StrongholdData in drawn.places:
		room = minf(room, place.depth(spot))
	for errand: ZonesErrandData in drawn.errands:
		room = minf(room, spot.distance_to(errand.at))
	return room


# --- La scelta -----------------------------------------------------------------------------

func _choice_checks() -> void:
	await _put(_config.start)
	await _seconds(1.0)
	_check("all'inizio sono tre, tutte da scegliere", _first.tracks().size() == 3 and _first.chosen() == -1 and _first.tracks().all(func(one: ZonesFirst.Track) -> bool: return one.state == ZonesFirst.State.WAITING))
	_check("e tutte sul radar", _first.tracks().all(func(one: ZonesFirst.Track) -> bool: return _radar.has(one.at)))
	await _seconds(20.0)
	_check("gli élite vaganti aspettano al loro posto", not _roamers().is_empty() and _roamed(_homes()) == 0.0, "%.1f" % _roamed(_homes()))
	# In mezzo a due.
	var pair: Vector2i = _nearest_pair()
	var a: ZonesFirst.Track = _first.tracks()[pair.x]
	var b: ZonesFirst.Track = _first.tracks()[pair.y]
	await _put((a.at + b.at) * 0.5)
	await _until(func() -> bool: return _creature(pair.x) >= 0 and _creature(pair.y) >= 0)
	await _seconds(3.0)
	var life: Callable = func(k: int) -> float: return _horde._hp[_creature(k)] / _draw.solo.creature_life
	_check("in mezzo a due sono in campo tutte e due, e non si è ancora scelto", _creature(pair.x) >= 0 and _creature(pair.y) >= 0 and _first.chosen() == -1, "distanti %.0f: oltre 85 serve un altro codice" % a.at.distance_to(b.at))
	_check("ognuna al suo posto, intera", _horde._pos[_creature(pair.x)].distance_to(_config.first_spots[pair.x]) < 1.5 and _horde._pos[_creature(pair.y)].distance_to(_config.first_spots[pair.y]) < 1.5 and life.call(pair.x) > 0.99 and life.call(pair.y) > 0.99)
	# Colpite nello stesso momento: la più vicina.
	await _put((a.at + b.at) * 0.5 + (b.at - a.at).normalized() * 6.0)
	_wound(5.0, pair.x)
	_wound(5.0, pair.y)
	_k = pair.y
	await _frames(3)
	_check("colpite insieme, si sceglie la più vicina", _alone(), str(_first.chosen()))
	var away: float = _horde._pos[_creature(pair.x)].distance_to(_at())
	await _seconds(1.0)
	var now: float = _horde._pos[_creature(pair.x)].distance_to(_at()) if _creature(pair.x) >= 0 else -1.0
	_check("l'altra scappa", now > away + 3.0, "da %.0f a %.0f" % [away, now])
	_wound(1000.0, pair.x)
	await _frames(5)
	_check("buttata a terra mentre scappa sparisce: la scelta è una", _pact._kinds.is_empty() and _first.chosen() == pair.y and _creature(pair.x) < 0)
	# A terra tutte e due nello stesso fotogramma: il patto è con una sola.
	await _again()
	await _put((a.at + b.at) * 0.5 + (b.at - a.at).normalized() * 6.0)
	await _until(func() -> bool: return _creature(pair.x) >= 0 and _creature(pair.y) >= 0)
	_wound(1000.0, pair.x)
	_wound(1000.0, pair.y)
	_k = pair.y
	await _frames(5)
	_check("a terra insieme, resta la più vicina", _alone() and _mine().state == ZonesFirst.State.DOWN and _pact._kinds.keys() == [_mine().elite], str(_pact._kinds.size()))
	# Lontana e ritrovata.
	await _again()
	_k = pair.y
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	_wound(50.0, pair.y)
	await _frames(3)
	var left: Vector2 = _horde._pos[_creature(pair.y)]
	await _put(left + (left - _config.start).normalized() * 90.0)
	await _frames(20)
	_check("la scelta resta anche se ci si allontana", _alone() and _mine().state == ZonesFirst.State.WAITING and absf(_mine().share - 0.5) < 0.1, "%.2f" % _mine().share)
	# Colpita da lontano.
	await _again()
	await _put(_mine().at + Vector2(30.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	_check("a trenta passi si può ancora cambiare idea", _first.chosen() == -1)
	_wound(5.0)
	await _frames(3)
	_check("colpita da lontano è scelta", _alone(), str(_first.chosen()))
	# Avvicinandosi, senza colpirla.
	await _again()
	await _put(_mine().at + (_config.start - _mine().at).normalized() * (_draw.solo.creature_near + 2.0))
	await _until(func() -> bool: return _creature() >= 0)
	await _seconds(1.0)
	var still: bool = _first.chosen() == -1
	await _put(_mine().at + (_config.start - _mine().at).normalized() * (_draw.solo.creature_near - 2.0))
	await _frames(3)
	_check("arrivando vicino è scelta, prima no", still and _alone(), str(_first.chosen()))
	var bones: EliteBones = _horde.get_parent().get_node(^"EliteBones") as EliteBones
	var her: int = _horde._elite_id[_creature()]
	await _until(func() -> bool: return bones.body_of(her) != null and bones.body_of(her).visible)
	_check("ha il suo corpo di ossa, piccolo com'è lei", bones.body_of(her) != null and bones.body_of(her).visible and absf(bones.body_of(her).body.scale.y - _draw.solo.creature_size) < 0.05)
	# Orda piena.
	await _again()
	var room: int = _horde.config.capacity
	_horde.config.capacity = 0
	await _put(_mine().at + Vector2(30.0, 0.0))
	await _seconds(1.0)
	var held: bool = _creature() < 0 and _mine().is_there() and _mine().at == _config.first_spots[_k] and _first.chosen() == -1
	_horde.config.capacity = room
	await _until(func() -> bool: return _creature() >= 0)
	_check("con l'orda piena aspetta il suo turno, poi compare", held and _creature() >= 0)
	await _again()
	# Chi va a cercare un élite vagante lo trova lo stesso.
	var roamer: int = _roamers()[0]
	await _put(_config.errands[roamer].at + Vector2(14.0, 0.0))
	await _seconds(3.0)
	_check("un élite vagante a cui si va vicino è in campo, e se ne accorge", _errands._tasks[roamer].is_out and _errands._tasks[roamer].is_alerted)
	await _again()


# --- Le impronte ---------------------------------------------------------------------------

func _print_checks() -> void:
	await _put(_config.start)
	await _seconds(4.0)
	var solo: ZonesSoloConfig = _draw.solo
	var ends: int = 0
	var loose: int = 0
	var back: int = 0
	var apart: int = 0
	var drawings: Dictionary[int, bool] = {}
	for k: int in 3:
		var spots: PackedVector2Array = _view.path(k)
		var goal: Vector2 = _config.first_spots[k]
		ends += 0 if absf(spots[0].distance_to(_config.start) - solo.print_from) < 1.0 and absf(spots[-1].distance_to(goal) - solo.print_to) < solo.print_step + 0.5 else 1
		var many: Array[Transform3D] = _view.placed(k)
		_check("la fila %d ha un'impronta per passo" % k, many.size() == spots.size() and spots.size() > 12, str(spots.size()))
		drawings[_view.drawing(k)] = true
		loose += 0 if solo.print_lines[_view.drawing(k)] == _first.tracks()[k].kind.monster else 1
		for n: int in many.size():
			var way: Vector3 = -many[n].basis.z
			back += 0 if Vector2(way.x, way.z).normalized().dot((spots[mini(n + 1, spots.size() - 1)] - spots[maxi(n - 1, 0)]).normalized()) > 0.95 else 1
			if n > 0:
				apart += 0 if absf(spots[n].distance_to(spots[n - 1]) - solo.print_step) < solo.print_step * 0.15 else 1
	_check("partono dai piedi e finiscono poco prima della creatura", ends == 0, str(ends))
	_check("ognuna ha il disegno della sua linea", drawings.size() == 3 and loose == 0)
	_check("guardano dove si va, una attaccata all'altra", back == 0 and apart == 0, "%d %d" % [back, apart])
	_check("c'è un disegno per ogni linea", solo.print_lines.size() == _draw.config.guardians.size() and _draw.config.guardians.all(func(kind: EnemyData) -> bool: return solo.print_lines.has(kind.monster)))
	_check("si vedono tutte e tre", [0, 1, 2].all(func(k: int) -> bool: return _view.strength(k) == 1.0))
	var ran: float = _view.clock()
	_time.sim_speed_changed.emit(0.0)
	await _frames(10)
	_check("a gioco fermo la luce non corre", _view.clock() == ran)
	_time.sim_speed_changed.emit(_time.sim_speed)
	await _put(_mine().at + (_config.start - _mine().at).normalized() * (_draw.solo.creature_near - 2.0))
	await _until(func() -> bool: return _alone())
	await _seconds(solo.print_fade * 0.5)
	var half: bool = _others().all(func(k: int) -> bool: return _view.strength(k) > 0.05 and _view.strength(k) < 0.95)
	await _seconds(solo.print_fade)
	_check("scelta una, le altre si spengono piano e la sua resta", half and _others().all(func(k: int) -> bool: return _view.strength(k) == 0.0) and _view.strength(_k) == 1.0)
	($Main/ZonesEntrance as ZonesEntrance).staged_changed.emit(true)
	var hidden: bool = not _view.is_visible_in_tree()
	($Main/ZonesEntrance as ZonesEntrance).staged_changed.emit(false)
	_check("nelle scene le impronte non si vedono", hidden and _view.is_visible_in_tree())
	_wound(1000.0)
	await _seconds(2.0)
	_check("a terra la sua strada c'è ancora", _view.strength(_k) == 1.0)
	_first.on_pact_accepted(_mine().elite, _mine().kind, null, 1)
	await _seconds(solo.print_fade + 0.5)
	_check("fatto il patto sparisce", _view.strength(_k) == 0.0)
	await _again()
	_check("una partita nuova, impronte nuove", [0, 1, 2].all(func(k: int) -> bool: return _view.strength(k) == 1.0))


# --- Cartellini, avvisi e nomi ---------------------------------------------------------------

func _sign_checks() -> void:
	# In collezione c'è solo il primo: delle tre non si sa il nome.
	_first.on_collection_told([_squad.monsters[0]], null, null)
	var names: Array[String] = []
	for one: ZonesFirst.Track in _first.tracks():
		names.append(one.kind.monster.name_at(0))
	await _put(_config.start)
	await _seconds(1.0)
	_check("all'inizio si legge cosa fare", _reads(ZonesFirstHud.TITLE), _titles())
	_check("sono indicate tutte e tre, anche sul radar", [0, 1, 2].all(func(k: int) -> bool: return _hud.points(k)) and _first.tracks().all(func(one: ZonesFirst.Track) -> bool: return _radar.has(one.at)))
	var words: Array[String] = _hud.words()
	_check("e un cartellino per traccia, con l'elemento e senza nome", words.count(ZonesFirstHud.UNKNOWN) == 3 and _first.tracks().all(func(one: ZonesFirst.Track) -> bool: return words.has(one.kind.types[0].display_name)), str(words))
	var rects: Array[Rect2] = _hud.frames()
	var touching: int = 0
	for k: int in rects.size():
		for other: int in k:
			touching += 1 if rects[k].intersects(rects[other]) else 0
		for board: Rect2 in _hud._boards:
			touching += 1 if rects[k].intersects(board) else 0
	_check("i cartellini non si toccano, né finiscono sotto un cartello", rects.size() == 3 and not _hud._boards.is_empty() and touching == 0, "%d: %s" % [touching, str(rects)])
	_check("nessuna scritta è troppo piccola", ZonesFirstHud.NAME_SIZE >= HudPiece.SMALLEST and ZonesFirstHud.ELEMENT_SIZE >= HudPiece.SMALLEST)
	# Vicino a ognuna, senza sceglierla: in campo, con la barra in alto accesa.
	var leaks: Array[String] = []
	var bar: bool = true
	for k: int in 3:
		_k = k
		await _put(_mine().at + (_config.start - _mine().at).normalized() * (_draw.solo.creature_near + 6.0))
		await _until(func() -> bool: return _creature() >= 0)
		await _seconds(1.0)
		bar = bar and _center().contains(FoeHeadline.UNKNOWN)
		for told: String in _everything():
			for hidden: String in names:
				if told.contains(hidden):
					leaks.append(told)
	_check("la barra in alto non dice chi è", bar, _center())
	_check("il nome non si legge da nessuna parte", leaks.is_empty() and _first.chosen() == -1, str(leaks))
	_check("il cartellino segue la creatura", _hud.words().has(_mine().kind.types[0].display_name))
	_time.focus_changed.emit(true)
	await _frames(3)
	_check("nel Focus i cartellini spariscono", _hud.words().is_empty())
	_time.focus_changed.emit(false)
	# La scelta: chi è, e che le altre sono scappate.
	await _put(_mine().at + (_config.start - _mine().at).normalized() * (_draw.solo.creature_near - 2.0))
	await _until(func() -> bool: return _alone())
	await _seconds(0.5)
	_check("scelta si legge chi è", _reads(names[_k]) and _center().contains(names[_k]), "%s %s" % [_titles(), _center()])
	_check("e che le altre sono scappate", _lines().has(ZonesFirstHud.CHOSEN), str(_lines()))
	_check("resta indicata solo lei", _others().all(func(k: int) -> bool: return not _hud.points(k) and not _radar.has(_first.tracks()[k].at)) and _radar.has(_mine().at) and _hud.words().is_empty())
	# Più tardi un altro della linea scappata si chiama col suo nome.
	var later: EnemyData = _horde._firsts[_first.tracks()[_others()[0]].kind]
	var foe: FoeHeadline = $Main/FoeHeadline
	foe.on_elite_spawned(9999, later, _at())
	foe.on_elites_changed([9999], [_at()], [1.0], [1.0], [], [], [], [], [])
	_check("fatta la scelta non c'è più niente da nascondere", _center() == later.monster.name_at(0), _center())
	await _again()
	_first.on_collection_told([_squad.monsters[0], _first.tracks()[0].kind.monster], null, null)
	await _seconds(1.0)
	_check("di chi si ha già c'è il nome", _hud.words().has(names[0]) and _hud.words().count(ZonesFirstHud.UNKNOWN) == 2, str(_hud.words()))
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _frames(3)
	_check("caduta la prima roccaforte senza scegliere, lo si legge", _reads("Le creature se ne sono andate") and _hud.words().is_empty(), _titles())
	_first.on_collection_told([], null, null)
	await _again()
	_check("senza una collezione i nomi ci sono tutti", _hud.words().count(ZonesFirstHud.UNKNOWN) == 0 and names.all(func(told: String) -> bool: return _hud.words().has(told)), str(_hud.words()))


# Il cartello in alto al centro.
func _center() -> String:
	var center: HudCenter = ($Main/Hud as Hud).piece(HudMessage.Zone.CENTER)
	return center.shown().title if center.shown() != null else ""


func _lines() -> Array:
	return _notices.shown().map(func(message: HudMessage) -> String: return message.line)


# Tutto quello che si legge delle creature.
func _everything() -> Array[String]:
	var all: Array[String] = _hud.words()
	all.append(_center())
	all.append_array(_lines())
	all.append_array(_notices.shown().map(func(message: HudMessage) -> String: return message.title))
	all.append_array(_notices.waiting_titles())
	return all


func _nearest_pair() -> Vector2i:
	var best: Vector2i = Vector2i(0, 1)
	for pair: Vector2i in [Vector2i(0, 2), Vector2i(1, 2)]:
		if _config.first_spots[pair.x].distance_to(_config.first_spots[pair.y]) < _config.first_spots[best.x].distance_to(_config.first_spots[best.y]):
			best = pair
	return best


# --- L'incontro ----------------------------------------------------------------------------

func _meet_checks() -> void:
	var kind: EnemyData = _mine().kind
	await _put(_config.start)
	await _frames(20)
	_check("all'inizio lo si legge, e la freccia la indica", _reads(ZonesFirstHud.TITLE) and _hud.points(_k), _titles())
	_check("è un punto sul radar", _radar.has(_mine().at))
	await _seconds(11.0)
	_check("dopo dieci secondi resta la freccia", not _reads(ZonesFirstHud.TITLE) and _hud.points(_k) and _mine().state == ZonesFirst.State.WAITING and _creature() < 0, _titles())
	await _put(_mine().at + Vector2(25.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	var i: int = _creature()
	var own: EnemyData = _horde.enemy_types[_horde._type[i]]
	_check("vicina è in campo: piccola, della sua linea, una mossa sola", own.monster == kind.monster and own.stage == 1 and own.elite_techniques.size() == 1 and is_equal_approx(own.sprite_size, _draw.solo.creature_size))
	_check("con la vita dei suoi numeri", absf(_horde._hp[i] - _draw.solo.creature_life) < 0.1, "%.0f" % _horde._hp[i])
	_check("ha il suo disegno", not _horde._kind_is_sprite.has(0))
	_check("da vicino si rilegge cosa fare", _reads(ZonesFirstHud.TITLE), _titles())
	var at: Vector2 = _horde._pos[i]
	await _seconds(2.0)
	_check("se ne sta al suo posto finché non si arriva", at.distance_to(_horde._pos[_creature()]) < 1.0, "%.1f" % at.distance_to(_horde._pos[_creature()]))
	await _key(KEY_1)
	await _seconds(1.0)
	var rode: bool = _ride.mounted() == 0
	await _put(_mine().at + Vector2(10.0, 0.0))
	await _seconds(2.0)
	_check("in sella si scende da soli: chi porta non combatte", rode and _ride.mounted() < 0, str(rode))
	_check("poi viene addosso", _horde._pos[_creature()].distance_to(_at()) < 9.0, "%.1f" % _horde._pos[_creature()].distance_to(_at()))
	# Persa di vista a metà.
	_wound(_draw.solo.creature_life * 0.5)
	await _frames(3)
	at = _horde._pos[_creature()]
	await _put(at + Vector2(0.0, 90.0))
	await _frames(20)
	_check("lontana non è più in campo, e la si può ritrovare", _creature() < 0 and _mine().state == ZonesFirst.State.WAITING and _mine().at.distance_to(at) < 3.0 and _hud.points(_k))
	await _put(_mine().at + Vector2(0.0, 20.0))
	await _until(func() -> bool: return _creature() >= 0)
	_check("ritrovata ha la vita di prima", absf(_horde._hp[_creature()] / _draw.solo.creature_life - 0.5) < 0.05, "%.0f" % _horde._hp[_creature()])


# --- Il patto --------------------------------------------------------------------------------

func _pact_checks() -> void:
	_wound(1000.0)
	await _frames(5)
	_check("a zero va a terra, e resta lì", _mine().state == ZonesFirst.State.DOWN and _reads("%s è a terra" % _mine().kind.monster.name_at(0)), _titles())
	var down: Vector2 = _mine().at
	_check("e lo si legge anche se si è appena andati via", _hud._open_left > 0.0)
	await _put(down + Vector2(0.0, 80.0))
	await _seconds(30.0)
	var signs: Array = ($Main/EliteBars as EliteBars).shown_bars().map(func(bar: Dictionary) -> String: return str(bar.get("text", "")))
	_check("senza un conto alla rovescia", signs == [EliteBars.DEFEATED_WORD], str(signs))
	_check("aspetta anche se ci si allontana", _mine().state == ZonesFirst.State.DOWN and _pact._kinds.size() == 1 and _hud.points(_k) and _radar.has(down), str(_mine().state))
	_check("dopo un po' da lontano resta solo la freccia", not _reads("%s è a terra" % _mine().kind.monster.name_at(0)), _titles())
	await _until(func() -> bool: return _pact._bodies.has(_mine().elite))
	await _put(_body())
	await _until(func() -> bool: return _pact.prompt_id() >= 0)
	await _key(KEY_E)
	await _frames(25)
	_check("E apre il patto", _pact.is_open() and _time.sim_speed == 0.0, _pact_screen.shown_page())
	_check("e dice che entra in campo", _pact_screen.board().shown_info().contains("entra in campo") and _pact_screen.board().shown_info().contains(PactScreen.FIELD_TEXT), _pact_screen.board().shown_info())
	_pact_screen._pick(0)
	await _frames(3)
	_check("con un posto libero non si lascia nessuno", _pact._step in [PactSystem.Step.MOVES, PactSystem.Step.CLOSED], _pact_screen.shown_page())
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _frames(5)
	_check("è in squadra, in campo, allo stadio 1", _squad.monsters.size() == 2 and _squad.monsters[1] == _mine().kind.monster and _field.has(1), str(_squad.monsters.size()))
	_check("e non la si cerca più", _mine().state == ZonesFirst.State.TAKEN and not _hud.points(_k) and not _radar.has(down))
	_lair_screen.on_confirm_offered(1.0, 1.0, 5, 1, 1)
	_check("in due la conferma della tana non avvisa più", not _lair_words().contains(ALONE), _lair_words())
	await _seconds(1.0)
	_lair_screen._pick(1)
	await _frames(3)
	var kept_name: String = "%s è con te per sempre" % _mine().kind.monster.name_at(0)
	_check("resta nella collezione, e lo si legge", _reads(kept_name) and ($Main/StoryKeeper as StoryKeeper).story().kept == [_mine().kind.monster], _titles())
	await _seconds(2.0)
	_check("la partita va avanti", _time.sim_speed == 1.0 and _squad._world_positions[1].distance_to(_at()) < 12.0, "%.1f" % _squad._world_positions[1].distance_to(_at()))
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _frames(3)
	_pact.pact_accepted.emit(77, _mine().kind, null, 1)
	await _frames(3)
	_check("un secondo patto con la stessa linea non annuncia niente", ($Main/StoryKeeper as StoryKeeper).story().kept.size() == 1)
	_check("la prima roccaforte non cambia niente per chi l'ha presa", _mine().state == ZonesFirst.State.TAKEN)
	await _check_roaming("presa la prima creatura, gli élite vaganti camminano", true)


func _decline_checks() -> void:
	await _again()
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	_wound(1000.0)
	await _frames(5)
	await _until(func() -> bool: return _pact._bodies.has(_mine().elite))
	await _put(_body())
	await _until(func() -> bool: return _pact.prompt_id() >= 0)
	await _key(KEY_E)
	await _frames(5)
	_pact.on_declined()
	await _frames(5)
	_check("rifiutata resta a terra ancora un momento", _mine().state == ZonesFirst.State.DOWN and _pact._kinds.size() == 1)
	await _put(_mine().at + Vector2(6.0, 0.0))
	await _seconds(_draw.solo.creature_leaves + 1.0)
	_check("poi se ne va, e lo si legge", _mine().state == ZonesFirst.State.GONE and _pact._kinds.is_empty() and _reads("La creatura se n'è andata") and not _hud.points(_k), _titles())
	await _check_roaming("andata via lei, gli élite vaganti camminano", true)


func _leave_checks() -> void:
	# Mai vista.
	await _again()
	await _put(_config.start)
	await _check_roaming("con una creatura che aspetta gli élite vaganti stanno fermi", false)
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _frames(3)
	_check("caduta la prima roccaforte, quelle mai cercate non ci sono più", _first.tracks().all(func(one: ZonesFirst.Track) -> bool: return one.state == ZonesFirst.State.GONE) and not _hud.points(_k))
	await _check_roaming("caduta la prima roccaforte gli élite vaganti camminano", true)
	# In campo.
	await _again()
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	await _seconds(1.0)
	var near: float = _horde._pos[_creature()].distance_to(_at())
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _seconds(3.0)
	_check("quella in campo scappa", _creature() >= 0 and _horde._pos[_creature()].distance_to(_at()) > near + 5.0, "%.1f" % near)
	await _until(func() -> bool: return _creature() < 0)
	_check("e sparisce senza patto", _mine().state == ZonesFirst.State.GONE and _pact._kinds.is_empty())
	# A terra: ci si pensa quando si vuole.
	await _again()
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	_wound(1000.0)
	await _frames(5)
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _seconds(10.0)
	_check("a terra aspetta anche dopo la roccaforte", _mine().state == ZonesFirst.State.DOWN and _pact._kinds.size() == 1)
	await _check_roaming("ma gli élite vaganti non aspettano più lei", true)
	await _until(func() -> bool: return _pact._bodies.has(_mine().elite))
	await _put(_body())
	await _until(func() -> bool: return _pact.prompt_id() >= 0)
	_check("e il patto si può ancora fare", _pact.prompt_id() >= 0)
	# Colpita mentre scappa.
	await _again()
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _seconds(1.0)
	_wound(1000.0)
	await _frames(5)
	_check("mandata a terra mentre scappa si può ancora prendere", _mine().state == ZonesFirst.State.DOWN)
	await _again()
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	($Main/ZonesGiant as ZonesGiant).arena_entered.emit(-1)
	await _frames(3)
	_check("scesi nella tana non c'è più", _mine().state == ZonesFirst.State.GONE)
	# Colpita da lontano mentre si passa in sella.
	await _again()
	await _put(_mine().at + Vector2(25.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	await _key(KEY_1)
	await _seconds(1.0)
	_wound(5.0)
	await _frames(3)
	_check("colpita da lontano non fa scendere di sella", _ride.mounted() == 0)
	# Ogni tanto si ferma ad attaccare: le si dà il tempo.
	await _until(func() -> bool: return _ride.mounted() < 0)
	_check("si scende quando arriva", _ride.mounted() < 0, "a %.0f" % _horde._pos[_creature()].distance_to(_at()))
	_wound(1000.0)
	await _frames(5)
	($Main/ZonesGiant as ZonesGiant).arena_entered.emit(-1)
	await _frames(3)
	_check("scesi nella tana con lei a terra, le scritte spariscono", _mine().state == ZonesFirst.State.GONE and not _hud.points(_k) and not _radar.has(_mine().at))
	await _put(_at() + Vector2(150.0, 0.0))
	await _seconds(1.0)
	# Si perde con lei in campo.
	await _again()
	await _put(_mine().at + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	var before: int = _errors.count
	_first.on_run_ended(false, 10.0)
	await _frames(20)
	_wound(1000.0)
	await _frames(5)
	_check("finita la partita con lei in campo, niente errori e niente scritte", _errors.count == before and _first.tracks().is_empty() and not _hud.points(_k), str(_errors.count - before))
	_check("e gli élite vaganti non sono più trattenuti", not _errands._roamers_held)
	_check("nessuna roccaforte è stata liberata davvero", ($Main/ZonesWar as ZonesWar)._freed.count(1) == 0)


# Gli élite vaganti non ancora battuti.
func _roamers() -> Array[int]:
	var found: Array[int] = []
	for n: int in _config.errands.size():
		if _config.errands[n].kind == ZonesErrandData.Kind.ELITE and not _errands.is_done(n):
			found.append(n)
	return found


func _homes() -> PackedVector2Array:
	var homes: PackedVector2Array = PackedVector2Array()
	for n: int in _roamers():
		homes.append(_config.errands[n].at)
	return homes


# Quanta strada ha fatto da lì quello che ne ha fatta di più.
func _roamed(from: PackedVector2Array) -> float:
	var most: float = 0.0
	for n: int in from.size():
		most = maxf(most, _errands._tasks[_roamers()[n]].center.distance_to(from[n]))
	return most


func _check_roaming(what: String, walks: bool) -> void:
	var from: PackedVector2Array = PackedVector2Array()
	for n: int in _roamers():
		from.append(_errands._tasks[n].center)
	await _seconds(5.0)
	var way: float = _roamed(from)
	_check(what, not from.is_empty() and (way > 5.0 if walks else way == 0.0), "%.1f" % way)


# Una partita nuova, con la stessa mappa: le creature di nuovo al loro posto, e se ne segue un'altra.
func _again() -> void:
	for i: int in _horde._count:
		if _horde._elite_id[i] >= 0 and _horde._defeat_left[i] > 0.0:
			_horde._defeat_left[i] = 0.01
	await _put(_config.start)
	await _until(func() -> bool: return _horde._first_ones.is_empty() and _pact._kinds.is_empty())
	_first.on_run_drawn(_config)
	_k = (_k + 1) % 3
	await _frames(3)


# --- Le foto ----------------------------------------------------------------------------------

func _photograph() -> void:
	if _hour > 0:
		($Main/ZonesDay as ZonesDay)._ahead = _config.hours[_hour].from + _config.hour_seconds
	if _only == "lair":
		_lair_screen.on_confirm_offered(1.0, 1.0, 4, 2, 2)
		await _seconds(1.5)
		await _shot("0_tana")
		return
	# Di una delle tre si sa già il nome.
	_first.on_collection_told([_squad.monsters[0], _first.tracks()[0].kind.monster], null, null)
	await _put(_config.start)
	for tilt: float in [45.0, 20.0, 70.0]:
		($Main/CameraRig as CameraRig)._look_tilt = tilt
		await _seconds(2.0)
		await _shot("1_partenza_%d" % roundi(tilt))
	if _hour > 0:
		return
	for k: int in 3:
		_k = k
		await _put(_mine().at + (_config.start - _mine().at).normalized() * 22.0)
		await _until(func() -> bool: return _creature() >= 0)
		await _frames(20)
		await _shot("2_vista_%d" % k)
	await _put(_mine().at + (_config.start - _mine().at).normalized() * 12.0)
	await _seconds(0.7)
	await _shot("3_scelta")
	_wound(1000.0)
	await _seconds(1.0)
	await _until(func() -> bool: return _pact._bodies.has(_mine().elite))
	await _put(_body() + Vector2(1.0, 1.0))
	await _frames(30)
	await _shot("4_a_terra")
	await _key(KEY_E)
	await _frames(60)
	await _shot("5_patto")
	_pact_screen._pick(0)
	await _frames(60)
	await _shot("6_mosse")
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _seconds(3.0)
	await _shot("7_in_due")


func _shot(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, what])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi ----------------------------------------------------------------------------------

func _creature(track: int = _k) -> int:
	for i: int in _horde._count:
		var one: ZonesHorde.FirstOne = _horde._first_ones.get(_horde._elite_id[i])
		if one != null and one.track == track and _horde._hp[i] > 0.0:
			return i
	return -1


func _mine() -> ZonesFirst.Track:
	return _first.tracks()[_k]


func _others() -> Array[int]:
	return ([0, 1, 2] as Array[int]).filter(func(k: int) -> bool: return k != _k)


# Le altre due se ne sono andate.
func _alone() -> bool:
	return _first.chosen() == _k and _others().all(func(k: int) -> bool: return _first.tracks()[k].state == ZonesFirst.State.GONE)


# Dov'è il corpo di quella a terra.
func _body() -> Vector2:
	return _pact._bodies[_mine().elite]


func _wound(damage: float, track: int = _k) -> void:
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(_creature(track), damage, 0, false, 1.0, false)


func _reads(title: String) -> bool:
	return _notices.shown().any(func(message: HudMessage) -> bool: return message.title == title) or _notices.waiting_titles().has(title)


func _titles() -> String:
	return str(_notices.shown().map(func(message: HudMessage) -> String: return message.title))


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


func _until(done: Callable) -> void:
	for n: int in 1800:
		if done.call():
			return
		await _frames(1)


func _seconds(count: float) -> void:
	await _frames(roundi(count * 60.0))


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
