class_name ZonesHaunt
extends Node
## La notte scorsa (docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md, sezione 4): il domatore
## dell'ultima partita persa aspetta, corrotto, coi mostri che aveva in campo. Lui non combatte: dà gli ordini.
## Qui si decide chi c'è, quando comincia e com'è finita; i suoi mostri li tiene l'orda, lui lo disegna
## ZonesHauntView, chi era lo ricorda LastNight. Parla solo a segnali.

## Per l'orda: il suo mostro numero n compare qui; i posti di tutti, e se combattono; a terra tutti, questi
## tornano piccoli e aspettano il patto (gli altri, o tutti se è vuoto, se ne vanno).
signal ghost_wanted(n: int, at: Vector2, life: float, share: float)
signal ghosts_led(posts: PackedVector2Array, fights: bool)
signal ghosts_released(keep: PackedInt32Array)
## Per chi lo disegna: dov'è, quanto si è formato dalla foschia (0-1), se si sta congedando; l'ordine che dà.
signal man_told(at: Vector2, there: float, leaves: bool)
signal ordered(toward: Vector2)
## Per ZonesEvents: quanti dei suoi sono a terra; com'è finita, e quanti aspettano il patto.
signal progressed(down: int, total: int)
signal haunt_ended(won: bool, waiting: int)
signal levels_shared(levels: float)
signal sound_wanted(sound: SoundData)

## Da quanto vicino compaiono i suoi mostri, fuori dallo schermo (da lontano li toglie l'orda), e si forma lui.
const SHOW_FROM: float = 54.0
const FORM_FROM: float = 30.0
## Vinta: il primo respiro a terra, prima che tornino piccoli.
const REST_SECONDS: float = 1.2

@export var config: ZonesConfig
@export var map_shape: MapShape
@export var appear_sound: SoundData

var _on: bool = false
var _running: bool = false
var _leaves: bool = false
var _rest: float = -1.0
var _there: float = 0.0
var _seen: bool = false
var _at: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.DOWN
var _kinds: Array[EnemyData] = []
var _shares: PackedFloat32Array = PackedFloat32Array()
var _here: PackedByteArray = PackedByteArray()
# Il numero di élite di ognuno (-1 = non è in campo), e chi è a terra.
var _ids: PackedInt32Array = PackedInt32Array()
var _down: PackedByteArray = PackedByteArray()
var _waiting: PackedInt32Array = PackedInt32Array()
var _posts: PackedVector2Array = PackedVector2Array()
var _freed: Dictionary[int, bool] = {}
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _squad: Array[MonsterData] = []
var _team: PackedInt32Array = PackedInt32Array()


func _process(delta: float) -> void:
	var sim: float = delta * _sim_speed
	if sim <= 0.0 or not (_on or _there > 0.0 or _rest > 0.0):
		return
	if _rest > 0.0:
		_rest -= sim
		if _rest <= 0.0:
			_release()
	if _on:
		_step()
	var forms: bool = _seen and not _leaves
	var was: float = _there
	_there = move_toward(_there, 1.0 if forms else 0.0, sim / (config.night_forms.x if forms else config.night_forms.y))
	if _there > 0.0 or was > 0.0:
		man_told.emit(_at, _there, _leaves)


