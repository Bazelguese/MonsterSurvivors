class_name SquadPieces
extends RefCounted
## La planaria (GaugeData.Fill.PIECES): i pezzi che si staccano quando un élite la ferisce o quando paga vita, che
## combattono accanto al domatore e poi le tornano addosso. Con lei Si ricordano tutto e Innesto. La vita dei pezzi la
## tiene MonsterHealth (LifePieces). È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto corrono, e da quanto vicino si riuniscono.
const PACE: float = 8.0
const TOUCH: float = 0.5
## Oltre, un pezzo rimasto indietro raggiunge il domatore di colpo.
const TOO_FAR: float = 16.0

class Piece:
	var id: int = 0
	var at: Vector2 = Vector2.ZERO
	## Per quanto ancora sta fuori, e fra quanto può attaccare.
	var left: float = 0.0
	var wait: float = 0.0
	## Il suo posto attorno al domatore.
	var seat: float = 0.0
	## Innesto: il compagno da cui corre (-1 = nessuno).
	var mate: int = -1
	## Quanta vita tiene (parte di quella massima di lei), e verso dove guarda.
	var life: float = 1.0
	var way: Vector2 = Vector2.RIGHT

var _squad: Squad
var _pieces: Dictionary[int, Array] = {}
var _serial: int = 0
## Fra quanto se ne può staccare un altro; chi ne deve staccare uno; Innesto: fra quanto può rifarlo.
var _rest: Dictionary[int, float] = {}
var _due: Dictionary[int, bool] = {}
var _graft_rest: Dictionary[int, float] = {}
## Off with Her Head: quanti pezzi nascono ancora da questo lancio.
var _heads: Dictionary[int, int] = {}
var _placed: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.PIECES else null


func of(m: int) -> Array[Piece]:
	var out: Array[Piece] = []
	out.assign(_pieces.get(m, []))
	return out


func reset(m: int = -1) -> void:
	for k: int in _pieces.keys():
		if m == -1 or k == m:
			_gather(k)
	for book: Dictionary in [_rest, _due, _graft_rest, _heads] as Array[Dictionary]:
		if m == -1:
			book.clear()
		else:
			book.erase(m)


# Tutti di nuovo addosso a lei, subito.
func _gather(m: int) -> void:
	for piece: Piece in of(m):
		_squad.piece_joined.emit(m, piece.id)
	_pieces.erase(m)


## Quanti ne può tenere fuori adesso.
func most(m: int) -> int:
	return roundi(_squad._gauges.usual(m))


# --- Come si staccano --------------------------------------------------------------

## Un élite l'ha ferita, o ha pagato vita: se può se ne stacca uno.
func wounded(m: int) -> void:
	if gauge_of(m) != null:
		_due[m] = true


func _split(m: int, at: Vector2) -> void:
	_serial += 1
	var piece: Piece = Piece.new()
	piece.id = _serial
	piece.at = _squad.map_shape.nearest_free(at, _squad._floats(m)) if _squad.map_shape != null else at
	piece.left = gauge_of(m).hold_seconds
	piece.seat = _free_seat(m)
	piece.wait = 0.4
	if not _pieces.has(m):
		_pieces[m] = []
	_pieces[m].append(piece)
	_squad.piece_split.emit(m, piece.id)
	_squad.deed_done.emit(&"PIECES_SPLIT", 1, m)


# Il posto più lontano dagli altri attorno al domatore.
func _free_seat(m: int) -> float:
	var best: float = 0.0
	var best_gap: float = -1.0
	for k: int in 8:
		var seat: float = PI * 0.25 * k
		var gap: float = PI
		for piece: Piece in of(m):
			gap = minf(gap, absf(angle_difference(seat, piece.seat)))
		if gap > best_gap + 0.01:
			best_gap = gap
			best = seat
	return best


## La mossa move del mostro m è partita: se costa vita, la paga; se lascia cadere le teste, i pezzi nascono lì.
func launched(m: int, move: TechniqueData) -> void:
	if move.life_price > 0.0:
		_squad.life_paid.emit(m, move.life_price, false)
	if move.life_paid > 0.0:
		_squad.life_paid.emit(m, move.life_paid, true)
	if gauge_of(m) == null or not _squad._stands(m):
		return
	if move.births_pieces:
		_heads[m] = move.pick_count
	elif move.life_price > 0.0:
		wounded(m)


## Le teste sono cadute in quei punti: subito, e oltre il massimo.
func fell(m: int, points: PackedVector2Array) -> void:
	if gauge_of(m) == null or not _heads.has(m):
		return
	for at: Vector2 in points:
		if _heads[m] > 0:
			_heads[m] -= 1
			_split(m, at)


# --- Il tempo --------------------------------------------------------------------------

func advance(sim_delta: float) -> void:
	for book: Dictionary[int, float] in [_rest, _graft_rest] as Array[Dictionary]:
		for m: int in book.keys():
			book[m] -= sim_delta
			if book[m] <= 0.0:
				book.erase(m)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			_gather(m)
			_due.erase(m)
			_heads.erase(m)
			continue
		if sim_delta > 0.0:
			# Le teste che non hanno trovato nessuno cadono accanto al domatore.
			while _heads.get(m, 0) > 0:
				_heads[m] -= 1
				_split(m, _squad._tamer_pos + Vector2.from_angle(_free_seat(m)) * gauge.radius)
			_heads.erase(m)
			if _due.has(m) and not _rest.has(m):
				if of(m).size() < most(m):
					_rest[m] = gauge.seconds_each
					_split(m, _squad._world_positions[m])
				_due.erase(m)
			_due.erase(m)
			for piece: Piece in of(m):
				_live(m, piece, gauge, sim_delta)
		_squad._gauges.carry(m, of(m).size())
	_place()


