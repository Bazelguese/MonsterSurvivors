class_name HordePrey
extends RefCounted
## Le prede del pipistrello: i nemici che si porta via negli artigli. È un pezzo dell'orda. Un
## nemico afferrato esce dagli elenchi (nessuno lo colpisce, lo mira o lo sposta) e sta in un posto
## messo da parte in fondo, con la sua vita e i suoi stati fermi; quando cade rientra. Un élite
## (solo già steso, con Preda grossa) resta invece fra gli altri, a terra, e si sposta con lui.
## Chi e quando lo decide la Squadra (SquadHunt); qui le richieste si eseguono all'inizio del
## fotogramma dopo, prima che l'orda si muova.

## Al massimo tanti nemici tenuti o in volo insieme.
const MOST: int = 6
## Quanto lontano dal punto dove l'ha visto può essersi spostato chi viene afferrato.
const GRAB_REACH: float = 1.6
## Quanto vale un élite, e quanto poco lo si tiene.
const BIG_WEIGHT: int = 3
const BIG_SHARE: float = 0.5
## Una preda lasciata andare: quanto lontano cade, in quanto, e quanto si alza.
const THROW_REACH: float = 7.0
const THROW_SECONDS: float = 0.55
const THROW_HEIGHT: float = 1.6
## Chi è più basso di così non vola ancora: le prede le trascina.
const SMALL: float = 1.2

class Held:
	var slot: int = -1
	## Un élite resta fra gli altri: il suo numero (-1 = non lo è).
	var elite: int = -1
	var owner: int = -1
	var left: float = 0.0
	## In volo: da dove, verso dove, da quanto.
	var flying: bool = false
	var from: Vector2
	var to: Vector2
	var time: float = 0.0
	var at: Vector2

var _horde: Horde
var _held: Array[Held] = []
## Le richieste da eseguire al prossimo fotogramma.
var _asked: Array[Callable] = []
## Dove sono gli artigli di ognuno, e quanto è grande.
var _claws: PackedVector2Array = PackedVector2Array()
var _sizes: PackedFloat32Array = PackedFloat32Array()
var _told: Dictionary[int, int] = {}


func _init(horde: Horde) -> void:
	_horde = horde


func is_empty() -> bool:
	return _held.is_empty() and _asked.is_empty()


## Quante prede ha owner: un élite ne vale tre.
func count_of(owner: int) -> int:
	var count: int = 0
	for held: Held in _held:
		if held.owner == owner and not held.flying:
			count += BIG_WEIGHT if held.elite >= 0 else 1
	return count


## I posti in fondo agli array dove stanno le prede (un élite resta fra gli altri): li chiede chi
## cambia qualcosa a tutta una banda (ZonesHorde).
func slots() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for held: Held in _held:
		if held.elite < 0:
			out.append(held.slot)
	return out


# --- Cosa chiede la Squadra ----------------------------------------------------

## Il nemico che monster può afferrare, il più vicino a near entro reach (INF = nessuno). Con big
## vale anche un élite a terra, e viene prima degli altri.
func seen(near: Vector2, reach: float, big: bool) -> Vector2:
	var i: int = _find(near, reach, big)
	return _horde._pos[i] if i >= 0 else Vector2.INF


func _find(near: Vector2, reach: float, big: bool) -> int:
	var best: int = -1
	var best_far: float = INF
	for i: int in _horde._count:
		var far: float = _horde._pos[i].distance_to(near)
		if far > reach or not _can_take(i, big):
			continue
		if _horde._elite_id[i] >= 0:
			far -= reach
		if far < best_far:
			best_far = far
			best = i
	return best


func _can_take(i: int, big: bool) -> bool:
	if _horde._hp[i] <= 0.0 or _horde._defeat_left[i] > 0.0 or _horde._purifying[i] == 1:
		return false
	if _horde._elite_id[i] >= 0:
		return big and _horde._state[i] == Horde.STATE_DOWNED and not _held.any(func(held: Held) -> bool: return held.elite == _horde._elite_id[i])
	return not _horde._m33a_holds(i) and not _horde._m33a_held_in_place(i) and _horde._freeze_left[i] <= 0.0


## Il mostro è piombato in at: prende chi c'è, e lo tiene per seconds.
func grab(monster: int, at: Vector2, seconds: float, big: bool) -> void:
	_asked.append(_grab.bind(monster, at, seconds, big))


## Lascia cadere tutto attorno ad at, e ognuno prende il colpo blow. Con spoiled gli stati che
## hanno addosso passano a chi è entro reach.
func drop(monster: int, at: Vector2, reach: float, blow: AttackInfo, spoiled: bool) -> void:
	_asked.append(_drop.bind(monster, at, reach, blow, spoiled))


## Lascia andare tutto dov'è, senza colpo (il mostro è a terra, esce, o la partita è finita).
func let_go(monster: int) -> void:
	_asked.append(_let_go.bind(monster))


## Le divora: ognuna ridà focus.
func devour(monster: int, technique: TechniqueData) -> void:
	_asked.append(_devour.bind(monster, technique))


