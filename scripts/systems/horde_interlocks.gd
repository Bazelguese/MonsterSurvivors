class_name HordeInterlocks
extends RefCounted
## Gli incastri nell'orda (docs/DESIGN.md, "Gli incastri"): cosa succede in più quando una
## mossa del tipo giusto trova un nemico con lo stato giusto. È un pezzo dell'orda, che lo
## crea se ha interlocks_config: senza, tutto è come prima. I potenziamenti allungati dai
## corrotti battuti li fa la Squadra, la vita presa agli indeboliti il combattimento.

const State := TypeData.ElementState
const Skeleton := TechniqueData.Skeleton
## Un'area a terra tiene fermo chi è lento finché lo ripunge, con un po' di margine.
const HOLD_SECONDS: float = 0.4

var _config: InterlockConfig
var _horde: Horde
var _elements: Dictionary[State, TypeData] = {}
## Per nemico: per quanto accende chi tocca, e quanto brucia.
var _torch: PackedFloat32Array = PackedFloat32Array()
var _torch_power: PackedFloat32Array = PackedFloat32Array()
var _torches: bool = false
## Per nemico: per quanto non può uscire dall'area, quale area, e la mossa che l'ha rallentato.
var _hold: PackedFloat32Array = PackedFloat32Array()
var _zones: Array[Array] = []
var _slowed_by: Array[TechniqueData] = []
var holding: bool = false
## Per nemico: un élite confuso non sbatte di continuo.
var _bump: PackedFloat32Array = PackedFloat32Array()
var _bumps: bool = false
## Chi è caduto da sbilanciato in questo colpo.
var _fallen: PackedVector2Array = PackedVector2Array()
var _fallen_time: float = 1.0
## Cosa è scattato in questo fotogramma, e dove.
var _worked: Dictionary[State, PackedVector2Array] = {}
## Il domatore ha uno scudo addosso.
var tamer_guarded: bool = false
## La mira vuole sapere quanti hanno ogni stato: nell'area, o attorno a un punto.
var _asked: bool = false
var _asked_at: Vector2 = Vector2.ZERO
var _told: PackedInt32Array = PackedInt32Array()


func _init(horde: Horde, config: InterlockConfig, capacity: int) -> void:
	_horde = horde
	_config = config
	for element: TypeData in horde.type_chart.elements():
		_elements[element.element_state] = element
	_torch.resize(capacity)
	_torch_power.resize(capacity)
	_hold.resize(capacity)
	_zones.resize(capacity)
	_slowed_by.resize(capacity)
	_bump.resize(capacity)


## Un nemico nuovo al posto i.
func born(i: int) -> void:
	_torch[i] = 0.0
	_hold[i] = 0.0
	_bump[i] = 0.0
	_slowed_by[i] = null


## L'ultimo nemico prende il posto di uno che non c'è più.
func copied(i: int, last: int) -> void:
	_torch[i] = _torch[last]
	_torch_power[i] = _torch_power[last]
	_hold[i] = _hold[last]
	_zones[i] = _zones[last]
	_slowed_by[i] = _slowed_by[last]
	_bump[i] = _bump[last]


func _works(state: State, at: Vector2) -> void:
	if not _worked.has(state):
		_worked[state] = PackedVector2Array()
	var spots: PackedVector2Array = _worked[state]
	spots.append(at)
	_worked[state] = spots


## A fine fotogramma: cosa è scattato, e quello che chiede la mira.
func tell() -> void:
	if not _worked.is_empty():
		var worked: Dictionary[State, PackedVector2Array] = _worked
		_worked = {}
		for state: State in worked:
			_horde.interlock_worked.emit(state, worked[state])
	if _asked:
		_count_states()


static func _is(technique: TechniqueData, skeleton: Skeleton) -> bool:
	return technique != null and technique.has_skeleton(skeleton)


# I nemici vivi entro reach da center (contando quanto sono larghi).
func _around(center: Vector2, reach: float) -> PackedInt32Array:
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


