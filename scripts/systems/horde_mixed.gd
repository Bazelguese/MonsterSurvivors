class_name HordeMixed
extends RefCounted
## Le mosse a due scheletri nell'orda, la parte che riguarda i nemici: il capro espiatorio
## (Scapegoat), la pozza che rimette il segno (Flash Flood), chi si ferma vicino a chi lo
## tira (Backdraft), chi resta con lo stato perché ha colpito uno scudo (Mud Pack,
## Crosswind), le cariche prese (Jump Start), e le cinque mosse il cui caso speciale fa
## succedere qualcosa. È un pezzo dell'orda: i segnali sono i suoi.

const State := TypeData.ElementState
const Shape := TechniqueData.Shape
## Una pozza tiene d'occhio chi ci sta sopra ancora per un attimo dopo l'ultimo sguardo.
const POOL_SECONDS: float = 0.3
## Battering Ram: chi viene portato via finisce poco oltre l'arrivo, e un po' in fila.
const DRAG_AHEAD: float = 0.6
const DRAG_SPREAD: float = 0.5
## Un élite colpisce da lontano: il suo colpo conta come di adesso per tanto.
const LANDED_SECONDS: float = 0.02

var _horde: Horde
## Per nemico: per quanto è il capro espiatorio, fin dove attira, chi l'ha segnato, e
## quanto restano fermi gli altri se cade.
var _bait_left: PackedFloat32Array = PackedFloat32Array()
var _bait_reach: PackedFloat32Array = PackedFloat32Array()
var _bait_source: PackedInt32Array = PackedInt32Array()
var _bait_pause: PackedFloat32Array = PackedFloat32Array()
## Per nemico: 1 se sta andando addosso a un capro espiatorio.
var lured: PackedByteArray = PackedByteArray()
## Vero se c'è almeno un capro espiatorio, e chi sono adesso.
var baits_on: bool = false
var _baits: PackedInt32Array = PackedInt32Array()
## Per nemico: la pozza in cui sta, fino a quando, che segno mette e quante volte ancora.
var _pool: PackedInt32Array = PackedInt32Array()
var _pool_until: PackedFloat32Array = PackedFloat32Array()
var _pool_mark: PackedInt32Array = PackedInt32Array()
var _pool_left: PackedInt32Array = PackedInt32Array()
## Lo stato che un mostro si è mangiato: chi -> [colpo di soli stati, secondi].
var _chewed: Dictionary[int, Array] = {}
## L'ultimo élite che ha colpito, e quando.
var _lander: int = -1
var _landed_at: float = -INF


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_bait_left.resize(capacity)
	_bait_reach.resize(capacity)
	_bait_source.resize(capacity)
	_bait_pause.resize(capacity)
	_pool.resize(capacity)
	_pool_until.resize(capacity)
	_pool_mark.resize(capacity)
	_pool_left.resize(capacity)
	lured.resize(capacity)


## Un nemico nuovo al posto i.
func born(i: int) -> void:
	_bait_left[i] = 0.0
	lured[i] = 0
	_pool[i] = 0
	_pool_until[i] = -INF


## L'ultimo nemico prende il posto di uno che non c'è più.
func copied(i: int, last: int) -> void:
	_bait_left[i] = _bait_left[last]
	_bait_reach[i] = _bait_reach[last]
	_bait_source[i] = _bait_source[last]
	_bait_pause[i] = _bait_pause[last]
	lured[i] = lured[last]
	_pool[i] = _pool[last]
	_pool_until[i] = _pool_until[last]
	_pool_mark[i] = _pool_mark[last]
	_pool_left[i] = _pool_left[last]


## I nemici vivi entro reach da center (contando quanto sono larghi).
func around(center: Vector2, reach: float) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var grid: SpatialGrid = _horde._grid
	var span: int = ceili(reach / _horde.config.grid_cell_size) + 1
	var middle: int = grid.cell_of(center)
	var col: int = middle % grid.cols
	var row: int = middle / grid.cols
	for r: int in range(maxi(row - span, 0), mini(row + span, grid.rows - 1) + 1):
		for c: int in range(maxi(col - span, 0), mini(col + span, grid.cols - 1) + 1):
			var j: int = grid.head[r * grid.cols + c]
			while j != -1:
				if j < _horde._count and _horde._hp[j] > 0.0 and _horde._pos[j].distance_to(center) <= reach + _horde._radius[j]:
					out.append(j)
				j = grid.next[j]
	return out


func advance(sim_delta: float) -> void:
	for monster: int in _chewed.keys():
		_chewed[monster][1] -= sim_delta
		if _chewed[monster][1] <= 0.0:
			_chewed.erase(monster)
			_horde.chewing_changed.emit(monster, null)


# --- Il colpo ----------------------------------------------------------------

