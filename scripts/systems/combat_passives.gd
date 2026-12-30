class_name CombatPassives
extends RefCounted
## Le passive dei mostri nella partita (docs/PIANO_PASSIVE.md), la parte che riguarda i
## colpi e le cose che restano sul campo: Lama rovente, Niente sprechi, Custode, Terra
## fertile, e i punti che servono a Imboscata e a Pesca a strascico. È un pezzo del
## combattimento: i segnali sono i suoi. Le passive accese le dice la Squadra
## (active_passives_changed).

const Effect := PassiveData.Effect
## Ogni quanti fotogrammi si ridice dove sono le cose sul campo.
const SPOT_FRAMES: int = 10
## Quanto è largo, al più, il cono di una mossa per i rovi (parte della sua lunghezza).
const CONE_REACH: float = 0.35
## Quanto un'area ricominciata si ricorda oltre la sua durata.
const KEPT_MARGIN: float = 1.0

var _combat: CombatSystem
var _passives: Array[PassiveData] = []
## Trapianto: chi lascia il corrotto con tutto quello che colpisce, e l'elemento del ciuffo.
var grafts: PackedInt32Array = PackedInt32Array()
var graft_element: TypeData
var _lent: Dictionary[int, TypeData] = {}
## Goloso: la mossa che, partendo, toglie uno stato (-1 = nessuna).
var appetite: int = -1
## Le passive che valgono per la prossima partenza di una mossa (Sull'incudine).
var knacks: Dictionary[int, PassiveData.Effect] = {}
## Custode: le cose già ricominciate [cosa, secondi che restano da ricordarla].
var _kept: Array[Array] = []
## Niente sprechi: quanto scudo ha già ognuno (-1 = il domatore), e per quanto.
var _spare: Dictionary[int, float] = {}
var _spare_left: Dictionary[int, float] = {}
## Attaccaticcio: le trappole addosso a ogni mostro (le stesse voci di quelle a terra).
var _carried: Dictionary[int, Array] = {}
var _frames: int = 0
var _hideouts: PackedVector2Array = PackedVector2Array()
var _branches: PackedVector2Array = PackedVector2Array()
var _snags: PackedVector2Array = PackedVector2Array()


func _init(combat: CombatSystem) -> void:
	_combat = combat


func choose(passives: Array[PassiveData]) -> void:
	_passives = passives
	_frames = 0


func with(monster: int, effect: Effect) -> PassiveData:
	var passive: PassiveData = _passives[monster] if monster >= 0 and monster < _passives.size() else null
	return passive if passive != null and passive.effect == effect else null


func _anyone(effect: Effect) -> bool:
	return _passives.any(func(passive: PassiveData) -> bool: return passive != null and passive.effect == effect)


func advance(sim_delta: float) -> void:
	for k: int in range(_kept.size() - 1, -1, -1):
		_kept[k][1] -= sim_delta
		if _kept[k][1] <= 0.0:
			_kept.remove_at(k)
	for who: int in _spare_left.keys():
		_spare_left[who] -= sim_delta
		if _spare_left[who] <= 0.0:
			drop_spare(who)
	_pick_up()
	if sim_delta > 0.0:
		_rub(sim_delta)
	if _frames <= 0:
		_frames = SPOT_FRAMES
		_tell_spots()
	_frames -= 1


# --- Lama rovente ------------------------------------------------------------

## La Squadra dice che stato presta il mostro alla mossa slot (null = niente).
func on_state_lent(slot: int, element: TypeData) -> void:
	if element == null:
		_lent.erase(slot)
	else:
		_lent[slot] = element


func lend(slot: int, attack: AttackInfo) -> void:
	if appetite == slot:
		appetite = -1
		attack.eats_state = true
	if knacks.has(slot):
		attack.topples_held = knacks[slot] == Effect.ANVIL
		if knacks[slot] == Effect.SEES_STARS and with(attack.source, Effect.SEES_STARS) != null:
			attack.confuse_seconds = with(attack.source, Effect.SEES_STARS).seconds
		knacks.erase(slot)
	if grafts.has(attack.source) and graft_element != null:
		attack.lend_corruption(graft_element)
	if _lent.has(slot):
		attack.lend_state(_lent[slot], attack.affinity)


