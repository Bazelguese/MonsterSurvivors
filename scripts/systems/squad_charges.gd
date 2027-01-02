class_name SquadCharges
extends RefCounted
## Gli attacchi base che spostano il mostro (la Zuccata del montone), la carica che parte da sola
## a riserva piena (GaugeData.outburst) e chi fa da muro in persona (Hardheaded). È un pezzo della
## Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto dura l'andata di una zuccata, e il ritorno, in secondi di gioco.
const OUT_SECONDS: float = 0.16
const BACK_SECONDS: float = 0.34
## Si ferma un po' prima del nemico.
const SHORT_OF: float = 0.7
## Una picchiata arriva quasi sopra.
const SWOOP_SHORT: float = 0.3
## Fermo dov'è (in coda, in sella, a fare a botte) colpisce chi è entro tanto.
const CLOSE_REACH: float = 1.9
## Che parte dell'attesa fra due attacchi può durare una zuccata svelta.
const HURRY_ROOM: float = 0.9
## Le strade dei frutti con cui non corre.
const STAYING: Array[FruitData.Road] = [FruitData.Road.ORBIT, FruitData.Road.GUARD, FruitData.Road.HIDE]

# Una zuccata: verso dove, da quanto, se ha già colpito.
class Butt:
	var target: Vector2
	var time: float = 0.0
	var landed: bool = false
	## Chi vuole colpire, se il colpo arriva più in là del corpo (coi frutti).
	var foe: Vector2 = Vector2.INF
	## Quanto è più svelta: chi attacca di continuo non fa in tempo a tornare con calma.
	var hurry: float = 1.0
	## Va a prendere una preda, non a colpire (pipistrello).
	var grabs: bool = false
	var short_of: float = SHORT_OF
	## Quello che fa quando arriva, se non è una zuccata (la stoccata, la picchiata).
	var strikes: Callable = Callable()

var _squad: Squad
var _butts: Dictionary[int, Butt] = {}
## Dove starebbe il mostro senza la zuccata.
var _places: Dictionary[int, Vector2] = {}
## Chi sbuffa: quanti secondi mancano. Chi sta correndo da solo, col colpo che darà.
var _fuming: Dictionary[int, float] = {}
var _raging: Dictionary[int, AttackInfo] = {}
## Chi fa da muro: dove, e per quanto ancora.
var _walls: Dictionary[int, Vector3] = {}
## Una tira l'altra: [slot, colpi che restano, dove ha già colpito].
var _chains: Dictionary[int, Array] = {}
## Sta partendo una testata dopo la prima.
var passing: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


## Il mostro m non è più quello, o è fuori gioco: niente resta a metà.
func reset(m: int) -> void:
	_butts.erase(m)
	_places.erase(m)
	_raging.erase(m)
	_chains.erase(m)
	_squad._hunt.reset(m)
	drop_wall(m)
	_calm(m)


# --- La zuccata ----------------------------------------------------------------

## Rimette il mostro m dov'è il suo posto, prima che il comportamento lo muova.
func rest(m: int) -> void:
	if _places.has(m):
		_squad._world_positions[m] = _places[m]
		_places.erase(m)


## Dove si vede il mostro m, il cui posto è place.
func shown(m: int, place: Vector2, sim_delta: float) -> Vector2:
	var butt: Butt = _butts.get(m)
	if butt == null:
		return place
	if _squad._held[m] == 1:
		_butts.erase(m)
		return place
	butt.time += sim_delta * butt.hurry
	var reach: Vector2 = butt.target - place
	var tip: Vector2 = _squad._run_end(m, place, place + reach.normalized() * maxf(reach.length() - butt.short_of, 0.0))
	if butt.time >= OUT_SECONDS and not butt.landed:
		butt.landed = true
		if butt.strikes.is_valid():
			if _squad._fruits.recipe(m) != null:
				_squad._world_positions[m] = tip  # i colpi dei frutti partono da dove arriva
			butt.strikes.call()
		elif butt.grabs:
			_squad._hunt.pounced(m, butt.target)
		else:
			_strike(m, butt.target if not butt.foe.is_finite() else butt.foe, tip)
	var out: float = butt.time / OUT_SECONDS if butt.time < OUT_SECONDS else 1.0 - (butt.time - OUT_SECONDS) / BACK_SECONDS
	if out <= 0.0:
		_butts.erase(m)
		return place
	_places[m] = place
	return place.lerp(tip, 1.0 - (1.0 - out) * (1.0 - out))


func is_butting(m: int) -> bool:
	return _butts.has(m)


