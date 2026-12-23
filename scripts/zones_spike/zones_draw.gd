class_name ZonesDraw
extends Node
## Il sorteggio della prova sulla brughiera (docs/PIANO_ZONE.md, sezione 3): dal codice
## della partita decide tutto prima che si cominci, cioè quali luoghi sono roccaforti,
## partenza, tana, elemento, guardiano e premio, e manda agli altri la loro copia dei numeri. Ha un generatore
## suo: con lo stesso codice e la stessa squadra esce la stessa mappa.

signal run_drawn(drawn: ZonesConfig)
## Subito dopo: dove comincia il domatore.
signal start_drawn(at: Vector2)

@export var config: ZonesConfig
@export var chart: TypeChart
## Per rifare una partita: il suo codice, qui o con --code= (vuoto = a caso).
@export var code: String = ""
## Solo per le prove: queste roccaforti (posti nell'elenco dei luoghi) invece di quelle
## sorteggiate, con la prima partenza e la prima tana.
@export var only_places: PackedInt32Array = PackedInt32Array()

## Senza le lettere e i numeri che si confondono (O e 0, I e 1).
const LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 6
const TRIES: int = 40

# Le roccaforti della partita prima (Landmark): resta anche quando la scena riparte.
static var _last: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--code="):
			code = arg.trim_prefix("--code=")


func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	var drawn: ZonesConfig = pick(monsters)
	print("Brughiera, codice della partita: %s" % drawn.code)
	run_drawn.emit(drawn)
	start_drawn.emit(drawn.start)


## Il sorteggio della prossima partita: del codice scritto, o a caso finché non è
## abbastanza diverso dalla partita prima.
func pick(monsters: Array[MonsterData]) -> ZonesConfig:
	var called: String = code.strip_edges().to_upper()
	var drawn: ZonesConfig = draw(called, monsters)
	if called.is_empty():
		for n: int in TRIES:
			called = _new_code()
			drawn = draw(called, monsters)
			if fresh(drawn) >= mini(config.fresh_places, config.places.size() - drawn.strongholds.size()):
				break
	_last.clear()
	for place: StrongholdData in drawn.strongholds:
		_last.append(place.landmark)
	return drawn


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
	var prizes: Array[ZonesPrizeData] = config.prizes.duplicate()
	_shuffle(prizes, rng)
	var drawn: ZonesConfig = config.duplicate()
	drawn.code = called
	drawn.start = config.starts[rng.randi() % config.starts.size()]
	drawn.lair = config.lairs[rng.randi() % config.lairs.size()]
	var taken: Array[StrongholdData] = config.places.duplicate()
	_shuffle(taken, rng)
	taken.resize(mini(config.armies.size(), taken.size()))
	if not only_places.is_empty():
		drawn.start = config.starts[0]
		drawn.lair = config.lairs[0]
		taken.assign(Array(only_places).map(func(k: int) -> StrongholdData: return config.places[k]))
	taken.sort_custom(func(a: StrongholdData, b: StrongholdData) -> bool: return drawn.start.distance_to(a.center) < drawn.start.distance_to(b.center))
	_be_fair(guardians, monsters, rng, taken.size())
	var places: Array[StrongholdData] = []
	for k: int in taken.size():
		var place: StrongholdData = taken[k].duplicate()
		place.army = config.armies[k]
		place.field = config.fields[k]
		place.guardian = guardians[k]
		place.element = guardians[k].types[0]
		place.prize = prizes[k % prizes.size()]
		places.append(place)
	drawn.strongholds = places
	return drawn


# La fortuna onesta: una delle due roccaforti più vicine alla partenza (le prime due) ha
# un elemento che la squadra batte. Se non è uscito, prende il posto di una delle due.
func _be_fair(guardians: Array[EnemyData], monsters: Array[MonsterData], rng: RandomNumberGenerator, count: int) -> void:
	if beats(monsters, guardians[0]) or beats(monsters, guardians[1]):
		return
	for k: int in range(2, guardians.size()):
		if beats(monsters, guardians[k]):
			var here: int = rng.randi() % mini(2, count)
			var kept: EnemyData = guardians[here]
			guardians[here] = guardians[k]
			guardians[k] = kept
			return


## Se qualcuno della squadra ha l'elemento a cui il guardiano è debole.
func beats(monsters: Array[MonsterData], guardian: EnemyData) -> bool:
	return monsters.any(func(data: MonsterData) -> bool: return data != null and chart.matchup(data.primary_type, guardian.types) > 0)


func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for k: int in range(list.size() - 1, 0, -1):
		var other: int = rng.randi() % (k + 1)
		var kept: Resource = list[k]
		list[k] = list[other]
		list[other] = kept
