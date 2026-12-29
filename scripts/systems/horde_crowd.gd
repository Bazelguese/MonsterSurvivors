class_name HordeCrowd
extends RefCounted
## Quello che l'orda fa per il quarto gruppo di mostri nuovi: chi viene sfiorato e quanti stanno
## attorno a un mostro (il pelo dello scoiattolo, il collare del clamidosauro), gli stati che il
## vento porta a chi sta dietro (Porta in giro), chi si riprende e barcolla (Risveglio brusco), e chi
## Hoist lancia lontano. È un pezzo dell'orda: i segnali sono i suoi.

## Quanto in alto passa chi è lanciato, e quanto corre.
const TOSS_HEIGHT: float = 2.4
const TOSS_SPEED: float = 13.0
const TOSS_SHORTEST: float = 0.35
## Porta in giro: quanto dev'essere dritto dietro chi riceve gli stati, e quanti al più per colpo.
const BEHIND: float = 0.6
const BUMPS_MOST: int = 24
## Ogni quanto si buttano i ricordi vecchi degli sfiorati.
const FORGET_EVERY: float = 5.0
## Il corpo più largo di un nemico.
const LARGEST: float = 2.5

class Toss:
	var uid: int = 0
	var elite: int = -1
	var from: Vector2
	var to: Vector2
	var time: float = 0.0
	var total: float = 1.0
	var source: int = -1
	var technique: TechniqueData

var _horde: Horde
## Per ogni mostro che sfiora: nemico (il suo _uid) -> quando.
var _brushed: Dictionary[int, Dictionary] = {}
var _clock: float = 0.0
var _forget_in: float = FORGET_EVERY
## Risveglio brusco: secondi di sbilanciato (0 = nessuno ce l'ha).
var rude: float = 0.0
var _tosses: Array[Toss] = []


func _init(horde: Horde) -> void:
	_horde = horde


func advance(sim_delta: float) -> void:
	_clock += sim_delta
	_forget_in -= sim_delta
	if _forget_in <= 0.0:
		_forget_in = FORGET_EVERY
		for memory: Dictionary in _brushed.values():
			for uid: int in memory.keys():
				if _clock - (memory[uid] as float) > FORGET_EVERY:
					memory.erase(uid)
	_fly(sim_delta)


# --- Sfiorati e vicini --------------------------------------------------------

## Il mostro monster è in at: quanti ne sfiora adesso (entro brush, ognuno di nuovo dopo again
## secondi), quanti gli stanno entro wide, e quanti di quelli davanti (verso way; zero = tutti).
func feel(monster: int, at: Vector2, brush: float, again: float, wide: float, way: Vector2) -> void:
	var fresh: int = 0
	var around: int = 0
	var ahead: int = 0
	var far: float = maxf(brush, wide) + LARGEST
	var memory: Dictionary = _brushed.get(monster, {})
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0:
			continue
		var rel: Vector2 = _horde._pos[i] - at
		if absf(rel.x) > far or absf(rel.y) > far:
			continue
		var gap: float = rel.length() - _horde._radius[i]
		if gap <= wide:
			around += 1
			if way == Vector2.ZERO or rel.dot(way) > 0.0:
				ahead += 1
		if brush > 0.0 and gap <= brush:
			var uid: int = _horde._uid[i]
			if not memory.has(uid) or _clock - (memory[uid] as float) >= again:
				memory[uid] = _clock
				fresh += 1
	if brush > 0.0:
		_brushed[monster] = memory
	_horde.crowd_felt.emit(monster, fresh, around, ahead)


## Quelli che una mossa di monster ha appena sorvolato contano già come sfiorati.
func note_brushed(monster: int, i: int) -> void:
	if not _brushed.has(monster):
		_brushed[monster] = {}
	_brushed[monster][_horde._uid[i]] = _clock


# --- Porta in giro ------------------------------------------------------------

## Il colpo attack ha spinto i nemici who: gli stati che hanno addosso passano a chi sta subito
## dietro, contro cui sbattono. Durano la metà.
func carry_states(who: PackedInt32Array, attack: AttackInfo) -> void:
	var whole: AttackInfo = attack.with_damage(0.0)
	whole.passes_states = 1.0
	whole.affinity = 1.0
	var given: Array[Array] = []
	for i: int in who:
		if given.size() >= BUMPS_MOST:
			break
		if _horde._hp[i] <= 0.0 or _horde._states_on(i) == 0 or _horde._knock[i] == Vector2.ZERO:
			continue
		var hit: int = _behind(i)
		if hit >= 0:
			given.append([hit, _shortened(_horde._copied_states(i, whole), attack.carries_states)])
	# Tutti insieme alla fine: chi li riceve adesso non li passa a sua volta.
	for gift: Array in given:
		_horde._apply_attack_states(gift[0], gift[1])
		_horde._write_look(gift[0])


