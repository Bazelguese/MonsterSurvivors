class_name HordePoles
extends RefCounted
## I più e i meno del geco nell'orda (GaugeData.Fill.POLES): chi ha il segno, due opposti vicini che si tirano e si
## scontrano, due uguali che si respingono. Con loro High Five, Opposites Attract, Appiccicoso, la coda di Lascia la coda
## e Stesso segno. È un pezzo dell'orda: i segnali sono i suoi.

## Quanto vicini devono stare due nemici perché si scontrino, oltre ai loro corpi.
const TOUCH: float = 0.25
## Dopo quanto due che non riescono a toccarsi (un muro in mezzo) lasciano perdere, e per quanto.
const TUG_MOST: float = 3.0
const TIRED: float = 1.5
## Quanto più svelti volano con Opposites Attract.
const STRONG_PACE: float = 2.0
## High Five: da quanto la mossa non prende più nessuno, perché sia finita.
const FIVE_QUIET: float = 0.35
## Da quanto lontano due uguali si respingono, in volte la larghezza di uno scontro.
const REPEL: float = 2.0
## Stesso segno: quanto svelto si scosta chi ce l'ha uguale al domatore.
const AWAY_PACE: float = 7.0

## Com'è adesso un geco: lo dice la Squadra.
class Gecko:
	var most: int = 30
	var hold: float = 8.0
	var reach: float = 5.0
	## Uno scontro: quanto fa, quanto è largo.
	var damage: float = 0.0
	var radius: float = 1.0
	var element: TypeData
	var affinity: float = 1.0
	var pull: float = 9.0
	var push: float = 2.0
	## Quante coppie entro quanti secondi sono uno scontro grosso.
	var together: float = 0.6
	var big: int = 5
	## Appiccicoso, e Stesso segno col segno che ha adesso il domatore (0 = nessuno).
	var sticky: PassiveData
	var tamer_sign: int = 0
	var tamer_room: float = 0.0

class Pole:
	var owner: int = -1
	var sign: int = 1
	var left: float = 0.0
	var total: float = 1.0
	## Chi sta andando a prendere (il suo numero, -1 = nessuno), da quanto, e se lo cerca dovunque sia.
	var mate: int = -1
	var tug: float = 0.0
	var tired: float = 0.0
	var far: bool = false
	## Opposites Attract: il colpo dello scontro (null = quello di sempre).
	var blow: AttackInfo

## Due che restano attaccati: i loro numeri.
class Stuck:
	var a: int = -1
	var b: int = -1
	var left: float = 0.0
	var total: float = 1.0
	var share: float = 0.5
	var owner: int = -1

## La mossa a cui il geco ha battuto il cinque: chi ha preso finora, col segno.
class Five:
	var owner: int = -1
	var rider: HordeRiders.Rider
	var quiet: float = FIVE_QUIET
	var taken: PackedInt32Array = PackedInt32Array()
	var signs: PackedInt32Array = PackedInt32Array()

var _horde: Horde
var geckos: Dictionary[int, Gecko] = {}
## Per numero del nemico, dal segno più vecchio.
var poles: Dictionary[int, Pole] = {}
var stuck: Array[Stuck] = []
var fives: Array[Five] = []
## Le code a terra: [di chi, dove, quanto resta, quanto in tutto].
var tails: Array[Array] = []
## Gli istanti degli ultimi scontri di ogni geco, e quante coppie ha già contato insieme.
var _times: Dictionary[int, PackedFloat32Array] = {}
var _counted: Dictionary[int, bool] = {}
var _clock: float = 0.0
## Il danno da passare a chi è attaccato: [numero di chi lo prende, quanto, di chi].
var _due: Array[Array] = []
var _passing: bool = false
var _told: bool = false
## Dove sono adesso i segnati, rifatto a ogni fotogramma: numero -> posto nell'orda.
var _at: Dictionary[int, int] = {}


func _init(horde: Horde) -> void:
	_horde = horde


func tended(m: int, gecko: Gecko) -> void:
	geckos[m] = gecko


## Il geco m non c'è più: i suoi segni se ne vanno.
func dropped(m: int) -> void:
	geckos.erase(m)
	for uid: int in poles.keys():
		if poles[uid].owner == m:
			poles.erase(uid)


