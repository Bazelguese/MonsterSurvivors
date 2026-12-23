class_name ZonesGuard
extends Node
## Il guardiano di una roccaforte (prova sulla brughiera, docs/PIANO_ZONE.md): quando
## del suo esercito resta poco e il domatore è dentro, esce un élite dell'elemento
## del luogo, più resistente per ogni roccaforte già libera. Battuto lui il luogo è
## libero; i superstiti scappano quando il patto è deciso, o il corpo è sparito.

## Sta per uscire: chi è, e fra quanti secondi di gioco.
signal guardian_announced(kind: EnemyData, seconds: float)
signal guardian_called(index: int)
## Per l'orda: nasca qui, con la vita moltiplicata. shown: il botto per terra.
signal guardian_wanted(index: int, kind: EnemyData, at: Vector2, life: float)
signal guardian_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx)
## È caduto: la roccaforte è libera. Poi: i superstiti si mettono a correre.
signal guardian_fell(index: int)
signal escape_started(index: int)
## Il patto è deciso, o non si può più fare: si accende il premio.
signal guardian_settled(index: int)

enum State { HOLDING, COMING, FIGHTING, FALLEN, DONE }

@export var config: ZonesConfig

## Non nasce addosso al domatore: almeno a questa distanza.
const CLEAR: float = 8.0
const BURST_RADIUS: float = 5.0

var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _inside: int = -1
var _armies: PackedInt32Array = PackedInt32Array()
var _states: PackedInt32Array = PackedInt32Array()
var _left: PackedFloat32Array = PackedFloat32Array()
# Numero dell'élite -> roccaforte; e chi è caduto e non è ancora stato detto.
var _guardians: Dictionary[int, int] = {}
var _just_fell: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_states.resize(config.strongholds.size())
	_left.resize(config.strongholds.size())
	for place: StrongholdData in config.strongholds:
		_armies.append(place.army)


func _process(delta: float) -> void:
	# Un fotogramma dopo la caduta: così gli ultimi battuti sono già contati.
	var fell: PackedInt32Array = _just_fell
	_just_fell = PackedInt32Array()
	for index: int in fell:
		guardian_fell.emit(index)
	var sim_delta: float = delta * _sim_speed
	for k: int in _states.size():
		match _states[k]:
			State.HOLDING:
				if _inside == k and _armies[k] <= config.strongholds[k].army * config.guardian_share:
					_call(k)
			State.COMING:
				_left[k] -= sim_delta
				if _left[k] <= 0.0:
					_send(k)
			State.FALLEN:
				_left[k] -= sim_delta
				if _left[k] <= 0.0:
					_states[k] = State.DONE
					escape_started.emit(k)


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_armies_changed(armies: PackedInt32Array) -> void:
	_armies = armies


func on_stronghold_entered(index: int) -> void:
	_inside = index


func on_stronghold_left(index: int) -> void:
	if _inside == index:
		_inside = -1


## Dall'orda: il guardiano di questa roccaforte è l'élite numero id.
func on_guardian_born(id: int, index: int) -> void:
	_guardians[id] = index


func on_elite_defeated(id: int, _at: Vector2, _kind: EnemyData, _source: int, _seconds: float) -> void:
	if not _guardians.has(id):
		return
	var index: int = _guardians[id]
	_states[index] = State.FALLEN
	_left[index] = INF
	_just_fell.append(index)


## Il patto è deciso, o non si può più fare: fra poco i superstiti scappano.
func on_elite_removed(id: int, _at: Vector2) -> void:
	_decided(id)


func on_pact_accepted(id: int, _kind: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	_decided(id)


func on_pact_declined(id: int) -> void:
	_decided(id)


## A che punto è una roccaforte (per le prove).
func state_of(index: int) -> State:
	return _states[index] as State


func _decided(id: int) -> void:
	if _guardians.has(id) and _states[_guardians[id]] == State.FALLEN and _left[_guardians[id]] == INF:
		_left[_guardians[id]] = config.escape_delay
		guardian_settled.emit(_guardians[id])


func _call(k: int) -> void:
	_states[k] = State.COMING
	_left[k] = config.guardian_seconds
	guardian_called.emit(k)
	guardian_announced.emit(config.strongholds[k].guardian, config.guardian_seconds)


func _send(k: int) -> void:
	_states[k] = State.FIGHTING
	var place: StrongholdData = config.strongholds[k]
	var at: Vector2 = place.center
	if at.distance_to(_tamer) < CLEAR:
		var way: Vector2 = _tamer.direction_to(at)
		at = _tamer + (way if way != Vector2.ZERO else Vector2.UP) * CLEAR
	var beaten: int = 0
	for state: int in _states:
		beaten += 1 if state >= State.FALLEN else 0
	guardian_shown.emit(TechniqueData.Shape.CIRCLE, at, at, BURST_RADIUS, place.element.color, TechniqueData.Vfx.SHOCKWAVE)
	guardian_wanted.emit(k, place.guardian, at, config.guardian_life[mini(beaten, config.guardian_life.size() - 1)])
