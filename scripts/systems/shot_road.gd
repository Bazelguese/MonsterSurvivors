class_name ShotRoad
extends RefCounted
## La strada di un colpo: dov'è dopo tanta strada fatta. Solo geometria. È fatta di pezzi, uno
## dopo l'altro: avanti (OUT), indietro fino al mostro (HOME), in giro attorno a lui (RING) o
## allargandosi (SPIRAL), avanti ma piegando (SEEK, BOUNCE: dove, lo dice chi la percorre con bend),
## nascosto (HIDE), in giro attorno al domatore (GUARD), giù dal cielo (FALL: sempre il primo).
## Un pezzo comincia dove finisce quello prima, e si ricorda da dove la prima volta che ci si
## arriva: il mostro intanto si muove.

## Quelli dopo RING finiscono dove capita: chi viene dopo parte da lì, nel verso in cui si andava.
enum Leg { OUT, HOME, RING, SPIRAL, SEEK, BOUNCE, HIDE, GUARD, FALL }
## Un giro comincia dal mostro e si apre in tanta strada.
const RING_OPENS: float = 1.0
## Quanto resta nascosto, e quanta strada fa appena ricompare.
const HIDDEN_SECONDS: float = 0.35
const APPEARS_FOR: float = 1.2
## Per quanto aspetta attorno al domatore, e a che distanza.
const GUARD_SECONDS: float = 8.0
const GUARD_RADIUS: float = 1.7


## Una strada mangiata: di che tipo, e quante volte.
class Step:
	var kind: FruitData.Road = FruitData.Road.NONE
	var rounds: int = 1
	## Insegue: gradi al secondo. Quanto va più lontano. In guardia: quanti insieme.
	var turn: float = 0.0
	var reach: float = 1.0
	var guards: int = 0

	func _init(p_kind: FruitData.Road = FruitData.Road.NONE, p_rounds: int = 1) -> void:
		kind = p_kind
		rounds = p_rounds

	## La stessa strada, una volta sola.
	func once() -> Step:
		var made: Step = Step.new(kind, 1)
		made.turn = turn
		made.reach = reach
		made.guards = guards
		return made


class Piece:
	var kind: Leg = Leg.OUT
	var length: float = 0.0
	## OUT: verso dove. RING: da che angolo comincia.
	var angle: float = 0.0
	## Da dove comincia (OUT, HOME); INF = non ci si è ancora arrivati.
	var start: Vector2 = Vector2.INF
	## HOME: un punto da cui ripassa prima (INF = va dal mostro).
	var to: Vector2 = Vector2.INF
	## SPIRAL: quanti giri. OUT dopo una sparizione: compare così, addosso a chi ha scelto.
	var turns: int = 0
	var appears: bool = false
	## RING, SPIRAL: non comincia dal mostro ma da start, e lo raggiunge girando.
	var joins: bool = false
	## La strada mangiata da cui viene.
	var step: Step