## Il colpo attack sta per prendere il nemico i: cosa c'era prima.
func before(i: int, attack: AttackInfo) -> void:
	var twist: AttackInfo.Twist = attack.twist
	var status: int = _horde._status[i]
	if twist.technique.rolls_on > 0.0 and status & Horde.STATUS_UNBALANCED != 0 and _horde._pos[i].distance_to(_horde._m34_origin) <= attack.center_reach + _horde._radius[i]:
		twist.rolls = true
	if twist.state != null and _horde._has_element_state(i, twist.state.attack_type.element_state):
		_chewed[attack.source] = [twist.state, twist.technique.chews_seconds]
		_horde.chewing_changed.emit(attack.source, twist.state.attack_type)


## Il colpo ha preso il nemico i, che è ancora vivo e ha già gli stati nuovi.
func after(i: int, attack: AttackInfo) -> void:
	var technique: TechniqueData = attack.twist.technique
	if attack.twist.state != null:
		clear_state(i, attack.twist.state.attack_type.element_state)
	if technique.bait_seconds > 0.0:
		_set_bait(i, attack)
		if technique.bait_pair:
			var other: int = _nearest_other(i, technique.bait_radius)
			if other != -1:
				_horde._apply_attack_states(other, attack)
				_set_bait(other, attack)


## Dove va chi viene spostato: away è la direzione, in parti della spinta della mossa.
func steer(i: int, away: Vector2, attack: AttackInfo, a: Vector2, b: Vector2, direction: Vector2) -> Vector2:
	var technique: TechniqueData = attack.twist.technique
	var taken: float = maxf(_horde._kind_knockback[_horde._type[i]], 0.0001) * attack.knockback
	if technique.pull_gap > 0.0:
		var far: float = _horde._pos[i].distance_to(a)
		return away * clampf((far - technique.pull_gap - _horde._radius[i]) / taken, 0.0, 1.0)
	if technique.drags_slowed and _horde._struck_before & Horde.STATUS_SLOW != 0:
		var side: Vector2 = direction.orthogonal()
		var off: float = (_horde._pos[i] - a).dot(side) * DRAG_SPREAD
		return (b + direction * DRAG_AHEAD + side * off - _horde._pos[i]) / taken
	return away


