class_name HordePicks
extends RefCounted
## I nemici scelti uno a uno da una mossa SCATTER (Buried Bolt, Make a Wish): un colpo a testa.
## Lo stesso conto serve al colpo vero, alla mira e ai colpi legati.

var kind: TechniqueData.Picks
var count: int = 0
var reach: float = 0.0


static func of(move: TechniqueData) -> HordePicks:
	if move == null or move.effect != TechniqueData.Effect.SCATTER:
		return null
	var picks: HordePicks = HordePicks.new()
	picks.kind = move.picks
	picks.count = move.pick_count
	picks.reach = move.radius
	return picks


## Chi prende adesso, col domatore in center.
func chosen(horde: Horde, center: Vector2) -> Dictionary[int, bool]:
	var found: Array[Vector2] = []
	for i: int in horde._count:
		var far: float = horde._pos[i].distance_to(center)
		if horde._hp[i] > 0.0 and far - horde._radius[i] <= reach:
			found.append(Vector2(far, i))
	found.sort()
	if kind == TechniqueData.Picks.FAR_FROM_TAMER:
		found.reverse()
	var out: Dictionary[int, bool] = {}
	for k: int in mini(found.size(), count):
		out[int(found[k].y)] = true
	return out
