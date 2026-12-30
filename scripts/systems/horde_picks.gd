class_name HordePicks
extends RefCounted
## I nemici scelti uno a uno da una mossa SCATTER (Buried Bolt, Make a Wish, Lion's Tooth): un
## colpo a testa, o un morso per ogni dente di leone vicino.
## Lo stesso conto serve al colpo vero, alla mira e ai colpi legati.

var kind: TechniqueData.Picks
var count: int = 0
var reach: float = 0.0
## Quanto è largo il morso di un fiore.
var bite: float = 0.0
## AROUND_FLOWERS: quanti morsi prende ognuno.
var _bites: Dictionary[int, int] = {}
## Hoist: prende uno solo, il più grosso.
var hurls: bool = false
var _blows: Dictionary[int, AttackInfo] = {}


static func of(move: TechniqueData) -> HordePicks:
	if move == null or move.effect != TechniqueData.Effect.SCATTER and move.hurl_range <= 0.0:
		return null
	var picks: HordePicks = HordePicks.new()
	picks.kind = move.picks
	picks.hurls = move.hurl_range > 0.0
	picks.count = move.pick_count
	picks.reach = move.radius
	picks.bite = move.hit_radius
	return picks


## Se colpiscono i fiori, non chi la usa.
func bites() -> bool:
	return kind == TechniqueData.Picks.AROUND_FLOWERS


## Chi prende adesso, col domatore in center.
func chosen(horde: Horde, center: Vector2) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	if hurls:
		var one: int = horde._crowd.biggest(center, reach)
		if one >= 0:
			out[one] = true
		return out
	if bites():
		_bites.clear()
		_blows.clear()
		for i: int in horde._count:
			var taken: int = mini(horde._sowing.biting(i, bite), count) if horde._hp[i] > 0.0 and not horde._sowing.flowers.is_empty() else 0
			if taken > 0:
				_bites[i] = taken
				out[i] = true
		return out
	var found: Array[Vector2] = []
	for i: int in horde._count:
		var far: float = horde._pos[i].distance_to(center)
		if horde._hp[i] > 0.0 and far - horde._radius[i] <= reach:
			found.append(Vector2(far, i))
	found.sort()
	if kind == TechniqueData.Picks.FAR_FROM_TAMER:
		found.reverse()
	for k: int in mini(found.size(), count):
		out[int(found[k].y)] = true
	return out


## Dove si vedono i colpi.
func spots(horde: Horde, picked: Dictionary[int, bool]) -> PackedVector2Array:
	if bites():
		return horde._sowing.spots()
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in picked:
		out.append(horde._pos[i])
	return out


## Il colpo che prende il nemico i: tanti morsi insieme fanno un colpo solo, più forte.
func blow_on(i: int, attack: AttackInfo) -> AttackInfo:
	var taken: int = _bites.get(i, 1)
	if taken <= 1:
		return attack
	if not _blows.has(taken):
		_blows[taken] = attack.with_damage(attack.damage * taken)
	return _blows[taken]
