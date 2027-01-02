class_name ZonesChallenge
extends Node
## La sfida (docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md, sezione 4): un cerchio di corrotti che
## guarda, e in mezzo un élite che ne vuole uno solo, il mostro di livello più basso. Qui si decide chi combatte,
## chi guarda e com'è finita; il cerchio e lo sfidante li tiene l'orda. Parla solo a segnali.

## Per l'orda: lo sfidante compare qui, con tanta vita e questa parte ancora da togliere; dove va e se ora lo si
## può colpire; se ne va.
signal champion_wanted(kind: EnemyData, at: Vector2, life: float, share: float)
signal champion_led(goal: Vector2, fights: bool)
## La sua vita, misurata su chi combatte.
signal champion_measured(life: float)
signal champion_dismissed
## Un mostro che sta a guardare resta fermo qui (INF = è libero); chi guarda non si può colpire.
signal monster_benched(monster: int, at: Vector2)
signal watchers_changed(monsters: PackedInt32Array)
## Gli élite mirano solo questo, per tanti secondi.
signal taunted(monster: int, seconds: float)
## Niente All-Out e niente sella.
signal barred_changed(active: bool)
signal fence_changed(center: Vector2, radius: float)
signal levels_gifted(monster: int, count: int)
## Per ZonesEvents: chi è sfidato (-1 = nessuno) e quanta vita resta allo sfidante; com'è finita.
signal progressed(champion_life: float, name: String)
signal challenge_ended(won: bool, why: String)

## Da quanto vicino lo sfidante compare, e da quanto lontano sparisce lo dice l'orda.
const SHOW_FROM: float = 60.0
const TAUNT_SECONDS: float = 0.5
## Quanto dal bordo resta dentro lo sfidante.
const INNER: float = 2.5
## Chi guarda sta dalla parte del domatore, largo tanti gradi fra l'uno e l'altro.
const BENCH_APART: float = 26.0
const BENCH_BACK: float = 24.0
const LOST_DOWN: String = "È andato a terra"
const LOST_TIME: String = "Il tempo è finito"
const LOST_OUT: String = "Se n'è andato dal cerchio"

@export var config: ZonesConfig
@export var map_shape: MapShape
@export var chart: TypeChart

var _on: bool = false
var _running: bool = false
var _at: Vector2 = Vector2.ZERO
var _kind: EnemyData
var _fighter: int = -1
var _life: float = 1.0
var _share: float = 1.0
var _here: bool = false
var _bench_way: Vector2 = Vector2.DOWN
var _benched: PackedInt32Array = PackedInt32Array()
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _monsters: PackedVector2Array = PackedVector2Array()
var _field: PackedInt32Array = PackedInt32Array()
var _down: Dictionary[int, bool] = {}
var _levels: Dictionary[int, int] = {}
var _squad: Array[MonsterData] = []
var _names: PackedStringArray = PackedStringArray()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	if not _on or delta * _sim_speed <= 0.0:
		return
	if not _here and _tamer.distance_to(_at) < SHOW_FROM:
		_here = true
		champion_wanted.emit(_kind, _at, _life, _share)
	if not _running:
		champion_led.emit(_at, false)
		return
	taunted.emit(_fighter, TAUNT_SECONDS)
	var target: Vector2 = _monsters[_fighter] if _fighter < _monsters.size() else _at
	# Gli va addosso, ma dal cerchio non esce.
	var goal: Vector2 = target + target.direction_to(_at) * config.dare_close
	champion_led.emit(_at + (goal - _at).limit_length(config.dare_radius - INNER), true)
	progressed.emit(_share, name_of_fighter())


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesEvents: il cerchio è qui. Chi sarà sfidato si decide quando si entra: intanto si può ancora crescere.
func on_challenge_called(at: Vector2) -> void:
	_on = true
	_running = false
	_at = at
	_share = 1.0
	_here = false
	_fighter = weakest()
	_kind = _pick(_fighter)
	_life = life_at(_fighter)


