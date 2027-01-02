class_name SquadMouths
extends RefCounted
## Le bocche della stella canestro (GaugeData.Fill.MOUTHS): quanta fame ha ognuna, chi mordono se non trovano nemici, i
## regali che lasciano. Con lei le tre passive. Chi è nella presa lo sa l'orda (HordeMouths). È un pezzo della Squadra: i
## segnali sono i suoi.

## Coi frutti: quanto più in là cerca il prossimo, per il braccio dopo.
const NEXT_FROM: float = 0.3
const Effect := PassiveData.Effect
const Move := TechniqueData.Effect
## I regali, uno per bocca.
const HEAL: int = 0
const FOCUS: int = 1

## Una bocca: da quanto non mangia, per quanto è ancora piena, quanti morsi ha dato a un élite, se tiene qualcuno.
class Mouth:
	var hunger: float = 0.0
	var full: float = 0.0
	var full_total: float = 1.0
	var elite_bites: int = 0
	var holds: bool = false

var _squad: Squad
var _mouths: Dictionary[int, Array] = {}
var _tended: Dictionary[int, bool] = {}
## La quarta bocca: fra quanto può aprirsi ancora.
var _rest: Dictionary[int, float] = {}
var _aimed: Vector2 = Vector2.INF
var _nets: Array[Array] = []


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.MOUTHS else null


## Le bocche di m: una per stadio.
func of(m: int) -> Array[Mouth]:
	var out: Array[Mouth] = []
	out.assign(_mouths.get(m, []))
	return out


func reset(m: int = -1) -> void:
	for k: int in _tended.keys():
		if m == -1 or k == m:
			_drop(k)
	for k: int in _mouths.keys():
		if m == -1 or k == m:
			_mouths.erase(k)
			_rest.erase(k)


func _drop(m: int) -> void:
	if _tended.erase(m):
		_squad.glimpses.mouths.erase(m)
		_squad.eater_dropped.emit(m)


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if _rest.has(m):
			_rest[m] -= sim_delta
			if _rest[m] <= 0.0:
				_rest.erase(m)
		if not _squad._stands(m):
			_drop(m)
			continue
		var mine: Array = _mouths.get_or_add(m, [])
		while mine.size() < roundi(_squad._gauges.usual(m)):
			mine.append(Mouth.new())
		while mine.size() > roundi(_squad._gauges.usual(m)):
			mine.pop_back()
		_tend(m, gauge, mine.size())
		var shown: Array[Array] = []
		for k: int in mine.size():
			var mouth: Mouth = mine[k]
			mouth.full = maxf(mouth.full - sim_delta, 0.0)
			mouth.hunger = 0.0 if mouth.holds else mouth.hunger + sim_delta
			if mouth.hunger >= gauge.seconds_each:
				mouth.hunger = 0.0
				_nibble(m, k, gauge)
			shown.append([clampf(mouth.hunger / gauge.seconds_each, 0.0, 1.0), clampf(mouth.full / mouth.full_total, 0.0, 1.0), mouth.holds, mouth.elite_bites / maxf(gauge.bumps_each, 1.0)])
		_squad.glimpses.mouths[m] = shown


func _tend(m: int, gauge: GaugeData, mouths: int) -> void:
	var data: MonsterData = _squad.monsters[m]
	var eater: HordeMouths.Eater = HordeMouths.Eater.new()
	eater.at = _squad._world_positions[m]
	eater.reach = data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)
	eater.mouths = mouths
	eater.hold = gauge.hold_seconds
	eater.element = data.primary_type
	eater.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
	eater.wide = _squad._sprite_size(m) * 0.25
	var fourth: PassiveData = _squad._inborn.with(m, Effect.FOURTH_MOUTH)
	if fourth != null and not _rest.has(m):
		eater.fourth = fourth
		eater.fourth_bite = _squad._base_damage(m) * fourth.multiplier
	_tended[m] = true
	_squad.glimpses.fourth_ready[m] = eater.fourth != null
	_squad.eater_tended.emit(m, eater)