func carried(positions: PackedVector2Array, sizes: PackedFloat32Array) -> void:
	_claws = positions
	_sizes = sizes


# --- Un fotogramma ---------------------------------------------------------------

## Prima che l'orda si muova: le richieste, e chi sta cadendo.
func advance(sim_delta: float) -> void:
	if is_empty():
		return
	var asked: Array[Callable] = _asked
	_asked = []
	for each: Callable in asked:
		each.call()
	var k: int = 0
	while k < _held.size():
		var held: Held = _held[k]
		if held.elite >= 0 and _index_of(held.elite) < 0:
			_held.remove_at(k)
			continue
		if held.flying:
			held.time += sim_delta
			held.at = held.from.lerp(held.to, clampf(held.time / THROW_SECONDS, 0.0, 1.0))
			if held.time >= THROW_SECONDS:
				_held.remove_at(k)
				var i: int = _back(held, held.to)
				if i >= 0:
					_fell(i, held.owner)
				continue
		else:
			held.at = _claw_of(held, k)
			held.left -= sim_delta
			if held.left <= 0.0:
				_throw(held)
		if held.elite >= 0:
			var i: int = _index_of(held.elite)
			_horde._pos[i] = held.at
			_horde._knock[i] = Vector2.ZERO
			_horde._down_left[i] = maxf(_horde._down_left[i], 0.1)
		k += 1
	_tell()


func _tell() -> void:
	var counts: Dictionary[int, int] = {}
	for held: Held in _held:
		if not held.flying:
			counts[held.owner] = count_of(held.owner)
	for owner: int in _told.keys():
		if not counts.has(owner):
			_told.erase(owner)
			_horde.prey_changed.emit(owner, 0)
	for owner: int in counts:
		if _told.get(owner, 0) != counts[owner]:
			_told[owner] = counts[owner]
			_horde.prey_changed.emit(owner, counts[owner])


# Dove pende la preda: sotto di lui, un po' davanti, una accanto all'altra.
func _claw_of(held: Held, k: int) -> Vector2:
	if held.owner >= _claws.size():
		return held.at
	var place: int = 0
	for j: int in k:
		place += int(_held[j].owner == held.owner and not _held[j].flying)
	var wide: float = _sizes[held.owner] if held.owner < _sizes.size() else 1.0
	var right := Vector2(_horde._quad_basis.x.x, _horde._quad_basis.x.z)
	var front := Vector2(-right.y, right.x)
	if wide < SMALL:
		# È più piccolo di quello che porta: se lo trascina accanto, un filo dietro.
		return _claws[held.owner] + right * 0.62 - front * 0.05
	return _claws[held.owner] + right * [0.0, -0.36, 0.36, 0.18][place % 4] * wide + front * 0.06


## Dopo che l'orda è disegnata: le prede prendono i posti dopo l'ultimo. Risponde quanti disegni
## in più ci sono.
func draw() -> int:
	var extra: int = 0
	for held: Held in _held:
		var lift: float = _lift(held)
		if held.elite >= 0:
			var big: int = _index_of(held.elite)
			if big >= 0:
				_horde._write_lying(big, held.at, 1.0, lift / maxf(_horde._kind_draw_half[_horde._type[big]] * 2.0, 0.1))
			continue
		var i: int = held.slot
		_horde._state[i] = Horde.STATE_NORMAL
		_horde._rise_left[i] = 0.0
		_horde._write_look(i)
		var high: float = _horde._kind_draw_half[_horde._type[i]] * _horde._grown(i) + lift
		var b: int = i * Horde.STRIDE
		_horde._buffer[b + 3] = held.at.x + _horde._quad_basis.y.x * high
		_horde._buffer[b + 7] = _horde._quad_basis.y.y * high
		_horde._buffer[b + 11] = held.at.y + _horde._quad_basis.y.z * high
		if _horde._kind_is_sprite[_horde._type[i]] == 1:
			_horde._buffer[b + 16] = float(_horde._facing_right[i] != _horde._kind_faces_right[_horde._type[i]])
			_horde._buffer[b + 18] = Horde.MOVE_BLEND_MAX
		var to: int = (_horde._count + extra) * Horde.STRIDE
		for k: int in Horde.STRIDE:
			_horde._buffer[to + k] = _horde._buffer[b + k]
		extra += 1
	return extra


## A che altezza è un élite che il pipistrello si porta via (-1 = non lo porta nessuno).
func lift_of(elite: int) -> float:
	for held: Held in _held:
		if held.elite == elite:
			return _lift(held)
	return -1.0


func _lift(held: Held) -> float:
	if held.flying:
		var done: float = clampf(held.time / THROW_SECONDS, 0.0, 1.0)
		return sin(PI * done) * THROW_HEIGHT + (1.0 - done) * 0.35
	var wide: float = _sizes[held.owner] if held.owner < _sizes.size() else 1.0
	return 0.0 if wide < SMALL else 0.16 * wide


## Dove pendono le prede e quanto sono in alto, per le prove.
func shown() -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for held: Held in _held:
		out.append(held.at)
	return out


# --- Prendere e lasciare -----------------------------------------------------------

