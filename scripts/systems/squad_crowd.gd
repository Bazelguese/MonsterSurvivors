class_name SquadCrowd
extends RefCounted
## Chi vive in mezzo alla folla: il pelo dello scoiattolo (GaugeData.Fill.BRUSH), che si carica
## sfiorando i nemici, e il collare del clamidosauro (Fill.FRILL), che si apre quando ne ha troppi
## attorno e lo pianta dov'è. Quanti ce ne sono lo dice l'orda (HordeCrowd), chiesto col segnale
## crowd_sensed. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Col collare aperto, se il domatore si allontana di più lo chiude e gli corre dietro.
const FAR: float = 18.0
## Corona Dash: a che parte del raggio dell'anello corre.
const LAP_SHARE: float = 0.84

class Frill:
	## Per quanto è ancora aperto, e per quanto non si può riaprire.
	var open_left: float = 0.0
	var rest_left: float = 0.0
	## Dove si è piantato, e da che parte soffia (zero = verso il più vicino).
	var planted: Vector2
	var way: Vector2 = Vector2.ZERO
	var facing_time: float = 0.0
	## Il giro di corsa attorno al domatore.
	var lap_left: float = 0.0
	var lap_radius: float = 0.0
	var angle: float = 0.0

var _squad: Squad
var _frills: Dictionary[int, Frill] = {}
## L'ultima risposta dell'orda: sfiorati, attorno, davanti.
var _felt: Vector3i = Vector3i.ZERO
## Grilletto facile: quanto manca perché l'attacco base possa far reagire ancora.
var _trigger: Dictionary[int, float] = {}
## L'ultima scintilla coi frutti che può ancora fare reazione.
var _sparks: Dictionary[int, AttackInfo] = {}


func _init(squad: Squad) -> void:
	_squad = squad


## m = -1: tutti (squadra nuova).
func reset(m: int = -1) -> void:
	if m == -1:
		_frills.clear()
		_trigger.clear()
		_sparks.clear()
		_felt = Vector3i.ZERO
		return
	_frills.erase(m)
	_trigger.erase(m)
	_sparks.erase(m)


func felt(brushed: int, around: int, ahead: int) -> void:
	_felt = Vector3i(brushed, around, ahead)


func _frill(m: int) -> Frill:
	var gauge: GaugeData = _squad._gauges.of(m)
	if gauge == null or gauge.fill != GaugeData.Fill.FRILL:
		return null
	if not _frills.has(m):
		_frills[m] = Frill.new()
	return _frills[m]


func is_open(m: int) -> bool:
	return _frills.has(m) and _frills[m].open_left > 0.0


## Il collare tiene fermo il mostro m, o lo fa correre attorno al domatore.
func holds(m: int) -> bool:
	return _frills.has(m) and (_frills[m].lap_left > 0.0 or _frills[m].open_left > 0.0)


func offset_of(m: int, sim_delta: float) -> Vector2:
	var frill: Frill = _frills[m]
	if frill.lap_left > 0.0:
		frill.angle += _squad._move_speed(m) / maxf(frill.lap_radius, 0.5) * sim_delta
		var goal: Vector2 = Vector2.from_angle(frill.angle) * frill.lap_radius
		return _squad._offsets[m].move_toward(goal, _squad._move_speed(m) * sim_delta * 2.5)
	return frill.planted - _squad._tamer_pos


## Lo apre per seconds, verso way (zero = verso il più vicino).
func open(m: int, seconds: float, way: Vector2 = Vector2.ZERO) -> void:
	var frill: Frill = _frill(m)
	if frill == null:
		return
	frill.open_left = maxf(seconds, frill.open_left)
	frill.way = way.normalized() if way.length_squared() > 0.0001 else Vector2.ZERO
	frill.planted = _squad._world_positions[m]
	frill.lap_left = 0.0
	_squad._gauges._put(m, _squad._gauges.usual(m))


func _close(m: int, frill: Frill) -> void:
	frill.open_left = 0.0
	frill.rest_left = _squad._gauges.of(m).seconds_each
	_squad._gauges._put(m, 0.0)


## La mossa move del mostro m è partita verso la direzione way.
func launched(m: int, move: TechniqueData, way: Vector2) -> void:
	if move.opens_seconds > 0.0:
		open(m, move.opens_seconds, way)
	if move.laps_tamer and _frill(m) != null and m != _squad._ridden:
		var frill: Frill = _frill(m)
		frill.lap_left = move.duration
		frill.lap_radius = move.radius * LAP_SHARE
		frill.angle = _squad._offsets[m].angle()