## Va e torna da at senza colpire, per prendere chi c'è (pipistrello).
func swoop(m: int, at: Vector2) -> void:
	var fresh: Butt = Butt.new()
	fresh.target = at
	fresh.grabs = true
	fresh.short_of = SWOOP_SHORT
	_butts[m] = fresh


## Resta dov'è: in coda, in sella, o a fare da muro.
func stays_put(m: int) -> bool:
	return _squad._held[m] == 1 or m == _squad._ridden or _walls.has(m)


## Il mostro m va e torna da at, e quando arriva fa strikes; chi resta dov'è lo fa subito. Falso = adesso non può.
func lunge(m: int, at: Vector2, strikes: Callable, short_of: float = SHORT_OF) -> bool:
	if stays_put(m):
		strikes.call()
		return true
	if _butts.has(m) or _squad._obstacle_leap[m] == 1:
		return false
	var fresh: Butt = Butt.new()
	fresh.target = at
	fresh.strikes = strikes
	fresh.short_of = short_of
	if _squad._fruits.recipe(m) != null:
		# Il corpo non va più in là di oggi: il resto lo fa il colpo.
		var data: MonsterData = _squad.monsters[m]
		var from: Vector2 = _squad._tamer_pos if data.base_attack_kind == MonsterData.BaseAttack.STOOP else _squad._world_positions[m]
		fresh.target = from + (at - from).limit_length(data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH))
		fresh.hurry = maxf((OUT_SECONDS + BACK_SECONDS) / (_squad._fruits.between(m) * HURRY_ROOM), 1.0)
	_butts[m] = fresh
	return true


## L'attacco base BUTT o SWOOP del mostro m che sta in origin: verso dove va (INF = non c'è nessuno).
## Coi frutti corre lo stesso, e il colpo parte quando arriva.
func butt(m: int, data: MonsterData, origin: Vector2) -> Vector2:
	var reach: float = data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)
	var dives: bool = data.base_attack_kind == MonsterData.BaseAttack.SWOOP
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if _squad._held[m] == 1 or m == _squad._ridden or _walls.has(m):
		var close: Vector2 = _squad._streak.target(m, data, origin, CLOSE_REACH) if data.base_attack_kind == MonsterData.BaseAttack.HEADER else _squad._fruits.aim(m, data, origin, CLOSE_REACH)
		if close.is_finite():
			_strike(m, close, origin)
		return close
	if _butts.has(m) or _squad._obstacle_leap[m] == 1:
		return Vector2.INF
	var from: Vector2 = origin if dives else _squad._tamer_pos
	var duels: bool = data.base_attack_kind == MonsterData.BaseAttack.HEADER
	var target: Vector2 = _squad._streak.target(m, data, origin, reach) if duels else _squad._fruits.aim(m, data, from, reach)
	if not target.is_finite():
		return Vector2.INF
	if made != null and stays_home(made):
		_strike(m, target, origin)
		return target
	if made != null and _squad._hunt.is_waiting(m):
		return Vector2.INF  # prima la preda: attaccando di continuo non ci andrebbe mai
	var fresh: Butt = Butt.new()
	fresh.target = target
	if made != null:
		fresh.foe = target
		# Il corpo non va più in là di oggi: il resto lo fa il colpo.
		fresh.target = from + (target - from).limit_length(reach)
		fresh.hurry = maxf((OUT_SECONDS + BACK_SECONDS) / (_squad._fruits.between(m) * HURRY_ROOM), 1.0)
	if dives:
		fresh.short_of = SWOOP_SHORT
	_butts[m] = fresh
	return target


# Coi colpi che cadono dal cielo, o che gli girano attorno, o che partono da un altro posto, correre
# non serve.
func stays_home(made: FruitRecipe) -> bool:
	return made.sky or made.roads.any(func(step: ShotRoad.Step) -> bool: return step.kind in STAYING)


