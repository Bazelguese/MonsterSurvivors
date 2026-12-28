class_name ZonesFirst
extends Node
## Partendo da soli, le creature che aspettano vicino alla partenza: chi sono lo dice ZonesDraw,
## corrono e combattono nell'orda, qui stanno le regole. Lontane non sono in campo e tengono la
## vita che hanno. Se ne sceglie una sola, avvicinandosi o colpendola: le altre scappano. A terra
## aspetta finché si decide; rifiutato il patto, o se cade la prima roccaforte senza che sia mai
## andata a terra, se ne va e non ne arrivano altre. Parla solo a segnali.

enum State {
	NONE,  ## Non c'è (la partita non è cominciata, o è finita).
	WAITING,  ## Al suo posto, troppo lontana per vederla.
	OUT,  ## In campo.
	DOWN,  ## A terra: aspetta il patto.
	TAKEN,  ## È in squadra.
	GONE,  ## Se n'è andata.
}

## Una creatura e la sua strada.
class Track:
	extends RefCounted
	var kind: EnemyData
	var at: Vector2 = Vector2.ZERO
	var share: float = 1.0
	var state: State = State.WAITING
	var elite: int = -1
	## Ha visto il domatore, o è stata colpita.
	var is_awake: bool = false
	## La sua linea è nella collezione (o una collezione non c'è).
	var is_known: bool = true

	func is_there() -> bool:
		return state in [State.WAITING, State.OUT, State.DOWN]


## Mandala in campo qui, con questa parte della sua vita.
signal creature_wanted(track: int, kind: EnemyData, at: Vector2, share: float)
## Scappa.
signal creature_dismissed(track: int)
## Il patto con lei non si fa: a terra resta ancora questi secondi.
signal creature_declined(elite_id: int, seconds: float)
## Per chi le segna; chosen = quella scelta (-1 = non ancora).
signal tracks_changed(tracks: Array[Track], chosen: int)
## Le linee che non si sanno ancora: il loro nome non si legge finché non si sceglie.
signal names_veiled(monsters: Array[MonsterData])
## Finché ce n'è una, gli élite vaganti stanno al loro posto: nessuno disturba la prima cattura.
signal roamers_held(held: bool)

@export var config: ZonesConfig
@export var solo: ZonesSoloConfig

var _tracks: Array[Track] = []
var _chosen: int = -1
var _kept: Array[MonsterData] = []
var _tamer: Vector2 = Vector2.ZERO
var _held: bool = false
# Caduta la prima roccaforte gli élite vaganti non aspettano più nessuno, nemmeno chi è a terra.
var _is_over: bool = false


func _process(_delta: float) -> void:
	if _chosen < 0:
		_choose()
	for k: int in _tracks.size():
		var one: Track = _tracks[k]
		if one.state == State.WAITING and _tamer.distance_to(one.at) < config.elite_wake:
			_change(k, State.OUT)
			creature_wanted.emit(k, one.kind, one.at, one.share)


func tracks() -> Array[Track]:
	return _tracks


func chosen() -> int:
	return _chosen


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_tracks = []
	for k: int in drawn.first_kinds.size():
		var one: Track = Track.new()
		one.kind = drawn.first_kinds[k]
		one.at = drawn.first_spots[k]
		_tracks.append(one)
	_chosen = -1
	_is_over = false
	# Finché la partenza non è detta il domatore è ancora dov'era.
	_tamer = drawn.start
	_recall()


func on_collection_told(kept: Array[MonsterData], _newest: MonsterData, _scarf: Texture2D) -> void:
	_kept = kept
	_recall()


func on_tamer_position_changed(position: Vector3) -> void:
	_tamer = Vector2(position.x, position.z)


func on_first_moved(track: int, position: Vector2, awake: bool) -> void:
	if _is_out(track):
		_tracks[track].at = position
		_tracks[track].is_awake = awake
		_tell()


func on_first_left(track: int, position: Vector2, share: float) -> void:
	if _is_out(track):
		_tracks[track].at = position
		_tracks[track].share = share
		_change(track, State.WAITING)


func on_first_fell(track: int, elite_id: int, position: Vector2) -> void:
	if track >= _tracks.size():
		return
	if _chosen >= 0 and track != _chosen:
		creature_declined.emit(elite_id, 0.0)
		return
	_tracks[track].elite = elite_id
	_tracks[track].at = position
	_tracks[track].is_awake = true
	_change(track, State.DOWN)


func on_pact_accepted(elite_id: int, _enemy: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	if _is_down(elite_id):
		_change(_chosen, State.TAKEN)


func on_pact_declined(elite_id: int) -> void:
	if _is_down(elite_id):
		creature_declined.emit(elite_id, solo.creature_leaves)


## Dall'orda: non è più a terra. Senza patto, se n'è andata.
func on_elite_removed(elite_id: int, _position: Vector2) -> void:
	if _is_down(elite_id):
		_change(_chosen, State.GONE)


## La prima roccaforte è caduta.
func on_stronghold_freed(_index: int) -> void:
	_is_over = true
	_give_up()


## Si è scesi nella tana, o il gigante è sbucato: indietro non si torna, nemmeno se è a terra.
func on_arena_entered(_index: int) -> void:
	_give_up()
	for k: int in _tracks.size():
		if _tracks[k].state == State.DOWN:
			_change(k, State.GONE)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_tracks = []
	_chosen = -1
	_veil()
	_tell()


# Fra quelle che hanno visto il domatore, o che ha colpito, la più vicina.
func _choose() -> void:
	var best: int = -1
	for k: int in _tracks.size():
		var one: Track = _tracks[k]
		if one.is_awake and one.state in [State.OUT, State.DOWN] and (best < 0 or _tamer.distance_to(one.at) < _tamer.distance_to(_tracks[best].at)):
			best = k
	if best < 0:
		return
	_chosen = best
	for k: int in _tracks.size():
		if k != best:
			_send_away(k)
	_veil()
	_tell()


func _send_away(k: int) -> void:
	var one: Track = _tracks[k]
	if one.state == State.OUT:
		creature_dismissed.emit(k)
	elif one.state == State.DOWN:
		creature_declined.emit(one.elite, 0.0)
	one.state = State.GONE


func _give_up() -> void:
	for k: int in _tracks.size():
		if _tracks[k].state in [State.WAITING, State.OUT]:
			_send_away(k)
	_veil()
	_tell()


# A partita finita le creature in campo si muovono ancora, ma qui non ce n'è più nessuna.
func _is_out(track: int) -> bool:
	return track < _tracks.size() and _tracks[track].state == State.OUT


func _is_down(elite_id: int) -> bool:
	return _chosen >= 0 and _tracks[_chosen].state == State.DOWN and _tracks[_chosen].elite == elite_id


func _recall() -> void:
	for one: Track in _tracks:
		one.is_known = _kept.is_empty() or _kept.has(one.kind.monster)
	_veil()
	_tell()


func _veil() -> void:
	var hidden: Array[MonsterData] = []
	for one: Track in _tracks:
		if _chosen < 0 and one.is_there() and not one.is_known:
			hidden.append(one.kind.monster)
	names_veiled.emit(hidden)


func _change(k: int, state_now: State) -> void:
	_tracks[k].state = state_now
	_tell()


func _tell() -> void:
	tracks_changed.emit(_tracks, _chosen)
	var held: bool = not _is_over and _tracks.any(func(one: Track) -> bool: return one.is_there())
	if held != _held:
		_held = held
		roamers_held.emit(held)
