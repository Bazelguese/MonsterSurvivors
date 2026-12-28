class_name HordeFruits
extends RefCounted
## Quello che i colpi dei frutti fanno ai nemici, oltre al danno e agli stati degli elementi: li
## fermano (non troppo spesso), li fanno volare addosso agli altri, saltano sui vicini, passano il danno
## che avanza, restano attaccati (semi e bocche). È un pezzo dell'orda: i segnali sono i suoi.

## Chi vola urta chi gli arriva così vicino, oltre ai due corpi.
const CRASH_REACH: float = 0.1


## Un nemico spinto via che ferisce chi urta.
class Fly:
	var row: int = -1
	var attack: AttackInfo
	var hit: Dictionary[int, bool] = {}


## Un seme o una bocca addosso a un nemico.
class Cling:
	var kind: int = FruitTouch.SEED
	var row: int = -1
	var age: float = 0.0
	var volley: RefCounted
	## La bocca: il morso, quanti ne restano, quanta vita torna e al più quanta al secondo.
	var bite: AttackInfo
	var bites_left: int = 0
	var leech_share: float = 0.0
	var leech_most: float = 0.0
	var source: int = -1


var _horde: Horde
## Letta quando nasce, non prima: il file dei frutti ha bisogno degli stessi script dell'orda.
var _config: FruitConfig = load("res://data/config/fruits.tres")
## Per nemico: quando un frutto l'ha fermato e l'ha spinto l'ultima volta, e quante volte l'ha fermato.
var _held_at: PackedFloat32Array = PackedFloat32Array()
var _shoved_at: PackedFloat32Array = PackedFloat32Array()
var _times_held: PackedInt32Array = PackedInt32Array()
var _flies: Array[Fly] = []
var _clings: Array[Cling] = []
var _told: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_held_at.resize(capacity)
	_shoved_at.resize(capacity)
	_times_held.resize(capacity)


## Un nemico nuovo al posto i.
func born(i: int) -> void:
	_held_at[i] = -INF
	_shoved_at[i] = -INF
	_times_held[i] = 0


## L'ultimo nemico prende il posto di uno che non c'è più.
func copied(i: int, last: int) -> void:
	_held_at[i] = _held_at[last]
	_shoved_at[i] = _shoved_at[last]
	_times_held[i] = _times_held[last]
	for fly: Fly in _flies:
		fly.row = i if fly.row == last else fly.row
	for cling: Cling in _clings:
		cling.row = i if cling.row == last else cling.row


## Il nemico i sta per essere tolto: il seme che portava si apre lì.
func gone(i: int) -> void:
	if not _flies.is_empty():
		_flies = _flies.filter(func(fly: Fly) -> bool: return fly.row != i)
	for k: int in range(_clings.size() - 1, -1, -1):
		if _clings[k].row == i:
			var cling: Cling = _clings[k]
			_clings.remove_at(k)
			if cling.kind == FruitTouch.SEED:
				_horde.seed_bloomed.emit(cling.volley, _horde._pos[i], _horde._uid[i])


## Il mostro non c'è più: quello che teneva addosso ai nemici cade.
func drop(monster: int) -> void:
	_clings = _clings.filter(func(cling: Cling) -> bool: return cling.source != monster)


## Il colpo di un frutto ha preso il nemico i, che è ancora vivo.
func touched(i: int, attack: AttackInfo) -> void:
	if not attack.grips.is_empty() and may_hold(i):
		_hold(i, attack.grips[_times_held[i] % attack.grips.size()])
	var trace: AttackInfo.Trace = attack.trace
	if trace != null and trace.shove > 0.0:
		var away: Vector2 = _horde._pos[i] - _horde._m34_origin
		_shove(i, away.normalized() if trace.outward and away.length_squared() > 0.0001 else Vector2.from_angle(trace.heading), attack)
	if trace == null or trace.quiet or (not trace.seeds and trace.bite_share <= 0.0):
		return
	if trace.seeds and _find(i, FruitTouch.SEED, attack.source) == null:
		_stick(FruitTouch.SEED, i, attack)
	if trace.bites_left > 0 and _find(i, FruitTouch.MOUTH, attack.source) == null:
		var mouth: Cling = _stick(FruitTouch.MOUTH, i, attack)
		if mouth != null:
			trace.bites_left -= 1
			mouth.bite = FruitShots.nth(attack.with_damage(attack.damage * trace.bite_share), 1, 1.0 if attack.elite_multiplier < 1.0 else _config.copy_elite_share)
			mouth.bite.trace = AttackInfo.Trace.new()
			mouth.bite.trace.runs = false
			mouth.bites_left = _config.bites
			mouth.leech_share = trace.leech_share
			mouth.leech_most = trace.leech_most