## Il centro di un'onda che non sta attorno al mostro (un acino); INF = sta attorno a lui.
var fixed_at: Vector2 = Vector2.INF
## Quanto il centro di un'onda è spostato dal mostro.
var beside: Vector2 = Vector2.ZERO
## Dove si è dopo l'ultimo go: il punto, il raggio dell'onda (0 = non lo è), il giro, il pezzo.
var now_at: Vector2 = Vector2.ZERO
var now_swell: float = 0.0
var now_lap: int = 0
var now_leg: Leg = Leg.OUT
## Il centro dei giri di guardia: il domatore, lo tiene aggiornato chi la percorre.
var guarded: Vector2 = Vector2.ZERO
## Il pezzo in cui si è, quanta strada c'è prima, e quanti giri: andando avanti non si ricontano.
var _k: int = 0
var _k_from: float = 0.0
var _k_lap: int = 0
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
		match step.kind:
			FruitData.Road.ORBIT:
				road._add(Leg.RING, TAU * shot.orbit_radius * step.rounds, heading + phase)
				toward = heading + phase + PI * 0.5
			FruitData.Road.SPIRAL:
				road._add(Leg.SPIRAL, far * step.reach * TAU * step.rounds * 0.5, heading + phase)
				road._pieces[-1].turns = step.rounds
			FruitData.Road.SEEK:
				road._add(Leg.SEEK, far * step.reach, toward)
			FruitData.Road.BOUNCE:
				road._add(Leg.BOUNCE, far * step.reach, toward)
			FruitData.Road.HIDE:
				for k: int in step.rounds:
					road._add(Leg.HIDE, shot.speed * HIDDEN_SECONDS, toward)
					# Chi è largo fa un po' di strada: prende anche chi sta dietro a quello su cui compare.
					road._add(Leg.OUT, maxf(APPEARS_FOR, far * 0.5 if shot.spreads else shot.radius * 3.0), toward)
					road._pieces[-1].appears = true
			FruitData.Road.GUARD:
				for k: int in step.rounds:
					road._add(Leg.GUARD, shot.speed * GUARD_SECONDS, phase)
					road._add(Leg.OUT, far, toward)
			_:
				for k: int in step.rounds:
					# Chi è già andato in giro torna e basta: non riparte prima.
					if k > 0 or road._pieces.is_empty() or road._pieces[-1].kind in [Leg.HOME, Leg.RING]:
						road._add(Leg.OUT, far, toward)
					road._add(Leg.HOME, far, toward)
		for piece: Piece in road._pieces:
			if piece.step == null:
				piece.step = step
	road._pieces[0].start = from
	return road


## Prima di tutto cade dal cielo in start, in tanta strada; bare = e non fa altro.
func fall_first(length: float, start: Vector2, bare: bool) -> void:
	var piece: Piece = Piece.new()
	piece.kind = Leg.FALL
	piece.length = length
	piece.start = start
	piece.angle = _pieces[0].angle
	if bare:
		_pieces.clear()
	_pieces.insert(0, piece)
	now_leg = Leg.FALL


## Cade in at, e basta (chi poi salta sceglie dopo dove andare).
static func falling(at: Vector2, heading: float, length: float) -> ShotRoad:
	var road: ShotRoad = straight(at, heading, length)
	road.fall_first(length, at, true)
	return road


## Dritto per far unità (un salto).
static func straight(from: Vector2, heading: float, far: float) -> ShotRoad:
	var road: ShotRoad = ShotRoad.new()
	road._add(Leg.OUT, far, heading)
	road._pieces[0].start = from
	return road


## Torna dal mostro ripassando da places, uno dopo l'altro (la scintilla del lemure).
static func back_through(from: Vector2, places: PackedVector2Array, owner: Vector2) -> ShotRoad:
	var road: ShotRoad = ShotRoad.new()
	var at: Vector2 = from
	for k: int in places.size() + 1:
		var next: Vector2 = places[k] if k < places.size() else owner
		road._add(Leg.HOME, maxf(at.distance_to(next), 0.01), 0.0)
		if k < places.size():
			road._pieces[-1].to = next
		at = next
	road._pieces[0].start = from
	return road


func _add(kind: Leg, length: float, angle: float) -> void:
	var piece: Piece = Piece.new()
	piece.kind = kind
	piece.length = length
	piece.angle = angle
	_pieces.append(piece)


## Da dove è adesso (at, dopo travelled di strada) in poi va verso heading.
func bend(travelled: float, at: Vector2, heading: float) -> void:
	var piece: Piece = _pieces[_k]
	piece.angle = heading
	piece.start = at - Vector2.from_angle(heading) * (travelled - _k_from)


## Il pezzo di adesso dura ancora more di strada.
func extend(travelled: float, more: float) -> void:
	_pieces[_k].length = travelled - _k_from + more


## Il pezzo di adesso finisce qui, e si passa a quello dopo; falso = non c'è.
func skip(travelled: float) -> bool:
	if _k >= _pieces.size() - 1:
		return false
	extend(travelled, 0.0)
	return true


## Il pezzo dopo comincia da at (chi ricompare sceglie dove) e va verso heading.
func next_from(at: Vector2, heading: float) -> void:
	_pieces[_k + 1].start = at
	_pieces[_k + 1].angle = heading