func _grab(monster: int, at: Vector2, seconds: float, big: bool) -> void:
	var i: int = _find(at, GRAB_REACH, big)
	if i < 0:
		return
	var held: Held = Held.new()
	held.owner = monster
	held.at = _horde._pos[i]
	held.left = seconds
	if _horde._elite_id[i] >= 0:
		held.elite = _horde._elite_id[i]
		held.left *= BIG_SHARE
		_held.append(held)
		return
	held.slot = _free_slot()
	if held.slot < 0:
		return
	_horde._copy_enemy(held.slot, i)
	_horde._count -= 1
	if i != _horde._count:
		_horde._copy_enemy(i, _horde._count)
	_held.append(held)


func _free_slot() -> int:
	for k: int in MOST:
		var slot: int = _horde.config.capacity + k
		if not _held.any(func(held: Held) -> bool: return held.slot == slot):
			return slot
	return -1


func _index_of(elite: int) -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] == elite:
			return i if _horde._hp[i] > 0.0 else -1
	return -1


# Rientra in at. Risponde il suo numero (-1 = non c'è posto, o non c'è più).
func _back(held: Held, at: Vector2) -> int:
	if held.elite >= 0:
		var big: int = _index_of(held.elite)
		if big >= 0:
			_horde._pos[big] = _horde._kept_free(at, _horde._radius[big], false)
		return big
	if _horde._count >= _horde.config.capacity:
		return -1
	var i: int = _horde._count
	_horde._count += 1
	_horde._copy_enemy(i, held.slot)
	_horde._pos[i] = _horde._kept_free(at, _horde._radius[i], _horde._floats(i))
	_horde._knock[i] = Vector2.ZERO
	_horde._vel[i] = Vector2.ZERO
	_horde._state[i] = Horde.STATE_NORMAL
	_horde._write_look(i)
	return i


# Caduto da lassù: resta steso, come chi ricade dalla Corrente ascensionale.
func _fell(i: int, owner: int) -> void:
	if _horde._elite_id[i] < 0:
		_horde._lift_source[i] = owner
		_horde._land(i)


# Se ne libera: vola via dal domatore, e cade steso.
func _throw(held: Held) -> void:
	held.flying = true
	held.time = 0.0
	held.from = held.at
	var away: Vector2 = held.at - _horde._tamer_pos
	away = away.normalized() if away.length() > 0.1 else Vector2.RIGHT
	held.to = _horde._kept_free(held.at + away * THROW_REACH, 0.5, false)


func _taken_by(monster: int) -> Array[Held]:
	var out: Array[Held] = _held.filter(func(held: Held) -> bool: return held.owner == monster and not held.flying)
	for held: Held in out:
		_held.erase(held)
	return out


func _drop(monster: int, at: Vector2, reach: float, blow: AttackInfo, spoiled: bool) -> void:
	var taken: Array[Held] = _taken_by(monster)
	var fallen: PackedInt32Array = PackedInt32Array()
	for k: int in taken.size():
		var spot: Vector2 = at + Vector2.from_angle(TAU * k / taken.size() + 0.6) * reach * (0.0 if taken.size() == 1 else 0.45)
		var i: int = _back(taken[k], spot)
		if i < 0:
			continue
		if spoiled:
			_spill(i, at, reach, blow)
		fallen.append(i)
	_horde._set_hitter(blow.source, blow.technique)
	var bit: int = _horde._type_bit.get(blow.attack_type, 0)
	for i: int in fallen:
		_horde._strike(i, blow, bit, true)
		if _horde._hp[i] > 0.0:
			_horde._apply_attack_states(i, blow)
			_fell(i, monster)
			_horde._write_look(i)


# Merce avariata: quello che la preda ha addosso passa, tale e quale, a chi ci sta sotto.
func _spill(i: int, at: Vector2, reach: float, blow: AttackInfo) -> void:
	if _horde._states_on(i) == 0:
		return
	var whole: AttackInfo = blow.with_damage(0.0)
	whole.passes_states = 1.0
	whole.affinity = 1.0
	var states: AttackInfo = _horde._copied_states(i, whole)
	_horde._set_hitter(blow.source, blow.technique)
	for j: int in _horde._count:
		if j != i and _horde._hp[j] > 0.0 and _horde._pos[j].distance_to(at) <= reach + _horde._radius[j]:
			_horde._apply_attack_states(j, states)
			_horde._write_look(j)


func _let_go(monster: int) -> void:
	for held: Held in _taken_by(monster):
		_back(held, held.at)


func _devour(monster: int, technique: TechniqueData) -> void:
	var weight: int = 0
	_horde._set_hitter(monster, technique)
	for held: Held in _taken_by(monster):
		if held.elite >= 0:
			# Troppo grosso per mangiarlo: lo sputa, ma vale lo stesso.
			weight += BIG_WEIGHT
			_back(held, held.at)
			continue
		var i: int = _back(held, held.at)
		if i < 0:
			continue
		weight += 1
		_horde._hp[i] = 0.0
		_horde._count_kill(i)
	if weight > 0:
		_horde.focus_returned.emit(technique.prey_focus * weight)
