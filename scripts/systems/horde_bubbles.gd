class_name HordeBubbles
extends RefCounted
## Le bolle della canocchia (GaugeData.Fill.BUBBLES): quante ne ha ogni nemico, di che colore sono, quando
## scoppiano. Con loro chi barcolla (Punch-Drunk), Burst Your Bubble e Due colori. È un pezzo dell'orda: i
## segnali sono i suoi.

## Quanto vicino basta per prendersi la bolla di chi barcolla.
const TOUCH: float = 0.25

class Bubble:
	var element: TypeData
	## Due colori: quello che aveva prima (null = uno solo).
	var before: TypeData
	var left: float = 0.0
	var owner: int = -1
	## L'ha colorata un compagno.
	var lent: bool = false

class Holder:
	var gauge: GaugeData
	var damage: float = 0.0
	var affinity: float = 1.0
	var own: TypeData

var _horde: Horde
## Le bolle di ognuno (null = nessuna).
var _sets: Array = []
var holders: Dictionary[int, Holder] = {}
var painters: Dictionary[int, PassiveData] = {}
var total: int = 0
## Chi ha già preso la bolla di chi: [chi barcolla, chi urta].
var _bumped: Dictionary[Array, bool] = {}
var _told: Dictionary[int, int] = {}
var _shown: bool = false
## Quelle che scoppiano adesso, per la vista: [dove, colore].
var _burst: Array[Array] = []


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_sets.resize(capacity)


func born(i: int) -> void:
	_sets[i] = null


func copied(i: int, last: int) -> void:
	_sets[i] = _sets[last]
	_sets[last] = null


func count_on(i: int) -> int:
	return (_sets[i] as Array).size() if _sets[i] != null else 0


## La canocchia m è in campo: quanto fa ogni sua bolla.
func hold(m: int, gauge: GaugeData, damage: float, affinity: float, own: TypeData) -> void:
	if not holders.has(m):
		holders[m] = Holder.new()
		_told.erase(m)
	holders[m].gauge = gauge
	holders[m].damage = damage
	holders[m].affinity = affinity
	holders[m].own = own


func plant(i: int, m: int, many: int) -> void:
	if not holders.has(m) or _horde._hp[i] <= 0.0:
		return
	var gauge: GaugeData = holders[m].gauge
	var most: int = gauge.per_elite if _horde._elite_id[i] >= 0 else gauge.per_enemy
	for k: int in many:
		if count_on(i) >= most:
			# È pieno: la più vecchia ricomincia.
			(_sets[i][0] as Bubble).left = gauge.hold_seconds
			(_sets[i] as Array).append((_sets[i] as Array).pop_front())
			return
		if total >= gauge.maximum_at(0):
			return
		var fresh: Bubble = Bubble.new()
		fresh.element = holders[m].own
		fresh.left = gauge.hold_seconds
		fresh.owner = m
		_add(i, fresh)


func _add(i: int, bubble: Bubble) -> void:
	if _sets[i] == null:
		_sets[i] = []
	(_sets[i] as Array).append(bubble)
	total += 1


## Il colpo attack ha preso il nemico i, che è vivo: ne lascia di nuove, o colora quelle che ci sono.
func struck(i: int, attack: AttackInfo) -> void:
	if attack.bubbles > 0:
		plant(i, attack.source, attack.bubbles)
	var move: TechniqueData = attack.technique
	if move == null or attack.source < 0:
		return
	if move.reels_seconds > 0.0 and _horde._elite_id[i] < 0:
		_horde._wiles.reel(i, attack.source, move.reels_seconds * move.affinity_time)
	if _sets[i] == null or attack.attack_type == null or attack.tick_seconds > 0.0:
		return
	for bubble: Bubble in _sets[i]:
		if bubble.owner == attack.source or bubble.element == attack.attack_type:
			continue
		bubble.before = bubble.element if painters.has(bubble.owner) else null
		bubble.element = attack.attack_type
		bubble.lent = true


## Il nemico i cade: le sue bolle scoppiano lì.
func died(i: int) -> void:
	if _sets[i] == null:
		return
	for bubble: Bubble in _sets[i]:
		_late.append([_horde._pos[i], bubble])
	total -= count_on(i)
	_sets[i] = null


# Quelle di chi è caduto: scoppiano nel fotogramma dopo, fuori dal colpo che l'ha battuto.
var _late: Array[Array] = []


# --- Quando scoppiano ---------------------------------------------------------

func _pop(at: Vector2, bubble: Bubble) -> void:
	if not holders.has(bubble.owner):
		return
	var holder: Holder = holders[bubble.owner]
	var hit: AttackInfo = AttackInfo.new(holder.damage * holder.gauge.weight_damage, bubble.element, false)
	hit.source = bubble.owner
	hit.affinity = holder.affinity
	_splash(at, bubble, hit, holder.gauge.radius)


func _splash(at: Vector2, bubble: Bubble, hit: AttackInfo, radius: float) -> void:
	_horde._notes.count(&"BUBBLES_POPPED", bubble.owner)
	if bubble.lent:
		_horde._notes.count(&"BUBBLES_COLORED", bubble.owner)
	_burst.append([at, bubble.element.color])
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, hit)
	if bubble.before != null:
		_mix(at, bubble, hit, radius)


