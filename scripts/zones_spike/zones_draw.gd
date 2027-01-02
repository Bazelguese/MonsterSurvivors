class_name ZonesDraw
extends Node
## Il sorteggio della prova sulla brughiera (docs/PIANO_ZONE.md, sezione 3): dal codice
## della partita decide tutto prima che si cominci, cioè quali luoghi sono roccaforti,
## partenza, tana e chi ci sta dentro, elemento, guardiano e premio, e le attività sparse; manda agli altri la loro copia dei numeri. Ha un generatore
## suo: con lo stesso codice e la stessa squadra esce la stessa mappa.

## Prima della squadra: il codice della prossima partita, per le creature offerte.
signal code_drawn(code: String)
## Sempre prima della squadra: cosa rompe ogni elemento, e quanti ce ne saranno sulla mappa.
signal keys_drawn(notes: Dictionary[TypeData, String])
signal run_drawn(drawn: ZonesConfig)
## Subito dopo: dove comincia il domatore.
signal start_drawn(at: Vector2)
## E chi c'è nella tana.
signal boss_drawn(boss: BossData)

@export var config: ZonesConfig
@export var chart: TypeChart
@export var reserve_config: ReserveConfig
## Per rifare una partita: il suo codice, qui o con --code= (vuoto = a caso).
@export var code: String = ""
## Solo per le prove: queste roccaforti (posti nell'elenco dei luoghi) invece di quelle
## sorteggiate, con la prima partenza e la prima tana.
@export var only_places: PackedInt32Array = PackedInt32Array()
## Solo per le prove che parlano d'altro: niente attività.
@export var with_errands: bool = true
@export var with_relics: bool = true
@export var with_events: bool = true
## Chi ha perso l'ultima partita torna (LastNight).
@export var with_night: bool = true
## Spento: il boss non si fa vivo prima della tana.
@export var with_visit: bool = true
@export var with_obstacles: bool = true
@export var with_storm: bool = true
@export var with_quarter: bool = true
## Per provarne uno: questo boss, o quello di --boss=<nome del file in data/bosses/> (vuoto = a sorte).
@export var only_boss: BossData
## Per le prove: quale tana, coi luoghi scelti (--lair=0..2; -1 = la prima).
@export var only_lair: int = -1
## Per provare un quarto: la sua regola (ZonesQuarterData.Kind), o con --quarter=; -1 = a sorte.
@export var only_quarter: int = -1
## Per le prove: il primo dei due passaggi è di questo tipo (ZonesPassageData.Kind; -1 = a caso).
@export var only_passage: int = -1
## E in quale dei quattro pezzi di mappa.
@export var only_area: int = -1
## La prova "partire da soli": i numeri della creatura vicino alla partenza (vuoto = non c'è).
@export var solo: ZonesSoloConfig

## Senza le lettere e i numeri che si confondono (O e 0, I e 1).
const LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 6
const TRIES: int = 40
## Quanto un élite vagante passa lontano dai luoghi, e quanti posti ha il suo giro.
const ROUTE_CLEAR: float = 9.0
const ROUTE_STOPS: int = 3
## Il temporale: quante strade si provano, e quanti secondi deve stare sopra a un giocatore che va
## da una roccaforte alla prossima (dalla più vicina), tanto per il viaggio e tanto per ognuna.
const STORM_TRIES: int = 300
const STORM_MEETS: Vector2 = Vector2(100.0, 260.0)
const STORM_WALK: float = 45.0
const STORM_STAY: float = 150.0
const STORM_STEP: float = 5.0
## Partendo da soli: in quante direzioni si cerca posto per le creature, e a quante distanze.
const FIRST_WAYS: int = 72
const FIRST_TRIES: int = 8
const FIRST_STEPS: int = 5

# Le roccaforti della partita prima (Landmark): resta anche quando la scena riparte.
static var _last: PackedInt32Array = PackedInt32Array()
# E il suo boss.
static var _last_boss: BossData
# Il codice già detto, finché la partita non comincia.
var _next: String = ""
var _class: ClassData
var _kept: Array[MonsterData] = []
# Per misurarlo (--quarter-near): dove sta la prima roccaforte.
var _quarter_near: bool = false


