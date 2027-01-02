class_name HordePicks
extends RefCounted
## I nemici scelti uno a uno da una mossa SCATTER (Buried Bolt, Make a Wish, Lion's Tooth): un
## colpo a testa, o un morso per ogni dente di leone vicino. Anche chi sta attorno alla cenere
## (Rekindle), dove hanno colpito i compagni (Memory Lane) e chi incontra Hot Air rimbalzando.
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
## Joined at the Hip: quanti ne lega (0 = non è lei). Off with Her Head: ogni testa morde anche chi sta attorno a chi
## prende, e heads è dove cadono.
var ties: int = 0
var wide: bool = false
var heads: PackedVector2Array = PackedVector2Array()
## Hot Air: chi incontra rimbalzando. toward = verso dove parte.
var balloon: TechniqueData
var toward: Vector2 = Vector2.ZERO
## AROUND_ASH: i mucchietti di questo colpo, e quale ha preso ognuno.
var piles: Array[HordeAsh.Pile] = []
var burned: Dictionary[int, HordeAsh.Pile] = {}
## Come Full Circle: il giro della perla, e quanto è largo. given = proprio questi nemici (i loro numeri).
var ring: PackedVector2Array = PackedVector2Array()
var ring_width: float = 0.0
var given: Dictionary[int, bool] = {}
## AROUND_PRINTS: dove colpiscono i getti.
var prints: Array[PrintMark] = []
## Chi sta in due getti prende questa parte in più per ognuno dopo il primo.
const AGAIN: float = 0.5
var _blows: Dictionary[int, AttackInfo] = {}
## QUILLED: quanto più male per aculeo, quante volte tanto su chi ne ha di più, e chi è.
var quill_bonus: float = 0.0
var quill_first: float = 1.0
var _fullest: int = -1


static func of(move: TechniqueData) -> HordePicks:
	if move == null or move.effect != TechniqueData.Effect.SCATTER and move.effect != TechniqueData.Effect.BALLOON and move.effect != TechniqueData.Effect.CIRCUIT and move.hurl_range <= 0.0 and move.ties == 0:
		return null
	var picks: HordePicks = HordePicks.new()
	picks.kind = move.picks
	picks.hurls = move.hurl_range > 0.0
	picks.ties = move.ties
	picks.wide = move.births_pieces
	picks.count = move.pick_count
	picks.reach = move.radius
	picks.bite = move.hit_radius
	picks.prints = move.prints
	picks.quill_bonus = move.quill_bonus
	picks.quill_first = move.quill_first
	picks.balloon = move if move.effect == TechniqueData.Effect.BALLOON else null
	if move.effect == TechniqueData.Effect.CIRCUIT:
		picks.ring = move.circuit
		picks.ring_width = move.width
	return picks


## Se colpiscono i fiori, non chi la usa.
func bites() -> bool:
	return kind == TechniqueData.Picks.AROUND_FLOWERS


## Se colpiscono delle cose a terra: si vedono anche dove non c'è nessuno.
func from_things() -> bool:
	return bites() or kind == TechniqueData.Picks.AROUND_ASH or kind == TechniqueData.Picks.AROUND_PRINTS


## Quanto è largo ogni colpo da vedere (vuoto = quanto la mossa).
func widths() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	if kind == TechniqueData.Picks.AROUND_PRINTS:
		for mark: PrintMark in prints:
			out.append(mark.wide())
	return out