# Due colori: la bolla fa da sola la reazione fra i suoi due.
func _mix(at: Vector2, bubble: Bubble, hit: AttackInfo, radius: float) -> void:
	var first: int = _horde._type_index.get(bubble.before, 0)
	var then: int = _horde._type_index.get(bubble.element, 0)
	var reaction: int = _horde._reaction_of[first * Horde.ELEMENT_SLOTS + then] if first != 0 and then != 0 else -1
	if reaction < 0:
		return
	var i: int = _horde._single_target(at, radius)
	if i < 0:
		return
	_horde._set_hitter(bubble.owner, null)
	_horde._hit_cause = Horde.KILL_REACTION
	_horde._mark_power[i] = hit.affinity
	_horde._spent_worth[i] = 1.0
	_horde._resolve_reaction(_horde._paired(_horde._reactions[reaction], [i], hit), [i])
	_horde._hit_cause = Horde.KILL_HIT


## Burst Your Bubble: scoppiano tutte, ognuna col suo colore; sullo stesso nemico dalla seconda in poi meno.
func burst(attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	var all: Array[Array] = []
	for i: int in _horde._count:
		if _sets[i] == null or _horde._hp[i] <= 0.0:
			continue
		var many: int = 0
		for bubble: Bubble in _sets[i]:
			all.append([_horde._pos[i], bubble, 1.0 if many == 0 else move.again_share])
			many += 1
		_sets[i] = null
	total = 0
	for one: Array in all:
		var bubble: Bubble = one[1]
		var hit: AttackInfo = attack.with_damage(attack.damage * one[2])
		hit.attack_type = bubble.element
		hit.can_react = attack.can_react
		hit.technique = attack.technique
		hit.launch = attack.launch
		_splash(one[0], bubble, hit, move.hit_radius)
	if not all.is_empty():
		_horde._notes.count(&"BUBBLES_AT_ONCE", attack.source, all.size())


## Chi ne ha almeno una.
func covered() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._count if total > 0 else 0:
		if _sets[i] != null and _horde._hp[i] > 0.0:
			out.append(i)
	return out


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if total <= 0 and _late.is_empty() and not _shown and holders.is_empty():
		return
	var fallen: Array[Array] = _late
	_late = []
	for one: Array in fallen:
		_pop(one[0], one[1])
	if sim_delta > 0.0 and total > 0:
		_wear(sim_delta)
		_pass_on()
	if total <= 0:
		_bumped.clear()
	_tell()


func _wear(sim_delta: float) -> void:
	var ripe: Array[Array] = []
	for i: int in _horde._count:
		if _sets[i] == null or _horde._hp[i] <= 0.0:
			continue
		var kept: Array = []
		for bubble: Bubble in _sets[i]:
			bubble.left -= sim_delta
			if bubble.left > 0.0 and holders.has(bubble.owner):
				kept.append(bubble)
			else:
				total -= 1
				ripe.append([_horde._pos[i], bubble])
		_sets[i] = kept if not kept.is_empty() else null
	for one: Array in ripe:
		_pop(one[0], one[1])


# Chi barcolla passa una bolla a chi urta, una volta per uno.
func _pass_on() -> void:
	for i: int in _horde._count:
		if _horde._wiles.ways[i] != HordeWiles.Way.REELING or _sets[i] == null:
			continue
		for j: int in _horde._mixed.around(_horde._pos[i], _horde._radius[i] + TOUCH):
			var pair: Array = [_horde._uid[i], _horde._uid[j]]
			if j == i or _bumped.has(pair) or _sets[i] == null:
				continue
			_bumped[pair] = true
			var from: Bubble = _sets[i][0]
			var before: int = count_on(j)
			plant(j, from.owner, 1)
			if count_on(j) > before:
				var given: Bubble = (_sets[j] as Array).back()
				given.element = from.element
				given.before = from.before
				given.lent = from.lent


func _tell() -> void:
	var marks: Array[Array] = []
	var held: Dictionary[int, int] = {}
	for m: int in holders:
		held[m] = 0
	for i: int in _horde._count if total > 0 else 0:
		if _sets[i] == null or _horde._hp[i] <= 0.0:
			continue
		var colors: PackedColorArray = PackedColorArray()
		for bubble: Bubble in _sets[i]:
			colors.append(bubble.element.color)
			held[bubble.owner] = held.get(bubble.owner, 0) + 1
		marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, colors, _horde._uid[i]])
	for m: int in held:
		if _told.get(m, -1) != held[m]:
			_told[m] = held[m]
			_horde.bubbles_counted.emit(m, held[m])
	if not marks.is_empty() or _shown or not _burst.is_empty():
		_horde.bubbles_told.emit(marks, _burst)
	_shown = not marks.is_empty()
	_burst = []


func forget(m: int) -> void:
	holders.erase(m)
	_told.erase(m)


func clear() -> void:
	_sets.fill(null)
	_late.clear()
	_burst.clear()
	_bumped.clear()
	total = 0