## Dalla collezione: le linee che si hanno già (vuoto = non c'è una collezione).
func on_collection_told(kept: Array[MonsterData], _newest: MonsterData, _scarf: Texture2D) -> void:
	_kept = kept


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--code="):
			code = arg.trim_prefix("--code=")
		elif arg.begins_with("--quarter="):
			only_quarter = ["bloom", "fire", "flood", "infested"].find(arg.trim_prefix("--quarter="))
			with_quarter = only_quarter >= 0
		elif arg.begins_with("--passage="):
			only_passage = ["tunnel", "boulder", "ledge"].find(arg.trim_prefix("--passage="))
		elif arg.begins_with("--lair="):
			only_lair = int(arg.trim_prefix("--lair="))
		elif arg.begins_with("--boss="):
			only_boss = load("res://data/bosses/%s.tres" % arg.trim_prefix("--boss=")) as BossData
		elif arg == "--quarter-near":
			_quarter_near = true
	_next = _called()
	code_drawn.emit(_next)
	if with_obstacles:
		keys_drawn.emit(ZonesObstacleData.notes(_obstacles(_next, mini(config.armies.size(), config.places.size()), [])))


func on_class_chosen(tamer_class: ClassData) -> void:
	_class = tamer_class


func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	var drawn: ZonesConfig = pick(monsters)
	print("Brughiera, codice della partita: %s" % drawn.code)
	run_drawn.emit(drawn)
	boss_drawn.emit(drawn.boss)
	start_drawn.emit(drawn.start)


## Il sorteggio della prossima partita, col codice già detto (o quello scritto dopo).
func pick(monsters: Array[MonsterData]) -> ZonesConfig:
	var called: String = _next if code.is_empty() and not _next.is_empty() else _called()
	_next = ""
	var drawn: ZonesConfig = draw(called, monsters)
	_last.clear()
	for place: StrongholdData in drawn.strongholds:
		_last.append(place.landmark)
	_last_boss = drawn.boss
	return drawn


# Il codice scritto, o uno a caso finché non è abbastanza diverso dalla partita prima
# (i luoghi non dipendono dalla squadra; il boss di prima dev'essere l'ultima scelta).
func _called() -> String:
	if not code.strip_edges().is_empty():
		return code.strip_edges().to_upper()
	var called: String = ""
	for n: int in TRIES:
		called = _new_code()
		while _last_boss in config.bosses and only_boss == null and _boss_order(called).back() != _last_boss:
			called = _new_code()
		var drawn: ZonesConfig = draw(called, [])
		if fresh(drawn) >= mini(config.fresh_places, config.places.size() - drawn.strongholds.size()):
			break
	return called


func _new_code() -> String:
	var called: String = ""
	while called.length() < CODE_LENGTH:
		called += LETTERS[randi() % LETTERS.length()]
	return called


## Quante roccaforti non c'erano nella partita prima (tutte, se è la prima).
func fresh(drawn: ZonesConfig) -> int:
	return drawn.strongholds.filter(func(place: StrongholdData) -> bool: return not _last.has(place.landmark)).size()


## La copia dei numeri col sorteggio di questo codice, per questa squadra.
func draw(called: String, monsters: Array[MonsterData]) -> ZonesConfig:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = called.hash()
	var guardians: Array[EnemyData] = config.guardians.duplicate()
	_shuffle(guardians, rng)
	var drawn: ZonesConfig = config.duplicate()
	drawn.code = called
	drawn.start = config.starts[rng.randi() % config.starts.size()]
	drawn.lair = config.lairs[rng.randi() % config.lairs.size()]
	var taken: Array[StrongholdData] = config.places.duplicate()
	_shuffle(taken, rng)
	taken.resize(mini(config.armies.size(), taken.size()))
	if not only_places.is_empty():
		drawn.start = config.starts[0]
		drawn.lair = config.lairs[maxi(only_lair, 0)]
		taken.assign(Array(only_places).map(func(k: int) -> StrongholdData: return config.places[k]))
	taken.sort_custom(func(a: StrongholdData, b: StrongholdData) -> bool: return drawn.start.distance_to(a.center) < drawn.start.distance_to(b.center))
	_spread_elements(guardians, taken.size())
	_be_fair(guardians, monsters, rng, taken.size())
	var prizes: Array[ZonesPrizeData] = _prizes(called, taken.size())
	var obstacles: Array[ZonesObstacleData] = _obstacles(called, taken.size(), monsters)
	var places: Array[StrongholdData] = []
	for k: int in taken.size():
		var place: StrongholdData = taken[k].duplicate()
		place.army = config.armies[k]
		place.field = config.fields[k]
		place.guardian = guardians[k]
		place.element = guardians[k].types[0]
		place.prize = prizes[k % prizes.size()]
		place.obstacle = obstacles[k] if with_obstacles else null
		places.append(place)
	drawn.strongholds = places
	drawn.boss = only_boss if only_boss != null else _boss(called, monsters, guardians.slice(0, places.size()))
	drawn.errands = _errands(drawn, guardians, monsters) if with_errands else ([] as Array[ZonesErrandData])
	drawn.events = _events(drawn, guardians, monsters) if with_events else ([] as Array[ZonesEventData])
	drawn.event_times = _event_times(drawn.code)
	drawn.storm_path = _storm(drawn) if with_storm else Vector4.ZERO
	drawn.quarter = _quarter(drawn, monsters) if with_quarter else null
	if drawn.quarter != null:
		_change(drawn)
	if not with_relics:
		drawn.relics = []
	if solo != null and not monsters.is_empty():
		_first(drawn, monsters[0])
	return drawn