# --- Bruciatura e Movimento: il fuoco si sparge ------------------------------

## Il nemico i è stato spostato dalla mossa technique; before = i suoi stati prima della mossa.
func moved(i: int, technique: TechniqueData, before: int) -> void:
	if before & Horde.STATUS_BURN == 0 or not _is(technique, Skeleton.MOVE):
		return
	_torch[i] = _config.torch_seconds
	_torch_power[i] = technique.affinity
	_torches = true


## Chi brucia ed è stato spostato accende chi tocca.
func spread(sim_delta: float) -> void:
	if _bumps:
		_bumps = false
		for i: int in _horde._count:
			if _bump[i] > 0.0:
				_bump[i] -= sim_delta
				_bumps = true
	if not _torches:
		return
	_torches = false
	var fire: TypeData = _elements.get(State.BURN)
	for i: int in _horde._count:
		if _torch[i] <= 0.0:
			continue
		_torch[i] -= sim_delta
		if _horde._hp[i] <= 0.0 or _horde._status[i] & Horde.STATUS_BURN == 0:
			_torch[i] = 0.0
			continue
		_torches = _torches or _torch[i] > 0.0
		for j: int in _around(_horde._pos[i], _horde._radius[i] + _config.torch_gap):
			if j == i or _horde._status[j] & Horde.STATUS_BURN != 0 or _horde._is_defeated_elite(j):
				continue
			var source: int = _horde._hit_source
			var by: TechniqueData = _horde._hit_technique
			_horde._hit_source = _horde._burn_source[i]
			_horde._hit_technique = _horde._burn_technique[i]
			_horde._apply_burn(j, fire.state_amount * _torch_power[i], fire.state_seconds * _horde._effect_share(j), false)
			_horde._hit_source = source
			_horde._hit_technique = by
			_works(State.BURN, _horde._pos[j])


# --- Rallentato e Campo: non riescono a uscirne ------------------------------

## Il nemico i, che non lo era, è stato rallentato dalla mossa technique.
func slowed(i: int, technique: TechniqueData) -> void:
	_slowed_by[i] = technique


