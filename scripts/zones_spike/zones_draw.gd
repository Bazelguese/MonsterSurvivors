class_name ZonesDraw
extends Node
## Il sorteggio della prova sulla brughiera (docs/PIANO_ZONE.md, sezione 3): dal codice
## della partita decide tutto prima che si cominci, cioè elemento, guardiano e premio
## di ogni roccaforte, e manda agli altri la loro copia dei numeri. Ha un generatore
## suo: con lo stesso codice e la stessa squadra esce la stessa mappa.

signal run_drawn(drawn: ZonesConfig)

@export var config: ZonesConfig
@export var chart: TypeChart
## Per rifare una partita: il suo codice, qui o con --code= (vuoto = a caso).
@export var code: String = ""

## Senza le lettere e i numeri che si confondono (O e 0, I e 1).
const LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 6


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--code="):
			code = arg.trim_prefix("--code=")


func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	var called: String = code.strip_edges().to_upper()
	while called.length() < CODE_LENGTH and code.is_empty():
		called += LETTERS[randi() % LETTERS.length()]
	print("Brughiera, codice della partita: %s" % called)
	run_drawn.emit(draw(called, monsters))


## La copia dei numeri col sorteggio di questo codice, per questa squadra.
func draw(called: String, monsters: Array[MonsterData]) -> ZonesConfig:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = called.hash()
	var guardians: Array[EnemyData] = config.guardians.duplicate()
	_shuffle(guardians, rng)
	var prizes: Array[ZonesPrizeData] = config.prizes.duplicate()
	_shuffle(prizes, rng)
	_be_fair(guardians, monsters, rng)
	var drawn: ZonesConfig = config.duplicate()
	var places: Array[StrongholdData] = []
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k].duplicate()
		place.guardian = guardians[k]
		place.element = guardians[k].types[0]
		place.prize = prizes[k % prizes.size()]
		places.append(place)
	drawn.strongholds = places
	drawn.code = called
	return drawn


# La fortuna onesta: uno dei due luoghi più vicini alla partenza ha un elemento che la
# squadra batte. Se non è uscito, prende il posto di uno dei due.
func _be_fair(guardians: Array[EnemyData], monsters: Array[MonsterData], rng: RandomNumberGenerator) -> void:
	var near: Array = range(config.strongholds.size())
	near.sort_custom(func(a: int, b: int) -> bool: return config.strongholds[a].center.length() < config.strongholds[b].center.length())
	near.resize(2)
	if near.any(func(k: int) -> bool: return beats(monsters, guardians[k])):
		return
	for k: int in guardians.size():
		if beats(monsters, guardians[k]):
			var here: int = near[rng.randi() % 2]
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
