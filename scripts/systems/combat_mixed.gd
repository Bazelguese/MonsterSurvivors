class_name CombatMixed
extends RefCounted
## Le mosse a due scheletri nella partita, la parte che riguarda i colpi e le cose sul
## campo: il fuoco prestato (Pass the Torch), i colpi affilati (Whetstone), la vita che
## torna (Taproot, Bloodletting), l'onda che porta le cose della squadra (Flotsam). È un
## pezzo del combattimento: i segnali sono i suoi.

const Shape := TechniqueData.Shape
## L'onda porta le cose a tante unità al secondo, e al più per tanti secondi.
const CARRY_SPEED: float = 16.0
const CARRY_LEAST: float = 0.2
## Relitti: quanto in fretta le porta la marea che gira.
const WASH_SPEED: float = 4.0
## In fondo all'onda: lo spazio fra una cosa e l'altra, e quante volte la larghezza
## dell'onda può essere larga la fila.
const CARRY_GAP: float = 0.2
const CARRY_ROW: float = 1.5
## Riportate indietro, si fermano a tanto dal domatore.
const HOME_GAP: float = 1.5
## Boulder Toss che rotola: quanto ci mette, e quanto è larga la botta rispetto alla prima.
const ROLL_SECONDS: float = 0.35
const ROLL_SIZE: float = 0.6


## Una cosa in viaggio: chi la sposta (di un tanto) e chi la rifà vedere all'arrivo.
class Drift:
	var alive: Callable
	var move: Callable
	var show: Callable
	var way: Vector2 = Vector2.ZERO
	var seconds: float = 0.0
	var left: float = 0.0


var _combat: CombatSystem
var _flame_slot: int = -1
var _flame_element: TypeData
var _flame_strength: float = 1.0
var _sharp: PackedInt32Array = PackedInt32Array()
var _drifts: Array[Drift] = []
var _once: int = 0


func _init(combat: CombatSystem) -> void:
	_combat = combat


func advance(sim_delta: float) -> void:
	for k: int in range(_drifts.size() - 1, -1, -1):
		var drift: Drift = _drifts[k]
		if not drift.alive.call():
			_drifts.remove_at(k)
			continue
		var step: float = minf(sim_delta, drift.left)
		drift.left -= step
		drift.move.call(drift.way * (step / drift.seconds))
		if drift.left <= 0.0001:
			_drifts.remove_at(k)
			drift.show.call()


# --- I colpi -----------------------------------------------------------------

func lend_flame(slot: int, element: TypeData, strength: float) -> void:
	_flame_slot = slot
	_flame_element = element
	_flame_strength = strength


func sharpen(monsters: PackedInt32Array) -> void:
	_sharp = monsters


## Il colpo di lancio della mossa slot, con quello che le hanno dato gli altri.
func prepare(slot: int, technique: TechniqueData, attack: AttackInfo, origin: Vector2) -> void:
	if technique.never_fells:
		attack.can_knock_down = false
	if technique.twists():
		attack.twist = AttackInfo.Twist.new()
		attack.twist.technique = technique
		attack.twist.origin = origin
		if technique.chews_seconds > 0.0:
			attack.twist.state = CombatSystem._state_only(attack, technique)
	if slot == _flame_slot and _flame_element != null:
		attack.lend_state(_flame_element, _flame_strength)
	_flame_slot = -1
	if _sharp.has(attack.source):
		attack.ignores_resistance = true
	if technique.ground_state_only:
		_once += 1
		attack.state_once = _once
	if technique.reaps != TechniqueData.Reap.NONE:
		attack.reap = AttackInfo.Reap.new()
		attack.reap.technique = technique
		attack.reap.kind = technique.reaps
		attack.reap.gift = technique.reap_gift
		attack.reap.each = technique.reap_each
		attack.reap.most = technique.reap_max
		attack.reap.seconds = technique.duration
		if technique.reap_gift == TechniqueData.ReapGift.SPLINTERS or technique.reap_gift == TechniqueData.ReapGift.SPLINTERS_FLY:
			_splinter_scale = attack.damage / technique.damage if technique.damage > 0.0 else 1.0
		if technique.reaps == TechniqueData.Reap.OVER_THINGS:
			attack.reap.zones = zones()


# --- La vita e la rincorsa ---------------------------------------------------