# Colpisce attorno ad at; from è dove si trova lui, da dove partono i colpi dei frutti.
func _strike(m: int, at: Vector2, from: Vector2) -> void:
	var data: MonsterData = _squad.monsters[m]
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if made != null and made.beam:
		return  # l'ha mangiato mentre correva: adesso c'è il raggio
	var radius: float = data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	# Quello che era lì può essersi spostato: colpisce chi c'è adesso.
	var duels: bool = data.base_attack_kind == MonsterData.BaseAttack.HEADER
	if duels and _squad._streak.rival_of(m).is_finite() and _squad._streak.rival_of(m).distance_to(at) <= radius + SHORT_OF * 2.0:
		at = _squad._streak.rival_of(m)
	var near: Vector2 = _squad.horde.nearest_enemy_position(at, radius + SHORT_OF)
	var misses: bool = not near.is_finite()
	if misses:
		if made == null or not _squad._fruits.flies(m, made):
			return
		near = at  # un colpo che vola parte lo stesso, nel verso in cui correva
	if made != null:
		_squad._world_positions[m] = from  # il fantasma resta qui, non al suo posto di riposo
	if not _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, from, near, radius):
		var blow: AttackInfo = _squad._base_attack(m, data)
		blow.single_target = duels
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, near, near, radius, blow)
	if not misses:
		counted(m)


## Il mostro m ha dato una zuccata: la rabbia sale. Coi frutti che lo fanno attaccare di continuo
## ognuna vale meno, così non si arrabbia più in fretta.
func counted(m: int) -> void:
	var gauge: GaugeData = _squad.monsters[m].gauge
	if gauge != null and gauge.fill == GaugeData.Fill.BUTTS and gauge.hits_each > 0.0:
		_squad._gauges.rise(m, minf(_squad._fruits.wait(m), 1.0) / gauge.hits_each)


# --- Il muro in persona --------------------------------------------------------

## Il mostro m va a piantarsi nel punto at per tanti secondi.
func stand_wall(m: int, at: Vector2, seconds: float) -> void:
	_walls[m] = Vector3(at.x, at.y, seconds)
	_calm(m)


func is_wall(m: int) -> bool:
	return _walls.has(m)


## Il muro del mostro m finisce prima del tempo (lui è altrove).
func drop_wall(m: int) -> void:
	if _walls.erase(m):
		_squad.wall_left.emit(m)


## Tiene il mostro m al suo posto di muro: lo scostamento dal domatore.
func wall_offset(m: int, sim_delta: float) -> Vector2:
	var wall: Vector3 = _walls[m]
	var place := Vector2(wall.x, wall.y) - _squad._tamer_pos
	return _squad._offsets[m].move_toward(place, maxf(_squad._move_speed(m), 12.0) * sim_delta)


## Contro il muro del mostro source sono andati a sbattere count nemici.
func bumped(source: int, count: int) -> void:
	var gauge: GaugeData = _squad._gauges.of(source)
	if gauge != null and gauge.bumps_each > 0.0:
		_squad._gauges.rise(source, count / gauge.bumps_each)


# --- Quando parte da solo ------------------------------------------------------

func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for m: int in _walls.keys():
		_walls[m].z -= sim_delta
		if _walls[m].z <= 0.0 or _squad._is_out(m) or _squad._is_down(m) or _squad._dashing[m] == 1:
			drop_wall(m)
	for m: int in _squad.monsters.size():
		if m == _squad._ridden or _squad._is_out(m) or _squad._gather_left > 0.0:
			# Lì sta dove lo portano.
			_butts.erase(m)
			_places.erase(m)
		var gauge: GaugeData = _squad._gauges.of(m)
		if gauge == null or gauge.outburst == null:
			continue
		if not _squad._gauges.is_full(m) or not _is_free(m):
			_calm(m)
			continue
		if not _fuming.has(m):
			_fuming[m] = gauge.outburst_wait
			_squad.fuming_changed.emit(m, gauge.outburst_text)
		_fuming[m] -= sim_delta
		if _fuming[m] <= 0.0:
			_burst_out(m, gauge)


# Niente lo tiene: non è in sella, in coda, a fare da muro, né in riserva o a terra.
func _is_free(m: int) -> bool:
	return not _walls.has(m) and _squad._held[m] == 0 and m != _squad._ridden and m != _squad._coming and not _squad._is_out(m) and not _squad._is_down(m) \
			and _squad._arriving[m] == 0 and _squad._gather_left <= 0.0 and _squad._obstacle_leap[m] == 0 and not _squad._run_over


## Lo stesso, per gli altri pezzi della Squadra.
func is_loose(m: int) -> bool:
	return _is_free(m)


func _calm(m: int) -> void:
	if _fuming.erase(m):
		_squad.fuming_changed.emit(m, "")


## Se il mostro m sta sbuffando.
func is_fuming(m: int) -> bool:
	return _fuming.has(m)