## Compagnone: quello che giver dà al mostro m lo riceve anche il più vicino (-1 = nessuno).
func shares_with(m: int, giver: int) -> int:
	if m < 0 or giver < 0 or giver == m or with(m, Effect.GOOD_MATE) == null:
		return -1
	var best: int = -1
	var places: PackedVector2Array = _combat._monster_positions
	for mate: int in places.size():
		if mate != m and not ReserveSystem.is_out(_combat._field, mate) and _combat._life_shares.get(mate, 1.0) > 0.0 and (best < 0 or places[mate].distance_to(places[m]) < places[best].distance_to(places[m])):
			best = mate
	return best


# --- Niente sprechi ----------------------------------------------------------

## Il mostro healer sta per curare who (-1 = il domatore) di share della sua vita massima:
## quello che avanza diventa scudo.
func healed(healer: int, who: int, share: float) -> void:
	var mate: int = shares_with(who, healer)
	if mate >= 0:
		_combat.monster_heal_requested.emit(mate, share)
	var saver: PassiveData = with(healer, Effect.NO_WASTE)
	if saver == null:
		return
	var life: float = _combat._tamer_life if who < 0 else _combat._life_shares.get(who, 1.0)
	var over: float = share - maxf(1.0 - life, 0.0)
	if over <= 0.0:
		return
	_spare[who] = minf(_spare.get(who, 0.0) + over, saver.bonus)
	_spare_left[who] = saver.seconds
	if who >= 0:
		_combat.monster_shield_requested.emit(who, _spare[who], saver.seconds, 1.0, 0)
	else:
		_combat._raise_spare_guard(_spare[who], saver.seconds)


## Lo scudo di who è finito o si è rotto.
func drop_spare(who: int) -> void:
	_spare.erase(who)
	_spare_left.erase(who)


# --- Custode -----------------------------------------------------------------

## Una cosa della squadra sta finendo nel punto at, dopo seconds secondi: vero se la
## Custode è lì vicino e la fa ricominciare, una volta sola.
func keeps(thing: Variant, at: Vector2, seconds: float) -> bool:
	for k: int in _passives.size():
		var keeper: PassiveData = with(k, Effect.KEEPER)
		if keeper == null or k >= _combat._monster_positions.size() or _combat._monster_positions[k].distance_to(at) > keeper.radius:
			continue
		for kept: Array in _kept:
			if is_same(kept[0], thing):
				return false
		_kept.append([thing, seconds + KEPT_MARGIN])
		return true
	return false


# --- Terra fertile -----------------------------------------------------------

