class_name ZonesOffers
extends Node
## La squadra offerta della brughiera (docs/PIANO_ZONE.md, sezione 3): il primo mostro lo
## sceglie il giocatore, per ogni altro posto arrivano tre creature a caso e se ne prende
## una, con la sua passiva e due mosse a scelta. Il caso viene dal codice della partita e
## da chi c'è già: stesso codice e stesse scelte, stesse offerte. Una volta a partita le
## tre si cambiano. Parla solo a segnali: la schermata è ZonesOfferScreen.

## Tre creature con la loro passiva; chi c'è già; quanti posti in tutto; se si possono
## ancora cambiare; se si può tornare a scegliere il primo mostro.
signal offered(monsters: Array[MonsterData], passives: Array[PassiveData], team: Array[MonsterData], places: int, can_reroll: bool, can_leave: bool)
signal moves_asked(monster: MonsterData, passive: PassiveData, team: Array[MonsterData], places: int)
signal squad_ready(monsters: Array[MonsterData], passives: Array[PassiveData], moves: Array)
## Si torna a scegliere il primo mostro.
signal first_reopened

const CHOICES: int = 3

@export var roster: RosterData
@export var chart: TypeChart

var _code: String = ""
var _places: int = 0
var _team: Array[MonsterData] = []
var _passives: Array[PassiveData] = []
var _moves: Array = []
var _offers: Array[MonsterData] = []
var _offer_passives: Array[PassiveData] = []
var _picked: int = -1
# Dove si è usato il cambio (la squadra di quel momento; vuoto = c'è ancora): chi torna
# indietro e rifà la stessa strada ritrova le tre nuove, non quelle rifiutate.
var _rerolled_at: String = ""


## Da ZonesDraw: il codice della partita che sta per cominciare.
func on_code_drawn(code: String) -> void:
	_code = code


## Dalla scelta della squadra: il primo mostro, e quanti posti ha la classe.
func on_first_chosen(monster: MonsterData, passive: PassiveData, moves: Array[TechniqueData], places: int) -> void:
	_places = places
	_team = [monster]
	_passives = [passive]
	_moves = [moves]
	_next()


## Dalla schermata.
func on_offer_picked(index: int) -> void:
	_picked = index
	moves_asked.emit(_offers[index], _offer_passives[index], _team.duplicate(), _places)


func on_reroll_asked() -> void:
	if _rerolled_at.is_empty():
		_rerolled_at = _names(_team)
		_next()


func on_moves_picked(moves: Array[TechniqueData]) -> void:
	_team.append(_offers[_picked])
	_passives.append(_offer_passives[_picked])
	_moves.append(moves)
	_next()


## Indietro: dalle mosse alle stesse tre; dalla prima offerta al primo mostro.
func on_back_asked() -> void:
	if _picked != -1:
		_picked = -1
		_show()
	elif _team.size() == 1:
		first_reopened.emit()


func _next() -> void:
	_picked = -1
	if _team.size() >= _places:
		squad_ready.emit(_team.duplicate(), _passives.duplicate(), _moves.duplicate())
		return
	_offers = offers_for(_code, _team, [])
	if _rerolled_at == _names(_team):
		_offers = offers_for(_code, _team, _offers)
	_offer_passives = []
	for monster: MonsterData in _offers:
		_offer_passives.append(passive_for(_code, monster))
	_show()


func _show() -> void:
	offered.emit(_offers.duplicate(), _offer_passives.duplicate(), _team.duplicate(), _places, _rerolled_at.is_empty(), _team.size() == 1)


## Le tre creature per il prossimo posto di questa squadra. refused: quelle appena
## cambiate, che tornano solo se non ce ne sono abbastanza. Almeno una batte un elemento a
## cui il primo mostro è debole.
func offers_for(code: String, team: Array[MonsterData], refused: Array[MonsterData]) -> Array[MonsterData]:
	var rng: RandomNumberGenerator = _luck("%s squadra %s %d" % [code, _names(team), refused.size()])
	var bag: Array[MonsterData] = _shuffled(roster.monsters.filter(func(monster: MonsterData) -> bool: return not team.has(monster) and not refused.has(monster)), rng)
	bag.append_array(_shuffled(refused, rng))
	var found: Array[MonsterData] = bag.slice(0, CHOICES)
	if not found.any(func(monster: MonsterData) -> bool: return helps(team[0], monster)):
		for monster: MonsterData in bag.slice(CHOICES):
			if helps(team[0], monster):
				found[rng.randi() % found.size()] = monster
				break
	return found


## La passiva con cui arriva: una delle due del suo stadio 1.
func passive_for(code: String, monster: MonsterData) -> PassiveData:
	var options: Array[PassiveData] = monster.passives_at(0)
	return null if options.is_empty() else options[_luck("%s passiva %s" % [code, monster.name_at(0)]).randi() % options.size()]


## Se other batte un elemento a cui first è debole.
func helps(first: MonsterData, other: MonsterData) -> bool:
	return covers(chart, first, other)


static func covers(table: TypeChart, first: MonsterData, other: MonsterData) -> bool:
	return table.elements().any(func(threat: TypeData) -> bool: return table.hits_weakness(threat, first.elements()) and table.hits_weakness(other.primary_type, [threat]))


func _names(team: Array[MonsterData]) -> String:
	return ",".join(team.map(func(monster: MonsterData) -> String: return monster.name_at(0)))


func _luck(text: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = text.hash()
	return rng


func _shuffled(from: Array[MonsterData], rng: RandomNumberGenerator) -> Array[MonsterData]:
	var bag: Array[MonsterData] = from.duplicate()
	for k: int in range(bag.size() - 1, 0, -1):
		var other: int = rng.randi() % (k + 1)
		var kept: MonsterData = bag[k]
		bag[k] = bag[other]
		bag[other] = kept
	return bag
