class_name SquadHopper
extends RefCounted
## Il ratto canguro (GaugeData.Fill.HOPS): di testa in testa finché ne trova una (il volo lo muove l'orda, HordeHopper), poi
## atterra e riprende fiato. Con lui Bite the Dust, By Leaps and Bounds, Tamburo, Anche sulle vostre e Mai dove pensi. È un
## pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Tamburo: quanto in fretta saltano fuori, quanto in alto, e quanto spazio lasciano dal bordo.
const FLEE_SPEED: float = 16.0
const FLEE_HEIGHT: float = 1.4
const FLEE_ROOM: float = 0.7
## Coi frutti che lo fanno attaccare più in fretta salta al più così, rispetto a oggi: il resto va nel danno.
const HOP_LEAST: float = 0.5
## Chi sta più vicino di così è quello su cui è atterrato.
const HEAD_ROOM: float = 0.4

var _squad: Squad
var _tended: Dictionary[int, bool] = {}
## Chi è per aria: dove, e quanto in alto. Chi è nel gran salto (By Leaps and Bounds): coi rimbalzi che aveva.
var _up: Dictionary[int, Vector3] = {}
var _leaping: Dictionary[int, int] = {}
## Dov'è appena partito verso, e chi non può ancora battere il piede (Tamburo).
var _toward: Vector2 = Vector2.INF
var _drum_rest: Dictionary[int, float] = {}
var _dodging: PackedInt32Array = PackedInt32Array()


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.HOPS else null


func reset(m: int = -1) -> void:
	for k: int in _tended.keys():
		if m == -1 or k == m:
			_tended.erase(k)
			_come_down(k)
			_squad.jumper_dropped.emit(k)
	for memory: Dictionary in [_leaping, _drum_rest]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)


# Non è più per aria: resta dov'è, e torna libero.
func _come_down(m: int) -> void:
	_squad.sights.rows.erase(m)
	_squad._gauges._put(m, 0.0)
	if not _up.has(m):
		return
	var at: Vector2 = Vector2(_up[m].x, _up[m].y)
	_up.erase(m)
	_squad._hold_position[m] = _squad._free_place(at, _squad._floats(m))
	_squad._offsets[m] = _squad._hold_position[m] - _squad._tamer_pos
	_squad._leap_lift[m] = 0.0


## Se m è fra una testa e l'altra (in sella no: lì rimbalza solo il colpo).
func is_up(m: int) -> bool:
	return _up.has(m)


## Se la sua fila è in corso, in aria o in sella: intanto non attacca altro.
func is_busy(m: int) -> bool:
	return _up.has(m) or _squad.sights.rows.has(m) or _leaping.has(m)


func place_of(m: int) -> Vector2:
	return Vector2(_up[m].x, _up[m].y)


func lift_of(m: int) -> float:
	return _up[m].z


func advance(sim_delta: float) -> void:
	var dodging: PackedInt32Array = PackedInt32Array()
	for m: int in _drum_rest.keys():
		_drum_rest[m] -= sim_delta
		if _drum_rest[m] <= 0.0:
			_drum_rest.erase(m)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m) or _squad._gather_left > 0.0 or _up.has(m) and m in [_squad._ridden, _squad._coming, _squad._diving]:
			if _tended.has(m):
				reset(m)
			continue
		_tended[m] = true
		_squad.jumper_tended.emit(m, _jumper(m, gauge))
		if (_up.has(m) or _leaping.has(m)) and _squad._inborn.has(m, Effect.NEVER_THERE):
			dodging.append(m)
	if dodging != _dodging:
		_dodging = dodging
		_squad.dodgers_told.emit(dodging)