# Partendo da soli: chi aspetta vicino alla partenza, con un caso suo. Mai la linea del primo
# mostro né, se si può, una che gli resiste (da solo ci vorrebbero minuti). Una manca alla
# collezione, una batte un elemento a cui lui è debole (può essere la stessa), le altre a caso.
func _first(drawn: ZonesConfig, first: MonsterData) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (drawn.code + " prima creatura").hash()
	var lacks: Callable = func(kind: EnemyData) -> bool: return not _kept.is_empty() and not _kept.has(kind.monster)
	var covers: Callable = func(kind: EnemyData) -> bool: return ZonesOffers.covers(chart, first, kind.monster)
	var others: Array[EnemyData] = config.guardians.filter(func(kind: EnemyData) -> bool: return kind.monster != first)
	_shuffle(others, rng)
	var fair: Array[EnemyData] = others.filter(func(kind: EnemyData) -> bool: return not chart.is_resisted(first.primary_type, kind.monster.elements(0)))
	fair.append_array(others.filter(func(kind: EnemyData) -> bool: return not fair.has(kind)))
	var kinds: Array[EnemyData] = []
	for wanted: Callable in [lacks, covers]:
		if kinds.any(wanted):
			continue
		for kind: EnemyData in fair:
			if wanted.call(kind) and not chart.is_resisted(first.primary_type, kind.monster.elements(0)):
				kinds.append(kind)
				break
	for kind: EnemyData in fair:
		if kinds.size() < solo.tracks and not kinds.has(kind):
			kinds.append(kind)
	_shuffle(kinds, rng)
	drawn.first_kinds = kinds
	# In ogni direzione il primo posto libero, dal più vicino; dove non ce n'è, quello con più spazio.
	# Se non ne escono tre ben divisi si riprova girando un po' le direzioni.
	var spots: Array = []
	var rooms: Dictionary[Vector2, float] = {}
	for attempt: int in FIRST_TRIES:
		spots.clear()
		var turn: float = rng.randf() * TAU
		for way: int in FIRST_WAYS:
			var best: Vector2 = Vector2.INF
			for step: int in FIRST_STEPS:
				var spot: Vector2 = drawn.start + Vector2.from_angle(turn + TAU * way / FIRST_WAYS) * lerpf(solo.creature_far.x, solo.creature_far.y, step / float(FIRST_STEPS - 1))
				rooms[spot] = _first_room(drawn, spot)
				if best == Vector2.INF or (rooms[best] < solo.creature_clear and rooms[spot] > rooms[best]):
					best = spot
			spots.append(best)
		_shuffle(spots, rng)
		drawn.first_spots = _spread(spots.filter(func(spot: Vector2) -> bool: return rooms[spot] >= solo.creature_clear), drawn.start, PackedVector2Array())
		if not drawn.first_spots.is_empty():
			return
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return rooms[a] > rooms[b])
	drawn.first_spots = _spread(spots, drawn.start, PackedVector2Array())


