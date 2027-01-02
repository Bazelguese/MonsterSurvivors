class_name SquadPoles
extends RefCounted
## Le mani del geco (GaugeData.Fill.POLES): una è più, l'altra meno, e le usa una volta ciascuna. Con loro High Five,
## Opposites Attract, e le tre passive. Chi ha il segno e chi si scontra lo sa l'orda (HordePoles). È un pezzo della
## Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
const Move := TechniqueData.Effect

## A chi ha battuto il cinque: il geco, per quanto ancora, per quante mosse.
class Five:
	var giver: int = -1
	var left: float = 0.0
	var total: float = 1.0
	var uses: int = 1

var _squad: Squad
## La mano che tocca adesso (1 più, -1 meno), e quella usata per ultima.
var hands: Dictionary[int, int] = {}
var last: Dictionary[int, int] = {}
var fives: Dictionary[int, Five] = {}
## Lascia la coda: quanto manca prima che ne ricresca una.
var tail_rest: Dictionary[int, float] = {}
var _ready: PackedInt32Array = PackedInt32Array()
## I segnati di adesso, dall'orda.
var _rows: Array[Array] = []
var _landed: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.POLES else null


func hand(m: int) -> int:
	return hands.get(m, 1)


func reset(m: int = -1) -> void:
	for k: int in hands.keys():
		if m == -1 or k == m:
			hands.erase(k)
			last.erase(k)
			_squad.glimpses.hands.erase(k)
			_squad.gecko_dropped.emit(k)
	for k: int in tail_rest.keys():
		if m == -1 or k == m:
			tail_rest.erase(k)
	for mate: int in fives.keys():
		if m == -1 or mate == m or fives[mate].giver == m:
			fives.erase(mate)


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	var ready: PackedInt32Array = PackedInt32Array()
	var sight: SquadGlimpses = _squad.glimpses
	sight.tamer_sign = 0
	sight.tamer_room = 0.0
	sight.hands.clear()
	sight.fives.clear()
	for k: int in tail_rest.keys():
		tail_rest[k] -= sim_delta
		if tail_rest[k] <= 0.0:
			tail_rest.erase(k)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not hands.has(m):
			hands[m] = 1
		var stands: bool = _squad._stands(m)
		_tend(m, gauge, stands)
		if not stands:
			continue
		sight.hands[m] = hand(m)
		if _squad._inborn.has(m, Effect.DROPS_TAIL) and not tail_rest.has(m):
			ready.append(m)
	for mate: int in fives.keys():
		var five: Five = fives[mate]
		five.left -= sim_delta
		if five.left <= 0.0 or not _squad._stands(mate) or gauge_of(five.giver) == null:
			fives.erase(mate)
		else:
			sight.fives[mate] = [five.giver, five.left / five.total]
	if ready != _ready:
		_ready = ready
		_squad.tails_ready_changed.emit(ready)


func _tend(m: int, gauge: GaugeData, stands: bool) -> void:
	var gecko: HordePoles.Gecko = HordePoles.Gecko.new()
	gecko.most = roundi(_squad._gauges.usual(m))
	gecko.hold = gauge.hold_seconds
	gecko.reach = gauge.reach
	gecko.damage = _squad._base_damage(m) * gauge.weight_damage
	gecko.radius = gauge.radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	gecko.element = _squad.monsters[m].primary_type
	gecko.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
	gecko.pull = gauge.pull_speed
	gecko.push = gauge.push_speed
	gecko.together = gauge.together
	gecko.big = gauge.big_crowd
	gecko.sticky = _squad._inborn.with(m, Effect.STUCK_TOGETHER)
	var same: PassiveData = _squad._inborn.with(m, Effect.SAME_SIGN) if stands else null
	if same != null:
		gecko.tamer_sign = last.get(m, 0)
		gecko.tamer_room = same.radius
		_squad.glimpses.tamer_sign = gecko.tamer_sign
		_squad.glimpses.tamer_room = same.radius
	_squad.gecko_tended.emit(m, gecko)


# --- L'attacco base -------------------------------------------------------------