## Il colpo di un frutto ha fatto cadere il nemico i: il danno che avanza passa oltre, il seme si apre.
func felled(i: int, attack: AttackInfo) -> void:
	var trace: AttackInfo.Trace = attack.trace
	if trace.spills > 0:
		_spill(i, attack)
	if trace.seeds and not trace.quiet and trace.volley != null and _find(i, FruitTouch.SEED, attack.source) == null:
		_horde.seed_bloomed.emit(trace.volley, _horde._pos[i], _horde._uid[i])


# Il primo passaggio può essere più forte; poi va avanti quello che resta.
func _spill(i: int, attack: AttackInfo) -> void:
	var over: float = -_horde._hp[i] * attack.trace.spill_share
	var from: Vector2 = _horde._pos[i]
	var seen: Dictionary[int, bool] = {i: true}
	for n: int in attack.trace.spills:
		var next: int = _nearest(from, _config.spill_range, seen)
		if next == -1 or over <= 0.0:
			return
		seen[next] = true
		_horde.damage_spilled.emit(from, _horde._pos[next], attack)
		_horde._apply_damage(next, over * (_config.copy_elite_share if _horde._elite_id[next] >= 0 else 1.0), 0, false, 1.0, false)
		if _horde._hp[next] > 0.0:
			return
		over = -_horde._hp[next]
		from = _horde._pos[next]


# Il nemico vivo più vicino a from che non è in seen; -1 = nessuno.
func _nearest(from: Vector2, reach: float, seen: Dictionary[int, bool]) -> int:
	var best: int = -1
	var best_sq: float = INF
	for j: int in _horde._mixed.around(from, reach):
		var far: float = _horde._pos[j].distance_squared_to(from)
		if far < best_sq and not seen.has(j):
			best = j
			best_sq = far
	return best


## Da ogni punto un fulmine su count vicini che attack non ha ancora preso.
func bolt(from: PackedVector2Array, count: int, attack: AttackInfo) -> void:
	var links: PackedVector2Array = PackedVector2Array()
	for place: Vector2 in from:
		var seen: Dictionary[int, bool] = {}
		var near: Array[Vector2] = []
		for j: int in _horde._mixed.around(place, _config.bolt_range):
			if not attack.trace.touched.has(_horde._uid[j]):
				near.append(Vector2(_horde._pos[j].distance_squared_to(place), j))
		near.sort()
		for one: Vector2 in near.slice(0, count):
			var j: int = int(one.y)
			if _horde._hp[j] <= 0.0:
				continue
			attack.trace.touched[_horde._uid[j]] = true
			links.append(place)
			links.append(_horde._pos[j])
			_horde._land_shot(j, place, attack)
	if not links.is_empty():
		_horde.chain_struck.emit(links, attack.trace.tint if attack.trace.tint != null else attack.attack_type)


func _find(i: int, kind: int, source: int) -> Cling:
	for cling: Cling in _clings:
		if cling.row == i and cling.kind == kind and cling.source == source:
			return cling
	return null


func _stick(kind: int, i: int, attack: AttackInfo) -> Cling:
	if _clings.size() >= _config.clings_most or attack.trace.volley == null:
		return null
	var cling: Cling = Cling.new()
	cling.kind = kind
	cling.row = i
	cling.source = attack.source
	cling.volley = attack.trace.volley
	_clings.append(cling)
	return cling


func clings() -> Array[Cling]:
	return _clings


