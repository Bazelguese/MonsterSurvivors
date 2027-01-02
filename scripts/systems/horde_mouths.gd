class_name HordeMouths
extends RefCounted
## Le bocche della stella canestro nell'orda (GaugeData.Fill.MOUTHS): chi tengono, i morsi, chi cade nella presa; la rete di
## With Open Arms, i morsi di Bite Off More Than You Can Chew e La quarta bocca. È un pezzo dell'orda: i segnali sono i
## suoi.

## Per quanto si rinnova ogni volta lo stare fermo.
const HOLD: float = 0.25
## Oltre la sua portata, quanto lascia scappare prima di aprire una bocca.
const SLACK: float = 3.0
## Fra un morso e l'altro: quando la rete si chiude, e per il boccone troppo grosso.
const CLOSE_EVERY: float = 0.12
const CHEW_EVERY: float = 0.25
## La quarta bocca: quanto vicino deve arrivare un élite, oltre al suo corpo.
const NEAR: float = 1.2
const STATES: int = Horde.STATUS_SLOW | Horde.STATUS_ARMOR_BROKEN | Horde.STATUS_BURN | Horde.STATUS_UNBALANCED | Horde.STATUS_TERROR | Horde.STATUS_WEAKENED | Horde.STATUS_CONFUSED | Horde.STATUS_CHARGED

## Com'è adesso una stella: lo dice la Squadra.
class Eater:
	var at: Vector2 = Vector2.ZERO
	var reach: float = 8.0
	var mouths: int = 1
	var hold: float = 6.0
	var element: TypeData
	var affinity: float = 1.0
	## La quarta bocca, se è pronta: il suo morso, e chi scappa.
	var fourth: PassiveData
	var fourth_bite: float = 0.0
	var wide: float = 1.0

class Grip:
	var owner: int = -1
	var mouth: int = 0
	var uid: int = -1
	var left: float = 0.0
	var total: float = 1.0
	## Ha addosso uno stato, oltre alla corruzione delle bocche.
	var spiced: bool = false
	## È nella rete: si chiude con lei.
	var net: Net

## La rete di With Open Arms.
class Net:
	var owner: int = -1
	var at: Vector2 = Vector2.ZERO
	var way: Vector2 = Vector2.RIGHT
	var reach: float = 0.0
	var half: float = 0.0
	var left: float = 0.0
	var total: float = 1.0
	var most: int = 0
	var bite: AttackInfo
	var mouths: int = 1

## I morsi ancora da dare a uno: della rete che si è chiusa, o del boccone troppo grosso.
class Chew:
	var owner: int = -1
	var uid: int = -1
	var bites: int = 0
	var given: int = 0
	var wait: float = 0.0
	var every: float = CLOSE_EVERY
	var growth: float = 0.0
	var bite: AttackInfo
	## Bite Off More: quanti regali vale se cade (0 = è la rete).
	var times: float = 0.0
	var where: Vector2 = Vector2.ZERO

var _horde: Horde
var eaters: Dictionary[int, Eater] = {}
var grips: Array[Grip] = []
var nets: Array[Net] = []
var chews: Array[Chew] = []
## Chi ogni bocca ha appena lasciato: [di chi, quale bocca] -> numero del nemico.
var _last: Dictionary[Array, int] = {}
var _told: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


func tended(m: int, eater: Eater) -> void:
	eaters[m] = eater


## La stella m non c'è più, o non può tenere nessuno: lascia tutti.
func dropped(m: int) -> void:
	eaters.erase(m)
	let_go(m)
	nets = nets.filter(func(net: Net) -> bool: return net.owner != m)
	chews = chews.filter(func(chew: Chew) -> bool: return chew.owner != m)


func let_go(m: int) -> void:
	grips = grips.filter(func(grip: Grip) -> bool: return grip.owner != m)