## La mossa di un compagno passa sui rovi di chi ha la passiva: prendono il suo elemento.
func feed_brambles(monster: int, technique: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	if technique.type == null or _combat._brambles.is_empty() or not _anyone(Effect.FERTILE_GROUND):
		return
	var reach: float = size
	match shape:
		TechniqueData.Shape.LINE:
			reach = size * 0.5
		TechniqueData.Shape.CONE:
			reach = a.distance_to(b) * CONE_REACH
		_:
			b = a
	for bramble: CombatSystem.Bramble in _combat._brambles:
		if bramble.source == monster or bramble.burn[6] == technique.type or with(bramble.source, Effect.FERTILE_GROUND) == null or not _combat._bramble_touches(bramble, a, b, reach):
			continue
		var sting: AttackInfo = bramble.burn[3]
		sting.attack_type = technique.type
		sting.leaves_mark = true
		sting.sown = true
		if sting.trace != null:
			sting.trace.tint = null
		bramble.burn[6] = technique.type
		_combat._show_again(bramble.burn)


# --- Dove sono le cose sul campo ---------------------------------------------

func _spots_now() -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for trap: Array in _combat._traps:
		spots.append(trap[0])
	for burn: Array in _combat._burns:
		spots.append((burn[0] as Vector2).lerp(burn[1], 0.5))
	for area: CombatSystem.LivingArea in _combat._living:
		spots.append(area.a.lerp(area.b, 0.5) if area.shape == TechniqueData.Shape.LINE else area.a)
	for barrier: CombatSystem.Barrier in _combat._barriers:
		if barrier.small:
			continue
		spots.append(barrier.info.center)
	for spring: CombatSystem.Spring in _combat._springs:
		spots.append(spring.center)
	return spots


func _tell_spots() -> void:
	var branches: PackedVector2Array = _spots_now() if _anyone(Effect.AGAINST_BRANCH) else PackedVector2Array()
	if branches != _branches:
		_branches = branches
		_combat.branches_told.emit(branches)
	var hideouts: PackedVector2Array = _spots_now() if _anyone(Effect.AMBUSH) else PackedVector2Array()
	if hideouts != _hideouts:
		_hideouts = hideouts
		_combat.hideouts_changed.emit(hideouts)
	var snags: PackedVector2Array = PackedVector2Array()
	if _anyone(Effect.TRAWL):
		for trap: Array in _combat._traps:
			snags.append(trap[0])
		for bramble: CombatSystem.Bramble in _combat._brambles:
			snags.append((bramble.burn[0] as Vector2).lerp(bramble.burn[1], 0.5))
	if snags != _snags:
		_snags = snags
		_combat.snags_changed.emit(snags)


# --- Strofina tutto ----------------------------------------------------------

## Ogni quanto una cosa strofinata carica chi la tocca, e quanto è largo il tocco di una creatura.
const RUB_TICK: float = 0.4
const CREATURE_TOUCH: float = 0.7
var _spark: TypeData = load("res://data/types/lightning.tres")

var _creatures: PackedVector2Array = PackedVector2Array()
var _creature_groups: PackedInt64Array = PackedInt64Array()
## Le cose già strofinate: chi -> [mostro, secondi di scossa che restano, prossimo tocco].
var _rubbed: Dictionary[Variant, Array] = {}


func saw_creatures(positions: PackedVector2Array, groups: PackedInt64Array) -> void:
	_creatures = positions
	_creature_groups = groups


# Le cose della squadra, coi loro pezzi: cosa -> [[forma, a, b, misura], ...]. I rovi di uno stesso
# mostro, e i pezzi di una stessa mossa, sono una cosa sola.
func _things() -> Dictionary[Variant, Array]:
	var out: Dictionary[Variant, Array] = {}
	var add: Callable = func(key: Variant, piece: Array) -> void:
		if not out.has(key):
			out[key] = []
		(out[key] as Array).append(piece)
	for burn: Array in _combat._burns:
		var hit: AttackInfo = burn[3]
		if hit.source >= 0:
			add.call([hit.source, hit.technique], [burn[7], burn[0], burn[1], burn[2]])
	for area: CombatSystem.LivingArea in _combat._living:
		add.call(area, [area.shape, area.a, area.b, area.size])
	for trap: Array in _combat._traps:
		add.call(Vector3(trap[0].x, trap[0].y, 1.0), [TechniqueData.Shape.CIRCLE, trap[0], trap[0], trap[1]])
	for wire: Array in _combat._wires:
		add.call(Vector4(wire[0].x, wire[0].y, wire[1].x, wire[1].y), [TechniqueData.Shape.LINE, wire[0], wire[1], wire[2]])
	for spring: CombatSystem.Spring in _combat._springs:
		add.call(spring, [TechniqueData.Shape.CIRCLE, spring.center, spring.center, spring.radius])
	for barrier: CombatSystem.Barrier in _combat._barriers:
		if barrier.small:
			continue
		var info: BarrierInfo = barrier.info
		if info.ring:
			add.call(barrier, [TechniqueData.Shape.CIRCLE, info.center, info.center, info.radius + info.thickness])
		else:
			var ends: PackedVector2Array = info.ends()
			add.call(barrier, [TechniqueData.Shape.LINE, ends[0], ends[1], info.thickness * 2.0])
	for k: int in _creatures.size():
		add.call(_creature_groups[k], [TechniqueData.Shape.CIRCLE, _creatures[k], _creatures[k], CREATURE_TOUCH])
	return out


# Chi ha la passiva passa sopra una cosa della squadra: il pelo si carica, e per un po' chi la tocca
# resta carico. Una volta per cosa.
func _rub(sim_delta: float) -> void:
	if not _anyone(Effect.RUBS_ALL):
		_rubbed.clear()
		return
	var things: Dictionary[Variant, Array] = _things()
	for key: Variant in _rubbed.keys():
		if not things.has(key):
			_rubbed.erase(key)
	for m: int in _passives.size():
		var rubs: PassiveData = with(m, Effect.RUBS_ALL)
		if rubs == null or m >= _combat._monster_positions.size():
			continue
		var at: Vector2 = _combat._monster_positions[m]
		for key: Variant in things:
			if not _rubbed.has(key) and (things[key] as Array).any(func(piece: Array) -> bool: return _reaches(piece, at, rubs.radius)):
				_rubbed[key] = [m, rubs.seconds, 0.0]
				_combat.thing_rubbed.emit(m, rubs.count)
	for key: Variant in _rubbed:
		var rub: Array = _rubbed[key]
		if rub[1] <= 0.0:
			continue
		rub[1] -= sim_delta
		rub[2] -= sim_delta
		if rub[2] > 0.0 or with(rub[0], Effect.RUBS_ALL) == null:
			continue
		rub[2] = RUB_TICK
		for piece: Array in things[key]:
			var shock: AttackInfo = AttackInfo.new(0.0, _spark, false)
			shock.source = rub[0]
			shock.leaves_mark = false
			shock.lend_state(_spark, 1.0)
			_combat.area_damage_requested.emit(piece[0], piece[1], piece[2], piece[3], shock)


# Se at tocca quel pezzo di campo, con un margine.
static func _reaches(piece: Array, at: Vector2, margin: float) -> bool:
	if piece[0] == TechniqueData.Shape.LINE:
		return Geometry2D.get_closest_point_to_segment(at, piece[1], piece[2]).distance_to(at) <= (piece[3] as float) * 0.5 + margin
	if piece[0] == TechniqueData.Shape.CONE:
		return (piece[1] as Vector2).lerp(piece[2], 0.5).distance_to(at) <= (piece[1] as Vector2).distance_to(piece[2]) * CONE_REACH + margin
	return (piece[1] as Vector2).distance_to(at) <= (piece[3] as float) + margin


# --- Attaccaticcio -----------------------------------------------------------

## Quante trappole sono addosso a qualcuno: sono ancora cose della squadra.
func carried_count() -> int:
	var count: int = 0
	for held: Array in _carried.values():
		count += held.size()
	return count


# Chi ha la passiva si porta via le trappole su cui passa, fino a count. Se la perde, o esce, le
# lascia dov'è.
func _pick_up() -> void:
	for m: int in _carried.keys():
		if with(m, Effect.STICKY) == null:
			_let_go(m)
	for m: int in _passives.size():
		var sticky: PassiveData = with(m, Effect.STICKY)
		if sticky == null or _combat._traps.is_empty() or m >= _combat._monster_positions.size():
			continue
		var held: Array = _carried.get(m, [])
		for k: int in range(_combat._traps.size() - 1, -1, -1):
			var trap: Array = _combat._traps[k]
			# Quella chiusa su qualcuno resta lì.
			if held.size() >= sticky.count or trap[6] > 0.0 or (trap[0] as Vector2).distance_to(_combat._monster_positions[m]) > trap[1] + sticky.radius:
				continue
			_combat._traps.remove_at(k)
			_combat.trap_removed.emit(trap[0])
			held.append(trap)
			_carried[m] = held
			_combat.carried_traps_changed.emit(m, held.size())
			_combat.traps_changed.emit(_combat._traps.size())


func _let_go(m: int) -> void:
	for trap: Array in _carried[m]:
		if m < _combat._monster_positions.size():
			trap[0] = _combat._free_spot(_combat._monster_positions[m])
			_combat._traps.append(trap)
			_combat.trap_placed.emit(trap[0], trap[1], trap[3], trap[5])
	_carried.erase(m)
	_combat.carried_traps_changed.emit(m, 0)
	_combat.traps_changed.emit(_combat._traps.size())


## Il mostro m ha colpito quest'area: le trappole che ha addosso scattano tutte sul nemico più
## vicino che ha preso.
func spring_carried(m: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	if not _carried.has(m) or _combat.horde == null:
		return
	var victim: Vector2 = _struck(shape, a, b, size)
	if not victim.is_finite():
		return
	var held: Array = _carried[m]
	_carried.erase(m)
	_combat.carried_traps_changed.emit(m, 0)
	var respawns: Array = []
	for trap: Array in held:
		trap[0] = victim
		_combat._fire_trap(trap, victim, respawns)
		_combat.trap_sprung.emit(victim)
	for respawn: Array in respawns:
		var from: Array = respawn[1]
		_combat._place_trap(respawn[0], from[1], from[4], from[2], true, from[11])


# Il nemico più vicino all'inizio dell'area fra quelli che ci stanno dentro (INF = nessuno).
func _struck(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> Vector2:
	if shape != TechniqueData.Shape.LINE and shape != TechniqueData.Shape.CONE:
		return _combat.horde.nearest_enemy_position(a, size)
	var direction: Vector2 = (b - a).normalized()
	var length: float = a.distance_to(b)
	var least: float = 0.0
	for k: int in 12:
		var near: Vector2 = _combat.horde.nearest_enemy_position(a, length, least)
		if not near.is_finite():
			return near
		if HordeSeeds.covers(near, shape, a, direction, length, size, deg_to_rad(size) * 0.5):
			return near
		least = near.distance_to(a) + 0.05
	return Vector2.INF