## Schiaffo di m: una manata sola, e poi l'altra mano. Risponde dove (INF = non c'è nessuno).
func slap(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var target: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	if not target.is_finite():
		return Vector2.INF
	var attack: AttackInfo = _squad._base_attack(m, data)
	attack.single_target = true
	attack.pole = hand(m)
	_landed = false
	_squad.slap_wanted.emit(m, origin, _squad._fruits.sight(m, reach), attack)
	if not _landed:
		landed(m, target, attack)
	last[m] = hand(m)
	hands[m] = -hand(m)
	return target


## L'orda ha scelto su chi: la manata arriva in at.
func landed(m: int, at: Vector2, attack: AttackInfo) -> void:
	_landed = true
	if _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, _squad._world_positions[m], at, _squad.monsters[m].base_attack_radius):
		return
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, _squad.monsters[m].base_attack_radius, attack)


# --- Le mosse -------------------------------------------------------------------

## High Five di m è partito: la prossima mossa del compagno porta i due segni, e lui cambia mano.
func launched(m: int, move: TechniqueData) -> void:
	if move.effect != Move.HIGH_FIVE or move.ally < 0:
		return
	var five: Five = Five.new()
	five.giver = m
	five.total = move.duration
	five.left = move.duration
	five.uses = move.five_uses
	fives[move.ally] = five
	hands[m] = -hand(m)
	SquadSights.note(_squad.glimpses.claps, [m, move.ally])


## Quello che la mossa di m, che ferisce, porta con sé se gli hanno battuto il cinque.
func rides(m: int, rider: HordeRiders.Rider) -> void:
	if not fives.has(m):
		return
	rider.fiver = fives[m].giver
	rider.five_sign = hand(fives[m].giver)
	fives[m].uses -= 1
	if fives[m].uses <= 0:
		fives.erase(m)


## La mossa del compagno è finita: chi è avanzato aspetta un segno, e il geco usa quella mano.
func missed(m: int, sign: int) -> void:
	if sign != 0 and hands.has(m):
		hands[m] = sign


# --- Lascia la coda ---------------------------------------------------------------

## Un élite stava per buttare a terra m: ha preso la coda.
func lost_tail(m: int) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.DROPS_TAIL)
	if passive == null:
		return
	tail_rest[m] = passive.interval
	var at: Vector2 = _squad._world_positions[m]
	_squad.tail_left.emit(m, at, passive.radius, passive.seconds)
	SquadSights.note(_squad.glimpses.tail_drops, [m, at])


# --- Cosa dice l'orda -------------------------------------------------------------

func told(rows: Array[Array], pairs: Array[Array], tails: Array[Array]) -> void:
	_rows = rows
	_squad.glimpses.poles = rows
	_squad.glimpses.stuck_pairs = pairs
	_squad.glimpses.tails = tails
	for m: int in hands:
		if gauge_of(m) != null:
			_squad._gauges._put(m, rows.filter(func(row: Array) -> bool: return row[4] == m).size())


## Le coppie che farebbe adesso Opposites Attract, e chi resterebbe senza: come le sceglie HordePoles.
func pairs() -> Vector2i:
	var loose: Dictionary[int, int] = {1: 0, -1: 0}
	var big: Dictionary[int, bool] = {}
	for row: Array in _rows:
		if row[7]:
			big[row[2]] = true
		else:
			loose[row[2]] += 1
	var on_elite: int = (loose[-1] if big.has(1) else 0) + (loose[1] if big.has(-1) else 0)
	var plus: int = 0 if big.has(-1) else loose[1]
	var minus: int = 0 if big.has(1) else loose[-1]
	return Vector2i(on_elite + mini(plus, minus), absi(plus - minus))


# --- La mira ----------------------------------------------------------------------

## Cosa dice la carta della mossa di m. seen: a chi sarà stato battuto il cinque quando tocca a lei.
func foresee(m: int, slot: int, move: TechniqueData, at: Vector2, seen: Dictionary) -> String:
	if move.effect == Move.HIGH_FIVE:
		var mate: int = _squad._ally_near(slot, at)
		if mate < 0:
			return ""
		seen[mate] = true
		return "la prossima mossa di %s lascia più e meno" % _squad.monsters[mate].name_at(_squad._stage[mate])
	if move.picks == TechniqueData.Picks.POLED:
		var now: Vector2i = pairs()
		var said: String = "%d scontr%s" % [now.x, "o" if now.x == 1 else "i"]
		return said if now.y == 0 else "%s, %d respint%s" % [said, now.y, "o" if now.y == 1 else "i"]
	if move.hurts() and (fives.has(m) or seen.get(m, false)):
		seen[m] = false
		return "metà più e metà meno: poi si scontrano"
	return ""