# La fame: la bocca k morde il compagno più vicino a m, o m stessa se è sola. Non manda mai a terra.
func _nibble(m: int, k: int, gauge: GaugeData) -> void:
	var who: int = m
	var nearest: float = gauge.radius
	for mate: int in _squad.monsters.size():
		if mate == m or not _squad._stands(mate):
			continue
		var gap: float = _squad._world_positions[mate].distance_to(_squad._world_positions[m])
		if gap < nearest:
			nearest = gap
			who = mate
	_squad.life_paid.emit(who, gauge.hunger_bite, false)
	SquadSights.note(_squad.glimpses.nibbles, [m, k, who])
	var angry: PassiveData = _squad._inborn.with(m, Effect.JUST_A_NIBBLE)
	if angry != null:
		_squad._add_boost(who, -1, MonsterData.Stat.POWER, 1.0 + angry.bonus, angry.seconds, 1.0, m)


# --- L'attacco base -------------------------------------------------------------

## Abbraccio di m: ogni bocca fa per sé. Verso chi (INF = nessuno).
func hug(m: int, data: MonsterData, origin: Vector2) -> Vector2:
	var open: PackedByteArray = PackedByteArray()
	# Con la rete aperta le braccia sono tutte fuori.
	if _nets.any(func(net: Array) -> bool: return net[0] == m):
		return Vector2.INF
	for mouth: Mouth in of(m):
		open.append(1 if mouth.full <= 0.0 else 0)
	_aimed = Vector2.INF
	if _squad._fruits.recipe(m) != null:
		return _hug_fruits(m, data, origin, open)
	_squad.hug_wanted.emit(m, origin, _squad._base_attack(m, data), open)
	return _aimed


## Quante braccia libere ha il mostro m: coi frutti ognuna dà il suo colpo.
func arms(m: int) -> int:
	return maxi(of(m).filter(func(mouth: Mouth) -> bool: return mouth.full <= 0.0).size(), 1)


# Coi frutti: un colpo per braccio, su nemici diversi finché ce n'è; le braccia prendono e tengono e basta.
func _hug_fruits(m: int, data: MonsterData, origin: Vector2, open: PackedByteArray) -> Vector2:
	var usual: float = data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)
	var first: Vector2 = _squad._fruits.aim(m, data, origin, usual)
	if not first.is_finite():
		return first
	_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, first, data.base_attack_radius)
	var spot: Vector2 = first
	for k: int in range(1, 1 if _squad._fruits.is_masked(m) else arms(m)):
		var next: Vector2 = _squad.horde.nearest_enemy_position(origin, _squad._fruits.sight(m, usual), spot.distance_to(origin) + NEXT_FROM)
		spot = next if next.is_finite() else first
		_squad._fruits.fire_second(m, origin, spot, data.base_attack_radius)
	_squad.hug_wanted.emit(m, origin, _squad._fruits.quiet(m), open)
	return first


func bit(m: int, k: int, at: Vector2, big: bool) -> void:
	_aimed = at
	SquadSights.note(_squad.glimpses.bites, [m, k, at, big])
	var mine: Array[Mouth] = of(m)
	if k >= mine.size():
		return
	mine[k].hunger = 0.0


## La bocca k di m ha morso un élite: ogni tanti, un regalo.
func bit_elite(m: int, k: int, at: Vector2) -> void:
	var mine: Array[Mouth] = of(m)
	if k >= mine.size():
		return
	mine[k].elite_bites += 1
	if mine[k].elite_bites >= roundi(gauge_of(m).bumps_each):
		mine[k].elite_bites = 0
		_gift(m, k, at, 1.0)


