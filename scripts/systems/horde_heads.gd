class_name HordeHeads
extends RefCounted
## La testa finta del diavolo spinoso (GaugeData.Fill.DECOY): i morsi che prende al posto del domatore, e le
## spine per chi morde. Con lei Thorn in the Side, il fiore di Heads or Tails, la testa lasciata lì, i cactus e
## Beve con la pelle. È un pezzo dell'orda: i segnali sono i suoi.

## Quanto vicino si morde una testa a terra, e quanto spesso.
const TOUCH: float = 0.35
const BITE_EVERY: float = 1.0
const BITERS_MOST: int = 4
const WEAK_SECONDS: float = 3.0

class Head:
	var at: Vector2
	var radius: float = 0.0
	var bites: int = 0
	var worth: int = 3
	var sting: float = 0.0
	var affinity: float = 1.0

# Una cosa piantata a terra che attira: la testa lasciata lì (kind 0) o un cactus (1).
class Plant:
	var kind: int = 0
	var owner: int = -1
	var at: Vector2
	var left: float = 0.0
	var total: float = 1.0
	var bites: int = 0
	var sting: float = 0.0
	var again: float = 0.0
	var affinity: float = 1.0

class Thorn:
	var owner: int = -1
	var left: float = 0.0
	var damage: float = 0.0
	var reach: float = 0.0
	var affinity: float = 1.0
	var move: TechniqueData

var _horde: Horde
var heads: Dictionary[int, Head] = {}
var plants: Array[Plant] = []
var thorns: Dictionary[int, Thorn] = {}
var drinkers: Dictionary[int, PassiveData] = {}
var pollen: Dictionary[int, PassiveData] = {}
## Chi ha morso la testa di chi: numero del nemico -> mostro.
var _biters: Dictionary[int, int] = {}
var on: bool = false
var _pricks: Array[Vector2i] = []
var _attackers: PackedInt32Array = PackedInt32Array()
var _taken: Dictionary[int, int] = {}
var _drink_in: float = 0.0
var _seen: bool = false
var _nature: TypeData = load("res://data/types/nature.tres")
var _water: TypeData = load("res://data/types/water.tres")


func _init(horde: Horde) -> void:
	_horde = horde


## Il diavolo m è in at, e la sua testa finta può prendere ancora bites morsi.
func offer(m: int, at: Vector2, radius: float, bites: int, sting: float, affinity: float) -> void:
	if not heads.has(m):
		heads[m] = Head.new()
	var head: Head = heads[m]
	head.at = at
	head.radius = radius
	head.bites = bites
	head.sting = sting
	head.affinity = affinity
	on = true


func forget(m: int) -> void:
	heads.erase(m)


## Il nemico i sta per mordere il domatore: vero se morde una testa finta. Dentro il giro dell'orda.
func takes(i: int) -> bool:
	for m: int in heads:
		var head: Head = heads[m]
		if head.bites > 0 and head.at.distance_to(_horde._tamer_pos) <= head.radius:
			head.bites -= 1
			_taken[m] = _taken.get(m, 0) + 1
			_pricks.append(Vector2i(_horde._uid[i], m))
			return true
	return false


## Il nemico i ha picchiato contro la testa finta di m.
func stung(i: int, m: int) -> void:
	_pricks.append(Vector2i(_horde._uid[i], m))
	on = true


## Il nemico i ha appena attaccato qualcuno: con una spina nel fianco si fa male da solo.
func attacked(i: int) -> void:
	if thorns.has(_horde._uid[i]):
		_attackers.append(_horde._uid[i])


