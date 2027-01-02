class_name SquadKids
extends RefCounted
## Il cactus (GaugeData.Fill.CHILDREN): i figli ancora sulla coda, che lancia uno alla volta, e le codate quando
## sono tutti fuori. Con lui Baby-sitter e Adottato. Dove vanno i figli lo sa l'orda (HordeKids). È un pezzo
## della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## La codata: fin dove arriva, quanto è larga e quanto vale con la coda vuota.
const TAIL_REACH: float = 2.4
const TAIL_WIDE: float = 1.1
const EMPTY_TAIL: float = 0.6
## Fin dove tira la spina il figlio adottato.
const SPINE_REACH: float = 7.0

var _squad: Squad
var _out: Dictionary[int, int] = {}
var _placed: Dictionary[int, bool] = {}
## Dove è andato l'ultimo figlio lanciato (lo dice subito l'orda; INF = nessuno).
var _aimed: Vector2 = Vector2.INF
## Baby-sitter: cactus -> il compagno che ha il figlio in spalla, e fra quanto può tornarci.
var sitting: Dictionary[int, int] = {}
var _rest: Dictionary[int, float] = {}
## Adottato: compagno -> cactus. leaving = chi sta uscendo in questo cambio.
var adopted: Dictionary[int, int] = {}
var _leaving: int = -1


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.CHILDREN else null


func reset(m: int = -1) -> void:
	for k: int in _placed.keys():
		if m == -1 or k == m:
			_take_home(k)
	for k: int in sitting.keys():
		if m == -1 or k == m or sitting[k] == m:
			sitting.erase(k)
			_tell_sitters()
	for k: int in adopted.keys():
		if m == -1 or k == m or adopted[k] == m:
			adopted.erase(k)
	_rest.erase(m)


func _take_home(m: int) -> void:
	_placed.erase(m)
	_out.erase(m)
	_squad.kids_left.emit(m)


## Quanti ne ha ancora sulla coda.
func on_tail(m: int) -> int:
	return maxi(roundi(_squad._gauges.usual(m)) - _out.get(m, 0) - int(sitting.has(m)), 0)


func counted(m: int, out: int) -> void:
	_out[m] = out


func advance(sim_delta: float) -> void:
	for m: int in _rest.keys():
		_rest[m] -= sim_delta
		if _rest[m] <= 0.0:
			_rest.erase(m)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			if _placed.has(m):
				_take_home(m)
				_squad._gauges._put(m, _squad._gauges.usual(m))
			continue
		_sit(m)
		var home: HordeKids.Home = HordeKids.Home.new()
		home.at = _squad._world_positions[m]
		home.tail = on_tail(m)
		home.gauge = gauge
		home.damage = _squad._base_damage(m)
		home.element = _squad.monsters[m].primary_type
		home.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
		_placed[m] = true
		_squad.kids_placed.emit(m, home)
		_squad._gauges._put(m, on_tail(m))


## Va' da papà: lancia un figlio; a coda vuota mena da vicino. Verso chi (INF = nessuno).
func throw(m: int, data: MonsterData, origin: Vector2, reach: float, area: float) -> Vector2:
	var foe: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	if not foe.is_finite():
		return foe
	if _squad._fruits.recipe(m) != null:
		# Il colpo è quello dei frutti; con lui parte un figlio, che si attacca e basta.
		var empty: bool = on_tail(m) == 0
		_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, foe, data.base_attack_radius * area, EMPTY_TAIL if empty else 1.0)
		if not empty:
			_squad.kid_wanted.emit(m, origin, reach, _squad._fruits.quiet(m))
		return foe
	if on_tail(m) > 0:
		_aimed = Vector2.INF
		_squad.kid_wanted.emit(m, origin, reach, _squad._base_attack(m, data))
		if _aimed.is_finite():
			return _aimed
	foe = _squad._fruits.aim(m, data, origin, TAIL_REACH)
	if foe.is_finite():
		var blow: AttackInfo = _squad._base_attack(m, data)
		blow.damage *= EMPTY_TAIL if on_tail(m) == 0 else 1.0
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, foe, foe, TAIL_WIDE * area, blow)
	return foe


func thrown(_m: int, at: Vector2) -> void:
	_aimed = at


# --- Baby-sitter ---------------------------------------------------------------

# Il figlio va in spalla al compagno con meno vita.
func _sit(m: int) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.BABYSITTER)
	var mate: int = -1
	if passive != null and not _rest.has(m) and (sitting.has(m) or on_tail(m) > 0):
		for i: int in _squad.monsters.size():
			if i != m and _squad._stands(i) and (mate < 0 or _life(i) < _life(mate) - 0.001):
				mate = i
		if sitting.has(m) and mate >= 0 and _squad._stands(sitting[m]) and _life(sitting[m]) <= _life(mate) + 0.001:
			mate = sitting[m]
	if sitting.get(m, -1) == mate:
		return
	if mate < 0:
		sitting.erase(m)
	else:
		sitting[m] = mate
	_tell_sitters()


func _life(i: int) -> float:
	return _squad._life_shares[i] if i < _squad._life_shares.size() else 1.0


func _tell_sitters() -> void:
	_squad.sitters_changed.emit(PackedInt32Array(sitting.values()))


## Il figlio in spalla al compagno mate si è preso il colpo dell'élite che sta in from.
func took(mate: int, from: Vector2) -> void:
	for m: int in sitting.keys():
		if sitting[m] != mate:
			continue
		sitting.erase(m)
		_rest[m] = _squad._passives[m].interval
		_tell_sitters()
		if from.is_finite():
			var prick: AttackInfo = _squad._base_attack(m, _squad.monsters[m])
			prick.single_target = true
			_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, from, from, 0.6, prick)
		return


# --- Adottato -------------------------------------------------------------------

func leaves(m: int) -> void:
	_leaving = m if gauge_of(m) != null and _squad._inborn.has(m, Effect.ADOPTED) and not _squad._is_down(m) else -1
	adopted.erase(m)


func entered(i: int) -> void:
	for mate: int in adopted.keys():
		if adopted[mate] == i:
			adopted.erase(mate)
	if _leaving >= 0 and _leaving != i:
		adopted[i] = _leaving
	_leaving = -1


## Il cambio è finito.
func nobody_enters() -> void:
	_leaving = -1


## Il mostro i ha appena attaccato da origin: il figlio che ha in spalla tira la sua spina.
func attacked(i: int, origin: Vector2) -> void:
	if not adopted.has(i):
		return
	var m: int = adopted[i]
	var foe: Vector2 = _squad.horde.nearest_enemy_position(origin, SPINE_REACH)
	if foe.is_finite() and _squad._passives[m] != null:
		var spine: AttackInfo = _squad._base_attack(m, _squad.monsters[m])
		spine.damage *= _squad._passives[m].bonus
		spine.single_target = true
		spine.vfx_sheet = null
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, foe, foe, 0.5, spine)


func note_for(m: int, move: TechniqueData) -> String:
	if gauge_of(m) == null:
		return ""
	if move.effect == TechniqueData.Effect.CALL_HOME:
		return "%d a casa, %d fuori" % [on_tail(m), _out.get(m, 0)]
	if move.picks == TechniqueData.Picks.BEARING:
		var many: int = _out.get(m, 0)
		return "%d scoppi: il suo e quelli dei figli fuori" % (many + 1) if many > 0 else "nessun figlio fuori: scoppia solo lui"
	return ""