## Eye Beam, prima del colpo: [l'ultimo nemico della fila, gli stati del primo], o vuoto.
func ferry(shape: Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> Array:
	var first: int = -1
	var last: int = -1
	var nearest: float = INF
	var farthest: float = -INF
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or not _horde._inside_area(i, shape, a, direction, length, size, half_angle):
			continue
		var along: float = (_horde._pos[i] - a).dot(direction)
		if along < nearest:
			nearest = along
			first = i
		if along > farthest:
			farthest = along
			last = i
	if first == -1 or first == last or _horde._status[first] == 0:
		return []
	return [last, _horde._eaten_states(first)]


## Un attacco base del mostro source ha preso il nemico i: ci lascia lo stato mangiato.
func leave_chewed(i: int, attack: AttackInfo) -> void:
	if attack.technique == null and attack.tick_seconds <= 0.0 and not attack.thorns and _chewed.has(attack.source):
		_horde._apply_attack_states(i, _chewed[attack.source][0])


func chews() -> bool:
	return not _chewed.is_empty()


## Toglie al nemico i lo stato di un elemento.
func clear_state(i: int, state: State) -> void:
	var bit: int = _horde._state_bit(state)
	if bit == 0 or _horde._status[i] & bit == 0:
		return
	_horde._status[i] &= ~bit
	match state:
		State.BURN:
			_horde._burn_left[i] = 0.0
		State.SLOW:
			_horde._slow_left[i] = 0.0
		State.UNBALANCED:
			_horde._unbalance_left[i] = 0.0
		State.WEAKENED:
			_horde._weaken_left[i] = 0.0
		State.CONFUSED:
			_horde._confuse_left[i] = 0.0
		State.CHARGED:
			_horde._charge_left[i] = 0.0
		State.ARMOR_BROKEN:
			_horde._armor_left[i] = 0.0
		State.CORRUPTED:
			_horde._corrupt_left[i] = 0.0
	if _horde._hp[i] > 0.0:
		_horde._write_look(i)


# --- La pozza che rimette il segno -------------------------------------------

## Il nemico i sta nella pozza del colpo attack, che mette il segno mark.
func flood(i: int, attack: AttackInfo, mark: int) -> void:
	if _pool[i] != attack.pool:
		_pool[i] = attack.pool
		_pool_left[i] = attack.pool_uses
	_pool_until[i] = _horde._anim_time + POOL_SECONDS
	_pool_mark[i] = mark
	if mark != 0 and _pool_left[i] > 0 and _horde._hp[i] > 0.0:
		_horde._mark_from(i, mark, attack)


## Una reazione sta per consumare il segno del nemico i.
func reacts(i: int) -> void:
	if _pool[i] != 0 and _pool_left[i] > 0 and _pool_until[i] >= _horde._anim_time and _horde._mark[i] == _pool_mark[i]:
		_pool_left[i] -= 1


# --- Il capro espiatorio -----------------------------------------------------

func _set_bait(i: int, attack: AttackInfo) -> void:
	if _horde._elite_id[i] >= 0:
		return
	var technique: TechniqueData = attack.twist.technique
	_bait_left[i] = technique.bait_seconds
	_bait_reach[i] = technique.bait_radius
	_bait_source[i] = attack.source
	_bait_pause[i] = technique.bait_pause
	baits_on = true


func _nearest_other(i: int, reach: float) -> int:
	var best: int = -1
	var nearest: float = INF
	for j: int in around(_horde._pos[i], reach):
		var distance: float = _horde._pos[j].distance_squared_to(_horde._pos[i])
		if j != i and _horde._elite_id[j] < 0 and distance < nearest:
			nearest = distance
			best = j
	return best


## A inizio fotogramma, prima che i caduti spariscano: il tempo passa, e chi cade lascia i
## suoi assalitori fermi a cercarlo.
func age_baits(sim_delta: float) -> void:
	for bait: int in _baits:
		if bait >= _horde._count or _bait_left[bait] <= 0.0:
			continue
		_bait_left[bait] -= sim_delta
		if _horde._hp[bait] > 0.0:
			continue
		_bait_left[bait] = 0.0
		for i: int in _horde._count:
			if lured[i] == 1 and _horde._hp[i] > 0.0 and _horde._confuse_victim[i] == bait:
				_horde._apply_statuses(i, 0.0, 0.0, _bait_pause[bait])


## Dopo che i caduti sono spariti (i posti possono essere cambiati): chi sono i capri adesso.
func list_baits() -> void:
	_baits.clear()
	var spots: PackedVector2Array = PackedVector2Array()
	for i: int in _horde._count:
		if _bait_left[i] > 0.0 and _horde._hp[i] > 0.0:
			_baits.append(i)
			spots.append(_horde._pos[i])
	baits_on = not _baits.is_empty()
	if not baits_on:
		lured.fill(0)
	_horde.baits_changed.emit(spots)


## Il capro espiatorio che il nemico i attacca (-1 = nessuno): il più vicino fra quelli
## che lo attirano. Lo segna come sua vittima.
func pick_bait(i: int, at: Vector2) -> bool:
	var best: int = -1
	var nearest: float = INF
	if _horde._elite_id[i] < 0:
		for bait: int in _baits:
			if bait == i or _horde._hp[bait] <= 0.0:
				continue
			var distance: float = at.distance_to(_horde._pos[bait])
			if distance <= _bait_reach[bait] + _horde._radius[i] and distance < nearest:
				nearest = distance
				best = bait
	lured[i] = int(best != -1)
	if best == -1:
		return false
	_horde._confuse_victim[i] = best
	_horde._confuse_target[i] = _horde._pos[best]
	_horde._confuse_source[i] = _bait_source[best]
	return true


# --- Gli scudi che rispondono, le cariche prese -------------------------------

## Un attacco dell'élite è appena arrivato.
func elite_landed(elite: int) -> void:
	_lander = elite
	_landed_at = _horde._anim_time


## Lo scudo di chi sta in at ha fermato un colpo: chi l'ha dato prende gli stati di attack,
## e con lui chi è entro radius. of_tamer: lo portava il domatore.
func answer(at: Vector2, radius: float, attack: AttackInfo, of_tamer: bool) -> void:
	var hit: Dictionary[int, bool] = {}
	for i: int in around(at, radius) if radius > 0.0 else PackedInt32Array():
		hit[i] = true
	if of_tamer:
		for i: int in _horde._count:
			if _horde._anim_time - _horde._struck_tamer_at[i] <= LANDED_SECONDS:
				hit[i] = true
	if _horde._anim_time - _landed_at <= LANDED_SECONDS:
		var elite: int = _horde._elite_index(_lander)
		if elite != -1:
			hit[elite] = true
	_horde._set_hitter(attack.source, attack.technique)
	for i: int in hit:
		if _horde._hp[i] > 0.0 and not _horde._is_defeated_elite(i) and not _horde._had_once(i, attack):
			_horde._apply_attack_states(i, attack)
			if attack.knockback > 0.0 and _horde._pin_left[i] <= 0.0:
				_horde._push_away(i, (_horde._pos[i] - at).normalized(), attack, false)
	_horde._report_goal_counts(attack.source, 0)


## Le cariche dei nemici carichi più vicini ad at, al massimo most: tornano normali.
func take_charges(at: Vector2, radius: float, most: int) -> PackedVector2Array:
	var found: Array[Vector2] = []
	for i: int in around(at, radius):
		if _horde._status[i] & Horde.STATUS_CHARGED != 0 and not _horde._is_defeated_elite(i):
			found.append(Vector2(_horde._pos[i].distance_to(at), i))
	found.sort()
	var spots: PackedVector2Array = PackedVector2Array()
	for k: int in mini(found.size(), most):
		clear_state(int(found[k].y), State.CHARGED)
		spots.append(_horde._pos[int(found[k].y)])
	return spots