# Dei posti in cui le direzioni sono abbastanza lontane fra loro (vuoto = non ce ne sono).
func _spread(spots: Array, start: Vector2, taken: PackedVector2Array) -> PackedVector2Array:
	if taken.size() == solo.tracks:
		return taken
	for spot: Vector2 in spots:
		var fits: bool = true
		for other: Vector2 in taken:
			fits = fits and absf(rad_to_deg((spot - start).angle_to(other - start))) >= solo.tracks_apart - 0.05
		if fits:
			var more: PackedVector2Array = taken.duplicate()
			more.append(spot)
			more = _spread(spots, start, more)
			if not more.is_empty():
				return more
	return PackedVector2Array()


# Quanto spazio c'è attorno: fino al luogo, alla tana o all'attività più vicina. Conta anche la strada:
# se passa troppo vicino a un'attività lo spazio non basta.
func _first_room(drawn: ZonesConfig, spot: Vector2) -> float:
	var room: float = spot.distance_to(drawn.lair) - drawn.lair_radius
	for place: StrongholdData in drawn.places:
		room = minf(room, place.depth(spot))
	for errand: ZonesErrandData in drawn.errands:
		var beside: float = Geometry2D.get_closest_point_to_segment(errand.at, drawn.start, spot).distance_to(errand.at)
		room = minf(room, minf(spot.distance_to(errand.at), beside - solo.tracks_clear + solo.creature_clear))
	return room


# Chi c'è nella tana: il primo, nell'ordine di questo codice, a cui è superefficace il primo
# mostro o uno dei guardiani che si possono reclutare; se non c'è, il primo e basta.
func _boss(called: String, monsters: Array[MonsterData], guardians: Array[EnemyData]) -> BossData:
	var ours: Array = guardians.map(func(one: EnemyData) -> TypeData: return one.types[0])
	if not monsters.is_empty() and monsters[0] != null:
		ours.append_array(monsters[0].elements())
	var order: Array[BossData] = _boss_order(called)
	for boss: BossData in order:
		if ours.any(func(element: TypeData) -> bool: return chart.hits_weakness(element, boss.types)):
			return boss
	return order[0]


func _boss_order(called: String) -> Array[BossData]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (called + " boss").hash()
	var order: Array[BossData] = config.bosses.duplicate()
	_shuffle(order, rng)
	return order


# I premi: la Cura, un posto in più per ognuno che la classe può ancora trovare, e gli
# altri a caso. Con poche roccaforti, o senza classe, i primi che ci stanno.
func _prizes(called: String, count: int) -> Array[ZonesPrizeData]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (called + " premi").hash()
	var found: Array[ZonesPrizeData] = config.prizes.filter(func(prize: ZonesPrizeData) -> bool: return prize.kind == ZonesPrizeData.Kind.CURE)
	var seats: Array[ZonesPrizeData] = config.prizes.filter(func(prize: ZonesPrizeData) -> bool: return prize.kind == ZonesPrizeData.Kind.PLACE)
	if not seats.is_empty() and reserve_config != null and _class != null:
		for n: int in reserve_config.places_to_find(_class):
			found.append(seats[0])
	var others: Array[ZonesPrizeData] = config.prizes.filter(func(prize: ZonesPrizeData) -> bool: return not found.has(prize) and not seats.has(prize))
	_shuffle(others, rng)
	found.append_array(others)
	found.resize(mini(count, found.size()))
	_shuffle(found, rng)
	return found


# Gli ostacoli, uno per roccaforte: tutti i tipi, poi si ricomincia. Quanti di ogni tipo lo
# dice solo il codice (si legge prima di fare la squadra); se la squadra ne sa rompere uno,
# una delle due roccaforti più vicine (le prime) ce l'ha.
func _obstacles(called: String, count: int, monsters: Array[MonsterData]) -> Array[ZonesObstacleData]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (called + " ostacoli").hash()
	var kinds: Array[ZonesObstacleData] = config.obstacle_kinds.duplicate()
	_shuffle(kinds, rng)
	var found: Array[ZonesObstacleData] = []
	for k: int in count:
		found.append(kinds[k % kinds.size()])
	_shuffle(found, rng)
	var open: Callable = func(obstacle: ZonesObstacleData) -> bool: return monsters.any(obstacle.opens_to)
	if count > 2 and not open.call(found[0]) and not open.call(found[1]):
		for k: int in range(2, count):
			if open.call(found[k]):
				var here: int = rng.randi() % 2
				var kept: ZonesObstacleData = found[here]
				found[here] = found[k]
				found[k] = kept
				break
	return found