func piece() -> Piece:
	return _pieces[_k]


func index() -> int:
	return _k


func next_piece() -> Piece:
	return _pieces[_k + 1] if _k + 1 < _pieces.size() else null


## Quanta strada manca alla fine del pezzo di adesso.
func left(travelled: float) -> float:
	return _k_from + _pieces[_k].length - travelled


func is_hidden() -> bool:
	return _pieces[_k].kind == Leg.HIDE


## Allarga i giri di times.
func widen(times: float) -> void:
	_radius *= times
	for piece: Piece in _pieces:
		if piece.kind == Leg.RING:
			piece.length *= times


## La strada tutta insieme, un punto ogni step: è un raggio. Ogni giro una volta sola, già aperto.
## side: quanto sta di lato. open: di quanto si scostano l'andata e il ritorno, perché si veda un cappio.
func traced(step: float, owner: Vector2, side: float, open: float) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	for k: int in _pieces.size():
		var piece: Piece = _pieces[k]
		if k > 0:
			_k = k
			_enter(owner)
		var long: float = TAU * _radius if piece.kind == Leg.RING else piece.length
		var count: int = maxi(ceili(long / step), 2)
		var loops: bool = piece.kind == Leg.HOME or (k + 1 < _pieces.size() and _pieces[k + 1].kind == Leg.HOME)
		for n: int in count + 1:
			var share: float = float(n) / count
			if piece.kind == Leg.RING:
				line.append(owner + Vector2.from_angle(piece.angle + share * TAU) * (_radius + side))
				continue
			var at: Vector2 = _spot(k, share * long, owner)
			if piece.kind == Leg.SPIRAL:
				line.append(at + owner.direction_to(at) * side)
				continue
			var across: Vector2 = (piece.start.direction_to(owner) if piece.kind == Leg.HOME else Vector2.from_angle(piece.angle)).orthogonal()
			# Chi torna ha il fianco dall'altra parte: così le due copie non si scambiano di posto.
			at += across * (side if piece.kind == Leg.OUT else -side)
			if loops:
				at += across * open * sin(PI * share)
			line.append(at)
	_k = 0
	return line


func length() -> float:
	var sum: float = 0.0
	for piece: Piece in _pieces:
		sum += piece.length
	return sum


## Va dopo travelled di strada (mai indietro), col mostro in owner: riempie now_*. È quello che usa
## chi vola; le funzioni qui sotto rispondono lo stesso per un punto qualunque.
func go(travelled: float, owner: Vector2) -> void:
	while _k < _pieces.size() - 1 and travelled >= _k_from + _pieces[_k].length:
		_k_from += _pieces[_k].length
		_k_lap += _turns(_pieces[_k])
		_k += 1
		_enter(owner)
	var piece: Piece = _pieces[_k]
	var gone: float = travelled - _k_from
	now_at = _spot(_k, gone, owner)
	now_leg = piece.kind
	now_lap = _k_lap
	now_swell = 0.0
	if piece.kind == Leg.RING:
		now_lap += mini(floori(gone / (TAU * _radius)), _turns(piece) - 1)
	elif piece.kind == Leg.SPIRAL:
		now_lap += mini(floori(sqrt(clampf(gone / piece.length, 0.0, 1.0)) * piece.turns), piece.turns - 1)
	elif piece.kind > Leg.RING:
		pass
	elif _spreads:
		gone = clampf(gone, 0.0, piece.length)
		now_swell = (gone if piece.kind == Leg.OUT else piece.length - gone) * _stretch


# Comincia un pezzo dopo uno che finisce dove capita: da lì, nel verso in cui andava. Un ritorno è
# lungo quanto è lontano il mostro.
func _enter(owner: Vector2) -> void:
	var piece: Piece = _pieces[_k]
	var before: Piece = _pieces[_k - 1]
	if (piece.kind == Leg.RING or piece.kind == Leg.SPIRAL) and before.kind != Leg.HOME:
		piece.joins = true
		piece.start = _spot(_k - 1, before.length, owner)
	elif piece.kind == Leg.GUARD:
		piece.start = _spot(_k - 1, before.length, owner)
	elif before.kind > Leg.RING or before.appears:
		if not piece.start.is_finite():
			piece.start = _spot(_k - 1, before.length, owner)
			piece.angle = before.angle + TAU * before.turns + PI * 0.5 if before.kind == Leg.SPIRAL else before.angle
	if piece.kind == Leg.HOME and _is_loose(_k):
		if not piece.start.is_finite():
			piece.start = _spot(_k - 1, before.length, owner)
		# Un'onda si richiude da quanto si è aperta.
		piece.length = maxf(piece.start.distance_to(owner), before.length if _spreads and before.kind == Leg.OUT else 0.5)


