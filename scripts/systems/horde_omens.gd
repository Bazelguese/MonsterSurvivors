class_name HordeOmens
extends RefCounted
## Il presagio nell'orda (la meccanica della falena, docs/nuovo_sistema/firme.md): un
## piccolo occhio rosa sopra la testa di chi è stato guardato. Da solo non fa niente e non
## scade; si somma sullo stesso nemico fino a un massimo. Doomlight fa avverare quelli di
## tutti insieme: ogni presagio è uno strato di bruciatura. Non è lo stato di un elemento.
## È un pezzo dell'orda: i segnali sono i suoi.

## Presagio contagioso: fin dove cerca chi prende quello di chi è caduto.
const PASS_REACH: float = 12.0

var _horde: Horde
## Per nemico: quanti presagi ha, e chi ha messo l'ultimo.
var count: PackedByteArray = PackedByteArray()
var _source: PackedInt32Array = PackedInt32Array()
## Vero se qualcuno ha messo almeno un presagio in questa partita: prima non si guarda niente.
var _any: bool = false
var _told: int = 0
## Messi da un colpo, per chi conta le imprese; chi si è avverato e dove.
var _placed: int = 0
var _fulfilled: int = 0
var _spots: PackedVector2Array = PackedVector2Array()
## Presagio contagioso e Passaparola: chi le ha accese.
var contagious: Dictionary[int, PassiveData] = {}
var spreaders: Dictionary[int, PassiveData] = {}


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	count.resize(capacity)
	_source.resize(capacity)


## Un nemico nuovo al posto i.
func born(i: int) -> void:
	count[i] = 0


## L'ultimo nemico prende il posto di uno che non c'è più.
func copied(i: int, last: int) -> void:
	count[i] = count[last]
	_source[i] = _source[last]


## Quello che si aggiunge al numero degli elementi del nemico i, per lo shader (che lo legge
## moltiplicato per 256: i primi otto bit sono gli elementi, sopra ci sono i presagi).
func look(i: int) -> float:
	return count[i]


func has(i: int) -> bool:
	return count[i] > 0


## Quanti ne può avere: un élite di più.
func most(i: int, omen: AttackInfo.Omen) -> int:
	return omen.elite_most if _horde._elite_id[i] >= 0 else omen.most


## Dov'è il nemico meno guardato entro max_distance da point; a pari presagi il più vicino.
func least_seen(point: Vector2, max_distance: float) -> Vector2:
	var best: Vector2 = Horde.NO_ENEMY
	var least: int = 256
	var nearest: float = INF
	var far: float = max_distance * max_distance
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or count[i] > least or (_horde._m33a_on and _horde._graft_left[i] > 0.0):
			continue
		if not _horde._spared.is_empty() and _horde._spared[i] == 1:
			continue
		var away: float = _horde._pos[i].distance_squared_to(point)
		if away <= far and (count[i] < least or away < nearest):
			least = count[i]
			nearest = away
			best = _horde._pos[i]
	return best


## Il colpo attack ha preso il nemico i, che è ancora vivo.
func struck(i: int, attack: AttackInfo) -> void:
	var omen: AttackInfo.Omen = attack.omen
	if omen.fulfils:
		_fulfil(i, attack)
	elif omen.count > 0:
		_place(i, omen.count, most(i, omen), attack.source)


func _place(i: int, more: int, limit: int, source: int) -> void:
	var before: int = count[i]
	_source[i] = source
	if before >= limit:
		return
	count[i] = mini(before + more, limit)
	_placed += count[i] - before
	_any = true
	_horde._write_look(i)


# La bruciatura del colpo c'è già: ogni presagio oltre il primo è uno strato in più.
func _fulfil(i: int, attack: AttackInfo) -> void:
	if count[i] == 0:
		return
	if count[i] > 1 and attack.burn_seconds > 0.0:
		_horde._apply_burn(i, attack.burn_damage_per_second, attack.burn_seconds, true, count[i] - 1)
	_fulfilled += count[i]
	_spots.append(_horde._pos[i])
	count[i] = 0
	_horde._write_look(i)


## Il nemico i è appena caduto: con la passiva il suo presagio passa al più vicino che non
## ne ha.
func died(i: int) -> void:
	if count[i] == 0:
		return
	if contagious.has(_source[i]):
		var heir: int = _nearest_plain(i)
		if heir != -1:
			count[heir] = count[i]
			_source[heir] = _source[i]
			_horde._write_look(heir)
	count[i] = 0


func _nearest_plain(from: int) -> int:
	var best: int = -1
	var nearest: float = PASS_REACH * PASS_REACH
	for j: int in _horde._count:
		if j == from or count[j] > 0 or _horde._hp[j] <= 0.0:
			continue
		var away: float = _horde._pos[j].distance_squared_to(_horde._pos[from])
		if away < nearest:
			nearest = away
			best = j
	return best


## Passaparola: la reazione di source ha consumato questi segni (nemico -> elemento): li
## prendono i nemici vicini. Chi un segno ce l'ha già tiene il suo.
func spread(source: int, spent: Dictionary[int, int]) -> void:
	if not spreaders.has(source):
		return
	var reach: float = spreaders[source].radius
	for i: int in spent:
		for j: int in _horde._mixed.around(_horde._pos[i], reach):
			if not spent.has(j) and _horde._mark[j] == 0:
				_horde._set_mark(j, spent[i], 1.0, 1.0, 1, true)


## Fine di un colpo di source: si dice quanti presagi ha messo e quanti ne ha avverati.
func report(source: int) -> void:
	if _placed > 0:
		var placed: int = _placed
		_placed = 0
		_horde.omens_placed.emit(placed, source)
	if _fulfilled > 0:
		var fulfilled: int = _fulfilled
		var spots: PackedVector2Array = _spots
		_fulfilled = 0
		_spots = PackedVector2Array()
		_horde.omens_fulfilled.emit(fulfilled, spots, source)


## Una volta per fotogramma: quanti nemici ne hanno, se è cambiato.
func tell() -> void:
	if not _any:
		return
	var omened: int = 0
	for i: int in _horde._count:
		if count[i] > 0:
			omened += 1
	if omened != _told:
		_told = omened
		_horde.omens_changed.emit(omened)