func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for m: int in _trigger.keys():
		_trigger[m] -= sim_delta
	for m: int in _sparks.keys():
		# Coi frutti la scintilla può arrivare dopo: la ricarica di Grilletto facile parte da lì.
		if _sparks[m].reacted:
			_trigger[m] = _squad._inborn.with(m, Effect.EASY_TRIGGER).interval if _squad._inborn.with(m, Effect.EASY_TRIGGER) != null else 0.0
			_sparks.erase(m)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = _squad._gauges.of(m)
		if gauge == null or gauge.fill != GaugeData.Fill.BRUSH and gauge.fill != GaugeData.Fill.FRILL:
			continue
		if _squad._is_out(m) or _squad._is_down(m) or _squad._arriving[m] == 1:
			if is_open(m):
				_close(m, _frills[m])
			continue
		if gauge.fill == GaugeData.Fill.BRUSH:
			_squad.crowd_sensed.emit(m, _squad._world_positions[m], _squad.monsters[m].radius + gauge.radius, gauge.seconds_each, 0.0, Vector2.ZERO)
			# Mentre plana li conta la mossa: qui si ricorda solo chi è già stato toccato.
			if _felt.x > 0 and not (_squad._dashing[m] == 1 and _squad._leap_height[m] > 0.0):
				_squad._gauges.rise(m, _felt.x)
		else:
			_advance_frill(m, gauge, sim_delta)


func _advance_frill(m: int, gauge: GaugeData, sim_delta: float) -> void:
	var frill: Frill = _frill(m)
	frill.lap_left = maxf(frill.lap_left - sim_delta, 0.0)
	_squad.crowd_sensed.emit(m, _squad._world_positions[m], 0.0, 0.0, gauge.radius, frill.way if frill.open_left > 0.0 else Vector2.ZERO)
	if frill.open_left <= 0.0:
		frill.rest_left = maxf(frill.rest_left - sim_delta, 0.0)
		if frill.rest_left <= 0.0 and frill.lap_left <= 0.0 and _felt.y >= gauge.crowd and _squad._held[m] == 0:
			open(m, gauge.hold_seconds)
		return
	frill.open_left -= sim_delta
	if _squad._held[m] == 1:
		frill.planted = _squad._hold_position[m]
	if _felt.z >= gauge.facing_count:
		frill.facing_time += sim_delta
		if frill.facing_time >= 1.0:
			frill.facing_time -= 1.0
			_squad.deed_done.emit(&"FRILL_SECONDS", 1, m)
	# Corona Dash l'ha chiuso spendendolo, o il domatore è lontano.
	if frill.open_left <= 0.0 or _squad._gauges.value(m) < 0.5 or frill.planted.distance_to(_squad._tamer_pos) > FAR:
		_close(m, frill)


## Il Soffio del mostro m: quanto è più largo il cono, e il colpo che spinge se il collare è aperto.
func wider(m: int) -> float:
	return _squad._gauges.of(m).open_wider if is_open(m) else 1.0


func blow(m: int, attack: AttackInfo) -> void:
	if not is_open(m):
		return
	attack.knockback = _squad._gauges.of(m).open_push
	var carrier: PassiveData = _squad._inborn.with(m, Effect.CARRIES_AROUND)
	if carrier != null:
		attack.carries_states = carrier.multiplier


## Da che parte soffia (zero = verso il più vicino).
func way_of(m: int) -> Vector2:
	return _frills[m].way if is_open(m) else Vector2.ZERO


# --- La Scintilla dello scoiattolo --------------------------------------------

## Parte da origin sul nemico più vicino, e col pelo pieno salta sugli altri. Risponde dove (INF = nessuno).
func spark(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var near: Vector2 = _squad._fruits.aim(m, data, origin, reach) if _squad._fruits.recipe(m) != null else _squad.horde.nearest_enemy_position(origin, reach)
	if not near.is_finite() or _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, near, data.base_attack_radius):
		return near
	var attack: AttackInfo = _squad._base_attack(m, data)
	attack.single_target = true
	if _squad._gauges.is_full(m):
		attack.chain_jumps = data.base_attack_bounces
		attack.chain_range = reach
	var easy: PassiveData = _squad._inborn.with(m, Effect.EASY_TRIGGER)
	if easy != null and _trigger.get(m, 0.0) <= 0.0:
		attack.can_react = true
		attack.chain_reacts = true
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, near, near, data.base_attack_radius, attack)
	if attack.reacted:
		_trigger[m] = easy.interval
	return near


## La scintilla coi frutti: quella vera salta a pelo pieno (se vola ci pensa la sua scheda) e con
## Grilletto facile può fare reazione.
func charge(m: int, attack: AttackInfo, flies: bool) -> void:
	if _squad._gauges.is_full(m) and not flies:
		attack.chain_jumps = _squad.monsters[m].base_attack_bounces
		attack.chain_range = _squad.monsters[m].base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)
	if _squad._inborn.with(m, Effect.EASY_TRIGGER) != null and _trigger.get(m, 0.0) <= 0.0:
		attack.can_react = true
		attack.chain_reacts = true
		_sparks[m] = attack
