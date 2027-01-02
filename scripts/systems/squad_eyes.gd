class_name SquadEyes
extends RefCounted
## I due occhi del cavalluccio (MonsterData.BaseAttack.TWIN e second_eye di TechniqueData): il primo
## guarda dove si punta, il secondo sceglie da solo l'élite più vicino, o chi è più vicino al
## domatore. Con lui le passive Un occhio di guardia, Rincaro e Occhi ubbidienti. È un pezzo della
## Squadra: i segnali sono i suoi. Il cerchietto sopra a chi guarda lo disegna SignView.

const Effect := PassiveData.Effect
## Fin dove vede il secondo occhio.
const SIGHT: float = 18.0
## Due punti più vicini di così sono lo stesso nemico.
const SAME: float = 0.05
const EYE_UP: float = 1.5

var _squad: Squad
## Gli élite vivi: dove sono e quanto sono alti.
var _elites: Dictionary[int, Vector2] = {}
var _heights: Dictionary[int, float] = {}
## Gli attacchi che gli élite stanno caricando, e se sono già stati ritardati.
var _loading: Dictionary[int, int] = {}
var _delayed: Dictionary[int, bool] = {}
## Occhi ubbidienti: dove deve guardare il secondo occhio, mossa per mossa.
var _chosen: Dictionary[TechniqueData, Vector2] = {}


func _init(squad: Squad) -> void:
	_squad = squad


## Squadra nuova: niente secondi bersagli scelti prima.
func clear() -> void:
	_chosen.clear()


func has_two(m: int) -> bool:
	return m >= 0 and m < _squad.monsters.size() and _squad.monsters[m].base_attack_kind == MonsterData.BaseAttack.TWIN


func saw_elites(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, heights: PackedFloat32Array) -> void:
	_elites.clear()
	_heights.clear()
	for k: int in ids.size():
		if hps[k] > 0.0:
			_elites[ids[k]] = positions[k]
			_heights[ids[k]] = heights[k]


## Dov'è quell'élite (INF = non c'è più).
func place_of(elite: int) -> Vector2:
	return _elites.get(elite, Vector2.INF)


func loading(attack: int, elite: int) -> void:
	_loading[attack] = elite


func over(attack: int) -> void:
	_loading.erase(attack)
	_delayed.erase(attack)


# L'élite più vicino a at entro reach (-1 = nessuno).
func _nearest_elite(at: Vector2, reach: float) -> int:
	var best: int = -1
	var nearest: float = reach
	for id: int in _elites:
		var gap: float = _elites[id].distance_to(at)
		if gap <= nearest:
			nearest = gap
			best = id
	return best


## Dove guarda da solo il secondo occhio del mostro m (INF = da nessuna parte).
func looks_at(m: int) -> Vector2:
	var elite: int = _nearest_elite(_squad._world_positions[m], SIGHT)
	if elite >= 0:
		return _elites[elite]
	return _squad.horde.nearest_enemy_position(_squad._tamer_pos, SIGHT) if _squad.horde != null else Vector2.INF


## Le sue mosse sanno sempre dove guarda l'altro occhio: lo leggono il lancio, la mira e i disegni.
func advance() -> void:
	for slot: int in _squad._techniques.size():
		var move: TechniqueData = _squad._techniques[slot]
		if not move.second_eye:
			continue
		var m: int = _squad._technique_owner[slot]
		if _squad._is_out(m) or _squad._is_down(m):
			move.eye_at = Vector2.INF
		elif _chosen.has(move) and _squad._inborn.with(m, Effect.OBEDIENT_EYES) != null:
			move.eye_at = _chosen[move]
		else:
			move.eye_at = looks_at(m)


## Occhi ubbidienti: la mira dice dove deve andare il secondo (INF = decide lui).
func aimed(slot: int, at: Vector2) -> void:
	if slot < 0 or slot >= _squad._techniques.size():
		return
	if at.is_finite():
		_chosen[_squad._techniques[slot]] = at
	else:
		_chosen.erase(_squad._techniques[slot])
	advance()


## La mossa move del mostro m è partita verso a: conta se i due ciuffi prendono tutti e due qualcuno.
func launched(m: int, move: TechniqueData, origin: Vector2, a: Vector2) -> void:
	_chosen.erase(move)
	if not move.second_eye or move.shape != TechniqueData.Shape.CIRCLE or _squad.horde == null:
		return
	for spot: Vector2 in move.strike_points(origin, a, move.radius):
		if not _squad.horde.nearest_enemy_position(spot, move.radius + 0.4).is_finite():
			return
	if move.eye_at.is_finite():
		_squad.deed_done.emit(&"BOTH_TUFTS", 1, m)