func _index(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


func is_poled(i: int) -> bool:
	return poles.has(_horde._uid[i])


## I segnati, dovunque siano.
func marked() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for uid: int in poles:
		var i: int = _index(uid)
		if i >= 0:
			out.append(i)
	return out


# --- Chi prende il segno --------------------------------------------------------

## Il nemico i prende il segno di m. Chi ce l'ha già lo cambia.
func mark(i: int, m: int, sign: int) -> void:
	if not geckos.has(m) or _horde._hp[i] <= 0.0 or sign == 0:
		return
	var gecko: Gecko = geckos[m]
	var uid: int = _horde._uid[i]
	poles.erase(uid)
	while poles.size() >= gecko.most:
		poles.erase(poles.keys()[0])
	var pole: Pole = Pole.new()
	pole.owner = m
	pole.sign = sign
	pole.left = gecko.hold
	pole.total = gecko.hold
	poles[uid] = pole


## Schiaffo di m, da from: il più vicino entro reach che non ha già il segno, se no il più vicino. Risponde chi è (-1 =
## nessuno).
func slap_target(from: Vector2, reach: float) -> int:
	var best: int = -1
	var nearest: float = INF
	for i: int in _horde._mixed.around(from, reach):
		if _horde._hp[i] <= 0.0 or _horde._is_airborne(i):
			continue
		var gap: float = _horde._pos[i].distance_to(from) + (1000.0 if is_poled(i) else 0.0)
		if gap < nearest:
			nearest = gap
			best = i
	return best


## La mossa di un compagno a cui il geco ha battuto il cinque ha preso il nemico i: metà più, metà meno.
func five(i: int, rider: HordeRiders.Rider) -> void:
	var now: Five = null
	for one: Five in fives:
		if one.rider == rider:
			now = one
	if now == null:
		now = Five.new()
		now.owner = rider.fiver
		now.rider = rider
		fives.append(now)
	now.quiet = FIVE_QUIET
	if not geckos.has(now.owner) or now.taken.size() >= geckos[now.owner].most:
		return
	mark(i, now.owner, rider.five_sign)
	now.taken.append(_horde._uid[i])
	now.signs.append(rider.five_sign)
	rider.five_sign = -rider.five_sign


# La mossa è finita: si scontrano a due a due, e chi avanza dice al geco che segno manca.
func _end_five(now: Five) -> void:
	now.rider.fiver = -1
	var free: PackedInt32Array = PackedInt32Array()
	for uid: int in now.taken:
		if poles.has(uid) and _index(uid) >= 0:
			free.append(uid)
	var left: PackedInt32Array = _pair_up(free, null)
	var missing: int = 0
	for uid: int in left:
		missing -= poles[uid].sign
	_horde.five_ended.emit(now.owner, signi(missing))


# Mette insieme gli opposti fra quelli di who, dal più vicino. Gli élite non si muovono, ma ne aspettano quanti ne
# vengono. Risponde chi resta senza.
func _pair_up(who: PackedInt32Array, blow: AttackInfo) -> PackedInt32Array:
	var places: Dictionary[int, int] = {}
	for uid: int in who:
		places[uid] = _index(uid)
	var gaps: Array[Array] = []
	for k: int in who.size():
		for n: int in range(k + 1, who.size()):
			if poles[who[k]].sign == poles[who[n]].sign:
				continue
			var i: int = places[who[k]]
			var j: int = places[who[n]]
			var elites: int = int(_horde._elite_id[i] >= 0) + int(_horde._elite_id[j] >= 0)
			if elites < 2:
				# Se c'è un élite segnato, vanno tutti su di lui.
				gaps.append([_horde._pos[i].distance_to(_horde._pos[j]) - (1.0e4 if elites == 1 and blow != null else 0.0), who[k], who[n]])
	gaps.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var taken: Dictionary[int, bool] = {}
	for gap: Array in gaps:
		if taken.has(gap[1]) or taken.has(gap[2]):
			continue
		for turn: int in 2:
			var uid: int = gap[1 + turn]
			if _horde._elite_id[places[uid]] >= 0:
				continue
			taken[uid] = true
			_send(poles[uid], gap[2 - turn], blow)
	var left: PackedInt32Array = PackedInt32Array()
	for uid: int in who:
		if not taken.has(uid) and _horde._elite_id[places[uid]] < 0:
			left.append(uid)
	return left


func _send(pole: Pole, mate: int, blow: AttackInfo) -> void:
	pole.mate = mate
	pole.far = true
	pole.tug = 0.0
	pole.tired = 0.0
	pole.blow = blow
	pole.left = maxf(pole.left, TUG_MOST)


## Opposites Attract: il colpo attack ha appena acceso tutti i segnati. Ognuno vola dal suo opposto; chi resta senza è
## respinto lontano dal domatore.
func attract(attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	var blow: AttackInfo = attack.with_damage(attack.damage * move.clash_share)
	blow.can_react = false
	blow.technique = move
	blow.picks = null
	blow.knockback = 0.0
	var who: PackedInt32Array = PackedInt32Array()
	for i: int in marked():
		who.append(_horde._uid[i])
	for uid: int in _pair_up(who, blow):
		_shove(_index(uid), move.knockback_distance)
		poles.erase(uid)


# Chi è rimasto senza coppia.
func _shove(i: int, distance: float) -> void:
	if i < 0 or _horde._pin_left[i] > 0.0:
		return
	var away: Vector2 = _horde._pos[i] - _horde._tamer_pos
	away = away.normalized() if away.length_squared() > 0.0001 else Vector2.UP
	_horde._knock[i] = away * distance * _horde._knock_taken(i)
	if not _horde._quills.skewerers.is_empty():
		_horde._quills.pushed(i)


# --- Il tempo -------------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if poles.is_empty() and stuck.is_empty() and fives.is_empty() and tails.is_empty() and _times.is_empty() and not _told:
		return
	if sim_delta > 0.0:
		_clock += sim_delta
		_pass_on()
		for k: int in range(fives.size() - 1, -1, -1):
			fives[k].quiet -= sim_delta
			if fives[k].quiet <= 0.0:
				var done: Five = fives[k]
				fives.remove_at(k)
				_end_five(done)
		_hold(sim_delta)
		_wear(sim_delta)
		_choose()
		_move(sim_delta)
		_close_counts()
	_tell()


func _wear(sim_delta: float) -> void:
	_at.clear()
	for uid: int in poles.keys():
		var pole: Pole = poles[uid]
		var i: int = _index(uid)
		pole.left -= sim_delta
		pole.tired = maxf(pole.tired - sim_delta, 0.0)
		if i < 0 or pole.left <= 0.0 or not geckos.has(pole.owner):
			poles.erase(uid)
			continue
		_at[uid] = i
	for k: int in range(tails.size() - 1, -1, -1):
		tails[k][2] -= sim_delta
		if tails[k][2] <= 0.0:
			tails.remove_at(k)


# Chi non ha ancora un opposto lo cerca lì vicino. Un élite ne aspetta quanti ne vengono.
func _choose() -> void:
	for uid: int in _at:
		var pole: Pole = poles[uid]
		var i: int = _at[uid]
		if pole.mate >= 0 and (not _at.has(pole.mate) or poles[pole.mate].sign == pole.sign):
			pole.mate = -1
			if pole.far:
				pole.far = false
				pole.blow = null
		if _horde._elite_id[i] >= 0 or pole.mate >= 0 or pole.tired > 0.0:
			continue
		var best: int = -1
		var nearest: float = geckos[pole.owner].reach
		for other: int in _at:
			var j: int = _at[other]
			if poles[other].sign == pole.sign or poles[other].tired > 0.0 or poles[other].mate >= 0 and _horde._elite_id[j] < 0:
				continue
			var gap: float = _horde._pos[i].distance_to(_horde._pos[j])
			if gap <= nearest:
				nearest = gap
				best = other
		if best >= 0:
			pole.mate = best
			pole.tug = 0.0
			if _horde._elite_id[_at[best]] < 0:
				poles[best].mate = uid
				poles[best].tug = 0.0


func _move(sim_delta: float) -> void:
	var struck: Array[Vector2i] = []
	var uids: Array[int] = _at.keys()
	for uid: int in uids:
		var pole: Pole = poles[uid]
		var i: int = _at[uid]
		var gecko: Gecko = geckos[pole.owner]
		if pole.mate >= 0:
			var j: int = _at[pole.mate]
			pole.tug += sim_delta
			if pole.tug > TUG_MOST:
				_give_up(uid)
				continue
			var gap: float = _horde._pos[i].distance_to(_horde._pos[j])
			var touch: float = _horde._radius[i] + _horde._radius[j] + TOUCH
			if gap > touch:
				_drag(i, _horde._pos[i].move_toward(_horde._pos[j], minf(gecko.pull * (STRONG_PACE if pole.far else 1.0) * sim_delta, gap - touch * 0.9)))
				gap = _horde._pos[i].distance_to(_horde._pos[j])
			if gap <= touch and not struck.has(Vector2i(pole.mate, uid)):
				struck.append(Vector2i(uid, pole.mate))
			continue
		if _horde._elite_id[i] >= 0:
			continue
		_repel(uid, i, gecko, sim_delta)
		if gecko.tamer_sign == pole.sign and gecko.tamer_room > 0.0:
			_turn_away(i, gecko, sim_delta)
	for pair: Vector2i in struck:
		if poles.has(pair.x) and poles.has(pair.y):
			_clash(pair.x, pair.y)


func _give_up(uid: int) -> void:
	var pole: Pole = poles[uid]
	if poles.has(pole.mate) and poles[pole.mate].mate == uid:
		poles[pole.mate].mate = -1
		poles[pole.mate].tired = TIRED
		poles[pole.mate].far = false
		poles[pole.mate].blow = null
	pole.mate = -1
	pole.tired = TIRED
	pole.far = false
	pole.blow = null


# Due col segno uguale si scostano.
func _repel(uid: int, i: int, gecko: Gecko, sim_delta: float) -> void:
	var away: Vector2 = Vector2.ZERO
	for other: int in _at:
		if other == uid or poles[other].sign != poles[uid].sign:
			continue
		var from: Vector2 = _horde._pos[i] - _horde._pos[_at[other]]
		if from.length() < gecko.radius * REPEL:
			away += from.normalized() if from.length_squared() > 0.0001 else Vector2.RIGHT.rotated(uid)
	if away != Vector2.ZERO:
		_drag(i, _horde._pos[i] + away.normalized() * gecko.push * sim_delta)


# Stesso segno: chi ha quello del domatore non gli arriva vicino.
func _turn_away(i: int, gecko: Gecko, sim_delta: float) -> void:
	var from: Vector2 = _horde._pos[i] - _horde._tamer_pos
	var room: float = gecko.tamer_room - from.length()
	if room > 0.0:
		_drag(i, _horde._pos[i] + (from.normalized() if from.length_squared() > 0.0001 else Vector2.UP) * minf(AWAY_PACE * sim_delta, room))


# Il segno porta il nemico i in to. Chi è inchiodato, in aria, in una campana o già spinto, no.
func _drag(i: int, to: Vector2) -> void:
	if _horde._pin_left[i] > 0.0 or _horde._is_airborne(i) or _horde._knock[i] != Vector2.ZERO or _horde._bell.inside[i] >= 0:
		return
	_horde._pos[i] = _horde._kept_free(to, _horde._radius[i], _horde._floats(i))
	if not _horde._quills.skewerers.is_empty():
		_horde._quills.pushed(i)


# --- Lo scontro -----------------------------------------------------------------

func _clash(one: int, two: int) -> void:
	var i: int = _index(one)
	var j: int = _index(two)
	if i < 0 or j < 0:
		return
	var pole: Pole = poles[one]
	var gecko: Gecko = geckos[pole.owner]
	var m: int = pole.owner
	var at: Vector2 = _horde._pos[i].lerp(_horde._pos[j], 0.5)
	var blow: AttackInfo = pole.blow
	if blow == null:
		blow = AttackInfo.new(gecko.damage, gecko.element, false)
		blow.source = m
		blow.affinity = gecko.affinity
	var strong: bool = pole.blow != null
	# Un élite il segno se lo tiene.
	for uid: int in [one, two]:
		var k: int = i if uid == one else j
		if _horde._elite_id[k] < 0:
			poles.erase(uid)
			_at.erase(uid)
	var size: float = maxf(gecko.radius, (_horde._radius[i] + _horde._radius[j]) * 0.5)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, size, blow)
	_horde._notes.count(&"PAIRS_CLASHED", m)
	if not _times.has(m):
		_times[m] = PackedFloat32Array()
	_times[m].append(_clock)
	_horde.poles_clashed.emit(m, at, size, strong)
	if gecko.sticky != null:
		_stick(one, two, gecko.sticky, m)


# Quante coppie si sono scontrate insieme: si conta quando gli scontri smettono.
func _close_counts() -> void:
	for m: int in _times.keys():
		var together: float = geckos[m].together if geckos.has(m) else 0.0
		var big: int = geckos[m].big if geckos.has(m) else 0
		if big > 0 and _times[m].size() >= big and not _counted.has(m):
			_counted[m] = true
			_horde._notes.count(&"BIG_CLASHES", m)
		if _clock - _times[m][-1] < together:
			continue
		_horde._notes.count(&"PAIRS_AT_ONCE", m, _times[m].size())
		_times.erase(m)
		_counted.erase(m)


# --- Appiccicoso ----------------------------------------------------------------

func _stick(one: int, two: int, passive: PassiveData, m: int) -> void:
	var i: int = _index(one)
	var j: int = _index(two)
	if i < 0 or j < 0:
		return
	stuck = stuck.filter(func(pair: Stuck) -> bool: return pair.a != one and pair.b != one and pair.a != two and pair.b != two)
	var pair: Stuck = Stuck.new()
	pair.a = one
	pair.b = two
	pair.total = passive.seconds * minf(_horde._effect_share(i), _horde._effect_share(j))
	pair.left = pair.total
	pair.share = passive.bonus
	pair.owner = m
	stuck.append(pair)
	_horde._set_hitter(m, null)
	_horde._apply_statuses(i, 0.0, 0.0, passive.seconds)
	_horde._apply_statuses(j, 0.0, 0.0, passive.seconds)


## Il nemico i ha perso damage di vita: una parte va a chi gli sta attaccato.
func hurt(i: int, damage: float) -> void:
	if _passing or damage <= 0.0:
		return
	for pair: Stuck in stuck:
		if pair.a == _horde._uid[i] or pair.b == _horde._uid[i]:
			_due.append([pair.b if pair.a == _horde._uid[i] else pair.a, damage * pair.share, pair.owner])


func _pass_on() -> void:
	if _due.is_empty():
		return
	var all: Array[Array] = _due
	_due = []
	_passing = true
	for due: Array in all:
		var i: int = _index(due[0])
		if i >= 0:
			_horde._set_hitter(due[2], null)
			_horde._apply_damage(i, due[1], 0, false, 1.0, false)
	_passing = false


func _hold(sim_delta: float) -> void:
	for k: int in range(stuck.size() - 1, -1, -1):
		stuck[k].left -= sim_delta
		if stuck[k].left <= 0.0 or _index(stuck[k].a) < 0 or _index(stuck[k].b) < 0:
			stuck.remove_at(k)


# --- Lascia la coda ---------------------------------------------------------------

## La coda di m resta in at: per seconds chi sta entro radius la insegue.
func drop_tail(m: int, at: Vector2, radius: float, seconds: float) -> void:
	tails.append([m, _horde._kept_free(at, 0.3, false), seconds, seconds])
	_horde._wiles.bait(HordeWiles.Bait.PLANT, m, tails[-1][1], radius, seconds)


## Quante cose sono, per chi conta le cose della squadra sul campo: le code.
func things() -> int:
	return tails.size()


# --- Cosa si vede -----------------------------------------------------------------

func _tell() -> void:
	var rows: Array[Array] = []
	for uid: int in poles:
		var i: int = _index(uid)
		if i < 0:
			continue
		var pole: Pole = poles[uid]
		var j: int = _index(pole.mate) if pole.mate >= 0 else -1
		rows.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, pole.sign, clampf(pole.left / pole.total, 0.0, 1.0), pole.owner, _horde._pos[j] if j >= 0 else Vector2.INF, pole.far, _horde._elite_id[i] >= 0])
	var pairs: Array[Array] = []
	for pair: Stuck in stuck:
		var i: int = _index(pair.a)
		var j: int = _index(pair.b)
		if i >= 0 and j >= 0:
			pairs.append([_horde._pos[i], _horde._pos[j], clampf(pair.left / pair.total, 0.0, 1.0)])
	var lying: Array[Array] = []
	for tail: Array in tails:
		lying.append([tail[1], clampf(tail[2] / tail[3], 0.0, 1.0), tail[0]])
	_told = not rows.is_empty() or not pairs.is_empty() or not lying.is_empty()
	_horde.poles_told.emit(rows, pairs, lying)


func clear() -> void:
	poles.clear()
	stuck.clear()
	fives.clear()
	tails.clear()
	_due.clear()
	_times.clear()
	_counted.clear()
	_told = true