func _jumper(m: int, gauge: GaugeData) -> HordeHopper.Jumper:
	var data: MonsterData = _squad.monsters[m]
	var jumper: HordeHopper.Jumper = HordeHopper.Jumper.new()
	jumper.most = roundi(_squad._gauges.usual(m))
	jumper.reach = gauge.reach * _squad._stat_multiplier(m, MonsterData.Stat.REACH)
	jumper.hop_seconds = data.base_attack_interval / maxf(_squad._stat_multiplier(m, MonsterData.Stat.ATTACK_SPEED) * _squad._haste, 0.1)
	jumper.growth = gauge.weight_damage
	if _squad._fruits.recipe(m) != null:
		jumper.fruity = true
		jumper.hop_seconds *= maxf(_squad._fruits.wait(m), HOP_LEAST)
	jumper.blow = _squad._base_attack(m, data)
	var area: float = _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	jumper.spray = gauge.radius * area
	jumper.spray_each = gauge.radius_each * area
	jumper.long_row = gauge.long_row
	jumper.strays = gauge.strays_most if gauge.strays_most > 0.0 else INF
	jumper.paused = _squad._queued_count(m) > 0
	jumper.seated = m == _squad._ridden
	if _squad._inborn.has(m, Effect.ON_YOURS_TOO):
		for mate: int in _squad.monsters.size():
			if mate != m and _squad._stands(mate) and not _squad._is_carried(mate):
				jumper.mates[mate] = [_squad._world_positions[mate], _squad._sprite_size(mate) * 0.75]
	return jumper


# --- La fila ------------------------------------------------------------------

## Testa per testa: parte verso il più vicino entro reach. Verso dove (INF = nessuno).
func leap(m: int, origin: Vector2, reach: float) -> Vector2:
	if is_busy(m):
		return Vector2.INF
	_toward = Vector2.INF
	_squad.row_wanted.emit(m, origin, reach, 0)
	return _toward


func started(m: int, toward: Vector2) -> void:
	_toward = toward
	_squad.sights.rows[m] = 0
	if m != _squad._ridden:
		_squad._cancel_sit_leap(m)
		_squad._cancel_obstacle_leap(m)
		var at: Vector2 = _squad._world_positions[m]
		_up[m] = Vector3(at.x, at.y, 0.0)


func moved(m: int, at: Vector2, lift: float) -> void:
	if _up.has(m):
		_up[m] = Vector3(at.x, at.y, lift)


func hopped(m: int, hops: int, at: Vector2, lift: float, mate: int) -> void:
	_squad._gauges._put(m, minf(hops, _squad._gauges.usual(m)))
	_squad.sights.rows[m] = hops
	SquadSights.note(_squad.sights.hops, [m, at, lift])
	if mate < 0 and _squad._fruits.recipe(m) != null:
		_stomp(m, hops, at)
	var shared: PassiveData = _squad._inborn.with(m, Effect.ON_YOURS_TOO)
	if mate >= 0 and shared != null and not _squad._is_out(mate):
		_squad._add_boost(mate, -1, MonsterData.Stat.ATTACK_SPEED, 1.0 + shared.bonus, shared.seconds, 1.0, m)


# È saltato in testa a qualcuno in at, e ha i frutti: il colpo è il loro, più forte a ogni rimbalzo. Se si
# stacca parte da lì, verso il prossimo.
func _stomp(m: int, hops: int, at: Vector2) -> void:
	var data: MonsterData = _squad.monsters[m]
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if made.beam:
		return  # l'ha mangiato mentre saltava: adesso c'è il raggio
	var before: float = minf(hops - 1, _squad._gauges.usual(m))
	var boost: float = (1.0 + gauge_of(m).weight_damage * before) * maxf(HOP_LEAST / maxf(_squad._fruits.wait(m), 0.01), 1.0)
	var next: Vector2 = _squad.horde.nearest_enemy_position(at, _squad._fruits.sight(m, data.base_attack_range), HEAD_ROOM)
	var way: Vector2 = (next - at).normalized() if next.is_finite() else Vector2.RIGHT
	var flies: bool = _squad._fruits.flies(m, made)
	_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, at if flies else at - way * HEAD_ROOM, next if flies and next.is_finite() else at, data.base_attack_radius, boost)



## Atterrato in at, con la sabbia larga radius: due secondi di fiato.
func ended(m: int, at: Vector2, radius: float) -> void:
	if _up.has(m):
		_up[m] = Vector3(at.x, at.y, 0.0)
	_come_down(m)
	if radius > 0.0:
		SquadSights.note(_squad.sights.sprays, [at, radius])
	if gauge_of(m) != null:
		_squad._attack_timer[m] = gauge_of(m).hold_seconds