## Chi prende adesso, col domatore in center.
func chosen(horde: Horde, center: Vector2) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	if not ring.is_empty():
		return horde._pearls.caught(ring, ring_width)
	if not given.is_empty():
		for i: int in horde._count:
			if horde._hp[i] > 0.0 and given.has(horde._uid[i]):
				out[i] = true
		return out
	if ties > 0:
		for i: int in horde._ties.chosen(center, reach, ties):
			out[i] = true
		return out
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
	if balloon != null:
		for hop: Array in horde._balloon.path(balloon, center, toward):
			out[hop[0]] = true
		return out
	if kind == TechniqueData.Picks.AROUND_ASH:
		piles = horde._ash.piles.duplicate()
		burned.clear()
		for i: int in horde._count if not piles.is_empty() else 0:
			if horde._hp[i] <= 0.0:
				continue
			for pile: HordeAsh.Pile in piles:
				if pile.at.distance_to(horde._pos[i]) <= bite + horde._radius[i]:
					burned[i] = pile
					out[i] = true
					break
		return out
	if kind == TechniqueData.Picks.AROUND_PRINTS:
		_bites.clear()
		_blows.clear()
		for mark: PrintMark in prints:
			var length: float = mark.a.distance_to(mark.b)
			var way: Vector2 = (mark.b - mark.a) / length if length > 0.0001 else Vector2.ZERO
			for i: int in horde._count:
				if horde._hp[i] > 0.0 and horde._inside_area(i, mark.shape, mark.a, way, length, mark.size, deg_to_rad(mark.size) * 0.5):
					_bites[i] = _bites.get(i, 0) + 1
					out[i] = true
		return out
	if kind == TechniqueData.Picks.QUILLED:
		_bites.clear()
		_blows.clear()
		_fullest = horde._quills.fullest()
		for i: int in horde._count if _fullest >= 0 else 0:
			if horde._hp[i] > 0.0 and horde._quills.counts[i] > 0:
				_bites[i] = horde._quills.counts[i]
				out[i] = true
		return out
	if kind == TechniqueData.Picks.COCOONED:
		for i: int in horde._cocoons.wrapped():
			out[i] = true
		return out
	if kind == TechniqueData.Picks.BUBBLED:
		for i: int in horde._bubbles.covered():
			out[i] = true
		return out
	if kind == TechniqueData.Picks.POLED:
		for i: int in horde._poles.marked():
			out[i] = true
		return out
	if kind == TechniqueData.Picks.BEARING:
		for spot: Vector2 in horde._kids.spots_of(-1, center):
			for i: int in horde._mixed.around(spot, bite):
				out[i] = true
		return out
	var found: Array[Vector2] = []
	for i: int in horde._count:
		var far: float = horde._pos[i].distance_to(center)
		if horde._hp[i] <= 0.0:
			continue
		if kind == TechniqueData.Picks.DAZZLED and horde._wiles.ways[i] == HordeWiles.Way.DAZZLED:
			# Gli abbagliati prima di tutti, anche i più lontani.
			found.append(Vector2(far - 1000.0, i))
		elif far - horde._radius[i] <= reach:
			found.append(Vector2(far, i))
	found.sort()
	if kind == TechniqueData.Picks.FAR_FROM_TAMER:
		found.reverse()
	if wide:
		return _bitten(horde, found)
	for k: int in mini(found.size(), count):
		out[int(found[k].y)] = true
	return out


# Off with Her Head: ogni testa su uno dei più vicini, meglio se non è già in bocca a un'altra.
func _bitten(horde: Horde, found: Array[Vector2]) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	heads = PackedVector2Array()
	for again: bool in [false, true]:
		for spot: Vector2 in found:
			if heads.size() >= count:
				break
			var at: Vector2 = horde._pos[int(spot.y)]
			if heads.has(at) or not again and out.has(int(spot.y)):
				continue
			heads.append(at)
			for i: int in horde._mixed.around(at, bite):
				out[i] = true
	return out


## Dove si vedono i colpi.
func spots(horde: Horde, picked: Dictionary[int, bool]) -> PackedVector2Array:
	if wide:
		return heads
	if bites():
		return horde._sowing.spots()
	if kind == TechniqueData.Picks.AROUND_ASH:
		var lit: PackedVector2Array = PackedVector2Array()
		for pile: HordeAsh.Pile in piles:
			lit.append(pile.at)
		return lit
	if kind == TechniqueData.Picks.AROUND_PRINTS:
		var wet: PackedVector2Array = PackedVector2Array()
		for mark: PrintMark in prints:
			wet.append(mark.middle())
		return wet
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in picked:
		out.append(horde._pos[i])
	return out


## Il colpo che prende il nemico i: tanti morsi insieme fanno un colpo solo, più forte.
func blow_on(i: int, attack: AttackInfo) -> AttackInfo:
	var taken: int = _bites.get(i, 1)
	if kind == TechniqueData.Picks.QUILLED:
		var first: bool = i == _fullest
		var key: int = -taken if first else taken
		if not _blows.has(key):
			_blows[key] = attack.with_damage(attack.damage * (1.0 + quill_bonus * taken) * (quill_first if first else 1.0))
			_blows[key].technique = attack.technique
			_blows[key].launch = attack.launch
			_blows[key].can_react = attack.can_react
			_blows[key].twist = attack.twist
		return _blows[key]
	if taken <= 1:
		return attack
	if not _blows.has(taken):
		_blows[taken] = attack.with_damage(attack.damage * (1.0 + AGAIN * (taken - 1) if kind == TechniqueData.Picks.AROUND_PRINTS else float(taken)))
	return _blows[taken]