## Due schizzi: uno al nemico più vicino a lui, uno a quello che guarda l'altro occhio. Risponde dove
## va il primo (INF = non c'era nessuno).
func squirt(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var fruity: FruitRecipe = _squad._fruits.recipe(m)
	reach = _squad._fruits.sight(m, reach)
	var first: Vector2 = _squad.horde.nearest_enemy_position(origin, reach) if fruity == null else _squad._fruits.aim(m, data, origin, data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH))
	if not first.is_finite():
		return first
	if fruity != null and _squad._fruits.is_masked(m):
		# Con la forma dell'attacco di un compagno è un colpo solo.
		_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, first, data.base_attack_radius)
		return first
	var second: Vector2 = _guard(m, origin, reach)
	if not second.is_finite():
		second = looks_at(m)
	if second.is_finite() and second.distance_to(first) <= SAME:
		# Lo guardano tutti e due: il primo se ne cerca un altro.
		var other: Vector2 = _squad.horde.nearest_enemy_position(origin, reach, first.distance_to(origin) + SAME)
		if fruity != null and fruity.sky:
			# Dal cielo il primo va sul gruppo più fitto, che può non essere il più vicino.
			var near: Vector2 = _squad.horde.nearest_enemy_position(origin, reach)
			other = near if near.distance_to(first) > SAME else other
		first = other if other.is_finite() else first
	elif not second.is_finite() or second.distance_to(origin) > reach:
		second = _squad.horde.nearest_enemy_position(origin, reach, first.distance_to(origin) + SAME)
		second = second if second.is_finite() else first
	if fruity != null:
		_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, first, data.base_attack_radius)
		_squad._fruits.fire_second(m, origin, second, data.base_attack_radius)
		if first.distance_to(second) > SAME:
			_squad.deed_done.emit(&"TWIN_HITS", 1, m)
		return first
	for spot: Vector2 in [first, second] as Array[Vector2]:
		var attack: AttackInfo = _squad._base_attack(m, data)
		attack.single_target = true
		raise(m, attack)
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, spot, spot, data.base_attack_radius, attack)
	if first.distance_to(second) > SAME:
		_squad.deed_done.emit(&"TWIN_HITS", 1, m)
	return first


## Rincaro: il colpo alza gli stati di chi ne ha già.
func raise(m: int, attack: AttackInfo) -> void:
	if _squad._inborn.with(m, Effect.RAISE_STAKES) == null:
		return
	var element: TypeData = _squad.monsters[m].primary_type
	attack.raises = AttackInfo.new(0.0, element, false)
	attack.raises.source = m
	attack.raises.lend_state(element, attack.affinity)


# Un occhio di guardia: l'élite più vicino che sta per colpire e non è ancora stato disturbato prende
# uno schizzo in faccia, e il suo colpo parte più tardi (INF = nessuno).
func _guard(m: int, origin: Vector2, reach: float) -> Vector2:
	var watch: PassiveData = _squad._inborn.with(m, Effect.GUARD_EYE)
	if watch == null:
		return Vector2.INF
	var best: int = -1
	for attack: int in _loading:
		var elite: int = _loading[attack]
		if _delayed.has(attack) or not _elites.has(elite) or _elites[elite].distance_to(origin) > reach:
			continue
		if best < 0 or _elites[elite].distance_to(origin) < _elites[_loading[best]].distance_to(origin):
			best = attack
	if best < 0:
		return Vector2.INF
	_delayed[best] = true
	_squad.attack_delayed.emit(best, watch.seconds)
	return _elites[_loading[best]]


## I cerchietti sopra a chi guarda il secondo occhio: [dove, quanto in alto].
func marks() -> Array[Array]:
	var out: Array[Array] = []
	for m: int in _squad.monsters.size():
		if not has_two(m) or _squad._is_out(m) or _squad._is_down(m) or _squad._arriving[m] == 1:
			continue
		var at: Vector2 = looks_at(m)
		if not at.is_finite():
			continue
		var elite: int = _nearest_elite(at, SAME)
		out.append([at, (_heights[elite] + 0.5) if elite >= 0 else EYE_UP])
	return out