# --- Le mosse -----------------------------------------------------------------

## La mossa del mostro m sta partendo da from: di solito lo fa atterrare; Bite the Dust allunga la fila, e By Leaps and
## Bounds lo porta altrove coi rimbalzi che ha.
func lend(m: int, move: TechniqueData, from: Vector2) -> void:
	if gauge_of(m) == null:
		return
	if move.restarts_row:
		_leaping[m] = floori(_squad._gauges.value(m) + 0.001)
		_up.erase(m)
		_squad.sights.rows.erase(m)
		_squad._leap_lift[m] = 0.0
		_squad.row_lifted.emit(m)
	elif move.keeps_row:
		_squad.row_stretched.emit(m, move.row_more)
	elif is_busy(m):
		_squad.row_cut.emit(m, from)


## È arrivato dove lo portava la mossa: se era il gran salto, la fila riparte da lì.
func landed(m: int) -> void:
	if not _leaping.has(m):
		return
	var kept: int = _leaping[m]
	_leaping.erase(m)
	_squad.row_wanted.emit(m, _squad._hold_position[m], gauge_of(m).reach * _squad._stat_multiplier(m, MonsterData.Stat.REACH), kept)
	if _up.has(m):
		var at: Vector2 = _squad._hold_position[m]
		_up[m] = Vector3(at.x, at.y, 0.0)
		_squad._held[m] = 1 if _squad._queued_count(m) > 0 else 0
		_squad.sights.rows[m] = kept
	else:
		_squad._gauges._put(m, 0.0)


func note_for(m: int, move: TechniqueData, held: float) -> String:
	if gauge_of(m) == null:
		return ""
	if move.restarts_row:
		return "%d rimbalzi: colpo +%d%%, e la fila riparte" % [floori(held + 0.001), roundi(move.gauge_damage_bonus * clampf(held / maxf(_squad._gauges.usual(m), 1.0), 0.0, 1.0) * 100.0)] if held >= 1.0 else "da qui comincia una fila nuova"
	if move.keeps_row and held >= 1.0:
		return "resta per aria: altre %d teste" % move.row_more
	return ""


# --- Tamburo ------------------------------------------------------------------

## Un élite prepara un colpo su quest'area: con Tamburo i mostri lì sotto saltano fuori, e aspettano che passi.
func elite_loads(shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float) -> void:
	for m: int in _squad.monsters.size():
		var drum: PassiveData = _squad._inborn.with(m, Effect.DRUMMING)
		if drum == null or not _squad._stands(m) or _drum_rest.has(m):
			continue
		var warned: bool = false
		for mate: int in _squad.monsters.size():
			if _squad._stands(mate) and _squad._held[mate] == 0 and not _squad._is_carried(mate) and mate != _squad._ridden and EliteAttacks.inside(shape, a, b, size, _squad._world_positions[mate]):
				warned = _jump_out(mate, shape, a, b, size, seconds) or warned
		if warned:
			_drum_rest[m] = drum.interval
			SquadSights.note(_squad.sights.drums, [m, _squad._world_positions[m]])


func _jump_out(m: int, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float) -> bool:
	var at: Vector2 = _squad._world_positions[m]
	for step: int in range(1, 16):
		for k: int in 16:
			var way: Vector2 = Vector2.from_angle(TAU * k / 16.0)
			var spot: Vector2 = at + way * step
			if EliteAttacks.inside(shape, a, b, size, spot):
				continue
			spot = _squad._free_place(spot + way * FLEE_ROOM, _squad._floats(m))
			if EliteAttacks.inside(shape, a, b, size, spot):
				continue
			_squad._hold_position[m] = at
			_squad._start_dash(m, spot, FLEE_SPEED, true)
			_squad._leap_from[m] = at
			_squad._leap_height[m] = FLEE_HEIGHT
			_squad._begin_arc(m, at, _squad._dash_target[m])
			_squad._stay_left[m] = maxf(seconds - at.distance_to(spot) / FLEE_SPEED, 0.05)
			return true
	return false