## Un passo di gioco: chi vola urta, i semi maturano, le bocche mordono.
func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	_crash()
	if _clings.is_empty() and not _told:
		return
	var ripe: Array[Cling] = []
	for cling: Cling in _clings.duplicate():
		cling.age += sim_delta
		if _horde._hp[cling.row] <= 0.0:
			if cling.kind == FruitTouch.SEED:
				ripe.append(cling)
			_clings.erase(cling)
		elif cling.kind == FruitTouch.SEED and cling.age >= _config.seed_seconds:
			ripe.append(cling)
			_clings.erase(cling)
		elif cling.kind == FruitTouch.MOUTH and cling.age >= (_config.bites - cling.bites_left + 1) * _config.bite_seconds:
			_bite(cling)
			if cling.bites_left <= 0:
				_clings.erase(cling)
	for cling: Cling in ripe:
		_horde.seed_bloomed.emit(cling.volley, _horde._pos[cling.row], _horde._uid[cling.row])
	_tell()


func _bite(cling: Cling) -> void:
	cling.bites_left -= 1
	var i: int = cling.row
	var before: float = _horde._hp[i]
	_horde._land_shot(i, _horde._pos[i], cling.bite)
	var drawn: float = before - maxf(_horde._hp[i], 0.0)
	if drawn > 0.0 and cling.source >= 0:
		_horde.fruit_drained.emit(cling.source, drawn * cling.leech_share, cling.leech_most)


func _tell() -> void:
	_told = not _clings.is_empty()
	var kinds: PackedByteArray = PackedByteArray()
	var places: PackedVector2Array = PackedVector2Array()
	var ages: PackedFloat32Array = PackedFloat32Array()
	var volleys: Array[RefCounted] = []
	for cling: Cling in _clings:
		kinds.append(cling.kind)
		places.append(_horde._pos[cling.row])
		ages.append(cling.age)
		volleys.append(cling.volley)
	_horde.clinging_changed.emit(kinds, places, ages, volleys)


# Chi sta volando ferisce chi tocca, una volta a testa.
func _crash() -> void:
	for k: int in range(_flies.size() - 1, -1, -1):
		var fly: Fly = _flies[k]
		if _horde._knock[fly.row] == Vector2.ZERO or _horde._hp[fly.row] <= 0.0:
			_flies.remove_at(k)
			continue
		for j: int in _horde._mixed.around(_horde._pos[fly.row], _horde._radius[fly.row] + CRASH_REACH):
			if j == fly.row or fly.hit.has(_horde._uid[j]):
				continue
			fly.hit[_horde._uid[j]] = true
			_horde._land_shot(j, _horde._pos[fly.row], fly.attack)


## Falso nei secondi dopo l'ultima volta che un frutto l'ha fermato.
func may_hold(i: int) -> bool:
	return _horde._anim_time - _held_at[i] >= _config.hold_rest


func _hold(i: int, grip: AttackInfo) -> void:
	_held_at[i] = _horde._anim_time
	_times_held[i] += 1
	_horde._apply_attack_states(i, grip)
	if grip.pin_seconds > 0.0:
		_horde._pin_left[i] = maxf(_horde._pin_left[i], grip.pin_seconds * _horde._effect_share(i))
		_horde._knock[i] = Vector2.ZERO


func _shove(i: int, way: Vector2, attack: AttackInfo) -> void:
	if _horde._pin_left[i] > 0.0 or _horde._anim_time - _shoved_at[i] < _config.shove_rest:
		return
	_shoved_at[i] = _horde._anim_time
	_horde._knock[i] = way * attack.trace.shove * _horde._knock_taken(i)
	if attack.trace.shove_share > 0.0 and _flies.size() < _config.clings_most:
		var fly: Fly = Fly.new()
		fly.row = i
		fly.attack = FruitShots.nth(attack.with_damage(attack.damage * attack.trace.shove_share), 1, 1.0 if attack.elite_multiplier < 1.0 else _config.copy_elite_share)
		fly.attack.trace = AttackInfo.Trace.new()
		fly.attack.trace.runs = false
		_flies.append(fly)