func _index(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


# --- Dopo il giro -------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if not on:
		return
	var bitten: Array[Vector2i] = _pricks
	_pricks = []
	for pair: Vector2i in bitten:
		var i: int = _index(pair.x)
		_biters[pair.x] = pair.y
		if i >= 0 and heads.has(pair.y):
			_prick(i, pair.y, heads[pair.y].sting, heads[pair.y].affinity)
	for m: int in _taken:
		_horde._notes.count(&"HEAD_BITES", m, _taken[m])
		_horde.head_bitten.emit(m, _taken[m])
	_taken.clear()
	var sore: PackedInt32Array = _attackers
	_attackers = PackedInt32Array()
	for uid: int in sore:
		var i: int = _index(uid)
		if i >= 0 and thorns.has(uid):
			_prick(i, thorns[uid].owner, thorns[uid].damage, thorns[uid].affinity, thorns[uid].move)
	if sim_delta > 0.0:
		_wear(sim_delta)
		_drink(sim_delta)
	_tell()


func _prick(i: int, m: int, damage: float, affinity: float, move: TechniqueData = null) -> void:
	var sting: AttackInfo = AttackInfo.new(damage, _nature, false)
	sting.source = m
	sting.leaves_mark = false
	sting.affinity = affinity
	sting.weaken_fraction = _nature.state_amount
	sting.weaken_seconds = WEAK_SECONDS
	_horde.pricked.emit(_horde._pos[i], _horde._radius[i])
	_horde._thorn_strike(i, sting)
	if move != null:
		_horde._notes.count(&"THORNS_FELT", m)


func _wear(sim_delta: float) -> void:
	for uid: int in thorns.keys():
		thorns[uid].left -= sim_delta
		if thorns[uid].left <= 0.0:
			thorns.erase(uid)
	for k: int in range(plants.size() - 1, -1, -1):
		var plant: Plant = plants[k]
		plant.left -= sim_delta
		plant.again -= sim_delta
		if plant.again <= 0.0:
			plant.again += BITE_EVERY
			_bite_plant(plant)
		if plant.left <= 0.0 or plant.kind == 0 and plant.bites <= 0:
			plants.remove_at(k)
			_horde._wiles.bait_gone_at(HordeWiles.Bait.PLANT, plant.at)


# Chi tocca una testa lasciata lì, o un cactus, lo morde e si punge.
func _bite_plant(plant: Plant) -> void:
	var many: int = 0
	for i: int in _horde._mixed.around(plant.at, _horde.tamer_data.radius + TOUCH):
		if _horde._state[i] == Horde.STATE_DOWNED or _horde._is_airborne(i) or many >= BITERS_MOST:
			continue
		many += 1
		_biters[_horde._uid[i]] = plant.owner
		if plant.kind == 0:
			plant.bites -= 1
			_horde._notes.count(&"HEAD_BITES", plant.owner)
		_prick(i, plant.owner, plant.sting, plant.affinity)
		if plant.kind == 0 and plant.bites <= 0:
			return


# --- Le cose che lascia ---------------------------------------------------------

## Te la lascio qui: la testa resta in at coi morsi che ha.
func leave(m: int, at: Vector2, bites: int, passive: PassiveData) -> void:
	if bites > 0 and heads.has(m):
		_plant(0, m, at, passive.seconds, passive.radius, bites, heads[m].sting, heads[m].affinity)


func _plant(kind: int, m: int, at: Vector2, seconds: float, radius: float, bites: int, sting: float, affinity: float) -> void:
	var fresh: Plant = Plant.new()
	fresh.kind = kind
	fresh.owner = m
	fresh.at = _horde._kept_free(at, 0.4, false)
	fresh.left = seconds
	fresh.total = seconds
	fresh.bites = bites
	fresh.sting = sting
	fresh.affinity = affinity
	fresh.again = BITE_EVERY * 0.5
	plants.append(fresh)
	on = true
	_horde._wiles.bait(HordeWiles.Bait.PLANT, m, fresh.at, radius, seconds)


## Heads or Tails: il fiore si apre in at, e per seconds i nemici entro radius ci vanno.
func open_flower(m: int, at: Vector2, radius: float, seconds: float) -> void:
	_horde._wiles.bait(HordeWiles.Bait.PLANT, m, at, radius, seconds)


## Il nemico i cade: la spina passa al più grosso vicino, e chi aveva morso la testa lascia un cactus.
func died(i: int) -> void:
	var uid: int = _horde._uid[i]
	if thorns.has(uid):
		var thorn: Thorn = thorns[uid]
		thorns.erase(uid)
		_moving.append([_horde._pos[i], thorn])
	if _biters.has(uid):
		var m: int = _biters[uid]
		_biters.erase(uid)
		if pollen.has(m) and plants.filter(func(plant: Plant) -> bool: return plant.kind == 1 and plant.owner == m).size() < pollen[m].count:
			_sprouting.append([_horde._pos[i], m])


# Le spine di chi è appena caduto, e i cactus che stanno per spuntare: fuori dal colpo.
var _moving: Array[Array] = []
var _sprouting: Array[Array] = []


func settle() -> void:
	if not _moving.is_empty():
		var moving: Array[Array] = _moving
		_moving = []
		for one: Array in moving:
			var thorn: Thorn = one[1]
			var heir: int = _horde._crowd.biggest(one[0], thorn.reach)
			if heir >= 0 and thorn.left > 0.0 and not thorns.has(_horde._uid[heir]):
				thorns[_horde._uid[heir]] = thorn
	if not _sprouting.is_empty():
		var sprouting: Array[Array] = _sprouting
		_sprouting = []
		for one: Array in sprouting:
			var m: int = one[1]
			if pollen.has(m) and heads.has(m) and plants.filter(func(plant: Plant) -> bool: return plant.kind == 1 and plant.owner == m).size() < pollen[m].count:
				_plant(1, m, one[0], pollen[m].seconds, pollen[m].radius, 0, heads[m].sting * pollen[m].bonus, heads[m].affinity)


## Il colpo attack, che pianta una spina, ha preso il nemico i, che è vivo.
func struck(i: int, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	var fresh: Thorn = Thorn.new()
	fresh.owner = attack.source
	fresh.left = move.thorn_seconds
	fresh.damage = move.thorn_damage
	fresh.reach = move.thorn_reach
	fresh.affinity = attack.affinity
	fresh.move = move
	thorns[_horde._uid[i]] = fresh
	on = true


## L'élite id ha appena colpito: anche lui sente la spina.
func elite_landed(i: int) -> void:
	attacked(i)


# Beve con la pelle: il segno d'Acqua di chi è vicino sparisce, e ricresce un morso.
func _drink(sim_delta: float) -> void:
	if drinkers.is_empty():
		return
	_drink_in -= sim_delta
	if _drink_in > 0.0:
		return
	_drink_in = drinkers.values()[0].interval
	var wet: int = _horde._type_index.get(_water, 0)
	for m: int in drinkers:
		if not heads.has(m):
			continue
		for i: int in _horde._mixed.around(heads[m].at, drinkers[m].radius):
			if _horde._mark[i] == wet and _horde._elite_id[i] < 0:
				_horde._mark[i] = 0
				_horde._write_look(i)
				_horde.head_watered.emit(m, drinkers[m].count)
				break


func _tell() -> void:
	var stuck: Array[Array] = []
	for uid: int in thorns:
		var i: int = _index(uid)
		if i >= 0:
			stuck.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0])
	var standing: Array[Array] = []
	for plant: Plant in plants:
		standing.append([plant.at, clampf(plant.left / plant.total, 0.0, 1.0), plant.kind])
	if _seen or not stuck.is_empty() or not standing.is_empty():
		_horde.heads_told.emit(stuck, standing)
	_seen = not stuck.is_empty() or not standing.is_empty()
	on = _seen or not heads.is_empty() or not _moving.is_empty() or not _sprouting.is_empty()


## Quante cose sono, per chi conta le cose della squadra sul campo: i cactus, e la testa lasciata lì.
func things() -> int:
	return plants.size()


func clear() -> void:
	heads.clear()
	plants.clear()
	thorns.clear()
	_biters.clear()
	_moving.clear()
	_sprouting.clear()
	on = true
