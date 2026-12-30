class_name LifePieces
extends RefCounted
## La vita dei pezzi della planaria (SquadPieces). La vita di un mostro diviso resta una sola: qui c'è la parte che
## tiene ogni pezzo, e quella del corpo è quello che avanza. È un pezzo di MonsterHealth.

## Il pezzo id del mostro: quanta vita tiene, e lo scudo che ha preso con lui (Si ricordano tutto).
class Piece:
	var id: int = 0
	var life: float = 0.0
	var shield: float = 0.0
	var part: float = 1.0
	var hits: int = 0
	var left: float = 0.0

var _health: MonsterHealth
var _pieces: Dictionary[int, Array] = {}


func _init(health: MonsterHealth) -> void:
	_health = health


func has(m: int) -> bool:
	return _pieces.has(m)


## Quanta vita tengono i pezzi del mostro m, tutti insieme.
func life(m: int) -> float:
	var sum: float = 0.0
	for piece: Piece in _pieces.get(m, []):
		sum += piece.life
	return sum


func find(m: int, id: int) -> Piece:
	for piece: Piece in _pieces.get(m, []):
		if piece.id == id:
			return piece
	return null


## Si stacca il pezzo id: la vita si divide di nuovo in parti uguali.
func split(m: int, id: int) -> void:
	var fresh: Piece = Piece.new()
	fresh.id = id
	if not _pieces.has(m):
		_pieces[m] = []
	_pieces[m].append(fresh)
	var each: float = _health.life_of(m) / (_pieces[m].size() + 1)
	for piece: Piece in _pieces[m]:
		piece.life = each
	_tell(m)


## Il pezzo id torna nel corpo, o non c'è più: quanta vita teneva.
func take(m: int, id: int) -> float:
	var piece: Piece = find(m, id)
	if piece == null:
		return 0.0
	_pieces[m].erase(piece)
	if _pieces[m].is_empty():
		_pieces.erase(m)
	return piece.life


func forget(m: int) -> void:
	_pieces.erase(m)


## Il pezzo con più vita (0 = nessuno).
func strongest(m: int) -> int:
	var best: Piece = null
	for piece: Piece in _pieces.get(m, []):
		if best == null or piece.life > best.life:
			best = piece
	return best.id if best != null else 0


## La vita del mostro m è salita di amount: una parte a testa, corpo compreso.
func healed(m: int, amount: float) -> void:
	var mine: Array = _pieces[m]
	for piece: Piece in mine:
		piece.life += amount / (mine.size() + 1)
	_tell(m)


## Una mossa ha preso amount di vita: la pagano tutti nella stessa misura. before = quanta ne aveva.
func paid(m: int, before: float) -> void:
	if not _pieces.has(m) or before <= 0.0:
		return
	for piece: Piece in _pieces[m]:
		piece.life *= _health.life_of(m) / before
	_tell(m)


## Lo scudo dato al corpo vale anche per i pezzi.
func shielded(m: int, amount: float, part: float, hits: int, seconds: float) -> void:
	for piece: Piece in _pieces.get(m, []):
		piece.shield = amount
		piece.part = part
		piece.hits = hits
		piece.left = seconds


func absorbed(piece: Piece, amount: float) -> float:
	if piece.shield <= 0.0:
		return amount
	var kept: float = minf(piece.shield, amount * piece.part)
	piece.shield -= kept
	piece.hits -= 1
	if piece.shield <= 0.001 or piece.hits == 0:
		piece.shield = 0.0
	return amount - kept


func advance(sim_delta: float) -> void:
	for m: int in _pieces:
		for piece: Piece in _pieces[m]:
			piece.left -= sim_delta
			if piece.left <= 0.0:
				piece.shield = 0.0


func _tell(m: int) -> void:
	var most: float = maxf(_health.max_life_of(m), 1.0)
	for piece: Piece in _pieces.get(m, []):
		_health.piece_life_changed.emit(m, piece.id, piece.life / most)