## Se adesso si muove col mostro.
func follows() -> bool:
	var piece: Piece = _pieces[_k]
	if piece.kind > Leg.RING:
		return piece.kind == Leg.SPIRAL
	return piece.kind == Leg.RING or (_spreads and not fixed_at.is_finite() and not _is_loose(_k))


func stretch() -> float:
	return _stretch


## Dov'è il colpo dopo travelled di strada, col mostro in owner.
func place(travelled: float, owner: Vector2) -> Vector2:
	var k: int = _piece_at(travelled)
	return _spot(k, travelled - _before(k), owner)


## Il raggio dell'onda dopo travelled di strada; 0 se non è un'onda o se adesso è un anello.
func swell(travelled: float) -> float:
	var k: int = _piece_at(travelled)
	var piece: Piece = _pieces[k]
	if not _spreads or piece.kind == Leg.RING or piece.kind > Leg.RING:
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
	if _pieces[k].kind > Leg.RING or _pieces[k].appears or (k + 1 < _pieces.size() and _pieces[k + 1].kind > Leg.RING):
		# Quello che viene dopo comincia da qui, e un ritorno si misura da sé.
		return skip(travelled)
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
	if piece.to.is_finite():
		return 0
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
		if piece.joins:
			return _joined(piece, along, owner + Vector2.from_angle(angle) * _radius)
		return owner + Vector2.from_angle(angle) * _radius * minf(along / RING_OPENS, 1.0)
	if piece.kind == Leg.SPIRAL:
		# Strada = metà del quadrato dell'angolo: gira sempre alla stessa velocità.
		var share: float = sqrt(along / maxf(piece.length, 0.001))
		var spot: Vector2 = owner + Vector2.from_angle(piece.angle + TAU * piece.turns * share) * share * 2.0 * piece.length / (TAU * piece.turns)
		return _joined(piece, along, spot) if piece.joins else spot
	if piece.kind == Leg.GUARD:
		return _joined(piece, along, guarded + Vector2.from_angle(piece.angle + along / GUARD_RADIUS) * GUARD_RADIUS)
	if _spreads and piece.kind <= Leg.RING:
		if _is_loose(k):
			return _loose_center(k)
		if fixed_at.is_finite():
			return fixed_at
		return owner + (_ring_end(k) if _after_ring(k) else beside)
	if not piece.start.is_finite():
		piece.start = _spot(k - 1, _pieces[k - 1].length, owner)
	if piece.kind == Leg.HIDE or piece.kind == Leg.FALL:
		return piece.start
	if piece.kind != Leg.HOME:
		return piece.start + Vector2.from_angle(piece.angle) * along
	return piece.start.lerp(piece.to if piece.to.is_finite() else owner, along / maxf(piece.length, 0.001))


# Da dove comincia il pezzo fino a there, che intanto si muove.
func _joined(piece: Piece, along: float, there: Vector2) -> Vector2:
	return piece.start.lerp(there, minf(along / maxf(piece.start.distance_to(there), 1.0), 1.0))


# Un'onda che viene dopo una strada libera, o che ricompare, si allarga da lì.
func _is_loose(k: int) -> bool:
	for n: int in range(k, -1, -1):
		if _pieces[n].appears or _pieces[n].kind > Leg.RING:
			return true
		if _pieces[n].kind == Leg.RING:
			return false
	return false


func _loose_center(k: int) -> Vector2:
	while k > 0 and not _pieces[k].start.is_finite():
		k -= 1
	return _pieces[k].start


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