func _live(m: int, piece: Piece, gauge: GaugeData, sim_delta: float) -> void:
	piece.left -= sim_delta
	piece.wait -= sim_delta
	var goal: Vector2 = _squad._tamer_pos + Vector2.from_angle(piece.seat) * gauge.radius
	if piece.mate >= 0 and not _squad._is_down(piece.mate):
		piece.mate = -1
	if piece.mate >= 0:
		goal = _squad._world_positions[piece.mate]
	elif piece.left <= 0.0:
		goal = _squad._world_positions[m]
	_walk(m, piece, goal, sim_delta)
	if piece.at.distance_to(goal) <= TOUCH:
		if piece.mate >= 0:
			_pieces[m].erase(piece)
			_graft_rest[m] = _squad._passives[m].interval if _squad._passives[m] != null else 60.0
			_squad.piece_grafted.emit(m, piece.id, piece.mate)
			return
		if piece.left <= 0.0:
			_pieces[m].erase(piece)
			_squad.piece_joined.emit(m, piece.id)
			return
	if piece.wait <= 0.0 and piece.mate < 0:
		_nudge(m, piece, gauge)


func _walk(m: int, piece: Piece, goal: Vector2, sim_delta: float) -> void:
	var before: Vector2 = piece.at
	var next: Vector2 = piece.at.move_toward(goal, PACE * sim_delta)
	if _squad.map_shape != null:
		next = _squad.map_shape.stepped(piece.at, next, _squad._floats(m))
	piece.at = next
	if piece.at.distance_to(goal) > TOO_FAR or piece.at.distance_to(before) < 0.0001 and piece.left < -3.0:
		piece.at = goal
	if piece.at.distance_squared_to(before) > 0.000001:
		piece.way = before.direction_to(piece.at)


# Lo stesso attacco base di lei, a metà forza. I potenziamenti valgono solo con Si ricordano tutto.
func _nudge(m: int, piece: Piece, gauge: GaugeData) -> void:
	var data: MonsterData = _squad.monsters[m]
	var foe: Vector2 = _squad.horde.nearest_enemy_position(piece.at, data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH))
	if not foe.is_finite():
		piece.wait = 0.15
		return
	var blow: AttackInfo = _squad._base_attack(m, data)
	blow.damage *= gauge.weight_damage
	var haste: float = _squad._stat_multiplier(m, MonsterData.Stat.ATTACK_SPEED)
	if _squad._inborn.with(m, Effect.PIECES_REMEMBER) == null:
		blow.damage /= maxf(_squad._boost_multiplier(m, MonsterData.Stat.POWER), 0.01)
		haste /= maxf(_squad._boost_multiplier(m, MonsterData.Stat.ATTACK_SPEED), 0.01)
	piece.wait = data.base_attack_interval / haste
	piece.way = piece.at.direction_to(foe)
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, foe, foe, data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA), blow)


# Dice dove sono a chi li può colpire: [di chi, numero, dove, se gli élite mirano prima lui].
func _place() -> void:
	var places: Array[Array] = []
	for m: int in _pieces:
		var first: bool = _squad._inborn.with(m, Effect.WHICH_ONE) != null
		for piece: Piece in of(m):
			places.append([m, piece.id, piece.at, first])
	if _placed or not places.is_empty():
		_placed = not places.is_empty()
		_squad.pieces_placed.emit(places)


# --- Quello che gli succede ---------------------------------------------------------------

func _find(m: int, id: int) -> Piece:
	for piece: Piece in _pieces.get(m, []):
		if piece.id == id:
			return piece
	return null


## Un élite ha abbattuto il pezzo id.
func lost(m: int, id: int) -> void:
	var piece: Piece = _find(m, id)
	if piece != null:
		_pieces[m].erase(piece)
		_squad.deed_done.emit(&"PIECES_LOST", 1, m)


## È caduta lei: il pezzo id prende il suo posto, dov'è.
func took_over(m: int, id: int) -> void:
	var piece: Piece = _find(m, id)
	if piece == null:
		return
	_pieces[m].erase(piece)
	_squad._world_positions[m] = piece.at
	if _squad._held[m] == 1:
		_squad._hold_position[m] = piece.at
	_due.erase(m)


func living(m: int, id: int, share: float) -> void:
	var piece: Piece = _find(m, id)
	if piece != null:
		piece.life = share


## Il compagno mate è andato a terra: con Innesto il pezzo più vicino corre da lui.
func mate_fell(mate: int) -> void:
	for m: int in _pieces:
		if m == mate or _graft_rest.has(m) or _squad._inborn.with(m, Effect.PIECE_FOR_YOU) == null:
			continue
		var best: Piece = null
		for piece: Piece in of(m):
			if piece.mate >= 0:
				best = null
				break
			if best == null or piece.at.distance_to(_squad._world_positions[mate]) < best.at.distance_to(_squad._world_positions[mate]):
				best = piece
		if best != null:
			best.mate = mate
			return


func note_for(m: int, move: TechniqueData) -> String:
	if gauge_of(m) == null:
		return ""
	if move.births_pieces:
		var share: float = _squad._life_shares[m] if m < _squad._life_shares.size() else 1.0
		return "paga %d vita su 100, e nascono %d pezzi" % [roundi(move.life_paid * share * 100.0), move.pick_count]
	if move.life_price > 0.0:
		return "costa %d vita su 100%s" % [roundi(move.life_price * 100.0), ": si stacca un pezzo" if of(m).size() < most(m) and not _rest.has(m) else ""]
	return ""


## Quante volte vale la mossa: più vita paga, più è forte.
func worth(m: int, move: TechniqueData) -> float:
	return 1.0 + move.life_bonus * move.life_paid * (_squad._life_shares[m] if m < _squad._life_shares.size() else 1.0)
