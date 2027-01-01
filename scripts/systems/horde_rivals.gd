class_name HordeRivals
extends RefCounted
## I rivali del grillo lottatore (GaugeData.Fill.STREAK): chi ha sfidato ognuno, da quanto, e chi sta a
## guardare (Ringside). Con loro Rissa, la mossa di chi entra con Cambio! e chi scappa da Face the Music. È un
## pezzo dell'orda: i segnali sono i suoi.

## Quanto dev'essere lontano un rivale, in volte la distanza a cui lo si sceglie, perché l'incontro finisca lì.
const LEASH: float = 2.2
## Il cerchio di chi guarda, attorno al rivale.
const RING: float = 2.5

class Bout:
	var uid: int = 0
	var elite: bool = false
	var left: float = 0.0
	## Fra quanto può cercarne un altro.
	var rest: float = 0.0
	var gauge: GaugeData

var _horde: Horde
var bouts: Dictionary[int, Bout] = {}
var brawlers: Dictionary[int, PassiveData] = {}
## Cambio!: chi è entrato, e il rivale che gli hanno lasciato.
var openers: Dictionary[int, int] = {}
## Chi guarda, e l'incontro di chi.
var _watched: Dictionary[int, int] = {}


func _init(horde: Horde) -> void:
	_horde = horde


func _index(uid: int) -> int:
	if uid == 0:
		return -1
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


## Il grillo m è in at e cerca, o segue, il suo rivale. Risponde con rival_told; se il tempo finisce, con
## rival_lost.
func seek(m: int, at: Vector2, gauge: GaugeData, sim_delta: float) -> void:
	if not bouts.has(m):
		bouts[m] = Bout.new()
	var bout: Bout = bouts[m]
	bout.gauge = gauge
	bout.rest = maxf(bout.rest - sim_delta, 0.0)
	var i: int = _index(bout.uid)
	if i >= 0:
		bout.left -= sim_delta
		if bout.left <= 0.0:
			_end(m)
			_horde.rival_lost.emit(m)
			i = -1
		elif _horde._pos[i].distance_to(at) > gauge.reach * LEASH and not bout.elite:
			_end(m)
			i = -1
	elif bout.uid != 0:
		_end(m)
	if i < 0 and bout.rest <= 0.0:
		i = _choose(at, gauge.reach)
		if i >= 0:
			challenge(m, i, gauge)
	var tall: float = _horde._kind_draw_half[_horde._type[i]] * 2.0 if i >= 0 else 0.0
	_horde.rival_told.emit(m, _horde._pos[i] if i >= 0 else Vector2.INF, tall, bout.uid)


func _choose(at: Vector2, reach: float) -> int:
	var best: int = _horde._crowd.biggest(at, reach)
	if best >= 0 and _horde._elite_id[best] >= 0:
		return best
	var far: int = _horde._crowd.biggest(at, reach * 2.0)
	return far if far >= 0 and _horde._elite_id[far] >= 0 else best


func challenge(m: int, i: int, gauge: GaugeData) -> void:
	if not bouts.has(m):
		bouts[m] = Bout.new()
	var bout: Bout = bouts[m]
	bout.gauge = gauge
	bout.uid = _horde._uid[i]
	bout.elite = _horde._elite_id[i] >= 0
	bout.left = gauge.elite_seconds if bout.elite else gauge.hold_seconds
	bout.rest = 0.0


func _end(m: int) -> void:
	bouts[m].uid = 0
	bouts[m].rest = bouts[m].gauge.seconds_each if bouts[m].gauge != null else 0.0


func forget(m: int) -> void:
	bouts.erase(m)


## Il nemico i è appena caduto: se era un rivale, l'incontro è vinto, chiunque sia stato.
func died(i: int) -> void:
	var uid: int = _horde._uid[i]
	_watched.erase(uid)
	for who: int in openers.keys():
		if openers[who] == uid:
			openers.erase(who)
	for m: int in bouts:
		if bouts[m].uid != uid:
			continue
		var elite: bool = bouts[m].elite
		_end(m)
		_horde._notes.count(&"RIVALS_BEATEN", m)
		if elite:
			_horde._notes.count(&"ELITE_RIVALS", m)
		_brawl(m)
		_horde.rival_fell.emit(m, elite)