func _step() -> void:
	if _tamer.distance_to(_at) < FORM_FROM and not _seen:
		_seen = true
		sound_wanted.emit(appear_sound)
	if _tamer.distance_to(_at) < SHOW_FROM:
		for n: int in _kinds.size():
			if _here[n] == 0 and _down[n] == 0:
				_here[n] = 1
				ghost_wanted.emit(n, _posts[n], life(), _shares[n])
	ghosts_led.emit(_posts, _running)
	progressed.emit(_down.count(1), _kinds.size())


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesEvents: aspetta qui.
func on_haunt_called(at: Vector2) -> void:
	_on = true
	_running = false
	_leaves = false
	_seen = false
	_there = 0.0
	_rest = -1.0
	_at = at
	_way = at.direction_to(_tamer) if at.distance_to(_tamer) > 0.1 else Vector2.DOWN
	_kinds = LastNight.kinds_of(LastNight.read(), config.guardians)
	_shares.resize(_kinds.size())
	_shares.fill(1.0)
	_here.resize(_kinds.size())
	_here.fill(0)
	_down.resize(_kinds.size())
	_down.fill(0)
	_ids.resize(_kinds.size())
	_ids.fill(-1)
	_waiting = PackedInt32Array()
	_posts = PackedVector2Array()
	for n: int in _kinds.size():
		# Ai suoi lati, mai davanti: lui si deve vedere.
		var out: float = config.night_beside + n / 2 * config.night_apart
		var spot: Vector2 = at + _way * (config.night_ahead + n / 2 * config.night_ahead) + _way.orthogonal() * (out if n % 2 == 0 else -out)
		_posts.append(map_shape.nearest_free(spot, false) if map_shape != null else spot)


## Da ZonesEvents: il domatore gli è arrivato davanti.
func on_haunt_began() -> void:
	_running = true


## Da ZonesEvents: finito, lasciato stare, o si va nella tana.
func on_haunt_over() -> void:
	if not _on:
		return
	_on = false
	_running = false
	_leaves = true
	if _rest <= 0.0 and _waiting.is_empty():
		ghosts_released.emit(PackedInt32Array())
		ghosts_led.emit(_posts, false)


## Dall'orda.
func on_ghost_born(n: int, id: int) -> void:
	_ids[n] = id


func on_ghost_moved(n: int, _place: Vector2, share: float) -> void:
	_shares[n] = share


func on_ghost_left(n: int) -> void:
	_here[n] = 0
	_ids[n] = -1


func on_ghost_fell(n: int, _place: Vector2) -> void:
	_here[n] = 0
	_down[n] = 1
	_shares[n] = 0.0
	if not _on or _down.has(0):
		return
	# Sono a terra tutti: un respiro, poi chi si può prendere torna piccolo.
	if LastNight.counts(self):
		LastNight.forget()
	_rest = REST_SECONDS
	for k: int in _ids.size():
		if not _owns(_kinds[k].monster):
			_waiting.append(_ids[k])
	progressed.emit(_kinds.size(), _kinds.size())
	haunt_ended.emit(true, _waiting.size())
	if _waiting.is_empty():
		levels_shared.emit(config.night_levels)


func _release() -> void:
	ghosts_released.emit(_waiting)
	ghosts_led.emit(_posts, false)


## Il patto è con uno solo: gli altri se ne vanno.
func on_pact_accepted(id: int, _kind: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	if _waiting.has(id):
		_waiting = PackedInt32Array()
		ghosts_released.emit(PackedInt32Array([id]))


## Da EliteAttacks: uno dei suoi sta per colpire: l'ordine l'ha dato lui.
func on_attack_telegraphed(_attack: int, elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, b: PackedVector2Array, _size: float, _seconds: float) -> void:
	if _running and _ids.has(elite) and not b.is_empty():
		ordered.emit(_at.direction_to(b[0]))


func on_stronghold_freed(index: int) -> void:
	_freed[index] = true


func on_stronghold_retaken(index: int, _size: int) -> void:
	_freed.erase(index)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_team = field + reserve


# --- Chi --------------------------------------------------------------------------------------

## Quanta vita ha ognuno, in volte quella di un élite: una parte di quella di un guardiano di adesso.
func life() -> float:
	return config.guardian_life[mini(_freed.size(), config.guardian_life.size() - 1)] * config.night_life


## Quanti sono, e quanti sono a terra.
func team_size() -> int:
	return _kinds.size()


func down() -> int:
	return _down.count(1)


func waiting() -> PackedInt32Array:
	return _waiting


func there() -> float:
	return _there


func is_running() -> bool:
	return _running


func _owns(line: MonsterData) -> bool:
	for monster: int in _team:
		if monster >= 0 and monster < _squad.size() and _squad[monster] == line:
			return true
	return false