# Carica il nemico più grosso che si vede. Se non c'è nessuno, aspetta sbuffando.
func _burst_out(m: int, gauge: GaugeData) -> void:
	var target: Vector2 = _squad._strongest_enemy
	if _squad.horde == null or not target.is_finite():
		_fuming[m] = 0.01
		return
	_calm(m)
	var move: TechniqueData = gauge.outburst
	var data: MonsterData = _squad.monsters[m]
	var full: float = 1.0 + move.gauge_damage_bonus
	var attack: AttackInfo = AttackInfo.new(move.damage * _squad._stat_multiplier(m, MonsterData.Stat.POWER) * full * gauge.outburst_share, move.type, false)
	attack.source = m
	move.fill_states(attack, 1.0)
	attack.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
	attack.vfx_sheet = move.vfx_sheet
	attack.vfx = move.vfx
	_squad._inborn.dazes(m, _squad._gauges.value(m), attack)
	_raging[m] = attack
	_squad._gauges.gain(m, -_squad._gauges.value(m))
	_places.erase(m)
	_butts.erase(m)
	_squad._hold_position[m] = _squad._world_positions[m]
	_squad._start_dash(m, LaunchForecast.first_on_way(_squad.horde, _squad._hold_position[m], target), move.dash_speed)
	_squad._stay_left[m] = gauge.outburst_stay
	_squad.burst_out.emit(m)


## La corsa del mostro m è arrivata.
func landed(m: int) -> void:
	if _raging.has(m):
		var attack: AttackInfo = _raging[m]
		_raging.erase(m)
		var move: TechniqueData = _squad._gauges.of(m).outburst
		var at: Vector2 = _squad._hold_position[m]
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, move.radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA) * (1.0 + move.gauge_area_bonus), attack)
	if _chains.has(m):
		_next_butt(m)


# --- Una tira l'altra ----------------------------------------------------------

## La mossa slot del mostro m, che spende la riserva, è partita verso at con count unità intere:
## una testata per ognuna, su nemici diversi.
func chain(m: int, slot: int, at: Vector2, count: int) -> void:
	if count > 1:
		_chains[m] = [slot, count - 1, [at]]


func _next_butt(m: int) -> void:
	var plan: Array = _chains[m]
	var slot: int = plan[0]
	plan[1] -= 1
	if plan[1] <= 0:
		_chains.erase(m)
	if slot >= _squad._techniques.size() or _squad._technique_owner[slot] != m:
		_chains.erase(m)
		return
	var move: TechniqueData = _squad._techniques[slot]
	var from: Vector2 = _squad._hold_position[m]
	var hit: Array = plan[2]
	var next: Vector2 = _farther(from, move.attack_range, hit, move.radius)
	if not next.is_finite():
		_chains.erase(m)
		return
	hit.append(next)
	# Quello che ha appena colpito gli è ancora addosso: questa volta non lo ferma.
	move.charges = false
	passing = true
	_squad._launch_second(slot, m, next, next, 1.0)
	move.charges = true
	passing = false


# Il nemico più vicino a from che non è dove ha già colpito.
func _farther(from: Vector2, reach: float, hit: Array, room: float) -> Vector2:
	var least: float = 0.0
	for k: int in 12:
		var near: Vector2 = _squad.horde.nearest_enemy_position(from, reach, least)
		if not near.is_finite():
			return near
		if hit.all(func(spot: Vector2) -> bool: return spot.distance_to(near) > room):
			return near
		least = near.distance_to(from) + 0.4
	return Vector2.INF


## La mossa slot del mostro m parte verso at; prima di spenderla aveva held di riserva.
func launched(m: int, slot: int, move: TechniqueData, held: float, at: Vector2) -> void:
	_chains.erase(m)
	if not move.charges or move.gauge_spend == 0:
		return
	if _squad._inborn.sees_stars(m, held):
		_squad.knack_lent.emit(slot, Effect.SEES_STARS)
	var count: int = _squad._inborn.butts(m, held)
	if count > 1:
		_squad.technique_empowered.emit(slot, _squad._inborn.with(m, Effect.ONE_AFTER_ANOTHER).multiplier)
		chain(m, slot, at, count)


## La stessa cosa prima di lanciarla: [quanto vale il danno, cosa si legge].
func forecast(m: int, move: TechniqueData, held: float) -> Array:
	if not move.charges or move.gauge_spend == 0:
		return [1.0, ""]
	var count: int = _squad._inborn.butts(m, held)
	if count > 1:
		return [_squad._inborn.with(m, Effect.ONE_AFTER_ANOTHER).multiplier, "%d testate, su nemici diversi" % count]
	return [1.0, "Chi è vicino all'urto resta confuso" if _squad._inborn.sees_stars(m, held) else ""]