## L'orda dice che il colpo di source ha raccolto altro (gain della vita, o di corsa).
func reaped(source: int, reap: AttackInfo.Reap, gain: float) -> void:
	match reap.gift:
		TechniqueData.ReapGift.HASTE_ALL:
			_combat.tamer_hurried.emit(reap.given, reap.seconds)
		TechniqueData.ReapGift.HEAL_WORST:
			_heal(source, _worst_off(true), gain)
		TechniqueData.ReapGift.HEAL_TAMER:
			_heal(source, TechniqueData.ALLY_TAMER, gain)
		TechniqueData.ReapGift.HEAL_MONSTER:
			_heal(source, _worst_off(false), gain)
		TechniqueData.ReapGift.FASTER_FOCUS:
			_combat.focus_hurried.emit(reap.given, reap.seconds)
		TechniqueData.ReapGift.SPLINTERS, TechniqueData.ReapGift.SPLINTERS_FLY:
			_shed(source, reap, roundi(gain))


func _heal(source: int, who: int, share: float) -> void:
	if who == TechniqueData.ALLY_NONE:
		return
	_combat._inborn.healed(source, who, share)
	if who == TechniqueData.ALLY_TAMER:
		_combat.tamer_heal_requested.emit(share)
	else:
		_combat.monster_heal_requested.emit(who, share)
	_combat.ask_weak(source, who, 1.0)


## Mud Pack: cura chi è stato scelto, senza rialzarlo.
func mend(source: int, who: int, share: float) -> void:
	if who == TechniqueData.ALLY_NONE:
		return
	_combat._inborn.healed(source, who, share)
	if who == TechniqueData.ALLY_TAMER:
		_combat.tamer_heal_requested.emit(share)
	else:
		_combat.monster_heal_requested.emit(who, share)


# --- Jump Start ---------------------------------------------------------------

## Le cariche appena prese ai nemici, e le scintille date dai compagni.
var charges: PackedVector2Array = PackedVector2Array()
var sparks: int = 0


## Cura chi è stato scelto, di più per ogni carica che prende; con tante, le sue mosse sono
## pronte prima.
func jump_start(technique: TechniqueData, monster: int, at: Vector2) -> void:
	var most: int = ceili(technique.takes_max / technique.takes_charge - 0.001)
	charges = PackedVector2Array()
	sparks = 0
	_combat.charges_wanted.emit(at, technique.takes_radius, most)
	if technique.takes_mates and charges.size() < most:
		_combat.sparks_wanted.emit(most - charges.size())
	var taken: int = charges.size() + sparks
	mend(monster, technique.ally, technique.heal_fraction + minf(technique.takes_charge * taken, technique.takes_max))
	if taken >= technique.quickens_from and technique.quickens > 0.0 and technique.ally >= 0:
		_combat.monster_quickened.emit(technique.ally, technique.quickens)
	for spot: Vector2 in charges:
		_combat.hit_area_shown.emit(Shape.CIRCLE, spot, spot, 0.7, technique.type.color, TechniqueData.Vfx.AUTO, technique.shed_sheet)


# --- Shrapnel, Boulder Toss, Flash Flood ---------------------------------------

## Quanto vale il danno del lancio in corso rispetto a quello scritto sulla mossa.
var _splinter_scale: float = 1.0
var _pools: int = 0


# Le schegge degli ultimi count nemici presi: restano a terra, o volano sui vicini.
func _shed(source: int, reap: AttackInfo.Reap, count: int) -> void:
	var technique: TechniqueData = reap.technique
	for k: int in count:
		if reap.used >= reap.spots.size():
			return
		var spot: Vector2 = reap.spots[reap.used]
		reap.used += 1
		var hit: AttackInfo = AttackInfo.new(technique.shed_damage * _splinter_scale, technique.type, false)
		hit.source = source
		hit.technique = technique
		hit.can_react = false
		if reap.gift == TechniqueData.ReapGift.SPLINTERS_FLY:
			# Non torna su chi le ha perse.
			hit.inner_radius = 0.0
			_combat.area_damage_requested.emit(Shape.CIRCLE, spot, spot, technique.shed_radius * 2.0, hit)
			_combat.hit_area_shown.emit(Shape.CIRCLE, spot, spot, technique.shed_radius * 2.0, technique.type.color, TechniqueData.Vfx.AUTO, technique.shed_sheet)
			continue
		hit.hurts_walkers = true
		_combat._add_burn([spot, spot, technique.shed_radius, hit, technique.shed_seconds, 0.0, technique.type, Shape.CIRCLE, CombatSystem.WALK_TICK], TechniqueData.Vfx.AUTO, technique.shed_sheet)