# Quando comincia ogni atto: un po' prima o un po' dopo, con un caso suo.
func _event_times(code: String) -> PackedFloat32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (code + " orari").hash()
	var times: PackedFloat32Array = PackedFloat32Array()
	for time: float in config.event_times:
		times.append(time + rng.randf_range(-config.event_sway, config.event_sway))
	return times


# Gli eventi, atto per atto, ogni mazzo mescolato con un caso suo: uscirà il primo che ha
# senso (ZonesEvents). Il raduno è di una linea che la squadra non ha, e se si può nemmeno
# le roccaforti.
func _events(drawn: ZonesConfig, guardians: Array[EnemyData], monsters: Array[MonsterData]) -> Array[ZonesEventData]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (drawn.code + " eventi").hash()
	var lines: Array[EnemyData] = guardians.filter(func(kind: EnemyData) -> bool: return not monsters.has(kind.monster))
	var spare: Array[EnemyData] = lines.filter(func(kind: EnemyData) -> bool: return guardians.find(kind) >= drawn.strongholds.size())
	if not spare.is_empty():
		lines = spare
	elif lines.is_empty():
		lines = guardians
	var found: Array[ZonesEventData] = []
	for act: int in config.event_times.size():
		var deck: Array[ZonesEventData] = config.event_kinds.filter(func(event: ZonesEventData) -> bool: return event.act == act and event.kind != ZonesEventData.Kind.LAST_NIGHT and (with_storm or event.kind != ZonesEventData.Kind.STORM))
		_shuffle(deck, rng)
		for kind: ZonesEventData in deck:
			var event: ZonesEventData = kind.duplicate()
			event.line = lines[rng.randi() % lines.size()]
			found.append(event)
	_haunt(found, guardians)
	var visit: ZonesEventData = _visit(drawn)
	if visit != null:
		found.push_front(visit)
	return found


# La notte scorsa: chi ha perso l'ultima partita è sempre il primo del suo atto. Se non c'è nessuno sta in
# fondo, e non esce (ZonesEvents.why_not).
func _haunt(found: Array[ZonesEventData], guardians: Array[EnemyData]) -> void:
	for kind: ZonesEventData in config.event_kinds:
		if kind.kind != ZonesEventData.Kind.LAST_NIGHT:
			continue
		var event: ZonesEventData = kind.duplicate()
		var night: LastNight.Night = LastNight.read() if with_night and LastNight.counts(self) else null
		event.is_haunted = not LastNight.kinds_of(night, guardians).is_empty()
		event.where = night.where if event.is_haunted else ""
		var first: int = 0
		while first < found.size() and (found[first].act < event.act or (found[first].act == event.act and not event.is_haunted)):
			first += 1
		found.insert(first, event)
		return


# Il boss si fa vivo a modo suo: l'evento prende nome e frasi da lui (null = quel boss non lo fa).
func _visit(drawn: ZonesConfig) -> ZonesEventData:
	var body: BossBodyData = drawn.boss.body if drawn.boss != null else null
	if body == null or body.visit == null or not with_visit:
		return null
	for kind: ZonesEventData in config.event_kinds:
		if kind.kind == ZonesEventData.Kind.VISIT:
			return kind.dressed(body.visit)
	return null


# La strada del temporale, da un lato all'altro della mappa: la prima a caso che un
# giocatore qualunque incontra abbastanza, ma non troppo. Comincia dal capo più lontano dalla
# partenza.
func _storm(drawn: ZonesConfig) -> Vector4:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (drawn.code + " temporale").hash()
	var best: Vector4 = Vector4.ZERO
	var most: float = -1.0
	for n: int in STORM_TRIES:
		var way: Vector2 = Vector2.from_angle(rng.randf() * TAU)
		var middle: Vector2 = config.middle + way.orthogonal() * rng.randf_range(-config.storm_aside, config.storm_aside)
		var a: Vector2 = middle - way * config.storm_ends
		var b: Vector2 = middle + way * config.storm_ends
		var path: Vector4 = Vector4(a.x, a.y, b.x, b.y)
		if a.distance_to(drawn.start) < b.distance_to(drawn.start):
			path = Vector4(b.x, b.y, a.x, a.y)
		var met: float = _seconds_under(drawn, path)
		if met >= STORM_MEETS.x and met <= STORM_MEETS.y:
			return path
		if met > most and met <= STORM_MEETS.y:
			most = met
			best = path
	return best