func _index(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


func grip_of(uid: int) -> Grip:
	for grip: Grip in grips:
		if grip.uid == uid:
			return grip
	return null


func _holding(m: int, mouth: int) -> Grip:
	for grip: Grip in grips:
		if grip.owner == m and grip.mouth == mouth and grip.net == null:
			return grip
	return null


func _can_hold(i: int) -> bool:
	return _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0 and not _horde._is_airborne(i) and _horde._bell.inside[i] < 0 and grip_of(_horde._uid[i]) == null


# --- Abbraccio ------------------------------------------------------------------

## Le bocche di m si muovono: chi ha qualcuno lo morde, chi è libera (open) afferra il più vicino; se c'è solo un élite,
## morde lui. Risponde verso chi (INF = nessuno).
func hug(m: int, from: Vector2, attack: AttackInfo, open: PackedByteArray) -> Vector2:
	var eater: Eater = eaters.get(m)
	if eater == null:
		return Vector2.INF
	var aimed: Vector2 = Vector2.INF
	for mouth: int in eater.mouths:
		var grip: Grip = _holding(m, mouth)
		if grip == null and mouth < open.size() and open[mouth] == 1:
			grip = _grab(m, mouth, from, eater)
		var i: int = _index(grip.uid) if grip != null else -1
		if i < 0:
			if mouth >= open.size() or open[mouth] == 0:
				continue
			i = _near_elite(from, eater.reach)
			if i < 0:
				continue
		var at: Vector2 = _horde._pos[i]
		var big: bool = _horde._elite_id[i] >= 0
		aimed = at
		_bite(i, attack.with_damage(attack.damage))
		_horde.mouth_bit.emit(m, mouth, at, big)
		if big:
			_horde.mouth_bit_elite.emit(m, mouth, at)
	return aimed


func _bite(i: int, bite: AttackInfo) -> void:
	bite.single_target = true
	var at: Vector2 = _horde._pos[i]
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.05, bite)


func _grab(m: int, mouth: int, from: Vector2, eater: Eater) -> Grip:
	var best: int = -1
	var nearest: float = INF
	for i: int in _horde._mixed.around(from, eater.reach):
		if not _can_hold(i):
			continue
		# Chi ha appena lasciato, solo se non c'è altro.
		var gap: float = _horde._pos[i].distance_to(from) + (1000.0 if _last.get([m, mouth], -1) == _horde._uid[i] else 0.0)
		if gap < nearest:
			nearest = gap
			best = i
	return _take(m, mouth, best, eater, eater.hold, null) if best >= 0 else null


func _take(m: int, mouth: int, i: int, eater: Eater, seconds: float, net: Net) -> Grip:
	var grip: Grip = Grip.new()
	grip.owner = m
	grip.mouth = mouth
	grip.uid = _horde._uid[i]
	grip.left = seconds
	grip.total = maxf(seconds, 0.01)
	grip.net = net
	grip.spiced = _horde._status[i] & STATES != 0
	grips.append(grip)
	var dose: AttackInfo = AttackInfo.new(0.0, eater.element, false)
	dose.source = m
	dose.affinity = eater.affinity
	dose.lend_state(eater.element, eater.affinity)
	dose.corrupt_seconds = maxf(dose.corrupt_seconds, seconds)
	_horde._set_hitter(m, null)
	_horde._apply_attack_states(i, dose)
	return grip


func _near_elite(from: Vector2, reach: float) -> int:
	var best: int = -1
	var nearest: float = INF
	for i: int in _horde._mixed.around(from, reach):
		if _horde._elite_id[i] >= 0 and _horde._hp[i] > 0.0 and _horde._pos[i].distance_to(from) < nearest:
			nearest = _horde._pos[i].distance_to(from)
			best = i
	return best


## Il nemico i è caduto, chiunque sia stato: se una bocca lo teneva, è un pasto.
func fell(i: int) -> void:
	var uid: int = _horde._uid[i]
	for chew: Chew in chews:
		if chew.uid == uid:
			chew.where = _horde._pos[i]
	var grip: Grip = grip_of(uid)
	if grip == null:
		return
	grips.erase(grip)
	_horde._notes.count(&"EATEN", grip.owner)
	_horde.mouth_fed.emit(grip.owner, grip.mouth, _horde._pos[i], grip.spiced or _horde._status[i] & STATES != 0, 1.0)