## Boulder Toss: il masso rotola da at nel verso del lancio e colpisce il nemico dopo.
func roll_on(attack: AttackInfo, at: Vector2) -> void:
	var technique: TechniqueData = attack.twist.technique
	var way: Vector2 = at - attack.twist.origin
	way = way.normalized() if way.length_squared() > 0.0001 else Vector2.RIGHT
	var land: Vector2 = at + way * technique.rolls_on * 0.5
	if _combat.horde != null:
		var next: Vector2 = _combat.horde.nearest_enemy_position(at + way * (technique.radius + technique.rolls_on * 0.5), technique.rolls_on * 0.5)
		if next.is_finite():
			land = next
	var hit: AttackInfo = attack.with_damage(attack.damage)
	hit.center_bonus = 0.0
	_combat._leaps.append([ROLL_SECONDS, land, technique.radius * ROLL_SIZE, hit, [], technique.type.color, CombatSystem._landing_vfx(technique)])


## Flash Flood: il colpo dell'area che resta. Mette solo il segno, tante volte a testa.
func flood(ground: AttackInfo, technique: TechniqueData) -> void:
	_pools += 1
	ground.pool = _pools
	ground.pool_uses = technique.refills_mark
	ground.damage = 0.0
	ground.can_knock_down = false


## Una mossa di un altro elemento colpisce (forma, a, b, misura): le pozze che imparano e
## che tocca prendono il suo elemento.
func teach_pools(technique: TechniqueData, shape: Shape, a: Vector2, b: Vector2, size: float) -> void:
	if technique.helps_ally() or not technique.leaves_mark:
		return
	for burn: Array in _combat._burns:
		var hit: AttackInfo = burn[3]
		if hit.pool == 0 or not hit.technique.pool_learns or hit.attack_type == technique.type:
			continue
		var end: Vector2 = b
		var reach: float = size * 0.5
		match shape:
			Shape.CIRCLE:
				end = a
				reach = size
			Shape.CONE:
				reach = a.distance_to(b) * tan(deg_to_rad(minf(size, 150.0)) * 0.25)
		if _touches(burn[7], burn[0], burn[1], burn[2], a, end, reach):
			hit.attack_type = technique.type
			burn[6] = technique.type
			_combat.ground_area_ended.emit(burn[0])
			_combat._show_again(burn)


# Chi è messo peggio fra i mostri in piedi in campo e, con tamer, il domatore.
func _worst_off(tamer: bool) -> int:
	var worst: int = TechniqueData.ALLY_TAMER if tamer else TechniqueData.ALLY_NONE
	var least: float = _combat._tamer_life if tamer else INF
	for m: int in _combat._monster_positions.size():
		var life: float = _combat._life_shares.get(m, 1.0)
		if life > 0.0 and life < least and not ReserveSystem.is_out(_combat._field, m):
			least = life
			worst = m
	return worst


## Dove sono adesso le cose della squadra: [forma, a, b, misura].
func zones() -> Array[Array]:
	var out: Array[Array] = []
	for burn: Array in _combat._burns:
		var hit: AttackInfo = burn[3]
		if hit.source != AttackInfo.SOURCE_NONE:
			out.append([burn[7], burn[0], burn[1], burn[2]])
	for area: CombatSystem.LivingArea in _combat._living:
		out.append([area.shape, area.a, area.b, area.size])
	for trap: Array in _combat._traps:
		out.append([Shape.CIRCLE, trap[0], trap[0], trap[1]])
	for wire: Array in _combat._wires:
		out.append([Shape.LINE, wire[0], wire[1], wire[2]])
	for lure: Array in _combat._lures:
		out.append([Shape.CIRCLE, lure[0], lure[0], lure[1]])
	for vortex: Array in _combat._vortices:
		out.append([Shape.CIRCLE, vortex[1], vortex[1], vortex[2]])
	for barrier: CombatSystem.Barrier in _combat._barriers:
		if barrier.small:
			continue
		var info: BarrierInfo = barrier.info
		if info.ring:
			out.append([Shape.CIRCLE, info.center, info.center, info.radius + info.thickness])
		else:
			var ends: PackedVector2Array = info.ends()
			out.append([Shape.LINE, ends[0], ends[1], info.thickness * 2.0])
	return out


# --- L'onda che porta le cose ------------------------------------------------