# Il quarto che cambia: una regola a sorte, in un pezzo di mappa con almeno una roccaforte (e, se
# è infestato, il più possibile di attività). L'allagato esce solo se la squadra ha il Fulmine: se
# no non farebbe niente.
func _quarter(drawn: ZonesConfig, monsters: Array[MonsterData]) -> ZonesQuarterData:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (drawn.code + " quarto").hash()
	var kinds: Array[ZonesQuarterData] = config.quarter_kinds.duplicate()
	_shuffle(kinds, rng)
	if only_quarter >= 0:
		kinds = kinds.filter(func(one: ZonesQuarterData) -> bool: return one.kind == only_quarter)
	elif not monsters.any(func(one: MonsterData) -> bool: return one != null and one.elements().any(func(element: TypeData) -> bool: return element.element_state == TypeData.ElementState.CHARGED)):
		kinds = kinds.filter(func(one: ZonesQuarterData) -> bool: return one.kind != ZonesQuarterData.Kind.FLOOD)
	var areas: Array[Rect2] = config.quarter_areas.duplicate()
	_shuffle(areas, rng)
	if only_area >= 0:
		areas = [config.quarter_areas[only_area]]
	elif _quarter_near:
		var close: Array[Rect2] = areas.filter(func(area: Rect2) -> bool: return area.has_point(drawn.strongholds[0].center))
		areas = close if not close.is_empty() else areas
	if kinds.is_empty() or areas.is_empty():
		return null
	var quarter: ZonesQuarterData = kinds[0].duplicate()
	quarter.wind = Vector2.RIGHT.rotated(rng.randi() % 4 * PI * 0.5).round()
	quarter.chance = rng.randf() * TAU
	quarter.edge = config.quarter_edge
	var best: int = -1
	for area: Rect2 in areas:
		var one: ZonesQuarterData = quarter.duplicate()
		one.area = area
		if not drawn.strongholds.any(func(place: StrongholdData) -> bool: return one.has(place.center)):
			continue
		var worth: int = drawn.errands.filter(func(errand: ZonesErrandData) -> bool: return one.has(errand.at)).size() if quarter.kind == ZonesQuarterData.Kind.INFESTED else 0
		if worth > best:
			best = worth
			quarter.area = area
	return quarter if best >= 0 else null


# Quello che il quarto cambia già prima di cominciare: gli eserciti nell'erica, le attività
# nell'infestato.
func _change(drawn: ZonesConfig) -> void:
	if drawn.quarter.kind == ZonesQuarterData.Kind.BLOOM:
		for place: StrongholdData in drawn.strongholds:
			if drawn.quarter.has(place.center):
				place.army += config.bloom_army
	elif drawn.quarter.kind == ZonesQuarterData.Kind.INFESTED:
		for errand: ZonesErrandData in drawn.errands:
			if drawn.quarter.has(errand.at):
				errand.is_double = true
				errand.guards *= config.infested_times
				errand.field = mini(errand.field * config.infested_times, config.infested_field)


# Quanti secondi quel giocatore passa sotto le nuvole, in tutta la partita.
func _seconds_under(drawn: ZonesConfig, path: Vector4) -> float:
	var under: float = 0.0
	var clock: float = 0.0
	var at: Vector2 = drawn.start
	for place: StrongholdData in drawn.strongholds:
		for n: int in roundi((STORM_WALK + STORM_STAY) / STORM_STEP):
			var cloud: Vector2 = Vector2(path.x, path.y).lerp(Vector2(path.z, path.w), pingpong(clock / config.storm_seconds, 1.0))
			if at.lerp(place.center, minf(n * STORM_STEP / STORM_WALK, 1.0)).distance_to(cloud) < config.storm_radius:
				under += STORM_STEP
			clock += STORM_STEP
		at = place.center
	return under