## Da ZonesEvents: il domatore è nel cerchio.
func on_challenge_began() -> void:
	_running = true
	_fighter = weakest()
	_life = life_at(_fighter)
	_bench_way = _at.direction_to(_tamer) if _tamer.distance_to(_at) > 0.1 else Vector2.DOWN
	# La sua vita è misurata su chi combatte: si sa solo adesso.
	champion_measured.emit(_life)
	_seat_others()
	barred_changed.emit(true)
	fence_changed.emit(_at, config.dare_radius - 0.8)
	progressed.emit(_share, name_of_fighter())


## Da ZonesEvents: finito, lasciato stare, o si va nella tana.
func on_challenge_over() -> void:
	if not _on:
		return
	_on = false
	champion_dismissed.emit()
	if not _running:
		return
	_running = false
	for monster: int in _benched:
		monster_benched.emit(monster, Vector2.INF)
	_benched = PackedInt32Array()
	watchers_changed.emit(_benched)
	barred_changed.emit(false)
	fence_changed.emit(Vector2.ZERO, INF)


## Da ZonesEvents: i secondi sono finiti.
func on_time_over() -> void:
	if _running:
		challenge_ended.emit(false, LOST_TIME)


## Dall'orda: dov'è e quanta vita ha; è sparito perché lontano; è a terra.
func on_champion_moved(_at_now: Vector2, share: float) -> void:
	_share = share


func on_champion_left() -> void:
	_here = false


func on_champion_fell() -> void:
	_here = false
	if not _running:
		return
	levels_gifted.emit.call_deferred(_fighter, config.dare_levels)
	challenge_ended.emit(true, name_of_fighter())


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monsters = positions


func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	_levels[monster] = level


func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


## Chi entra dalla riserva si siede a guardare; se esce chi combatte, la sfida è persa.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	if not _running:
		return
	if not field.has(_fighter):
		challenge_ended.emit(false, LOST_OUT)
		return
	_seat_others()


func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	if _running and monster == _fighter:
		challenge_ended.emit(false, LOST_DOWN)


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)
	if _running:
		_seat_others()


# --- Chi --------------------------------------------------------------------------------------

## In campo, in piedi, di livello più basso (-1 = nessuno).
func weakest() -> int:
	var best: int = -1
	for monster: int in _field:
		if monster < 0 or _down.has(monster):
			continue
		if best < 0 or _levels.get(monster, 1) < _levels.get(best, 1):
			best = monster
	return best


func fighter() -> int:
	return _fighter if _running else -1


func name_of_fighter() -> String:
	return _names[_fighter] if _fighter >= 0 and _fighter < _names.size() else ""


## Quanta vita ha chi sfida questo: conta quanto picchia e a che livello è.
func life_at(monster: int) -> float:
	var blows: float = config.dare_moves
	if monster >= 0 and monster < _squad.size():
		var mine: MonsterData = _squad[monster]
		blows += config.dare_base * mine.base_damage * mine.base_attack_hits / maxf(mine.base_attack_interval, 0.1)
	return config.dare_life_seconds * blows * pow(config.dare_life_grows, _levels.get(monster, 1) - 1)


# Uno a cui chi combatte possa fare male davvero: mai uno che resiste ai suoi colpi.
func _pick(monster: int) -> EnemyData:
	var mine: MonsterData = _squad[monster] if monster >= 0 and monster < _squad.size() else null
	var kinds: Array[EnemyData] = config.guardians.filter(func(kind: EnemyData) -> bool:
		return not _squad.has(kind.monster) and (mine == null or chart == null or not chart.is_resisted(mine.primary_type, kind.types)))
	if kinds.is_empty():
		kinds = config.guardians
	return kinds[_rng.randi() % kinds.size()]


# Tutti tranne uno, sul bordo dalla parte da cui è entrato il domatore.
func _seat_others() -> void:
	var others: PackedInt32Array = PackedInt32Array()
	for monster: int in _field:
		if monster >= 0 and monster != _fighter and not _down.has(monster):
			others.append(monster)
	_benched = others
	for k: int in others.size():
		var turn: float = (BENCH_BACK + BENCH_APART * floorf(k * 0.5)) * (1.0 if k % 2 == 0 else -1.0)
		var at: Vector2 = _at + _bench_way.rotated(deg_to_rad(turn)) * config.dare_bench
		monster_benched.emit(others[k], map_shape.nearest_free(at, false) if map_shape != null else at)
	watchers_changed.emit(_benched)