## Chi teneva la bocca k di m è caduto.
func fed(m: int, k: int, at: Vector2, spiced: bool, times: float) -> void:
	var gourmet: PassiveData = _squad._inborn.with(m, Effect.GOURMET) if spiced else null
	_gift(m, k, at, times * (gourmet.multiplier if gourmet != null else 1.0))


func _gift(m: int, k: int, at: Vector2, times: float) -> void:
	var gauge: GaugeData = gauge_of(m)
	if gauge == null or not _squad._stands(m):
		return
	_squad.deed_done.emit(&"GIFTS_LEFT", 1, m)
	match k:
		HEAL:
			_squad.gift_heal_wanted.emit(m, gauge.gift_heal * times, at, times)
		FOCUS:
			_squad.focus_granted.emit(gauge.gift_focus * times)
			SquadSights.note(_squad.glimpses.gifts, [m, k, at, TechniqueData.ALLY_TAMER, times])
		_:
			var who: int = _hurry(m, gauge.gift_ready * times)
			SquadSights.note(_squad.glimpses.gifts, [m, k, at, who if who >= 0 else m, times])


# Toglie seconds alla mossa di un compagno che aspetta di più. Di chi era (-1 = nessuno aspettava).
func _hurry(m: int, seconds: float) -> int:
	var slowest: int = -1
	for slot: int in _squad._techniques.size():
		var owner: int = _squad._technique_owner[slot]
		if owner != m and _squad._stands(owner) and _squad._cooldown_left[slot] > (_squad._cooldown_left[slowest] if slowest >= 0 else 0.0):
			slowest = slot
	if slowest < 0:
		return -1
	_squad._cooldown_left[slowest] = maxf(_squad._cooldown_left[slowest] - seconds, 0.0)
	_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)
	return _squad._technique_owner[slowest]


# --- Le firme --------------------------------------------------------------------

## Bite Off More Than You Can Chew è finita: se non è caduto, le bocche di m restano piene.
func over(m: int, fell: bool) -> void:
	for mouth: Mouth in of(m):
		mouth.full_total = maxf(_full_seconds(m), 0.01)
		mouth.full = 0.0 if fell else mouth.full_total
		mouth.hunger = 0.0


func _full_seconds(m: int) -> float:
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] == m and _squad._techniques[slot].full_seconds > 0.0:
			return _squad._techniques[slot].full_seconds
	return 0.0


func smiled(m: int, at: Vector2, radius: float) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.FOURTH_MOUTH)
	_rest[m] = passive.interval if passive != null else 60.0
	SquadSights.note(_squad.glimpses.fourth_bites, [m, at, radius])


# --- Cosa dice l'orda -------------------------------------------------------------

func told(rows: Array[Array], nets: Array[Array]) -> void:
	_nets = nets
	_squad.glimpses.arms = rows
	_squad.glimpses.nets = nets
	for m: int in _tended:
		var held: int = 0
		var open: bool = nets.any(func(net: Array) -> bool: return net[0] == m)
		var mine: Array[Mouth] = of(m)
		for mouth: Mouth in mine:
			mouth.holds = open
		for row: Array in rows:
			if row[0] == m:
				held += 1
				if row[1] < mine.size():
					mine[row[1]].holds = true
		_squad._gauges._put(m, held)


# --- La mira ----------------------------------------------------------------------

func note_for(m: int, move: TechniqueData) -> String:
	if gauge_of(m) == null:
		return ""
	var mouths: int = roundi(_squad._gauges.usual(m))
	var bites: String = "un morso" if mouths == 1 else "%d morsi" % mouths
	if move.effect == Move.MOUTHFUL:
		var all: float = 0.0
		for k: int in mouths:
			all += 1.0 + move.bite_growth * k
		return "%s: in tutto %s danni. Se non cade, bocca piena" % [bites, String.num(move.damage * all, 0)]
	if move.effect == Move.EMBRACE:
		return "ne tiene %d, e quando si chiude %s a testa" % [move.net_holds, bites]
	return ""
