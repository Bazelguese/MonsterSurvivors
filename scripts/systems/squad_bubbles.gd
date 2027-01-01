class_name SquadBubbles
extends RefCounted
## La canocchia (GaugeData.Fill.BUBBLES): ogni suo pugno lascia una bolla, che poi scoppia. Le bolle le tiene
## l'orda (HordeBubbles). Con lei Colpo su colpo e Bluff. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
## Quanto fa una bolla di ognuno, com'è stato detto all'orda.
var _said: Dictionary[int, Vector2] = {}
## Bluff: fra quanto può rifarlo.
var _rest: Dictionary[int, float] = {}
var _share: Dictionary[int, float] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.BUBBLES else null


func reset(m: int = -1) -> void:
	for k: int in _said.keys():
		if m == -1 or k == m:
			_said.erase(k)
			_squad.bubbles_left.emit(k)
	for memory: Dictionary in [_rest, _share]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)


func advance(sim_delta: float) -> void:
	for m: int in _rest.keys():
		_rest[m] -= sim_delta
		if _rest[m] <= 0.0:
			_rest.erase(m)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		var now := Vector2(_squad._base_damage(m), _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY))
		if not _said.has(m) or not _said[m].is_equal_approx(now):
			_said[m] = now
			_squad.bubbles_held.emit(m, gauge, now.x, now.y, _squad.monsters[m].primary_type)


func told(m: int, count: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges._put(m, count)


## Il gancio: un pugno al più vicino, con la sua bolla. Chi ha preso (INF = nessuno).
func jab(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var foe: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	if foe.is_finite() and not _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, foe, data.base_attack_radius):
		_punch(m, data, foe)
	return foe


func _punch(m: int, data: MonsterData, at: Vector2) -> void:
	var blow: AttackInfo = _squad._base_attack(m, data)
	blow.single_target = true
	blow.bubbles = 1
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, data.base_attack_radius, blow)


## Colpo su colpo: l'élite che sta in from ha preso il mostro m, e gli torna un pugno.
func struck(m: int, from: Vector2) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.BLOW_FOR_BLOW)
	if passive != null and from.is_finite():
		_punch(m, _squad.monsters[m], from)


# --- Bluff ----------------------------------------------------------------------

## La vita del mostro m è diventata share del massimo.
func life_changed(m: int, share: float) -> void:
	var before: float = _share.get(m, 1.0)
	_share[m] = share
	var passive: PassiveData = _squad._inborn.with(m, Effect.BLUFF)
	if passive == null or share <= 0.0 or share >= before or share > passive.bonus or _rest.has(m) or not _squad._stands(m):
		return
	_rest[m] = passive.interval
	var scare: AttackInfo = AttackInfo.new(0.0, _squad.monsters[m].primary_type, false)
	scare.source = m
	scare.leaves_mark = false
	scare.terror_seconds = passive.multiplier
	var at: Vector2 = _squad._world_positions[m]
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, passive.radius, scare)
	_squad.bluffed.emit(m, passive.seconds)


func note_for(m: int, move: TechniqueData) -> String:
	if move.picks != TechniqueData.Picks.BUBBLED or gauge_of(m) == null:
		return ""
	var many: int = floori(_squad._gauges.value(m) + 0.001)
	return "%d boll%s in campo" % [many, "a" if many == 1 else "e"]
