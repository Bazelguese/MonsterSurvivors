class_name HordeRiders
extends RefCounted
## Quello che la mossa di un compagno porta con sé per la passiva di un altro: una scaglia grattata (Mano di
## lima), la scossa (Presa di corrente), la spinta del vento (Vento in poppa). La Squadra lo dice un attimo
## prima del lancio; ognuno lo prende una volta sola. È un pezzo dell'orda.

class Rider:
	## Mano di lima: chi gratta, e quante scaglie.
	var scraper: int = -1
	var scrapes: int = 0
	## Presa di corrente: chi carica, e per quanto.
	var charger: int = -1
	var charge_seconds: float = 0.0
	var affinity: float = 1.0
	## Vento in poppa: dove soffia, e di quanto spinge.
	var wind: Vector2 = Vector2.ZERO
	## La vespa: da dove parte (INF = non serve), e quanti fori apre quello che esce.
	var from: Vector2 = Vector2.INF
	var openings: AttackInfo.Openings
	## La perla: di chi è, quanti ne solleva ancora, per quanto, e il segno di chi l'aveva prima.
	var lifter: int = -1
	var lifts: int = 0
	var lift_seconds: float = 0.0
	var tastes_of: TypeData
	## High Five: il geco che ha battuto il cinque (-1 = nessuno), e che segno prende il prossimo.
	var fiver: int = -1
	var five_sign: int = 1
	## Chi ha già preso quel segno.
	var tasted: Dictionary[int, bool] = {}
	## Chi l'ha già preso, in questo lancio.
	var seen: Dictionary[int, bool] = {}

	func is_empty() -> bool:
		return scraper < 0 and charger < 0 and wind == Vector2.ZERO and not from.is_finite() and lifter < 0 and tastes_of == null and fiver < 0

var _horde: Horde
var _riders: Dictionary[TechniqueData, Rider] = {}


func _init(horde: Horde) -> void:
	_horde = horde


func is_empty() -> bool:
	return _riders.is_empty()


## La mossa move sta per partire con quello che le danno i compagni (null = niente).
func lent(move: TechniqueData, rider: Rider) -> void:
	if rider == null or rider.is_empty():
		_riders.erase(move)
	else:
		_riders[move] = rider


## Da dove è partita la mossa (INF = non si sa).
func from_of(move: TechniqueData) -> Vector2:
	return _riders[move].from if _riders.has(move) else Vector2.INF


## I fori che può aprire questo lancio della mossa, al più most: gli stessi per tutto quello che esce.
func openings(move: TechniqueData, most: int) -> AttackInfo.Openings:
	var rider: Rider = _riders.get(move)
	if rider != null and rider.openings != null:
		return rider.openings
	var fresh: AttackInfo.Openings = AttackInfo.Openings.new()
	fresh.left = most
	if rider != null:
		rider.openings = fresh
	return fresh


## Prima del colpo di attack sul nemico i.
func before(i: int, attack: AttackInfo) -> void:
	var rider: Rider = _riders.get(attack.technique)
	if rider == null or rider.tastes_of == null or rider.tasted.has(_horde._uid[i]):
		return
	rider.tasted[_horde._uid[i]] = true
	_horde._pearls.marks(i, attack, rider.tastes_of)


func struck(i: int, attack: AttackInfo) -> void:
	var rider: Rider = _riders.get(attack.technique)
	if rider == null or rider.seen.has(_horde._uid[i]):
		return
	rider.seen[_horde._uid[i]] = true
	if rider.lifter >= 0 and rider.lifts > 0 and _horde._pearls.lift(i, rider.lifter, rider.lift_seconds):
		rider.lifts -= 1
	if rider.fiver >= 0:
		_horde._poles.five(i, rider)
	if rider.scraper >= 0:
		_horde._scrapes.scrape(i, rider.scraper, rider.scrapes)
	if rider.charger >= 0:
		var jolt: AttackInfo = AttackInfo.new(0.0, null, false)
		jolt.leaves_mark = false
		jolt.source = rider.charger
		jolt.affinity = rider.affinity
		jolt.charge_seconds = rider.charge_seconds
		_horde._apply_attack_states(i, jolt)
		_horde._write_look(i)
	if rider.wind != Vector2.ZERO and _horde._pin_left[i] <= 0.0:
		var push: Vector2 = rider.wind * _horde._knock_taken(i)
		if push.length_squared() > _horde._knock[i].length_squared():
			_horde._knock[i] = push
			if not _horde._quills.skewerers.is_empty():
				_horde._quills.pushed(i)


func clear() -> void:
	_riders.clear()