# --- Le firme ---------------------------------------------------------------------

## With Open Arms: la rete di m si apre da at verso way; attack è il morso di quando si chiude.
func open_net(m: int, move: TechniqueData, attack: AttackInfo, at: Vector2, way: Vector2) -> void:
	if not eaters.has(m):
		return
	nets = nets.filter(func(old: Net) -> bool: return old.owner != m)
	var net: Net = Net.new()
	net.owner = m
	net.at = at
	net.way = way.normalized() if way.length_squared() > 0.0001 else Vector2.RIGHT
	net.reach = move.attack_range
	net.half = deg_to_rad(move.angle_degrees) * 0.5
	net.left = move.duration
	net.total = maxf(move.duration, 0.01)
	net.most = move.net_holds
	net.bite = attack
	net.mouths = eaters[m].mouths
	nets.append(net)


func _in_net(net: Net, i: int) -> bool:
	var to: Vector2 = _horde._pos[i] - net.at
	return to.length() <= net.reach + _horde._radius[i] and (to.length() < 0.5 or absf(net.way.angle_to(to)) <= net.half)


func _spread(sim_delta: float) -> void:
	for k: int in range(nets.size() - 1, -1, -1):
		var net: Net = nets[k]
		net.left -= sim_delta
		if net.left <= 0.0:
			nets.remove_at(k)
			_close(net)
			continue
		var held: int = grips.filter(func(grip: Grip) -> bool: return grip.net == net).size()
		for i: int in _horde._mixed.around(net.at, net.reach):
			if not _in_net(net, i):
				continue
			if _horde._elite_id[i] >= 0:
				_horde._apply_statuses(i, net.bite.technique.slow_fraction, net.bite.technique.slow_seconds, 0.0)
			elif held < net.most and _can_hold(i):
				_take(net.owner, held % net.mouths, i, eaters[net.owner], net.left + CLOSE_EVERY * (net.mouths + 1), net)
				held += 1


# Si richiude: un morso da ogni bocca, a tutti quelli che ha dentro.
func _close(net: Net) -> void:
	for grip: Grip in grips:
		if grip.net == net:
			_chew(net.owner, grip.uid, net.mouths, 0.0, net.bite, CLOSE_EVERY)


func _chew(m: int, uid: int, bites: int, growth: float, bite: AttackInfo, every: float) -> Chew:
	var chew: Chew = Chew.new()
	chew.owner = m
	chew.uid = uid
	chew.bites = bites
	chew.growth = growth
	chew.bite = bite
	chew.every = every
	chews.append(chew)
	return chew


## Bite Off More Than You Can Chew: le bocche di m lasciano tutto e si buttano su chi sta in at, entro radius. Il primo
## morso è il colpo di lancio, blow.
func mouthful(m: int, move: TechniqueData, blow: AttackInfo, at: Vector2, radius: float) -> void:
	if not eaters.has(m):
		# Senza bocche è un morso solo.
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, blow)
		return
	let_go(m)
	var prey: int = -1
	var nearest: float = INF
	for i: int in _horde._mixed.around(at, radius):
		if _horde._pos[i].distance_to(at) < nearest:
			nearest = _horde._pos[i].distance_to(at)
			prey = i
	var uid: int = _horde._uid[prey] if prey >= 0 else -1
	var chew: Chew = null
	if uid >= 0:
		chew = _chew(m, uid, eaters[m].mouths, move.bite_growth, blow.with_damage(blow.damage), CHEW_EVERY)
		chew.bite.can_react = false
		chew.times = move.gift_times
		chew.given = 1
		chew.wait = CHEW_EVERY
		chew.where = _horde._pos[prey]
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, blow)