# Le attività: posti a caso ma lontani fra loro, e cosa c'è in ognuno. Il generatore è un
# altro, così i luoghi di un codice restano quelli.
func _errands(drawn: ZonesConfig, guardians: Array[EnemyData], monsters: Array[MonsterData]) -> Array[ZonesErrandData]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (drawn.code + " attività").hash()
	var free: Array = Array(config.errand_spots)
	_shuffle(free, rng)
	# Gli élite che vagano sono degli elementi che nessuna roccaforte ha.
	var roamers: Array[EnemyData] = guardians.slice(mini(drawn.strongholds.size(), guardians.size() - 1))
	# Due linee possono avere lo stesso elemento: chi ne ha uno già in una roccaforte resta fuori, se si può.
	var others: Array[EnemyData] = roamers.filter(func(kind: EnemyData) -> bool: return drawn.strongholds.all(func(place: StrongholdData) -> bool: return place.element != kind.types[0]))
	if not others.is_empty():
		roamers = others
	var beasts: Array[EnemyData] = config.guardians.duplicate()
	_shuffle(beasts, rng)
	var stones: Array[EnemyData] = config.guardians.duplicate()
	_shuffle(stones, rng)
	var veins: Array = range(ZonesErrandData.Vein.size())
	_shuffle(veins, rng)
	var shell: TypeData = _shell(drawn.boss, monsters, rng)
	if shell == null:
		veins.erase(ZonesErrandData.Vein.SHELL)
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = (drawn.code + " passaggi").hash()
	var passages: Array[ZonesPassageData] = _passages(monsters, luck)
	var gifts: Array = range(ZonesErrandData.Gift.size())
	_shuffle(gifts, luck)
	var found: Array[ZonesErrandData] = []
	for kind: ZonesErrandData in config.errand_kinds:
		for n: int in kind.copies:
			if free.is_empty():
				break
			var errand: ZonesErrandData = kind.duplicate()
			errand.at = _far_spot(free, found, kind.kind)
			free.erase(errand.at)
			match kind.kind:
				ZonesErrandData.Kind.PACK:
					errand.monster = beasts[n % beasts.size()].monster
					errand.element = beasts[(n + kind.copies) % beasts.size()].types[0]
				ZonesErrandData.Kind.ELITE:
					errand.elite = roamers[n % roamers.size()]
					errand.element = errand.elite.types[0]
				ZonesErrandData.Kind.VEIN:
					errand.vein = veins[n % veins.size()]
					errand.element = drawn.boss.types[0]
					errand.shell = shell
				ZonesErrandData.Kind.STONE:
					errand.element = stones[n % stones.size()].types[0]
				ZonesErrandData.Kind.PASSAGE:
					_fill_passage(errand, passages[n % passages.size()], gifts[n % gifts.size()])
					errand.element = beasts[n % beasts.size()].types[0]
			found.append(errand)
	var shared: Vector2 = Vector2.INF
	for errand: ZonesErrandData in found:
		if errand.kind == ZonesErrandData.Kind.ELITE:
			errand.stops = _route(errand.at, free, shared, drawn)
			if shared == Vector2.INF and errand.stops.size() > 1:
				shared = errand.stops[1]
	return found


# I passaggi, a caso; ma uno dei primi due la squadra di partenza (tutti allo stadio 1) lo sa fare.
func _passages(monsters: Array[MonsterData], rng: RandomNumberGenerator) -> Array[ZonesPassageData]:
	var kinds: Array[ZonesPassageData] = config.passage_kinds.duplicate()
	_shuffle(kinds, rng)
	var open: Callable = func(kind: ZonesPassageData) -> bool: return monsters.any(func(one: MonsterData) -> bool: return kind.fits(one, 0))
	if kinds.size() > 2 and not open.call(kinds[0]) and not open.call(kinds[1]):
		var here: int = rng.randi() % 2
		var kept: ZonesPassageData = kinds[here]
		kinds[here] = kinds[2]
		kinds[2] = kept
	if only_passage >= 0:
		kinds.sort_custom(func(a: ZonesPassageData, b: ZonesPassageData) -> bool: return a.kind == only_passage and b.kind != only_passage)
	return kinds


func _fill_passage(errand: ZonesErrandData, passage: ZonesPassageData, gift: int) -> void:
	errand.passage = passage
	errand.display_name = passage.display_name
	errand.hint = passage.who
	errand.call = passage.call
	errand.color = passage.color
	errand.guards = passage.guards
	errand.field = passage.guards
	errand.hidden = gift as ZonesErrandData.Gift


# La vena del guscio: una delle resistenze del boss, se si può a un elemento di chi c'è in
# squadra (null = non ne ha).
func _shell(boss: BossData, monsters: Array[MonsterData], rng: RandomNumberGenerator) -> TypeData:
	var shells: Array[TypeData] = chart.shell_of(boss.types)
	var useful: Array[TypeData] = shells.filter(func(element: TypeData) -> bool: return monsters.any(func(one: MonsterData) -> bool: return one != null and one.elements().has(element)))
	if not useful.is_empty():
		shells = useful
	return shells[rng.randi() % shells.size()] if not shells.is_empty() else null


