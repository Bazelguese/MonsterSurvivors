class_name ShotRoad
extends RefCounted
## La strada di un colpo: dov'è dopo tanta strada fatta. Solo geometria. È fatta di pezzi, uno
## dopo l'altro: avanti (OUT), indietro fino al mostro (HOME), in giro attorno a lui (RING).
## Un pezzo comincia dove finisce quello prima, e si ricorda da dove la prima volta che ci si
## arriva: il mostro intanto si muove.

enum Leg { OUT, HOME, RING }
## Un giro comincia dal mostro e si apre in tanta strada.
const RING_OPENS: float = 1.0


## Una strada mangiata: di che tipo, e quante volte.
class Step:
	var kind: FruitData.Road = FruitData.Road.NONE
	var rounds: int = 1

	func _init(p_kind: FruitData.Road = FruitData.Road.NONE, p_rounds: int = 1) -> void:
		kind = p_kind
		rounds = p_rounds


class Piece:
	var kind: Leg = Leg.OUT
	var length: float = 0.0
	## OUT: verso dove. RING: da che angolo comincia.
	var angle: float = 0.0
	## Da dove comincia (OUT, HOME); INF = non ci si è ancora arrivati.
	var start: Vector2 = Vector2.INF


## Il centro di un'onda che non sta attorno al mostro (un acino); INF = sta attorno a lui.
var fixed_at: Vector2 = Vector2.INF
var _pieces: Array[Piece] = []
var _radius: float = 0.0
var _spreads: bool = false
## Quanto è larga un'onda rispetto alla sua strada.
var _stretch: float = 1.0


## from: da dove parte. heading: verso dove, in radianti. phase: di quanto è avanti nel giro.
## reach: la portata del mostro. stretch: quanto si allargano di più le onde.
static func make(steps: Array[Step], from: Vector2, heading: float, shot: BaseShotData, phase: float, reach: float = 1.0, stretch: float = 1.0) -> ShotRoad:
	var road: ShotRoad = ShotRoad.new()
	road._radius = shot.orbit_radius
	road._spreads = shot.spreads
	road._stretch = stretch
	var far: float = shot.reach * reach
	var toward: float = heading
	if steps.is_empty():
		road._add(Leg.OUT, far, toward)
	for step: Step in steps:
		if step.kind == FruitData.Road.ORBIT:
			road._add(Leg.RING, TAU * shot.orbit_radius * step.rounds, heading + phase)
			toward = heading + phase + PI * 0.5
		else:
			for k: int in step.rounds:
				road._add(Leg.OUT, far, toward)
				road._add(Leg.HOME, far, toward)
	road._pieces[0].start = from
	return road


func _add(kind: Leg, length: float, angle: float) -> void:
	var piece: Piece = Piece.new()
	piece.kind = kind
	piece.length = length
	piece.angle = angle
	_pieces.append(piece)


func length() -> float:
	var sum: float = 0.0
	for piece: Piece in _pieces:
		sum += piece.length
	return sum


## Dov'è il colpo dopo travelled di strada, col mostro in owner.
func place(travelled: float, owner: Vector2) -> Vector2:
	var k: int = _piece_at(travelled)
	return _spot(k, travelled - _before(k), owner)


## Il raggio dell'onda dopo travelled di strada; 0 se non è un'onda o se adesso è un anello.
func swell(travelled: float) -> float:
	var k: int = _piece_at(travelled)
	var piece: Piece = _pieces[k]
	if not _spreads or piece.kind == Leg.RING:
		return 0.0
	var gone: float = clampf(travelled - _before(k), 0.0, piece.length)
	return (gone if piece.kind == Leg.OUT else piece.length - gone) * _stretch


## A che giro è: quando cambia, può riprendere chi ha già preso.
func lap(travelled: float) -> int:
	var k: int = _piece_at(travelled)
	var laps: int = 0
	for n: int in k:
		laps += _turns(_pieces[n])
	if _pieces[k].kind == Leg.RING:
		laps += mini(floori((travelled - _before(k)) / (TAU * _radius)), _turns(_pieces[k]) - 1)
	return laps


func is_returning(travelled: float) -> bool:
	return _pieces[_piece_at(travelled)].kind == Leg.HOME


## Vero mentre gira attorno al mostro: rocce e bordo non lo fermano.
func is_circling(travelled: float) -> bool:
	return _pieces[_piece_at(travelled)].kind == Leg.RING


## Ha toccato qualcosa: se dopo c'è un ritorno torna indietro da qui, e risponde true.
func turn_back(travelled: float) -> bool:
	var k: int = _piece_at(travelled)
	var home: int = k
	while home < _pieces.size() and _pieces[home].kind != Leg.HOME:
		home += 1
	if home >= _pieces.size() or home == k:
		return false
	var gone: float = maxf(travelled - _before(k), 0.01)
	_pieces[home].length = gone if _pieces[k].kind == Leg.OUT else _radius
	_pieces[k].length = gone
	for n: int in home - k - 1:
		_pieces.remove_at(k + 1)
	return true


func _turns(piece: Piece) -> int:
	return maxi(roundi(piece.length / (TAU * _radius)), 1) if piece.kind == Leg.RING else 1


func _piece_at(travelled: float) -> int:
	var left: float = travelled
	for k: int in _pieces.size() - 1:
		if left < _pieces[k].length:
			return k
		left -= _pieces[k].length
	return _pieces.size() - 1


func _before(k: int) -> float:
	var sum: float = 0.0
	for n: int in k:
		sum += _pieces[n].length
	return sum


func _spot(k: int, gone: float, owner: Vector2) -> Vector2:
	var piece: Piece = _pieces[k]
	var along: float = clampf(gone, 0.0, piece.length)
	if piece.kind == Leg.RING:
		var angle: float = piece.angle + along / _radius
		return owner + Vector2.from_angle(angle) * _radius * minf(along / RING_OPENS, 1.0)
	if _spreads:
		if fixed_at.is_finite():
			return fixed_at
		return owner + (_ring_end(k) if _after_ring(k) else Vector2.ZERO)
	if not piece.start.is_finite():
		piece.start = _spot(k - 1, _pieces[k - 1].length, owner)
	if piece.kind == Leg.OUT:
		return piece.start + Vector2.from_angle(piece.angle) * along
	return piece.start.lerp(owner, along / maxf(piece.length, 0.001))


# Un'onda che viene dopo un giro resta dov'era il suo anello.
func _after_ring(k: int) -> bool:
	for n: int in k:
		if _pieces[n].kind == Leg.RING:
			return true
	return false


func _ring_end(k: int) -> Vector2:
	for n: int in k:
		if _pieces[n].kind == Leg.RING:
			return Vector2.from_angle(_pieces[n].angle + _pieces[n].length / _radius) * _radius
	return Vector2.ZERO