func _eat(sim_delta: float) -> void:
	for k: int in range(chews.size() - 1, -1, -1):
		var chew: Chew = chews[k]
		chew.wait -= sim_delta
		var i: int = _index(chew.uid)
		if i >= 0 and chew.wait <= 0.0 and chew.given < chew.bites:
			chew.wait = chew.every
			var bite: AttackInfo = chew.bite.with_damage(chew.bite.damage * (1.0 + chew.growth * chew.given))
			var grip: Grip = grip_of(chew.uid)
			if grip != null and grip.net != null:
				grip.mouth = chew.given
			chew.given += 1
			_horde.mouth_bit.emit(chew.owner, chew.given - 1, _horde._pos[i], chew.times > 0.0)
			_bite(i, bite)
			i = _index(chew.uid)
		if i >= 0 and chew.given < chew.bites:
			continue
		chews.erase(chew)
		if chew.times <= 0.0:
			_open(chew.uid)
			continue
		if i < 0:
			_horde._notes.count(&"EATEN", chew.owner)
			for mouth: int in chew.bites:
				_horde.mouth_fed.emit(chew.owner, mouth, chew.where, false, chew.times)
		_horde.mouthful_over.emit(chew.owner, i < 0)


# Chi è finito nella rete e non è caduto se ne va.
func _open(uid: int) -> void:
	grips = grips.filter(func(grip: Grip) -> bool: return grip.uid != uid)


# --- La quarta bocca ----------------------------------------------------------------

func _smile(m: int, eater: Eater) -> void:
	for i: int in _horde._mixed.around(eater.at, NEAR + eater.wide):
		if _horde._elite_id[i] < 0 or _horde._hp[i] <= 0.0:
			continue
		var passive: PassiveData = eater.fourth
		eater.fourth = null
		var bite: AttackInfo = AttackInfo.new(eater.fourth_bite, eater.element, false)
		bite.source = m
		bite.affinity = eater.affinity
		var at: Vector2 = _horde._pos[i]
		_bite(i, bite)
		var scare: AttackInfo = AttackInfo.new(0.0, null, false)
		scare.source = m
		scare.leaves_mark = false
		scare.terror_seconds = passive.seconds
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, eater.at, eater.at, passive.radius, scare)
		_horde.fourth_mouth_bit.emit(m, at, passive.radius)
		return


# --- Il tempo -----------------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if eaters.is_empty() and not _told:
		return
	if sim_delta > 0.0:
		_spread(sim_delta)
		_keep(sim_delta)
		_eat(sim_delta)
		for m: int in eaters:
			if eaters[m].fourth != null:
				_smile(m, eaters[m])
	_tell()


func _keep(sim_delta: float) -> void:
	for k: int in range(grips.size() - 1, -1, -1):
		var grip: Grip = grips[k]
		var i: int = _index(grip.uid)
		grip.left -= sim_delta
		var eater: Eater = eaters.get(grip.owner)
		if i < 0 or eater == null or grip.left <= 0.0 or _horde._is_airborne(i) or grip.net == null and (grip.mouth >= eater.mouths or _horde._pos[i].distance_to(eater.at) > eater.reach + SLACK):
			_last[[grip.owner, grip.mouth]] = grip.uid
			grips.remove_at(k)
			continue
		grip.spiced = _horde._status[i] & STATES != 0
		_horde._knock[i] = Vector2.ZERO
		_horde._stun_left[i] = maxf(_horde._stun_left[i], HOLD)
		if _horde._status[i] & Horde.STATUS_STUN == 0:
			_horde._status[i] |= Horde.STATUS_STUN
			_horde._write_look(i)


func _tell() -> void:
	var rows: Array[Array] = []
	for grip: Grip in grips:
		var i: int = _index(grip.uid)
		if i >= 0:
			rows.append([grip.owner, grip.mouth, _horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, clampf(grip.left / grip.total, 0.0, 1.0), grip.net != null])
	var open: Array[Array] = []
	for net: Net in nets:
		open.append([net.owner, net.at, net.way, net.half, net.reach, clampf(net.left / net.total, 0.0, 1.0), rows.filter(func(row: Array) -> bool: return row[0] == net.owner and row[5]).size(), net.most])
	_told = not rows.is_empty() or not open.is_empty()
	_horde.mouths_told.emit(rows, open)


func clear() -> void:
	grips.clear()
	nets.clear()
	chews.clear()
	_last.clear()
	_told = true