## Flotsam: le cose della squadra che l'onda tocca (da a a b, larga width) la seguono e si
## fermano in fondo, una accanto all'altra. Con home tornano invece dal domatore. Muri,
## vortici, creature e le aree che seguono già qualcuno no.
func carry(a: Vector2, b: Vector2, width: float, home: bool) -> void:
	if a.is_equal_approx(b):
		return
	var way: Vector2 = (b - a).normalized()
	var side: Vector2 = way.orthogonal()
	var found: Array[Array] = _touched(a, b, width * 0.5, side)
	if found.is_empty():
		return
	# In fila com'erano di lato: se non ci stanno tutte nella larghezza della fila si
	# sovrappongono un poco (una trappola dentro il fuoco va bene).
	found.sort_custom(func(one: Array, other: Array) -> bool: return (one[1] as Vector2).dot(side) < (other[1] as Vector2).dot(side))
	var full: float = 0.0
	for item: Array in found:
		full += (item[2] as float) + CARRY_GAP
	var squeeze: float = minf(1.0, width * CARRY_ROW / full)
	var end: Vector2 = _combat._tamer_pos + way * HOME_GAP if home else b
	var along: float = -full * squeeze * 0.5
	for item: Array in found:
		var share: float = ((item[2] as float) + CARRY_GAP) * squeeze
		var spot: Vector2 = _combat._free_spot(end + side * (along + share * 0.5))
		along += share
		var drift: Drift = item[0]
		drift.way = spot - (item[1] as Vector2)
		drift.seconds = maxf(drift.way.length() / CARRY_SPEED, CARRY_LEAST)
		drift.left = drift.seconds
		_drifts.append(drift)


## Relitti: la marea che gira porta le cose entro radius da at, di distance: verso fuori, o verso di lei senza passarla.
func wash(at: Vector2, radius: float, distance: float, outward: bool) -> void:
	for item: Array in _touched(at, at, radius, Vector2.RIGHT):
		var from: Vector2 = item[1]
		var way: Vector2 = from - at if from.distance_squared_to(at) > 0.01 else Vector2.RIGHT * 0.1
		var spot: Vector2 = _combat._free_spot(from + way.normalized() * distance if outward else from.move_toward(at, distance))
		var drift: Drift = item[0]
		drift.way = spot - from
		drift.seconds = maxf(drift.way.length() / WASH_SPEED, CARRY_LEAST)
		drift.left = drift.seconds
		_drifts.append(drift)


## Cura il domatore e tutti i mostri in campo, senza rialzarli.
func heal_all(source: int, share: float) -> void:
	mend(source, TechniqueData.ALLY_TAMER, share)
	for m: int in _combat._monster_positions.size():
		if _combat._monster_positions[m].is_finite():
			mend(source, m, share)


# Le cose toccate: [viaggio, centro, quanto è larga di lato].
func _touched(a: Vector2, b: Vector2, reach: float, side: Vector2) -> Array[Array]:
	var out: Array[Array] = []
	for burn: Array in _combat._burns:
		if (burn[3] as AttackInfo).source == AttackInfo.SOURCE_NONE or not _touches(burn[7], burn[0], burn[1], burn[2], a, b, reach):
			continue
		var bramble: CombatSystem.Bramble = _bramble_of(burn)
		if bramble != null and bramble.follow >= 0:
			continue
		out.append(_item(_drift_burn(burn, bramble), burn[7], burn[0], burn[1], burn[2], side))
	for area: CombatSystem.LivingArea in _combat._living:
		if area.monster < 0 and not area.follows_tamer and not area.hunts and area.flow <= 0.0 and _touches(area.shape, area.a, area.b, area.size, a, b, reach):
			out.append(_item(_drift_area(area), area.shape, area.a, area.b, area.size, side))
	for trap: Array in _combat._traps:
		if _touches(Shape.CIRCLE, trap[0], trap[0], trap[1], a, b, reach):
			out.append(_item(_drift_trap(trap), Shape.CIRCLE, trap[0], trap[0], trap[1], side))
	for wire: Array in _combat._wires:
		if _touches(Shape.LINE, wire[0], wire[1], wire[2], a, b, reach):
			out.append(_item(_drift_wire(wire), Shape.LINE, wire[0], wire[1], wire[2], side))
	for lure: Array in _combat._lures:
		# Un'esca attira da lontano: conta il fiore, non fin dove chiama.
		if _touches(Shape.CIRCLE, lure[0], lure[0], 0.5, a, b, reach):
			out.append(_item(_drift_lure(lure), Shape.CIRCLE, lure[0], lure[0], 0.5, side))
	for spring: CombatSystem.Spring in _combat._springs:
		if not spring.follows_tamer and _touches(Shape.CIRCLE, spring.center, spring.center, spring.radius, a, b, reach):
			out.append(_item(_drift_spring(spring), Shape.CIRCLE, spring.center, spring.center, spring.radius, side))
	return out


