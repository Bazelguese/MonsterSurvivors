class_name SquadStones
extends RefCounted
## Il casuario (GaugeData.Fill.STONES): tira fuori i sassi, ci va accanto e li calcia. Dove sono e chi prendono
## lo sa l'orda (HordeStones). Con lui Assist. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto vicino al sasso deve stare per calciarlo, e fin dove arriva il calcio senza sasso.
const FOOT: float = 1.5
const LEG: float = 2.1
## Dove spunta un sasso nuovo, accanto a lui.
const BESIDE: float = 0.8
## Ogni quanto ridice all'orda com'è il suo calcio.
const TEACH_EVERY: float = 0.5

var _squad: Squad
## Quanto manca al prossimo sasso.
var _next: Dictionary[int, float] = {}
var _teach_in: float = 0.0
var _taught: Dictionary[int, bool] = {}
## I sassi fermi di ognuno.
var _resting: Dictionary[int, PackedVector2Array] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.STONES else null


func reset(m: int = -1) -> void:
	for k: int in _taught.keys():
		if m == -1 or k == m:
			_taught.erase(k)
			_squad.stones_left.emit(k)
	for memory: Dictionary in [_next, _resting]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)


func advance(sim_delta: float) -> void:
	_teach_in -= sim_delta
	var teaches: bool = _teach_in <= 0.0
	if teaches:
		_teach_in = TEACH_EVERY
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if teaches or not _taught.has(m):
			_taught[m] = true
			_squad.kick_taught.emit(m, _kick(m, gauge), road_of(m))
		if not _squad._stands(m) or sim_delta <= 0.0:
			continue
		_next[m] = _next.get(m, 0.6) - sim_delta
		if _next[m] <= 0.0 and m != _squad._ridden:
			_next[m] = gauge.seconds_each
			_squad.stone_dug.emit(m, _squad._world_positions[m] + Vector2.from_angle(randf() * TAU) * BESIDE, _most(m))


func _most(m: int) -> int:
	return roundi(_squad._gauges.usual(m))


## Quanta strada fa un sasso calciato.
func road_of(m: int) -> float:
	return gauge_of(m).reach * _squad._stat_multiplier(m, MonsterData.Stat.REACH)


# Il colpo di un sasso: quello del suo attacco base, senza la spinta.
func _kick(m: int, gauge: GaugeData) -> AttackInfo:
	var blow: AttackInfo = _squad._base_attack(m, _squad.monsters[m])
	blow.knockback = 0.0
	blow.stone_radius = gauge.radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	return blow


func told(marks: Array[Array]) -> void:
	_resting.clear()
	for mark: Array in marks:
		if mark[4]:
			continue
		if not _resting.has(mark[5]):
			_resting[mark[5]] = PackedVector2Array()
		_resting[mark[5]].append(mark[0])


func counted(m: int, count: int, _still: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges._put(m, count)


## Il sasso fermo più vicino ad at fra quelli del mostro m, entro reach (INF = nessuno).
func nearest(m: int, at: Vector2, reach: float = INF) -> Vector2:
	var best: Vector2 = Vector2.INF
	for spot: Vector2 in _resting.get(m, PackedVector2Array()):
		if spot.distance_to(at) <= reach and (not best.is_finite() or spot.distance_to(at) < best.distance_to(at)):
			best = spot
	return best


## KICKABOUT: dove va il mostro m (INF = da nessuna parte): al sasso più vicino, se no dai nemici.
func goal_of(m: int, data: MonsterData) -> Vector2:
	var spot: Vector2 = nearest(m, _squad._world_positions[m])
	if spot.is_finite():
		var offset: Vector2 = spot - _squad._tamer_pos
		if _squad._clamp_to_field(offset, data.radius).distance_to(offset) < FOOT:
			return spot
	return _squad._densest_group


## Pedata: il sasso vicino verso il gruppo più fitto; se non ce n'è, un calcio a chi ha davanti. Verso dove
## (INF = non è il momento).
func kick(m: int, data: MonsterData, origin: Vector2, reach: float, area: float) -> Vector2:
	var spot: Vector2 = nearest(m, origin, FOOT)
	if spot.is_finite():
		var crowd: Vector2 = _squad._densest_group
		if not crowd.is_finite() or crowd.distance_to(origin) > reach:
			crowd = _squad.horde.nearest_enemy_position(origin, reach)
		if crowd.is_finite() and _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, crowd, data.base_attack_radius * area, 1.0, 1.0, Callable(), true):
			# Coi frutti il sasso è il colpo che vola, anche senza una strada: quello a terra resta per le mosse.
			return crowd
		if crowd.is_finite():
			_squad.stone_kicked.emit(m, origin, FOOT, crowd, road_of(m), _kick(m, gauge_of(m)))
			return crowd
	var foe: Vector2 = _squad._fruits.aim(m, data, origin, LEG)
	if foe.is_finite() and not _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, foe, data.base_attack_radius * area):
		# Una linea corta fino a lui: così la spinta va in avanti.
		var blow: AttackInfo = _squad._base_attack(m, data)
		blow.single_target = true
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.LINE, origin, foe if foe.distance_to(origin) > 0.05 else origin + Vector2.RIGHT * 0.1, data.base_attack_radius * area, blow)
	return foe


# --- Le mosse -----------------------------------------------------------------

## La mossa move del mostro owner parte da a a b: il solco lascia i sassi, e quelli accanto a un compagno
## vanno con la sua (Assist).
func launched(owner: int, move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	if move.digs_stones > 0:
		for k: int in move.digs_stones:
			_squad.stone_dug.emit(owner, a.lerp(b, (k + 1.0) / move.digs_stones), maxi(_most(owner), move.digs_stones))
	for m: int in _squad.monsters.size():
		var passive: PassiveData = _passer(m, owner, move)
		if passive == null:
			continue
		var spot: Vector2 = nearest(m, origin, passive.radius)
		var toward: Vector2 = a if move.shape == TechniqueData.Shape.CIRCLE else b
		if move.shape == TechniqueData.Shape.NO_AIM or toward.distance_to(origin) < 0.1:
			toward = _squad._densest_group
		if not spot.is_finite() or not toward.is_finite():
			continue
		var blow: AttackInfo = _kick(m, gauge_of(m))
		blow.attack_type = move.type
		_squad.stone_kicked.emit(m, spot, 0.2, toward, maxf(road_of(m), spot.distance_to(toward) + 1.0), blow)


func _passer(m: int, owner: int, move: TechniqueData) -> PassiveData:
	return _squad._inborn.with(m, Effect.ASSIST) if m != owner and gauge_of(m) != null and move.hurts() else null


func note_for(owner: int, move: TechniqueData, from: Vector2) -> String:
	if move.effect == TechniqueData.Effect.STONES and gauge_of(owner) != null:
		var many: int = floori(_squad._gauges.value(owner) + 0.001)
		return "%d sass%s in campo" % [many, "o" if many == 1 else "i"]
	for m: int in _squad.monsters.size():
		var passive: PassiveData = _passer(m, owner, move)
		if passive != null and nearest(m, from, passive.radius).is_finite():
			return "assist: parte anche il sasso accanto"
	return ""
