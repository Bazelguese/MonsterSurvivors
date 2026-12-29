class_name SquadAntlers
extends RefCounted
## Le corna del cervo che cadono (Corna in regalo) e i compagni che accorrono (Fischio d'inizio).
## È un pezzo della Squadra: i segnali sono i suoi. Quante punte ha adesso lo tiene SquadGauges.

const Effect := PassiveData.Effect
## Quanto lontano da dove si mira si cerca chi prende il fulmine regalato.
const FIND_REACH: float = 8.0
const TOUCH: float = 0.5

class Fallen:
	var at: Vector2
	var left: float = 0.0
	var life: float = 0.0
	var points: int = 0
	var owner: int = -1
	var move: TechniqueData

var _squad: Squad
var fallen: Array[Fallen] = []
## Fischio d'inizio: chi l'ha già fatto in questa raffica.
var _whistled: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func clear() -> void:
	fallen.clear()
	_whistled.clear()


## Il mostro m non è più lui (patto): le sue corna a terra non sono di nessuno.
func reset(m: int) -> void:
	fallen = fallen.filter(func(one: Fallen) -> bool: return one.owner != m)
	_whistled.erase(m)


func open_burst() -> void:
	_whistled.clear()


func advance(sim_delta: float) -> void:
	for k: int in range(fallen.size() - 1, -1, -1):
		fallen[k].left -= sim_delta
		if fallen[k].left <= 0.0:
			fallen.remove_at(k)


## Il mostro m, che aveva points punte, lancia move da origin verso a e b. Se è un compagno ed è
## vicino a delle corna cadute se le mangia; se è il cervo col suo fulmine, le lascia lì.
func launched(m: int, move: TechniqueData, points: float, origin: Vector2, a: Vector2, b: Vector2) -> void:
	for k: int in range(fallen.size() - 1, -1, -1):
		var antlers: Fallen = fallen[k]
		var gift: PassiveData = _squad._inborn.with(antlers.owner, Effect.GIFT_ANTLERS)
		if antlers.owner == m or gift == null or antlers.at.distance_to(origin) > gift.radius:
			continue
		fallen.remove_at(k)
		_strike(antlers, gift, origin, move, a, b)
	var giver: PassiveData = _squad._inborn.with(m, Effect.GIFT_ANTLERS)
	if giver != null and move.gauge_jumps and points >= 1.0:
		var antlers: Fallen = Fallen.new()
		antlers.at = _squad._free_place(origin, true)
		antlers.life = giver.seconds
		antlers.left = giver.seconds
		antlers.points = floori(points + 0.001)
		antlers.owner = m
		antlers.move = move
		fallen.append(antlers)


## Quanti fulmini valgono points punte mangiate.
static func bolts_of(points: int, gift: PassiveData) -> int:
	return points / maxi(gift.count, 1)


## C'è un regalo per chi lancia da at? Quanti fulmini in più farebbe (0 = nessuno).
func gift_at(m: int, at: Vector2) -> int:
	for antlers: Fallen in fallen:
		var gift: PassiveData = _squad._inborn.with(antlers.owner, Effect.GIFT_ANTLERS)
		if antlers.owner != m and gift != null and antlers.at.distance_to(at) <= gift.radius:
			return bolts_of(antlers.points, gift)
	return 0


func _strike(antlers: Fallen, gift: PassiveData, origin: Vector2, move: TechniqueData, a: Vector2, b: Vector2) -> void:
	var bolts: int = bolts_of(antlers.points, gift)
	if bolts < 1 or _squad.horde == null:
		return
	var spot: Vector2 = origin if move.shape == TechniqueData.Shape.NO_AIM else a if move.shape == TechniqueData.Shape.CIRCLE else a.lerp(b, 0.5)
	var victim: Vector2 = _squad.horde.nearest_enemy_position(spot, FIND_REACH)
	if not victim.is_finite():
		return
	var affinity: float = _squad._stat_multiplier(antlers.owner, MonsterData.Stat.AFFINITY)
	var attack: AttackInfo = AttackInfo.new(gift.bonus * _squad._stat_multiplier(antlers.owner, MonsterData.Stat.POWER), antlers.move.type, false)
	attack.source = antlers.owner
	attack.leaves_mark = false
	attack.affinity = affinity
	attack.lend_state(antlers.move.type, affinity)
	attack.single_target = true
	attack.chain_jumps = bolts - 1
	attack.chain_range = antlers.move.chain_range
	_squad.touch_fired.emit(TechniqueData.Shape.CIRCLE, victim, victim, TOUCH, attack)


## Il mostro m ha fatto cadere qualcuno in at: una volta per raffica ogni compagno gli dà un suo
## attacco base, da dov'è.
func felled(m: int, at: Vector2) -> void:
	if _whistled.has(m) or _squad._inborn.with(m, Effect.KICKOFF) == null:
		return
	_whistled[m] = true
	for mate: int in _squad.monsters.size():
		if mate == m or _squad._is_out(mate) or _squad._is_down(mate) or _squad._arriving[mate] == 1:
			continue
		var data: MonsterData = _squad.monsters[mate]
		var attack: AttackInfo = _squad._base_attack(mate, data)
		attack.single_target = true
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, TOUCH, attack)
		if _squad.anim_config != null:
			_squad._start_attack_pose(mate, data, at - _squad._world_positions[mate])