static func _item(drift: Drift, shape: Shape, p: Vector2, q: Vector2, size: float, side: Vector2) -> Array:
	if shape == Shape.LINE:
		return [drift, p.lerp(q, 0.5), absf((q - p).dot(side)) + size]
	return [drift, p, size * 2.0]


static func _touches(shape: Shape, p: Vector2, q: Vector2, size: float, a: Vector2, b: Vector2, reach: float) -> bool:
	if shape == Shape.LINE:
		var closest: PackedVector2Array = Geometry2D.get_closest_points_between_segments(p, q, a, b)
		return closest[0].distance_to(closest[1]) <= reach + size * 0.5
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= reach + size


func _bramble_of(burn: Array) -> CombatSystem.Bramble:
	for bramble: CombatSystem.Bramble in _combat._brambles:
		if is_same(bramble.burn, burn):
			return bramble
	return null


func _drift_burn(burn: Array, bramble: CombatSystem.Bramble) -> Drift:
	var drift: Drift = Drift.new()
	drift.alive = func() -> bool: return (burn[4] as float) > 0.0
	# La pioggia che cura ha la cura a parte.
	var rains: Array = _combat._rains.filter(func(rain: Array) -> bool: return rain[0] == burn[0])
	drift.move = func(step: Vector2) -> void:
		burn[0] += step
		burn[1] += step
		for rain: Array in rains:
			rain[0] += step
		if bramble != null:
			_combat._show_again(burn)
	drift.show = func() -> void:
		if bramble == null:
			_combat._show_again(burn)
	if bramble == null:
		_combat.ground_area_ended.emit(burn[0])
	return drift


func _drift_area(area: CombatSystem.LivingArea) -> Drift:
	var drift: Drift = Drift.new()
	drift.alive = func() -> bool: return area.left > 0.0
	drift.move = func(step: Vector2) -> void:
		area.start_a += step
		area.start_b += step
	drift.show = func() -> void:
		area.shown = 0.0
	_combat.ground_area_ended.emit(area.a)
	return drift


func _drift_trap(trap: Array) -> Drift:
	var drift: Drift = Drift.new()
	drift.alive = func() -> bool: return _combat._traps.any(func(other: Array) -> bool: return is_same(other, trap))
	drift.move = func(step: Vector2) -> void:
		trap[0] += step
	drift.show = func() -> void:
		_combat.trap_placed.emit(trap[0], trap[1], trap[3], trap[5])
	_combat.trap_removed.emit(trap[0])
	return drift


func _drift_wire(wire: Array) -> Drift:
	var drift: Drift = Drift.new()
	drift.alive = func() -> bool: return _combat._wires.any(func(other: Array) -> bool: return is_same(other, wire))
	_combat._remove_wire(wire)
	drift.move = func(step: Vector2) -> void:
		wire[0] += step
		wire[1] += step
		var dots: PackedVector2Array = wire[7]
		for k: int in dots.size():
			dots[k] += step
		wire[7] = dots
		if (wire[9] as Vector2).is_finite():
			wire[9] += step
	drift.show = func() -> void:
		for dot: Vector2 in wire[7]:
			_combat.trap_placed.emit(dot, (wire[2] as float) * 0.5, wire[4], wire[6])
	return drift


func _drift_lure(lure: Array) -> Drift:
	var drift: Drift = Drift.new()
	drift.alive = func() -> bool: return (lure[2] as float) > 0.0
	drift.move = func(step: Vector2) -> void:
		lure[0] += step
	drift.show = func() -> void:
		var sheet: VfxSheet = lure[6] if lure.size() > 6 else null
		_combat.ground_area_started.emit(Shape.CIRCLE, lure[0], lure[0], lure[1], lure[2], lure[5], TechniqueData.Vfx.AUTO, sheet)
	_combat.ground_area_ended.emit(lure[0])
	return drift


func _drift_spring(spring: CombatSystem.Spring) -> Drift:
	var drift: Drift = Drift.new()
	drift.alive = func() -> bool: return spring.left > 0.0
	drift.move = func(step: Vector2) -> void:
		spring.center += step
	drift.show = func() -> void:
		_combat.ground_area_started.emit(Shape.CIRCLE, spring.center, spring.center, spring.radius, spring.left, spring.color, TechniqueData.Vfx.AUTO, spring.sheet)
	_combat.ground_area_ended.emit(spring.center)
	return drift