# Rissa: caduto il rivale di m, chi guardava se la prende con chi ha vicino.
func _brawl(m: int) -> void:
	for uid: int in _watched.keys():
		if _watched[uid] != m:
			continue
		_watched.erase(uid)
		var i: int = _index(uid)
		if i < 0:
			continue
		_horde._wiles.stop_watching(i)
		if brawlers.has(m):
			_brawling[uid] = m


# Chi va confuso: fuori dal giro in cui è caduto il rivale.
var _brawling: Dictionary[int, int] = {}


func advance() -> void:
	if _brawling.is_empty():
		return
	var angry: Dictionary[int, int] = _brawling
	_brawling = {}
	for uid: int in angry:
		var i: int = _index(uid)
		if i < 0 or not brawlers.has(angry[uid]):
			continue
		var brawl: AttackInfo = AttackInfo.new(0.0, null, false)
		brawl.leaves_mark = false
		brawl.source = angry[uid]
		brawl.confuse_seconds = brawlers[angry[uid]].seconds
		_horde._set_hitter(brawl.source, null)
		_horde._apply_attack_states(i, brawl)
		_horde._write_look(i)


# --- Ringside -----------------------------------------------------------------

## Il salto in mezzo al gruppo attorno ad at: il più grosso è il rivale e brucia, gli altri guardano.
func ringside(attack: AttackInfo, at: Vector2, radius: float) -> void:
	var move: TechniqueData = attack.technique
	var star: int = _horde._crowd.biggest(at, radius)
	if star < 0:
		return
	if bouts.has(attack.source) and bouts[attack.source].gauge != null:
		challenge(attack.source, star, bouts[attack.source].gauge)
	var lit: AttackInfo = AttackInfo.new(0.0, null, false)
	lit.leaves_mark = false
	lit.source = attack.source
	lit.lend_state(move.type, attack.affinity)
	_horde._set_hitter(attack.source, move)
	_horde._apply_attack_states(star, lit)
	_horde._write_look(star)
	var seats: Array[Vector2] = []
	for i: int in _horde._mixed.around(at, radius):
		if i != star and _horde._elite_id[i] < 0 and _horde._state[i] != Horde.STATE_DOWNED and not _horde._is_airborne(i):
			seats.append(Vector2(_horde._pos[i].distance_to(_horde._pos[star]), i))
	seats.sort()
	for k: int in mini(seats.size(), move.watch_most):
		var i: int = int(seats[k].y)
		_horde._wiles.watch(i, _horde._uid[star], move.watch_seconds * move.affinity_time, RING + _horde._radius[star])
		_watched[_horde._uid[i]] = attack.source


# --- Le mosse sul rivale --------------------------------------------------------

## Il mostro leaving esce, e al suo posto entra entering: gli lascia il rivale. Dov'è (INF = non ne aveva).
func tag(leaving: int, entering: int) -> void:
	var i: int = _index(bouts[leaving].uid) if bouts.has(leaving) else -1
	if i >= 0:
		openers[entering] = _horde._uid[i]
	forget(leaving)


## Cambio!: la mossa attack, la prima di chi è entrato, vale come su una debolezza per il nemico i?
func opens(i: int, attack: AttackInfo) -> bool:
	return openers.get(attack.source, 0) == _horde._uid[i] and attack.technique != null and attack.can_react and attack.damage > 0.0


func opened(attack: AttackInfo) -> void:
	openers.erase(attack.source)


## Il colpo attack ha preso il nemico i, che è vivo: chi ha poca vita scappa dalla musica.
func struck(i: int, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	if _horde._hp[i] > _horde._kind_max_hp[_horde._type[i]] * move.flees_below:
		return
	var fright: AttackInfo = AttackInfo.new(0.0, null, false)
	fright.leaves_mark = false
	fright.source = attack.source
	fright.terror_seconds = move.terror_seconds
	_horde._apply_attack_states(i, fright)
	_horde._write_look(i)


## Chi sta guardando adesso: [dove, quanto è alto].
func watchers() -> Array[Array]:
	var out: Array[Array] = []
	for uid: int in _watched.keys():
		var i: int = _index(uid)
		if i < 0 or _horde._wiles.ways[i] != HordeWiles.Way.WATCHING:
			_watched.erase(uid)
			continue
		out.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0])
	return out


func clear() -> void:
	bouts.clear()
	openers.clear()
	_watched.clear()
	_brawling.clear()