# Il nemico contro cui va a sbattere i, che è appena stato spinto (-1 = nessuno).
func _behind(i: int) -> int:
	var way: Vector2 = _horde._knock[i]
	var length: float = way.length()
	way /= length
	var best: int = -1
	var nearest: float = INF
	for j: int in _horde._count:
		if j == i or _horde._hp[j] <= 0.0:
			continue
		var rel: Vector2 = _horde._pos[j] - _horde._pos[i]
		var room: float = _horde._radius[i] + _horde._radius[j]
		var along: float = rel.dot(way)
		if along <= 0.0 or along > length + room or along >= nearest or rel.length() * BEHIND > along + 0.001 and absf(rel.cross(way)) > room:
			continue
		if absf(rel.cross(way)) <= room:
			best = j
			nearest = along
	return best


static func _shortened(states: AttackInfo, share: float) -> AttackInfo:
	states.slow_seconds *= share
	states.armor_break_seconds *= share
	states.burn_seconds *= share
	states.weaken_seconds *= share
	states.stun_seconds *= share
	states.terror_seconds *= share
	states.unbalance_seconds *= share
	states.confuse_seconds *= share
	states.charge_seconds *= share
	states.corrupt_seconds *= share
	return states


# --- Hoist: lanciato dove si vuole --------------------------------------------

## Il più grosso entro radius da a finisce in to. a == to: lontano dal domatore.
func hurl(technique: TechniqueData, source: int, a: Vector2, to: Vector2) -> void:
	var i: int = biggest(a, technique.radius)
	if i < 0:
		return
	var from: Vector2 = _horde._pos[i]
	if a.distance_to(to) < 0.05:
		var away: Vector2 = a - _horde._tamer_pos
		to = a + (away.normalized() if away.length_squared() > 0.0001 else Vector2.DOWN) * technique.hurl_range
	var way: Vector2 = (to - from).limit_length(technique.hurl_range)
	var toss: Toss = Toss.new()
	toss.uid = _horde._uid[i]
	toss.elite = _horde._elite_id[i]
	toss.source = source
	toss.technique = technique
	toss.from = from
	# Un élite è pesante: metà strada.
	toss.to = _horde._kept_free(from + way * _horde._effect_share(i), _horde._radius[i], _horde._floats(i))
	toss.total = maxf(from.distance_to(toss.to) / TOSS_SPEED, TOSS_SHORTEST)
	_tosses.append(toss)
	_horde._knock[i] = Vector2.ZERO
	_horde._lift_left[i] = toss.total - 0.001
	_horde._lift_total[i] = toss.total
	_horde._lift_height[i] = TOSS_HEIGHT
	_horde._lift_rise[i] = toss.total * 0.5
	_horde._lift_source[i] = source
	_horde._m33a_on = true
	_horde.enemy_hurled.emit(from, toss.to, toss.total)


## Il nemico più grosso entro radius da at: prima gli élite, poi chi ha più vita, poi il più vicino.
func biggest(at: Vector2, radius: float) -> int:
	var best: int = -1
	var most: float = -1.0
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or _horde._is_airborne(i):
			continue
		var gap: float = _horde._pos[i].distance_to(at)
		if gap - _horde._radius[i] > radius:
			continue
		var weight: float = _horde._hp[i] + (1.0e6 if _horde._elite_id[i] >= 0 else 0.0) - gap * 0.01
		if weight > most:
			most = weight
			best = i
	return best


## Il nemico i è in volo per Hoist: quando ricade resta in piedi.
func is_flying(i: int) -> bool:
	return not _tosses.is_empty() and _tosses.any(func(toss: Toss) -> bool: return toss.uid == _horde._uid[i])


func _fly(sim_delta: float) -> void:
	for k: int in range(_tosses.size() - 1, -1, -1):
		var toss: Toss = _tosses[k]
		var i: int = _horde._uid.find(toss.uid)
		if i < 0 or i >= _horde._count or _horde._hp[i] <= 0.0:
			_tosses.remove_at(k)
			continue
		toss.time = minf(toss.time + sim_delta, toss.total)
		_horde._pos[i] = toss.from.lerp(toss.to, toss.time / toss.total)
		_horde._knock[i] = Vector2.ZERO
		_horde._vel[i] = Vector2.ZERO
		if toss.time >= toss.total:
			_tosses.remove_at(k)
			_landed(i, toss)


func _landed(i: int, toss: Toss) -> void:
	_horde._set_hitter(toss.source, toss.technique)
	if toss.elite >= 0:
		for step: int in toss.technique.hurl_falls:
			_horde._topple(i)
	if toss.technique.hurl_stun > 0.0:
		var under: AttackInfo = AttackInfo.new(0.0, toss.technique.type, false)
		under.leaves_mark = false
		under.stun_seconds = toss.technique.hurl_stun
		under.source = toss.source
		for j: int in _horde._count:
			if j != i and _horde._hp[j] > 0.0 and _horde._pos[j].distance_to(toss.to) <= toss.technique.hurl_radius + _horde._radius[j]:
				_horde._apply_attack_states(j, under)
				_horde._write_look(j)
	_horde._write_look(i)
