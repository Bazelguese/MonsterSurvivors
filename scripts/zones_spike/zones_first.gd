class_name ZonesFirst
extends Node
## Partendo da soli, la creatura che aspetta vicino alla partenza: chi è lo dice ZonesDraw,
## corre e combatte nell'orda, qui stanno le sue regole. Lontana non è in campo e tiene la vita
## che ha; a terra aspetta finché si decide; rifiutato il patto, o se cade la prima roccaforte
## senza che sia mai andata a terra, se ne va e non ne arrivano altre. Parla solo a segnali.

enum State {
	NONE,  ## Non c'è (la partita non è cominciata, o non è di quelle da soli).
	WAITING,  ## Al suo posto, troppo lontana per vederla.
	OUT,  ## In campo.
	DOWN,  ## A terra: aspetta il patto.
	TAKEN,  ## È in squadra.
	GONE,  ## Se n'è andata.
}

## Mandala in campo qui, con questa parte della sua vita.
signal creature_wanted(kind: EnemyData, at: Vector2, share: float)
## Scappa.
signal creature_dismissed
## Il patto con lei è rifiutato.
signal creature_declined(elite_id: int)
## Per chi la segna: come sta, dove, e chi è.
signal first_changed(state: State, at: Vector2, kind: EnemyData)

@export var config: ZonesConfig

var _state: State = State.NONE
var _kind: EnemyData
var _at: Vector2 = Vector2.ZERO
var _share: float = 1.0
var _elite: int = -1
var _tamer: Vector2 = Vector2.ZERO


func _process(_delta: float) -> void:
	if _state == State.WAITING and _tamer.distance_to(_at) < config.elite_wake:
		_change(State.OUT)
		creature_wanted.emit(_kind, _at, _share)


## Per le prove.
func state() -> State:
	return _state


func at() -> Vector2:
	return _at


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_kind = drawn.first_kinds[0] if not drawn.first_kinds.is_empty() else null
	_at = drawn.first_spots[0] if not drawn.first_spots.is_empty() else Vector2.ZERO
	_share = 1.0
	_elite = -1
	# Finché la partenza non è detta il domatore è ancora dov'era.
	_tamer = drawn.start
	_change(State.NONE if _kind == null else State.WAITING)


func on_tamer_position_changed(position: Vector3) -> void:
	_tamer = Vector2(position.x, position.z)


func on_first_moved(position: Vector2) -> void:
	if _state == State.OUT:
		_at = position
		first_changed.emit(_state, _at, _kind)


func on_first_left(position: Vector2, share: float) -> void:
	if _state == State.OUT:
		_at = position
		_share = share
		_change(State.WAITING)


func on_first_fell(elite_id: int, position: Vector2) -> void:
	_elite = elite_id
	_at = position
	_change(State.DOWN)


func on_pact_accepted(elite_id: int, _enemy: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	if _state == State.DOWN and elite_id == _elite:
		_change(State.TAKEN)


func on_pact_declined(elite_id: int) -> void:
	if _state == State.DOWN and elite_id == _elite:
		creature_declined.emit(elite_id)


## Dall'orda: non è più a terra. Senza patto, se n'è andata.
func on_elite_removed(elite_id: int, _position: Vector2) -> void:
	if _state == State.DOWN and elite_id == _elite:
		_change(State.GONE)


## La prima roccaforte è caduta.
func on_stronghold_freed(_index: int) -> void:
	_give_up()


## Si è scesi nella tana, o il gigante è sbucato: indietro non si torna, nemmeno se è a terra.
func on_arena_entered(_index: int) -> void:
	_give_up()
	if _state == State.DOWN:
		_change(State.GONE)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_change(State.NONE)


func _give_up() -> void:
	if _state == State.OUT:
		creature_dismissed.emit()
	if _state in [State.WAITING, State.OUT]:
		_change(State.GONE)


func _change(state_now: State) -> void:
	_state = state_now
	first_changed.emit(_state, _at, _kind)