# Il primo posto abbastanza lontano da quelli già presi (di più da quelli dello stesso
# tipo); se non ce n'è, il più lontano.
func _far_spot(free: Array, found: Array[ZonesErrandData], kind: ZonesErrandData.Kind) -> Vector2:
	var best: Vector2 = free[0]
	var best_room: float = -INF
	for spot: Vector2 in free:
		var room: float = 1.0
		for other: ZonesErrandData in found:
			room = minf(room, spot.distance_to(other.at) / (config.errand_apart.y if other.kind == kind else config.errand_apart.x))
		if room >= 1.0:
			return spot
		if room > best_room:
			best_room = room
			best = spot
	return best


# Il giro di un élite: da dove nasce ai posti liberi più vicini, uno dopo l'altro, senza
# attraversare luoghi e tana. shared: se si può passa di lì, e incontra l'altro.
func _route(from: Vector2, free: Array, shared: Vector2, drawn: ZonesConfig) -> PackedVector2Array:
	var stops: PackedVector2Array = PackedVector2Array([from])
	if shared != Vector2.INF and _is_clear(from, shared, drawn):
		stops.append(shared)
	while stops.size() < ROUTE_STOPS:
		var best: Vector2 = Vector2.INF
		for spot: Vector2 in free:
			if not stops.has(spot) and _is_clear(stops[-1], spot, drawn) and (best == Vector2.INF or stops[-1].distance_to(spot) < stops[-1].distance_to(best)):
				best = spot
		if best == Vector2.INF:
			if stops.size() > 1 or free.size() == config.errand_spots.size():
				break
			free = Array(config.errand_spots)  # chiuso fra i luoghi: passa anche dai posti occupati
			continue
		stops.append(best)
	return stops


func _is_clear(a: Vector2, b: Vector2, drawn: ZonesConfig) -> bool:
	for place: StrongholdData in drawn.places:
		if Geometry2D.get_closest_point_to_segment(place.center, a, b).distance_to(place.center) < place.radius + ROUTE_CLEAR:
			return false
	return Geometry2D.get_closest_point_to_segment(drawn.lair, a, b).distance_to(drawn.lair) > drawn.lair_radius + ROUTE_CLEAR


# Più linee possono avere lo stesso primo elemento: le roccaforti (le prime count) ne hanno
# uno diverso a testa, chi lo ripete va in fondo.
func _spread_elements(guardians: Array[EnemyData], count: int) -> void:
	var first: Array[EnemyData] = []
	var later: Array[EnemyData] = []
	var seen: Array[TypeData] = []
	for kind: EnemyData in guardians:
		if first.size() < count and seen.has(kind.types[0]):
			later.append(kind)
		else:
			first.append(kind)
			seen.append(kind.types[0])
	guardians.assign(first + later)


# La fortuna onesta: una delle due roccaforti più vicine alla partenza (le prime due) ha
# un elemento che la squadra batte. Se non è uscito, prende il posto di una delle due.
func _be_fair(guardians: Array[EnemyData], monsters: Array[MonsterData], rng: RandomNumberGenerator, count: int) -> void:
	if beats(monsters, guardians[0]) or beats(monsters, guardians[1]):
		return
	for k: int in range(2, guardians.size()):
		if beats(monsters, guardians[k]):
			var here: int = rng.randi() % mini(2, count)
			# Chi viene da fuori non porta un elemento che un'altra roccaforte ha già.
			if k >= count and range(count).any(func(n: int) -> bool: return n != here and guardians[n].types[0] == guardians[k].types[0]):
				continue
			var kept: EnemyData = guardians[here]
			guardians[here] = guardians[k]
			guardians[k] = kept
			return


## Se qualcuno della squadra ha l'elemento a cui il guardiano è debole.
func beats(monsters: Array[MonsterData], guardian: EnemyData) -> bool:
	return monsters.any(func(data: MonsterData) -> bool: return data != null and data.elements().any(func(element: TypeData) -> bool: return chart.matchup(element, guardian.types) > 0))


func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for k: int in range(list.size() - 1, 0, -1):
		var other: int = rng.randi() % (k + 1)
		var kept: Variant = list[k]
		list[k] = list[other]
		list[other] = kept