## L'area [shape, a, b, size] punge il nemico i, che è lento: finché ci sta sopra ci resta. Il
## lento che gli ha messo la stessa area non conta: lo stato deve esserci prima.
func grounded(i: int, technique: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	if _horde._status[i] & Horde.STATUS_SLOW == 0 or not _is(technique, Skeleton.FIELD) or _slowed_by[i] == technique:
		return
	if not _is_over([shape, a, b, size], _horde._pos[i]):
		return
	if _hold[i] <= 0.0:
		_works(State.SLOW, _horde._pos[i])
	_hold[i] = HOLD_SECONDS
	_zones[i] = [shape, a, b, size]
	holding = true


## Il tempo di chi è trattenuto.
func hold_on(sim_delta: float) -> void:
	holding = false
	for i: int in _horde._count:
		if _hold[i] > 0.0:
			_hold[i] -= sim_delta
			if _horde._status[i] & Horde.STATUS_SLOW == 0:
				_hold[i] = 0.0
			holding = holding or _hold[i] > 0.0


## Dove finisce davvero il passo del nemico i da from a to. Un élite rallenta, non si ferma.
func kept(i: int, from: Vector2, to: Vector2) -> Vector2:
	if _hold[i] <= 0.0 or _is_over(_zones[i], to) or not _is_over(_zones[i], from):
		return to
	return from.lerp(to, 1.0 - _horde._effect_share(i))


# Vero se il punto p è dentro l'area.
static func _is_over(zone: Array, p: Vector2) -> bool:
	var a: Vector2 = zone[1]
	var b: Vector2 = zone[2]
	var size: float = zone[3]
	var shape: TechniqueData.Shape = zone[0]
	if shape == TechniqueData.Shape.LINE:
		return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= size * 0.5
	if shape == TechniqueData.Shape.CONE:
		var along: Vector2 = p - a
		return along.length() <= a.distance_to(b) and absf((b - a).angle_to(along)) <= deg_to_rad(size) * 0.5
	return p.distance_to(a) <= size


# --- Sbilanciato e Colpo: caduta a catena ------------------------------------

## Il nemico i è caduto perché era sbilanciato, sotto il colpo della mossa technique.
func fell(i: int, technique: TechniqueData) -> void:
	if _is(technique, Skeleton.STRIKE):
		_fallen.append(_horde._pos[i])
		_fallen_time = technique.affinity_time


## Il colpo è finito: chi è caduto sbilancia chi ha vicino. Non prima, se no lo stesso colpo
## li farebbe cadere tutti.
func settle() -> void:
	if _fallen.is_empty():
		return
	var spots: PackedVector2Array = _fallen
	_fallen = PackedVector2Array()
	var left: int = _config.domino_max
	var seconds: float = _elements[State.UNBALANCED].state_seconds * _fallen_time
	for spot: Vector2 in spots:
		for j: int in _around(spot, _config.domino_radius):
			if left <= 0:
				return
			if _horde._status[j] & Horde.STATUS_UNBALANCED != 0 or _horde._state[j] == Horde.STATE_DOWNED or _horde._is_defeated_elite(j):
				continue
			left -= 1
			_horde._status[j] |= Horde.STATUS_UNBALANCED
			_horde._unbalance_left[j] = seconds * _horde._effect_share(j)
			_horde._unbalance_falls[j] = 1
			_horde._write_look(j)
			_works(State.UNBALANCED, _horde._pos[j])


# --- Confuso e Difesa: sbattono e cadono -------------------------------------

## Il nemico i, confuso, è andato a sbattere contro un muro o ha colpito uno scudo.
func bumped(i: int) -> void:
	if _horde._state[i] == Horde.STATE_DOWNED or _horde._hp[i] <= 0.0 or _bump[i] > 0.0 or _horde._is_airborne(i):
		return
	_works(State.CONFUSED, _horde._pos[i])
	var source: int = _horde._hit_source
	var by: TechniqueData = _horde._hit_technique
	_horde._set_hitter(_horde._confuse_source[i], null)
	var stagger_max: int = _horde._kind_stagger_hits[_horde._type[i]]
	if stagger_max > 0:
		# Un élite non cade per così poco: una tacca di Squilibrio.
		_bump[i] = _config.elite_bump_seconds
		_bumps = true
		_horde._stagger[i] += 1
		if _horde._stagger[i] >= stagger_max:
			_horde._stagger[i] = 0
			_horde.elite_knocked_down.emit(_horde._elite_id[i], _horde._pos[i])
			_horde._lay_down(i)
	else:
		_horde._lay_down(i)
		_horde._report_knockdowns(1)
	_horde._hit_source = source
	_horde._hit_technique = by


# --- Carico e Colpo: scarica a catena ----------------------------------------

## Vero se la scarica fatta partire dalla mossa technique corre agli altri carichi.
func runs(technique: TechniqueData) -> bool:
	return _is(technique, Skeleton.STRIKE)


func chain_max() -> int:
	return _config.chain_max


## La scarica è corsa al nemico i.
func ran(i: int) -> void:
	_works(State.CHARGED, _horde._pos[i])


# --- Armatura rotta e Disturbo: stato a fondo --------------------------------

func is_deep(i: int, attack: AttackInfo) -> bool:
	return _horde._status[i] & Horde.STATUS_ARMOR_BROKEN != 0 and _is(attack.technique, Skeleton.HARM)


## Gli stati che il colpo ha appena lasciato sul nemico i durano di più.
func deepen(i: int, attack: AttackInfo) -> void:
	var share: float = _horde._effect_share(i)
	var times: float = 1.0 + (_config.deep_times - 1.0) * share
	var entered: Dictionary[int, float] = {
		Horde.STATUS_BURN: 0.0 if attack.only_grows_burn else attack.burn_seconds,
		Horde.STATUS_SLOW: attack.slow_seconds,
		Horde.STATUS_UNBALANCED: attack.unbalance_seconds * share,
		Horde.STATUS_WEAKENED: attack.weaken_seconds,
		Horde.STATUS_CONFUSED: attack.confuse_seconds * share,
		Horde.STATUS_CHARGED: attack.charge_seconds,
		Horde.STATUS_CORRUPTED: attack.corrupt_seconds,
		Horde.STATUS_TERROR: attack.terror_seconds * share,
	}
	var worked: bool = false
	for bit: int in entered:
		if entered[bit] > 0.0 and _horde._status[i] & bit != 0:
			_horde._set_state_left(i, bit, maxf(_horde._state_left(i, bit), entered[bit] * times))
			worked = true
	if worked and attack.tick_seconds <= 0.0:
		_works(State.ARMOR_BROKEN, _horde._pos[i])


# --- Indebolito e Cura -------------------------------------------------------

## Quanti indeboliti ci sono vicino a at: un élite vale una parte.
func weak_near(at: Vector2) -> float:
	var found: float = 0.0
	for i: int in _around(at, _config.drain_radius):
		if _horde._status[i] & Horde.STATUS_WEAKENED != 0 and found < _config.drain_max:
			found += _horde._effect_share(i)
			_works(State.WEAKENED, _horde._pos[i])
	return minf(found, _config.drain_max)


# --- Quello che chiede la mira -----------------------------------------------

func ask(on: bool, at: Vector2) -> void:
	_asked = on
	_asked_at = at if at.is_finite() else _horde._tamer_pos
	if not on:
		_told = PackedInt32Array()


# Per ogni stato quanti nemici ce l'hanno: nell'area mirata; per l'indebolito attorno al punto
# chiesto; confusi e corrotti in tutto lo schermo.
func _count_states() -> void:
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(State.size())
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or _horde._status[i] == 0:
			continue
		var status: int = _horde._status[i]
		var inside: bool = _horde._aim_active and _horde._inside_area(i, _horde._aim_shape, _horde._aim_a, _horde._aim_direction, _horde._aim_length, _horde._aim_size, _horde._aim_half_angle)
		for state: State in _elements:
			if status & _horde._state_bit(state) == 0:
				continue
			match state:
				State.CONFUSED, State.CORRUPTED:
					counts[state] += 1
				State.WEAKENED:
					counts[state] += int(_horde._pos[i].distance_to(_asked_at) <= _config.drain_radius + _horde._radius[i])
				_:
					counts[state] += int(inside)
	if counts != _told:
		_told = counts
		_horde.aim_states_told.emit(counts)


## Debug (Maiusc+F2): tutti gli stati ai nemici attorno al domatore, per provare gli incastri.
func give_all_states() -> void:
	var count: int = 0
	for i: int in _around(_horde._tamer_pos, _config.debug_radius):
		if _horde._state[i] != Horde.STATE_NORMAL:
			continue
		count += 1
		for bit: int in [Horde.STATUS_BURN, Horde.STATUS_SLOW, Horde.STATUS_UNBALANCED, Horde.STATUS_WEAKENED, Horde.STATUS_CONFUSED, Horde.STATUS_CHARGED, Horde.STATUS_ARMOR_BROKEN, Horde.STATUS_CORRUPTED]:
			_horde._status[i] |= bit
			_horde._set_state_left(i, bit, _config.debug_seconds)
		_horde._burn_dps[i] = maxf(_horde._burn_dps[i], 1.0)
		_horde._charge_count[i] = maxi(_horde._charge_count[i], 1)
		_horde._unbalance_falls[i] = maxi(_horde._unbalance_falls[i], 1)
		_horde._slow_factor[i] = minf(_horde._slow_factor[i], _config.debug_slow)
	print("Tutti gli stati a %d nemici per %d secondi" % [count, roundi(_config.debug_seconds)])
