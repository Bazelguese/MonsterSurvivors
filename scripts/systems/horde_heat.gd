class_name HordeHeat
extends RefCounted
## Il fuoco addosso ai nemici, per chi lo cerca e per chi lo beve (lo scarabeo): un pezzo
## dell'orda. Dice dove sono quelli che bruciano, solo se qualcuno lo ha chiesto
## (watched), li spegne quando li beve Heatseeker, e toglie uno stato per il Goloso.

## Ogni quanti secondi veri si dice chi brucia.
const TELL_SECONDS: float = 0.1
## Quanto vale il fuoco che non si spegne mai, in passi.
const ENDLESS: float = 1.0
## Fin dove un altro che brucia conta come vicino, quando si sceglie da chi andare.
const CROWD_REACH: float = 3.0

var watched: bool = false
var _horde: Horde
var _wait: float = 0.0
var _told: bool = false
var _drunk: int = 0
var _drunk_by: TechniqueData = null
var _eaten: bool = false
var _eaten_by: TechniqueData = null


func _init(horde: Horde) -> void:
	_horde = horde


## Una volta per fotogramma, a tempo vero.
func tell(delta: float) -> void:
	if not watched and not _told:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = TELL_SECONDS
	var spots: PackedVector2Array = PackedVector2Array()
	var heats: PackedFloat32Array = PackedFloat32Array()
	if watched:
		for i: int in _horde._count:
			if _horde._status[i] & Horde.STATUS_BURN != 0 and _horde._hp[i] > 0.0:
				spots.append(_horde._pos[i])
				heats.append(float(_horde._burn_steps[i]) + (ENDLESS if not is_finite(_horde._burn_left[i]) else 0.0))
	if spots.is_empty() and not _told:
		return
	_told = not spots.is_empty()
	_horde.burning_told.emit(spots, heats)


## Il colpo attack ha preso il nemico i (vivo o appena caduto); before = i suoi stati di
## prima. Arriva prima degli stati che lascia il colpo.
func struck(i: int, attack: AttackInfo, before: int) -> void:
	var burned: bool = before & Horde.STATUS_BURN != 0
	if attack.drinks_burn and burned:
		_drunk += 1
		_drunk_by = attack.technique
		_put_out(i, Horde.STATUS_BURN)
	if attack.eats_state:
		if attack.drinks_burn and burned or _eat(i, before, attack):
			_eaten = true
			_eaten_by = attack.technique


# Toglie uno stato: prima uno che il colpo non rimetterebbe subito.
func _eat(i: int, before: int, attack: AttackInfo) -> bool:
	var own: int = Horde._state_bit(attack.attack_type.element_state) if attack.attack_type != null else 0
	var found: int = 0
	for bit: int in Horde.ELEMENT_BITS:
		if before & bit != 0 and _horde._status[i] & bit != 0 and (found == 0 or found == own):
			found = bit
	if found == 0:
		return false
	_put_out(i, found)
	return true


func _put_out(i: int, bit: int) -> void:
	_horde._status[i] &= ~bit
	if bit == Horde.STATUS_BURN:
		_horde._burn_left[i] = 0.0
	if _horde._hp[i] > 0.0:
		_horde._write_look(i)


## La bruciatura appena messa dal colpo è già cresciuta (Fire Lily): almeno steps passi.
func head_start(i: int, attack: AttackInfo) -> void:
	var missing: int = attack.burn_head_start - _horde._burn_steps[i]
	if missing > 0 and _horde._status[i] & Horde.STATUS_BURN != 0:
		_horde._apply_burn(i, attack.burn_damage_per_second, attack.burn_seconds, true, missing)


## Fine di un colpo di source.
func report(source: int) -> void:
	if _drunk > 0:
		var count: int = _drunk
		_drunk = 0
		_horde.burns_drunk.emit(count, source, _drunk_by)
	if _eaten:
		_eaten = false
		_horde.state_eaten.emit(source, _eaten_by)


## Chi brucia di più fra i punti spots entro reach dal domatore; a pari fuoco dove ne bruciano
## di più insieme, e poi il più vicino a from. INF = nessuno.
static func hottest(spots: PackedVector2Array, heats: PackedFloat32Array, from: Vector2, tamer: Vector2, reach: float) -> Vector2:
	var top: float = -1.0
	var best: PackedVector2Array = PackedVector2Array()
	for k: int in spots.size():
		if spots[k].distance_to(tamer) > reach or heats[k] < top:
			continue
		if heats[k] > top:
			top = heats[k]
			best.clear()
		best.append(spots[k])
	if best.size() <= 1:
		return best[0] if not best.is_empty() else Vector2.INF
	var crowd: Dictionary = crowds(spots)
	var chosen: Vector2 = best[0]
	var most: int = -1
	for spot: Vector2 in best:
		var here: int = crowd[_cell(spot)][0]
		if here > most or here == most and from.distance_squared_to(spot) < from.distance_squared_to(chosen):
			most = here
			chosen = spot
	return chosen


## Il centro del gruppo più numeroso di punti entro reach dal domatore (INF = nessuno).
static func hearth(spots: PackedVector2Array, tamer: Vector2, reach: float) -> Vector2:
	var most: int = 0
	var center: Vector2 = Vector2.INF
	for group: Array in crowds(spots).values():
		var at: Vector2 = group[1] / float(group[0])
		if group[0] > most and at.distance_to(tamer) <= reach:
			most = group[0]
			center = at
	return center


# I punti a quadretti: quanti ce ne sono, e la somma dei loro posti.
static func crowds(spots: PackedVector2Array) -> Dictionary:
	var out: Dictionary = {}
	for spot: Vector2 in spots:
		var cell: Vector2i = _cell(spot)
		if out.has(cell):
			out[cell][0] += 1
			out[cell][1] += spot
		else:
			out[cell] = [1, spot]
	return out


static func _cell(spot: Vector2) -> Vector2i:
	return Vector2i((spot / CROWD_REACH).floor())
